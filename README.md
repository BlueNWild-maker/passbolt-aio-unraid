# Passbolt CE AIO for Unraid

Unofficial Passbolt CE with embedded MariaDB. No separate database container or Compose required.

Image: `ghcr.io/bluenwild-maker/passbolt-aio-unraid:latest`.

[Deutsch](README.de.md) · [Security](SECURITY.md) · [Licenses](NOTICE)

## Install

On the Unraid terminal:

~~~sh
mkdir -p /boot/config/plugins/dockerMan/templates-user
curl -fL https://raw.githubusercontent.com/BlueNWild-maker/passbolt-aio-unraid/main/unraid/my-Passbolt-AIO.xml -o /boot/config/plugins/dockerMan/templates-user/my-Passbolt-AIO.xml
~~~

Docker → Add Container → Passbolt-AIO. Set the final HTTPS URL, trusted certificate/key, age public recipient and persistent paths. Default HTTPS port: 8445. For released version 1.1.1, public HTTPS is permitted; VPN is optional. Read [Security](SECURITY.md) for inherited residual risks. Expose only trusted HTTPS; keep the backend isolated as described below. Earlier versions retain their original restrictions. Community Applications listing planned; manual installation until approval.

~~~sh
docker exec Passbolt-AIO cat /config/secrets/admin-setup.txt
docker exec -it Passbolt-AIO passbolt-cli healthcheck
~~~

Enter the initial admin email in the template; open the invitation, save the recovery kit separately, remove the invitation file and configure SMTP in Passbolt. Secrets entered in the Unraid template are stored on the boot device.

## Backup and updates

Keep all three mounts (/config, /etc/passbolt/gpg, /etc/passbolt/jwt) private. Default appdata: /mnt/user/appdata/passbolt-aio. Encrypted backups are required; keep the age private identity off-host. Backups run daily and before restart; copy archives off-host. Manual backup: `docker exec Passbolt-AIO passbolt-backup`. Review security notes before updating via Unraid Docker GUI.

Restore into a **new empty appdata** directory only, with the old container stopped and the original data preserved. Use a known compatible image (preferably the original image digest), the original URL and configuration, and the same trusted TLS setup. On the host, as root, extract a trusted archive into a private temporary directory (umask 077). For an encrypted archive, decrypt with age -d -i /secure/offline/identity.txt archive.tar.gz.age | tar -xz -C /private/extract;  Never extract untrusted archives. Copy gpg/ and jwt/ into the new host appdata directory, copy database.sql as restore.sql in that directory, and start with all three mounts pointing to the new paths. Import is allowed only into an empty database. After confirming the instance is working, securely remove restore.sql.imported and extracted private files. Re-enter external SMTP/proxy/TLS settings as needed. Backups do not contain personal recovery kits or the Unraid template; retain these separately. Test restore before relying on backups. Never downgrade a migrated database in place.

## License

MIT wrapper; upstream AGPL-3.0 and other component licenses apply. See NOTICE. Not affiliated with Passbolt SA.

## Reverse proxy (1.1.1)

Use only after 1.1.1 is released. Set `AIO_TRANSPORT=proxy` and `AIO_TRUSTED_PROXY_IP` to the fixed IPv4 address of Nginx Proxy Manager. Use a dedicated Docker network, publish no Passbolt host ports, and configure NPM to forward HTTP to container port 8080. Require trusted HTTPS at NPM. Do not mount TLS files into Passbolt. The HTTPS origin and age recipient remain mandatory. Default `direct` mode is unchanged. Never use plaintext backend traffic across untrusted networks or hosts.

## Source archive (1.1.1)

The companion public registry tag `1.1.1-source` contains the archived upstream and wrapper sources and release evidence. It is an archive image, not a runnable application. Once published, retrieve it with:

```sh
docker pull ghcr.io/bluenwild-maker/passbolt-aio-unraid:1.1.1-source
cid=$(docker create ghcr.io/bluenwild-maker/passbolt-aio-unraid:1.1.1-source /not-executed)
docker cp "$cid:/corresponding-source.tar" .
docker cp "$cid:/release-evidence.tar.gz" .
docker cp "$cid:/SHA256SUMS" .
docker rm "$cid"
```

The source audit documents the missing upstream Passbolt APT source package and the separately archived matching Git sources. No independent legal certification is asserted. See [NOTICE](NOTICE).
