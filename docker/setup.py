#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Temporary, local-only TLS setup. No access to application routes or Docker API."""
import fcntl
import hmac
import http.server
import ipaddress
import json
import os
import pathlib
import pwd
import re
import secrets
import signal
import socket
import ssl
import struct
import subprocess
import tempfile
import time

ROOT = pathlib.Path("/config/secrets")
STATE = ROOT / "backup-key"
PORT = 8446
TTL = 1800
PRIVATE = tuple(ipaddress.ip_network(n) for n in ("10.0.0.0/8", "172.16.0.0/12", "192.168.0.0/16"))
UUID = r"[0-9a-fA-F]{8}(?:-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}"
PAGE = """<!doctype html><html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1"><title>Passbolt-AIO setup</title><link rel="stylesheet" href="/style.css"><main><p class="eyebrow">PASSBOLT-AIO · FIRST-TIME SETUP</p><h1>Save your recovery key</h1><p id="message">Opening your private setup session…</p><section id="setup" hidden><div id="backup" hidden><p>Keep this key outside your Unraid server. You will need it to decrypt your backups.</p><pre id="key"></pre><button id="download">Download recovery key</button><label><input id="saved" type="checkbox"> I saved the key securely outside my server.</label></div><button id="continue" disabled>Continue to Passbolt</button></section><p class="note">This page is temporary. Do not share the setup link, invitation or recovery key.</p></main><script src="/setup.js"></script></html>"""
STYLE = """*{box-sizing:border-box}body{font:16px system-ui,sans-serif;background:#f4f6f9;color:#152338;margin:0;padding:24px}main{max-width:620px;margin:6vh auto;background:white;border:1px solid #dbe2ea;border-radius:14px;padding:32px;box-shadow:0 12px 40px #172b4d12}h1{font-size:27px;margin:10px 0}.eyebrow,.note{font-size:12px;color:#58677a}.eyebrow{letter-spacing:.08em;font-weight:700}pre{white-space:pre-wrap;overflow-wrap:anywhere;background:#f4f6f9;border:1px solid #dbe2ea;border-radius:6px;padding:14px;font-size:13px}button{display:block;width:100%;margin:12px 0;padding:12px;background:#1e4fd3;color:white;font:600 16px system-ui;border:0;border-radius:6px;cursor:pointer}button:disabled{opacity:.45;cursor:not-allowed}label{display:flex;align-items:flex-start;gap:8px;margin:18px 0}input{margin-top:5px}[hidden]{display:none!important}"""
SCRIPT = """'use strict';
const token=location.hash.slice(1);
history.replaceState(null,'',location.pathname);
const by=id=>document.getElementById(id);
let keyRequired=false, downloaded=false;
async function request(path,body={}) {
 const r=await fetch(path,{method:'POST',headers:{'Content-Type':'application/json','Authorization':'Bearer '+token},body:JSON.stringify(body),cache:'no-store',credentials:'omit'});
 if(!r.ok) throw Error('Setup unavailable or expired. Open the current link from the private Docker log.');
 return r;
}
function update(){by('continue').disabled=keyRequired && !(downloaded && by('saved').checked);}
async function openSetup(){
 try {
  if(!/^[a-f0-9]{64}$/.test(token)) throw Error('Open the complete private setup link from the Docker log.');
  const d=await (await request('/session')).json();
  keyRequired=d.pending;
  by('setup').hidden=false;
  by('backup').hidden=!keyRequired;
  if(keyRequired){by('key').textContent=d.key;by('message').textContent='Step 1 of 2 — encrypted backup recovery';}
  else {by('message').textContent='Your backup recipient is already configured.';}
  update();
 } catch(e){by('message').textContent=e.message;}
}
by('download').onclick=async()=>{try{
 const r=await request('/download');
 const blob=await r.blob();const u=URL.createObjectURL(blob);
 const a=document.createElement('a');a.href=u;a.download='passbolt-backup.key';a.click();setTimeout(()=>URL.revokeObjectURL(u),1000);
 downloaded=true;update();
}catch(e){by('message').textContent=e.message;}};
by('saved').onchange=update;
by('continue').onclick=async()=>{by('continue').disabled=true;try{
 const d=await (await request('/finish',{saved:by('saved').checked})).json();
 by('key').textContent='';by('setup').hidden=true;by('message').textContent='Opening Passbolt registration…';
 location.replace(d.redirect);
}catch(e){by('message').textContent=e.message;update();}};
openSetup();
"""

