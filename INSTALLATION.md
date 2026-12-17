# Passbolt-AIO — Setup and recovery

Unofficial Passbolt CE with integrated MariaDB, automated encrypted backups and native installation through Unraid Community Applications. No separate database container or Compose required. AMD64 (x86-64).

**Community Applications** · **Version 1.2.0** · `ghcr.io/bluenwild-maker/passbolt-aio-unraid:latest`

[Quick start](README.md) · [Deutsch](INSTALLATION.de.md) · [Security](SECURITY.md) · [Licenses and sources](NOTICE) · [Support](https://github.com/BlueNWild-maker/passbolt-aio-unraid/issues)

## Installation

### Community Applications (recommended)

1. Open the **Apps** tab in Unraid.
2. Search for **Passbolt-AIO** (BlueN.Wild's Repository).
3. Click **Install** and configure the template as described below.

If the app is not shown, refresh Community Applications.

<details>
<summary>Alternative: manual template installation</summary>

Run on the Unraid terminal:

```sh
mkdir -p /boot/config/plugins/dockerMan/templates-user
curl -fL https://raw.githubusercontent.com/BlueNWild-maker/passbolt-aio-unraid/main/unraid/my-Passbolt-AIO.xml -o /boot/config/plugins/dockerMan/templates-user/my-Passbolt-AIO.xml
```

Open **Docker → Add Container → Passbolt-AIO**.

</details>

### Configuration

Select the dedicated Docker network shared with your reverse proxy and enter the final HTTPS URL (no trailing slash), initial administrator email and fixed proxy IPv4. Keep default appdata paths. Other settings are under Advanced View. Do not expose MariaDB or the Unraid management interface. Public HTTPS is supported; VPN is optional. Review SECURITY.md before deployment.

### Encrypted backups — automatic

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

The server removes its temporary private copy only after successful proof. Store the identity securely off-host and make a separate backup. Check status with `docker exec Passbolt-AIO passbolt-backup-key status`. A server administrator can also export the pending identity through a private local console. Never post it or use Docker logs. File removal is not guaranteed secure erasure on SSDs or snapshots; exclude pending private key material from ordinary appdata snapshots and treat any existing copies as sensitive.

Advanced: supply your own public age1 recipient instead; no private key is generated. Existing installations must keep their original recipient. Restore into new appdata using the original public recipient (`age-keygen -y passbolt-backup.key`). An existing saved recipient cannot be silently changed; if the saved state is missing, provide the original public recipient. An older installation without a saved recipient must be supplied with its original public key before startup.

### HTTPS — reverse proxy (recommended default)

- Set `AIO_TRANSPORT=proxy` and `AIO_TRUSTED_PROXY_IP` to the reverse proxy's fixed IPv4 address on a dedicated Docker network.
- Connect both containers to that network. Remove Passbolt host-port and TLS-file mappings.
- Configure the proxy (e.g. Nginx Proxy Manager) to forward HTTP to Passbolt's container name/IP on port 8080. Terminate trusted HTTPS at the proxy and set the final HTTPS URL in Passbolt.
- Never expose the backend HTTP port to the internet or use it across untrusted hosts/networks. Only the configured proxy IP is allowed.

### HTTPS — direct mode (advanced)

In Advanced View set `AIO_TRANSPORT=direct`. Add a Port mapping for container TCP 443 (host port e.g. 8445). Add two read-only Path mappings: trusted fullchain PEM to `/etc/ssl/certs/certificate.crt` and matching private key PEM to `/etc/ssl/certs/certificate.key`. Use the exact browser HTTPS origin, including any nonstandard port. Arrange certificate renewal externally.

### First login

Once the container is healthy, retrieve the private invitation in the Unraid terminal (if the file is not ready yet, check again after initialization):

```sh
docker exec Passbolt-AIO cat /config/secrets/admin-setup.txt
docker exec -it Passbolt-AIO passbolt-cli healthcheck
```

Complete registration, save the personal recovery kit separately, remove the invitation file after use and configure SMTP in Passbolt. Secrets entered in the Unraid template are stored on the boot device.

## Advanced settings

The default appdata, GPG and JWT mounts are required. If you change the appdata location, also adjust the GPG and JWT host paths. Leave them unchanged for normal installations. SMTP fields are optional; configuring email in Passbolt is preferred. The administrator's first and last names only apply to first-user registration. Set TZ to an IANA timezone if desired (default Etc/UTC). Keep backup encryption enabled.

## Backups and updates

When upgrading 1.1.1, retain the existing transport, volume mappings and original public age recipient. New template defaults apply to fresh installations only. Back up first.

Keep the three persistent mounts private: `/config`, `/etc/passbolt/gpg` and `/etc/passbolt/jwt`. Default appdata: `/mnt/user/appdata/passbolt-aio`. The database and keys must survive container replacement.

Backups are encrypted with the configured age recipient, run daily by default and before startup against an existing database. Copy archives from `/config/backups` off-host. Daily archives are retained for 30 days by default; review manual and pre-start archives separately. Create a manual backup:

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
