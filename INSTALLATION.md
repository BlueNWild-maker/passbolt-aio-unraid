# Passbolt-AIO — Setup and recovery

Unofficial Passbolt CE with integrated MariaDB, automated encrypted backups and native installation through Unraid Community Applications. No separate database container or Compose required. AMD64 (x86-64).

**Community Applications** · **Version 1.3.2** · `ghcr.io/bluenwild-maker/passbolt-aio-unraid:latest`

[Quick start](README.md) · [Deutsch](INSTALLATION.de.md) · [Security](SECURITY.md) · [Licenses and sources](NOTICE) · [Support](https://github.com/BlueNWild-maker/passbolt-aio-unraid/issues)

## Install with Community Applications

You need an Unraid x86-64 server, a working reverse proxy with trusted HTTPS. The proxy provides the secure address used to open Passbolt in your browser. If you have not set one up, ask your network administrator or use the advanced direct HTTPS option below.

Open **Apps**, search for **Passbolt-AIO** and select **Install**.

### Three settings

| Field | What to enter |
| --- | --- |
| Application URL | The secure address you will use for Passbolt, e.g. https://vault.example.org (no trailing slash). |
| Initial Admin Email | Your email address for the first administrator account. |

| Unraid LAN IP | The local IPv4 you normally use to open Unraid, e.g. 192.168.1.10. |

### Two ports

| Field | Purpose |
| --- | --- |
| Passbolt Web Port | HTTP on container port 8080. The host port defaults to 8080; change it if already occupied, e.g. 18080. |
| Local Setup Port | Temporary HTTPS wizard. Keep both host and container port 8446. |

In Nginx Proxy Manager set Scheme **http**, Forward Hostname/IP **Unraid host IP**, Forward Port **chosen host web port** (default 8080). Enable trusted HTTPS for the Application URL. Standard mode needs no fixed Docker IP or client certificate. Restrict HTTP backend access to the proxy/trusted network using host/network firewall rules (IPv4 and IPv6); never forward 8080 or 8446 from the internet. HTTP backend traffic is unencrypted and direct access can bypass the reverse proxy.

The **WebUI** button uses the mapped web port to open that shortcut. Standard mode requires network restrictions to prevent direct HTTP access.

### Open the setup page

1. Click **Apply**, then open the Docker tab. Click the Passbolt-AIO icon and select **Logs**.
2. When the highlighted **LOCAL SETUP** appears, open the complete link on a device with the same first three IP address blocks as Unraid. Keep the link private: it allows access to your recovery key for 30 minutes.
3. [Check the temporary certificate](#check-the-setup-certificate). Click **Download recovery key**. Store the file somewhere other than Unraid, with a second safe copy. Tick the confirmation and continue. If you supplied your own public backup key, there is nothing to download.
4. The temporary key file is removed after your confirmation and the setup service stops. Complete Passbolt registration and save your personal recovery kit. The checkbox cannot verify where the downloaded file was saved.
5. **Before signing out**, open **Administration → Email server** in the Passbolt web UI. Configure SMTP, send a test email, check your inbox and **save** the settings. Account recovery and invitations need working email.

**Two different keys:** The backup key unlocks encrypted server backups. Your personal Passbolt recovery kit restores your account access. Keep both safe; do not share either. File removal does not guarantee physical erasure from SSDs or snapshots; protect any copies of the pending key.

### Check the setup certificate

The temporary page uses its own self-signed HTTPS certificate. Your browser may warn that it is not trusted. Open the certificate information in your browser and compare its SHA-256 fingerprint (the unique certificate identifier) with the fingerprint in the private Docker log. Only accept an exact match. If your browser cannot show the fingerprint before accepting, or it differs, stop and use the manual setup below. Never ignore an unmatched certificate warning.

### If setup does not work

| Problem | What to do |
| --- | --- |
| 502 Bad Gateway | Check that the proxy uses HTTP, the current container IP/name and port 8080 (not 8446). If using the host IP, use the mapped host port. In strict mode check the shared network and trusted proxy IP. |
| HTTP 500 in log | Check preceding application diagnostics and SMTP settings. A concise message replaces the generic HTML page; it does not mean the underlying error is fixed. |
| No LOCAL SETUP link | Wait for startup; check the email and local IP fields and the log. |
| Link expired | Restart before completing administrator registration; use the new link and certificate. |
| Cannot open the page | Check port 8446, the LAN firewall, and that your device is on the same local address range. Known proxy/gateway IPs are refused. NAT/routing may change the observed source. |
| Port occupied or unusual network | Use the manual setup below. The default mapping assumes a shared bridge network, not macvlan/ipvlan. |
| Admin already registered | Use the normal Application URL; the setup wizard is not for existing active accounts. Use manual key export if still pending. |

Remove the setup port mapping after registration if desired. Never share the log link, invite or keys. Do not expose MariaDB or Unraid management to the internet.

<details>
<summary>Advanced: manually install the Unraid template</summary>

```sh
mkdir -p /boot/config/plugins/dockerMan/templates-user
curl -fL https://raw.githubusercontent.com/BlueNWild-maker/passbolt-aio-unraid/main/unraid/my-Passbolt-AIO.xml -o /boot/config/plugins/dockerMan/templates-user/my-Passbolt-AIO.xml
```

Open **Docker → Add Container → Passbolt-AIO**.

</details>

### Manual backup key export

Normal fresh installations use the wizard above. The following manual export and confirmation procedure is an alternative for advanced users or networks where the local wizard cannot be safely reached.

For fresh installations, leave **Backup age Recipient** empty. The container creates the key pair and keeps the temporary private recovery identity in root-only appdata. On a separate trusted computer, export it using authenticated SSH and a verified host key (replace YOUR_UNRAID_IP; choose a new filename; never overwrite another recovery key):

```sh
umask 077
set -o noclobber
ssh root@YOUR_UNRAID_IP 'docker exec Passbolt-AIO passbolt-backup-key export' > passbolt-backup.key
```

Install [age](https://github.com/FiloSottile/age) on that computer. After making a separate secure copy of the key, confirm your saved key by decrypting the challenge:

```sh
ssh root@YOUR_UNRAID_IP 'docker exec Passbolt-AIO passbolt-backup-key challenge' | age -d -i passbolt-backup.key | ssh root@YOUR_UNRAID_IP 'docker exec -i Passbolt-AIO passbolt-backup-key confirm'
```

In this manual method, the server removes its temporary private copy only after successful proof. Store the identity securely off-host and make a separate backup. Check status with `docker exec Passbolt-AIO passbolt-backup-key status`. A server administrator can also export the pending identity through a private local console. Never post it or use Docker logs. File removal is not guaranteed secure erasure on SSDs or snapshots; exclude pending private key material from ordinary appdata snapshots and treat any existing copies as sensitive.

Advanced: supply your own public age1 recipient instead; no private key is generated. Existing installations must keep their original recipient. Restore into new appdata using the original public recipient (`age-keygen -y passbolt-backup.key`). An existing saved recipient cannot be silently changed; if the saved state is missing, provide the original public recipient. An older installation without a saved recipient must be supplied with its original public key before startup.

### Advanced: strict reverse proxy settings (optional)

- Set `AIO_TRANSPORT=proxy` and `AIO_TRUSTED_PROXY_IP` to the reverse proxy's fixed IPv4 address on a dedicated Docker network.
- Connect both containers to that network. Keep the web port mapping (host port → container port 8080) for host-IP access and the WebUI shortcut; no TLS-file mappings in proxy mode. The host mapping is optional for container-to-container access, but the local WebUI shortcut then does not work.
- Configure the proxy (e.g. Nginx Proxy Manager) to forward HTTP to Passbolt's container name/IP on port 8080. Terminate trusted HTTPS at the proxy and set the final HTTPS URL in Passbolt.
- Never expose the backend HTTP port to the internet or use it across untrusted hosts/networks. Only the configured proxy IP is allowed.

### Advanced: direct HTTPS

In Advanced View set `AIO_TRANSPORT=direct`, remove the HTTP web port mapping and set WebUI directly to your final HTTPS URL. Add a Port mapping for container TCP 443 (host port e.g. 8445). Add two read-only Path mappings: trusted fullchain PEM to `/etc/ssl/certs/certificate.crt` and matching private key PEM to `/etc/ssl/certs/certificate.key`. Use the exact browser HTTPS origin, including any nonstandard port. Arrange certificate renewal externally.

### Manual first login and key export

Leave Unraid LAN IP blank (and remove setup port 8446) to disable the local wizard. Use the [manual backup key export](#manual-backup-key-export) described above. Once the container is healthy, retrieve the private invitation in the Unraid terminal (if the file is not ready yet, check again after initialization):

```sh
docker exec Passbolt-AIO cat /config/secrets/admin-setup.txt
docker exec -it Passbolt-AIO passbolt-cli healthcheck
```

Complete registration, save the personal recovery kit separately, remove the invitation file after use and configure SMTP in Passbolt. Secrets entered in the Unraid template are stored on the boot device.

## Advanced settings

The default appdata, GPG and JWT mounts are required. If you change the appdata location, also adjust the GPG and JWT host paths. Leave them unchanged for normal installations. SMTP fields are optional; configuring email in Passbolt is preferred. The administrator's first and last names only apply to first-user registration. Set TZ to an IANA timezone if desired (default Etc/UTC). Keep backup encryption enabled.

**Alternative for administrators without web access**

Use the advanced Unraid SMTP fields if you cannot sign in to configure email. Skip these fields if you configured SMTP in Passbolt. Use the combination specified by your email provider. Both examples encrypt SMTP connections; implicit TLS does not use a separate STARTTLS command.

| Provider encryption | SMTP Host | SMTP Port | SMTP STARTTLS |
| --- | --- | --- | --- |
| STARTTLS | `smtp.example.com` | `587` | `true` |
| SSL/TLS (SMTPS) | `ssl://smtp.example.com` | `465` | `0` (zero) |

Use your provider's actual hostname, credentials and permitted sender address. For SSL/TLS, use the `ssl://` prefix and set SMTP STARTTLS explicitly to `0`. Leaving the field empty can restore the Unraid default `true`. After applying changes, send a test email with `docker exec Passbolt-AIO passbolt-cli send_test_email --recipient=you@example.com` (replace the address). Previously saved SMTP settings in Passbolt can take precedence over container variables. See the [official SMTP troubleshooting guide](https://www.passbolt.com/docs/hosting/email/troubleshooting/).

## Backups and updates

When upgrading an existing installation, retain the existing transport, volume mappings and original public age recipient. New template defaults apply to fresh installations. For an existing proxy installation, open Docker → Passbolt-AIO → Edit and check for the 8080 mapping. If missing, Add another Path, Port, Variable, Label or Device → Port, Container Port 8080, Host Port 8080 (or a free port), TCP. If needed, set WebUI in Advanced View to `http://[IP]:[PORT:8080]/aio-webui`. Back up first.

Keep the three persistent mounts private: `/config`, `/etc/passbolt/gpg` and `/etc/passbolt/jwt`. Default appdata: `/mnt/user/appdata/passbolt-aio`. The database and keys must survive container replacement.

Backups are encrypted with the configured age recipient, run daily by default and before startup against an existing database. Copy archives from `/config/backups` (default Unraid path: `/mnt/user/appdata/passbolt-aio/backups`) to separate storage. Daily archives are retained for 30 days by default; review manual and pre-start archives separately. Create a manual backup:

```sh
docker exec Passbolt-AIO passbolt-backup
```

Install updates using the Unraid Docker GUI after reviewing [SECURITY.md](SECURITY.md). Back up first; never downgrade a migrated database in place.

## Restore

Stop the old container and preserve its original appdata. Use a new empty appdata directory, a known compatible image (preferably the original digest), the original URL and a trusted HTTPS setup.

On a trusted host, as root, decrypt a known trusted backup into a new private directory (never extract an untrusted archive). Enable pipeline failure detection in Bash:

```sh
set -o pipefail
umask 077
mkdir -m 0700 /private/extract
age -d -i /secure/offline/passbolt-backup.key archive.tar.gz.age | tar -xz -C /private/extract
```

Copy `gpg/` and `jwt/` into the new host appdata directory and `database.sql` as `restore.sql` in its root. Set all three mounts to the new paths, enter the original public age recipient and start the container. Import is allowed only into an empty database. Re-enter external settings as needed. Verify health, login and restored records, then securely remove `restore.sql.imported` and extracted private files. Keep personal recovery kits and the Unraid template separately; they are not included in the archive. Test recovery before relying on backups.

## Source and license

MIT wrapper; upstream AGPL-3.0 and other component licenses apply. Not affiliated with Passbolt SA. [Source archive instructions and license notices](NOTICE).


### Switching existing strict installations

Existing `AIO_TRANSPORT=proxy` remains strict. After backing up, explicitly select `proxy-standard` and clear Trusted Proxy IPv4 only if the HTTP backend is protected on a trusted network. Preserve data and keys. Point the proxy to the Unraid IP and chosen host port. Local TLS setup remains unchanged.