def config():
    # Accept only a plain private IPv4. The fixed /24 filter is not a
    # configurable setting or a claim about the host's actual subnet.
    ip = ipaddress.IPv4Address(os.environ["AIO_SETUP_LAN"].strip())
    address = ipaddress.IPv4Interface(f"{ip}/24")
    if not any(address.network.subnet_of(n) for n in PRIVATE):
        raise ValueError("use the private Unraid LAN IPv4 address")
    if ip in (address.network.network_address, address.network.broadcast_address):
        raise ValueError("use a usable private Unraid LAN IPv4 address")
    proxy = os.environ.get("AIO_TRUSTED_PROXY_IP", "")
    denied = {ipaddress.IPv4Address(proxy)} if proxy else set()
    # Do not trust a gateway or proxy source even if the configured LAN overlaps it.
    for line in pathlib.Path("/proc/net/route").read_text().splitlines()[1:]:
        cols = line.split()
        if len(cols) > 2 and cols[1] == "00000000" and cols[2] != "00000000":
            denied.add(ipaddress.IPv4Address(struct.pack("<I", int(cols[2], 16))))
    return address, denied

def get_invite():
    origin = os.environ["APP_FULL_BASE_URL"]
    if not re.fullmatch(r"https://[A-Za-z0-9.-]+(?::[0-9]+)?", origin):
        raise ValueError("invalid application origin")
    raw = (ROOT / "admin-setup.txt").read_text()
    urls = set(re.findall(re.escape(origin) + r"/setup/(?:install|start)/" + UUID + "/" + UUID + r"(?![A-Za-z0-9/-])", raw))
    if len(urls) != 1:
        raise ValueError("could not validate initial registration URL")
    return urls.pop()

class TLSHTTP(http.server.HTTPServer):
    allow_reuse_address = True
    def get_request(self):
        sock, addr = super().get_request()
        try:
            ip = ipaddress.IPv4Address(addr[0])
            if ip not in self.network or ip in self.denied:
                raise OSError("not on allowed LAN")
            sock.settimeout(4)
            return self.context.wrap_socket(sock, server_side=True), addr
        except (OSError, ValueError):
            sock.close()
            raise OSError("connection rejected")
    def handle_error(self, request, client_address):
        # No request paths, tokens, key material or exception details in logs.
        pass

class Handler(http.server.BaseHTTPRequestHandler):
    server_version = "Passbolt-AIO-Setup"
    sys_version = ""
    def log_message(self, *args):
        pass
    def respond(self, status, content=b"", mime="text/plain; charset=utf-8", extra=()):
        if isinstance(content,str):
            content=content.encode()
        self.send_response(status)
        self.send_header("Content-Type",mime)
        self.send_header("Content-Length",str(len(content)))
        self.send_header("Cache-Control","no-store, max-age=0")
        self.send_header("Pragma","no-cache")
        self.send_header("Referrer-Policy","no-referrer")
        self.send_header("X-Content-Type-Options","nosniff")
        self.send_header("X-Frame-Options","DENY")
        self.send_header("Content-Security-Policy","default-src 'none'; script-src 'self'; style-src 'self'; connect-src 'self'; frame-ancestors 'none'; base-uri 'none'; form-action 'none'")
        self.send_header("Connection","close")
        for k,v in extra:
            self.send_header(k,v)
        self.end_headers()
        if content:
            self.wfile.write(content)
        self.close_connection=True
    def valid_host(self):
        return self.headers.get_all("Host") == [self.server.host]
    def do_GET(self):
        if not self.valid_host() or time.monotonic() >= self.server.deadline:
            return self.respond(403)
        if self.path == "/":
            return self.respond(200,PAGE,"text/html; charset=utf-8")
        if self.path == "/style.css":
            return self.respond(200,STYLE,"text/css; charset=utf-8")
        if self.path == "/setup.js":
            return self.respond(200,SCRIPT,"text/javascript; charset=utf-8")
        return self.respond(404)
    def do_POST(self):
        s=self.server
        if not self.valid_host() or time.monotonic() >= s.deadline or self.headers.get_all("Origin") != [s.origin]:
            return self.respond(403)
        auth=self.headers.get_all("Authorization")
        if not auth or len(auth)!=1 or not hmac.compare_digest(auth[0].encode(), ("Bearer "+s.token).encode()):
            return self.respond(403)
        if self.headers.get("Transfer-Encoding") or self.headers.get("Content-Type") != "application/json":
            return self.respond(400)
        lengths=self.headers.get_all("Content-Length")
        if not lengths or len(lengths)!=1 or not re.fullmatch(r"[0-9]{1,4}",lengths[0]):
            return self.respond(400)
        n=int(lengths[0])
        if n>1024:
            return self.respond(413)
        try:
            data=json.loads(self.rfile.read(n))
        except (ValueError,OSError):
            return self.respond(400)
        if not isinstance(data,dict):
            return self.respond(400)
        if self.path=="/session":
            return self.respond(200,json.dumps({"pending":bool(s.key),"key":s.key}),"application/json")
        if self.path=="/download" and s.key:
            s.downloaded=True
            return self.respond(200,s.key,"application/octet-stream",(("Content-Disposition",'attachment; filename="passbolt-backup.key"'),))
        if self.path=="/finish":
            if s.key and (not s.downloaded or data.get("saved") is not True):
                return self.respond(409)
            # Privileged parent accepts only a fixed one-byte confirmation.
            s.broker.sendall(b"C")
            if s.broker.recv(1)!=b"Y":
                return self.respond(503)
            s.key=""
            s.done=True
            return self.respond(200,json.dumps({"redirect":s.invite}),"application/json")
        return self.respond(404)

