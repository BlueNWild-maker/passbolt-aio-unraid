# Passbolt CE AIO for Unraid

Unofficial Passbolt CE with integrated MariaDB, browser-based first-time setup and automatic encrypted backups. No separate database container or Compose.

**Stable: 1.3.0** · Community Applications · x86-64

[Deutsch](README.de.md) · [Setup and recovery](INSTALLATION.md) · [Security](SECURITY.md) · [Sources](NOTICE) · [Support](https://github.com/BlueNWild-maker/passbolt-aio-unraid/issues)

## Quick start

1. **Apps → Passbolt-AIO → Install**. Select the dedicated Docker network shared with your reverse proxy.
2. Enter HTTPS URL, admin email, proxy IPv4 and Unraid LAN IP/prefix (e.g. 192.168.1.10/24).
3. Keep default paths and setup port 8446. Configure trusted HTTPS at the proxy, forwarding HTTP to Passbolt-AIO:8080. Restrict setup port 8446 to the LAN at the host/router firewall; never forward either backend port to the internet.
4. Start and open **Logs**. Follow the private **LOCAL SETUP** link. Verify the temporary certificate SHA-256 fingerprint shown in the log before accepting it.
5. Download and save the backup recovery key off-server, confirm and finish Passbolt registration. Save the personal recovery kit too.

The setup link expires after 30 minutes. The setup service closes after confirmation or expiry. Do not share the link. See [full setup](INSTALLATION.md) for restart, certificate verification, direct HTTPS and manual fallback.

## Backups and updates

Daily encrypted backups (30-day scheduled retention) are enabled. Copy archives from /config/backups off-server. Retain all persistent paths, existing transport and original backup recipient when updating.

Image: `ghcr.io/bluenwild-maker/passbolt-aio-unraid:latest`

Independent project; not affiliated with Passbolt SA. MIT wrapper; upstream and dependency licenses apply.
