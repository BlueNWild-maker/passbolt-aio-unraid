# Passbolt CE AIO for Unraid

Your own Passbolt password manager, with MariaDB included, browser setup and automatic encrypted backups. No separate database container or Docker Compose.

**Stable: 1.3.2** · Community Applications · x86-64

[Deutsch](README.de.md) · [Full guide](INSTALLATION.md) · [Security](SECURITY.md) · [Sources](NOTICE) · [Support](https://github.com/BlueNWild-maker/passbolt-aio-unraid/issues)

## Install

1. Unraid **Apps → Passbolt-AIO → Install**. Standard bridge works with Nginx Proxy Manager via the Unraid host IP.
2. Fill in the [three settings](INSTALLATION.md#three-settings). Keep the setup port at 8446; change the host web port from 8080 if already occupied.
3. Configure trusted HTTPS at your proxy, forwarding HTTP to the Unraid host IP and selected host port (default 8080). No fixed Docker IP is needed in standard mode. Restrict backend access to the proxy/trusted network; never expose 8080 or 8446 to the internet.
4. Click Apply. Open **Logs** and follow the highlighted **LOCAL SETUP** link. [Check the temporary certificate](INSTALLATION.md#check-the-setup-certificate).
5. Download and securely save the backup key away from Unraid. Confirm and complete registration. Save your personal Passbolt recovery kit too.
6. **Before signing out**, open **Administration → Email server** in the Passbolt web UI. Configure SMTP, send a test email, check your inbox and **save** the settings. Account recovery and invitations need working email.

The **WebUI** button opens your configured HTTPS address via a local redirect. No terminal commands are needed for normal setup. The temporary service closes after confirmation or 30 minutes. See the [full guide](INSTALLATION.md) for problems and advanced settings.

## Backups and updates

Daily encrypted backups are enabled (30-day scheduled retention). Copy archives from your appdata backups folder to separate storage. Back up before updating via the Docker tab. Keep existing settings and keys.

Image: `ghcr.io/bluenwild-maker/passbolt-aio-unraid:latest`

Independent project, not affiliated with Passbolt SA. MIT wrapper; upstream and dependency licenses apply.
