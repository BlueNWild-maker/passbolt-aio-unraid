# Passbolt CE AIO for Unraid

Unofficial Passbolt CE with integrated MariaDB, automated encrypted backups and native installation through Unraid Community Applications. No separate database container or Compose required. AMD64 (x86-64).

**Community Applications** · **Stable release: 1.1.1** · `ghcr.io/bluenwild-maker/passbolt-aio-unraid:latest`

[Deutsch](README.de.md) · [Security](SECURITY.md) · [Licenses and sources](NOTICE) · [Support](https://github.com/BlueNWild-maker/passbolt-aio-unraid/issues)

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

Configure the final HTTPS URL (no trailing slash), persistent paths, initial administrator email and backup age recipient. Select one transport mode below. Do not expose MariaDB or the Unraid management interface. Public HTTPS is supported; VPN is optional. Use 1.1.1 or later for public deployments.

### Encrypted backups

On a trusted separate computer with [age](https://github.com/FiloSottile/age) installed, generate a backup key:

```sh
age-keygen -o passbolt-backup.key
age-keygen -y passbolt-backup.key
```

Enter only the public key beginning with `age1` in **Backup age Recipient**. Keep the private key secure, off the server, and separately backed up. Leave encrypted backups enabled.

### HTTPS — direct mode (default)

- Set `AIO_TRANSPORT=direct`.
- Mount the trusted certificate fullchain and matching private key using the TLS template fields (read-only).
- Map host port 8445 to container port 443, or choose another free host port.
- Use the exact externally accessible HTTPS origin, including its nonstandard port if applicable. Arrange DNS, certificate renewal and port forwarding as required.

### HTTPS — reverse proxy

- Set `AIO_TRANSPORT=proxy` and `AIO_TRUSTED_PROXY_IP` to the reverse proxy's fixed IPv4 address on a dedicated Docker network.
- Connect both containers to that network. Remove Passbolt host-port and TLS-file mappings.
- Configure the proxy (e.g. Nginx Proxy Manager) to forward HTTP to Passbolt's container name/IP on port 8080. Terminate trusted HTTPS at the proxy and set the final HTTPS URL in Passbolt.
- Never expose the backend HTTP port to the internet or use it across untrusted hosts/networks. Only the configured proxy IP is allowed.

### First login

Start the container and retrieve the private invitation:

```sh
docker exec Passbolt-AIO cat /config/secrets/admin-setup.txt
docker exec -it Passbolt-AIO passbolt-cli healthcheck
```

Complete registration, save the personal recovery kit separately, remove the invitation file after use and configure SMTP in Passbolt. Secrets entered in the Unraid template are stored on the boot device.

## Backups and updates

Keep the three persistent mounts private: `/config`, `/etc/passbolt/gpg` and `/etc/passbolt/jwt`. Default appdata: `/mnt/user/appdata/passbolt-aio`. The database and keys must survive container replacement.

Backups are encrypted with the configured age recipient, run daily by default and before startup against an existing database. Copy archives from `/config/backups` off-host. Daily archives are retained for 30 days by default; review manual and pre-start archives separately. Create a manual backup:

```sh
docker exec Passbolt-AIO passbolt-backup
```

Install updates using the Unraid Docker GUI after reviewing [SECURITY.md](SECURITY.md). Back up first; never downgrade a migrated database in place.

## Restore

Stop the old container and preserve its original appdata. Use a new empty appdata directory, a known compatible image (preferably the original digest), the original URL and a trusted HTTPS setup.

On a trusted host, as root, decrypt a known trusted backup into a private directory (never extract an untrusted archive):

```sh
umask 077
mkdir -p /private/extract
age -d -i /secure/offline/passbolt-backup.key archive.tar.gz.age | tar -xz -C /private/extract
```

Copy `gpg/` and `jwt/` into the new host appdata directory and `database.sql` as `restore.sql` in its root. Set all three mounts to the new paths and start the container. Import is allowed only into an empty database. Re-enter external settings as needed. Verify health, login and restored records, then securely remove `restore.sql.imported` and extracted private files. Keep personal recovery kits and the Unraid template separately; they are not included in the archive. Test recovery before relying on backups.

## Source and license

MIT wrapper; upstream AGPL-3.0 and other component licenses apply. Not affiliated with Passbolt SA. [Source archive instructions and license notices](NOTICE).