def serve():
    address, denied = config()
    invite = get_invite()
    pending=STATE/"pending-identity"
    key=""
    # Hold the same lock as passbolt-backup-key while reading and confirming.
    # Do not hold it during the waiting period.
    with (ROOT/"backup-key.lock").open("a") as lock:
        fcntl.flock(lock,fcntl.LOCK_EX)
        if pending.is_symlink():
            raise ValueError("invalid pending key")
        if pending.exists():
            key=pending.read_text()
            if not re.search(r"^AGE-SECRET-KEY-1[A-Z0-9]+$",key,re.M):
                raise ValueError("invalid pending identity")
    token=secrets.token_hex(32)
    with tempfile.TemporaryDirectory(prefix="aio-setup-") as temp:
        cert=pathlib.Path(temp)/"cert.pem"
        tlskey=pathlib.Path(temp)/"key.pem"
        subprocess.run(["openssl","req","-x509","-newkey","rsa:3072","-nodes","-days","1","-sha256","-subj",f"/CN={address.ip}","-addext",f"subjectAltName=IP:{address.ip}","-keyout",str(tlskey),"-out",str(cert)],check=True,stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL)
        context=ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
        context.minimum_version=ssl.TLSVersion.TLSv1_2
        context.load_cert_chain(cert,tlskey)
        fingerprint=subprocess.check_output(["openssl","x509","-in",str(cert),"-noout","-fingerprint","-sha256"],text=True).strip().split("=",1)[-1]
        server=TLSHTTP(("0.0.0.0",PORT),Handler)
        server.context=context
        server.network=address.network
        server.denied=denied
        server.host=f"{address.ip}:{PORT}"
        server.origin=f"https://{server.host}"
        server.token=token
        server.invite=invite
        server.key=key
        server.downloaded=False
        server.done=False
        server.deadline=time.monotonic()+TTL
        server.timeout=1
        parent,child=socket.socketpair()
        pid=os.fork()
        if pid==0:
            try:
                parent.close()
                account=pwd.getpwnam("nobody")
                os.setgroups([])
                os.setgid(account.pw_gid)
                os.setuid(account.pw_uid)
                server.broker=child
                child.settimeout(5)
                while not server.done and time.monotonic()<server.deadline:
                    server.handle_request()
            finally:
                os._exit(0)
        child.close()
        server.server_close()
        # Color the heading, not the URL: the latter must remain copyable,
        # clickable and machine-readable even in viewers without ANSI support.
        print("\n" + "=" * 68,flush=True)
        print("\033[1;32mPASSBOLT-AIO: READY FOR FIRST-TIME SETUP\033[0m",flush=True)
        print("\033[1;32m>>> OPEN THE PRIVATE ADMIN SETUP LINK BELOW <<<\033[0m",flush=True)
        print(f"AIO: LOCAL SETUP (30 minutes): {server.origin}/#{token}",flush=True)
        print(f"AIO: Verify temporary HTTPS certificate SHA-256 fingerprint: {fingerprint}",flush=True)
        print("AIO: Open the link locally, save the backup key, then finish registration.",flush=True)
        print("AIO: Keep this private log link secret. Never forward port 8446 to the internet.",flush=True)
        print("=" * 68 + "\n",flush=True)
        parent.settimeout(TTL+10)
        def stop_child(*_):
            try:
                os.kill(pid, signal.SIGTERM)
            except ProcessLookupError:
                pass
        signal.signal(signal.SIGTERM, lambda *_: (stop_child(), os._exit(0)))
        try:
            if parent.recv(1)==b"C":
                with (ROOT/"backup-key.lock").open("a") as lock:
                    fcntl.flock(lock,fcntl.LOCK_EX)
                    if key and (pending.is_symlink() or not pending.exists() or pending.read_text()!=key):
                        parent.sendall(b"N")
                    else:
                        if key:
                            pending.unlink()
                            (STATE/"challenge.age").unlink(missing_ok=True)
                            (STATE/"challenge.sha256").unlink(missing_ok=True)
                        parent.sendall(b"Y")
                        print("AIO: Setup confirmed. Temporary service is closing.",flush=True)
        except (OSError,ValueError):
            stop_child()
            print("AIO: Setup expired or failed; recovery key retained unless confirmation completed.",flush=True)
        finally:
            parent.close()
            os.waitpid(pid,0)

if __name__=="__main__":
    os.umask(0o077)
    try:
        serve()
    except Exception:
        # Never print an invitation, token or key in an exception.
        print("AIO: Local setup unavailable. Check AIO_SETUP_LAN and the private CLI fallback.",flush=True)
        raise SystemExit(1)
