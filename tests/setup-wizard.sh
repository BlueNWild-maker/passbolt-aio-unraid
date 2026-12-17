#!/bin/bash
set -Eeuo pipefail
image=${1:-passbolt-aio:test}
name=aio-wizard-$$
net="$name-net"
data=$(mktemp -d)
cleanup(){ docker rm -f "$name" "$name-lan" "$name-proxy" >/dev/null 2>&1 || true; docker network rm "$net" >/dev/null 2>&1 || true; sudo rm -rf "$data"; }
trap cleanup EXIT
trap 'docker logs "$name" 2>&1 | sed -E "s@/#[0-9a-f]{64}@/#[REDACTED]@g;s@(/setup/(install|start|recover)/)[^[:space:]]+@\1[REDACTED]@g" | tail -50 >&2 || true' ERR
# Accept only plain IPv4 addresses with the fixed internal source filter.
docker run --rm -i --network none --entrypoint python3 "$image" - <<'PY'
import os, sys
sys.path.insert(0, "/usr/local/lib/aio")
import setup
os.environ.pop("AIO_TRUSTED_PROXY_IP", None)
for value, expected in (("192.168.1.10", "192.168.1.0/24"),
                        ("10.0.2.10", "10.0.2.0/24")):
    os.environ["AIO_SETUP_LAN"] = value
    address, denied = setup.config()
    assert str(address.network) == expected
for value in ("8.8.8.8", "192.168.1.10/8", "192.168.1.10/24", "192.168.1.10/25", "192.168.1.10/32", "192.168.1.0"):
    os.environ["AIO_SETUP_LAN"] = value
    try:
        setup.config()
    except ValueError:
        pass
    else:
        raise AssertionError("Invalid LAN configuration accepted")
PY
docker network create --subnet 172.30.240.0/24 "$net" >/dev/null
docker run -d --name "$name-proxy" --network "$net" --ip 172.30.240.2 --entrypoint sleep "$image" 600 >/dev/null
docker run -d --name "$name-lan" --network "$net" --ip 172.30.240.3 --entrypoint sleep "$image" 600 >/dev/null
mkdir -p "$data/appdata"/{gpg,jwt}
docker run -d --name "$name" --network "$net" --ip 172.30.240.4 -e AIO_TRANSPORT=proxy -e AIO_TRUSTED_PROXY_IP=172.30.240.2 -e APP_FULL_BASE_URL=https://passbolt.test -e AIO_ADMIN_EMAIL=admin@example.test -e EMAIL_DEFAULT_FROM= -e EMAIL_TRANSPORT_DEFAULT_HOST= -e AIO_SETUP_LAN=172.30.240.10 -e AIO_BACKUP_INTERVAL=0 -v "$data/appdata:/config" -v "$data/appdata/gpg:/etc/passbolt/gpg" -v "$data/appdata/jwt:/etc/passbolt/jwt" "$image" >/dev/null
for ((i=0;i<180;i++)); do
  if docker logs "$name" 2>&1 | grep 'LOCAL SETUP (30 minutes):' >/dev/null; then break; fi
  [[ $(docker inspect -f '{{.State.Running}}' "$name") == true ]] || exit 1
  sleep 2
