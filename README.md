# Passbolt CE AIO for Unraid

Unofficial Passbolt CE with integrated MariaDB, automatic key setup and encrypted backups. No separate database container or Docker Compose required.

**Stable: 1.2.0** · Community Applications · x86-64

[Deutsch](README.de.md) · [Full setup and recovery](INSTALLATION.md) · [Security](SECURITY.md) · [Sources and licenses](NOTICE) · [Support](https://github.com/BlueNWild-maker/passbolt-aio-unraid/issues)

## Quick start

1. Unraid **Apps → Passbolt-AIO → Install**.
2. Select the dedicated Docker network shared with your reverse proxy.
3. Enter **Application URL**, **Initial Admin Email** and **Trusted Proxy IPv4**. Keep the storage defaults.
4. Apply the template and configure your reverse proxy to forward HTTP to `Passbolt-AIO:8080` with trusted HTTPS at the proxy. Do not publish the backend port.
5. Once the container is healthy, retrieve your private registration link in the Unraid terminal:

```sh
docker exec Passbolt-AIO cat /config/secrets/admin-setup.txt
```

Complete registration and save your personal recovery kit. **Save and confirm the automatically generated backup recovery key off-server** using the [backup key instructions](INSTALLATION.md#encrypted-backups--automatic). SMTP can be configured in Passbolt.

## Backups and updates

Daily encrypted backups are enabled by default (30-day scheduled retention). Copy archives from `/config/backups` off-server. Retain all persistent paths, the existing transport mode and original backup recipient when updating. Back up before installing updates via the Unraid Docker tab.

[Backup key setup, direct HTTPS, advanced settings, manual installation and recovery](INSTALLATION.md).

Image: `ghcr.io/bluenwild-maker/passbolt-aio-unraid:latest`

Independent project; not affiliated with Passbolt SA. MIT wrapper; upstream and dependency licenses apply.
