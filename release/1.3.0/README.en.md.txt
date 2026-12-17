# Passbolt CE AIO for Unraid

Your own Passbolt password manager, with MariaDB included, browser setup and automatic encrypted backups. No separate database container or Docker Compose.

**Stable: 1.3.0** · Community Applications · x86-64

[Deutsch](README.de.md) · [Full guide](INSTALLATION.md) · [Security](SECURITY.md) · [Sources](NOTICE) · [Support](https://github.com/BlueNWild-maker/passbolt-aio-unraid/issues)

## Install

1. Unraid **Apps → Passbolt-AIO → Install**. Choose the Docker network shared with your reverse proxy (e.g. Nginx Proxy Manager).
2. Fill in the four fields described in the [setup guide](INSTALLATION.md#four-settings). Keep the defaults for everything else.
3. Configure HTTPS at your proxy, forwarding HTTP to Passbolt-AIO:8080. Keep the temporary setup port 8446 local only; never forward either port from the internet.
4. Click Apply. Open the container's **Logs** and follow **LOCAL SETUP**. [Check the temporary certificate](INSTALLATION.md#check-the-setup-certificate).
5. Download and securely save the backup key away from Unraid. Confirm and complete registration. Save your personal Passbolt recovery kit too.

No terminal commands are needed for the normal setup. The temporary service closes after confirmation or 30 minutes. See the [full guide](INSTALLATION.md) for problems and advanced settings.

## Backups and updates

Daily encrypted backups are enabled (30-day scheduled retention). Copy archives from your appdata backups folder to separate storage. Back up before updating via the Docker tab. Keep existing settings and keys.

Image: `ghcr.io/bluenwild-maker/passbolt-aio-unraid:latest`

Independent project, not affiliated with Passbolt SA. MIT wrapper; upstream and dependency licenses apply.