done
token=$(docker logs "$name" 2>&1 | sed -nE 's@.*LOCAL SETUP \(30 minutes\): https://172\.30\.240\.10:8446/#([0-9a-f]{64})$@\1@p' | tail -1)
[[ $token =~ ^[0-9a-f]{64}$ ]]
docker logs "$name" 2>&1 | grep -F 'PASSBOLT-AIO: READY FOR FIRST-TIME SETUP' >/dev/null
docker logs "$name" 2>&1 | grep -F 'OPEN THE PRIVATE ADMIN SETUP LINK BELOW' >/dev/null
origin=https://172.30.240.10:8446
# Test-only TLS trust bypass; compare the exact certificate fingerprint first.
expected=$(docker logs "$name" 2>&1 | sed -n 's/.*fingerprint: //p' | tail -1)
actual=$(docker exec "$name-lan" bash -c 'openssl s_client -connect 172.30.240.4:8446 </dev/null 2>/dev/null | openssl x509 -noout -fingerprint -sha256' | cut -d= -f2)
[[ -n $expected && $actual == "$expected" ]]
request(){ docker exec "$name-lan" curl -ksS --max-time 8 --connect-to 172.30.240.10:8446:172.30.240.4:8446 "$@"; }
post(){ request -H "Origin: $origin" -H "Authorization: Bearer $token" -H 'Content-Type: application/json' --data "$2" "$origin/$1"; }
[[ $(request -o /dev/null -w '%{http_code}' -H "Origin: $origin" -H 'Content-Type: application/json' --data '{}' "$origin/session") == 403 ]]
[[ $(request -o /dev/null -w '%{http_code}' -H 'Origin: https://evil.test' -H "Authorization: Bearer $token" -H 'Content-Type: application/json' --data '{}' "$origin/session") == 403 ]]
if docker exec "$name-proxy" curl -ksSf --max-time 4 --connect-to 172.30.240.10:8446:172.30.240.4:8446 "$origin/" >/dev/null 2>&1; then echo 'Proxy reached setup service' >&2; exit 1; fi
[[ $(request -o /dev/null -w '%{http_code}' -H "Origin: $origin" -H "Authorization: Bearer $token" -H 'Content-Type: application/json' --data '{"saved":true}' "$origin/finish") == 409 ]]
docker exec "$name" test -s /config/secrets/backup-key/pending-identity
post session '{}' > "$data/session.json"
python3 - "$data/session.json" <<'PY'
import json,sys
d=json.load(open(sys.argv[1])); assert d["pending"] and "AGE-SECRET-KEY-" in d["key"]
PY
(umask 077; post download '{}' > "$data/recovery.key")
recipient=$(docker exec -i "$name" age-keygen -y < "$data/recovery.key")
[[ $(docker exec "$name" passbolt-backup-key recipient) == "$recipient" ]]
post finish '{"saved":true}' > "$data/finish.json"
python3 - "$data/finish.json" <<'PY'
import json,re,sys
u=json.load(open(sys.argv[1]))["redirect"]
assert re.fullmatch(r"https://passbolt\.test/setup/(?:install|start)/[0-9a-f-]{36}/[0-9a-f-]{36}",u)
PY
# Exercise the real invitation through the trusted proxy-side listener.
# Do not print the private registration URL, response body or key.
registration_path=$(python3 -c 'import json,sys,urllib.parse; print(urllib.parse.urlsplit(json.load(open(sys.argv[1]))["redirect"]).path)' "$data/finish.json")
status=$(docker exec "$name-proxy" curl -sS --max-time 15 -o /dev/null -w '%{http_code}' "http://$name:8080$registration_path")
unset registration_path
echo "Passbolt registration HTTP status: $status"
[[ $status =~ ^[23][0-9]{2}$ ]] || { echo 'Passbolt registration endpoint failed through the trusted proxy listener' >&2; exit 1; }
docker exec "$name" test ! -e /config/secrets/backup-key/pending-identity
# Empty optional fields reproduce Unraid's form; mailer initialization must
# not throw a generic HTML error. No SMTP provider is configured in this test.
docker exec "$name" passbolt-cli email_digest send > "$data/mail-check.log" 2>&1
if grep -Eiq 'error-500|An Internal Error Has Occurred|invalid email address' "$data/mail-check.log"; then
  echo 'Optional SMTP fields caused application error' >&2
  exit 1
fi
echo 'Empty optional SMTP fields test passed'
for ((i=0;i<20;i++)); do
  if ! request -f "$origin/" >/dev/null 2>&1; then break; fi
  sleep 1
done
if request -f "$origin/" >/dev/null 2>&1; then echo 'Setup port remained open' >&2; exit 1; fi
docker exec "$name" passbolt-backup
archive=$(sudo find "$data/appdata/backups" -name 'passbolt-manual-*.tar.gz.age' -type f | sort | tail -1)
sudo cat "$archive" | docker run --rm -i --network none -v "$data/recovery.key:/run/age-key:ro" --entrypoint age "$image" -d -i /run/age-key | tar -tzf - | grep -Fx database.sql
if docker logs "$name" 2>&1 | grep 'AGE-SECRET-KEY-' >/dev/null; then echo 'Secret leaked into logs' >&2; exit 1; fi
echo 'Local TLS wizard: network denial, token and origin checks, key download, confirmation, redirect, shutdown and encrypted backup passed.'
