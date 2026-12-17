# Passbolt-AIO — Read Me First

**New installation:** Choose the dedicated Docker network of your reverse proxy.

1. Enter your HTTPS URL, administrator email, fixed proxy IPv4 and Unraid LAN IP/prefix (e.g. 192.168.1.10/24).
2. Keep the default paths and local setup port 8446. Configure the reverse proxy for HTTP to Passbolt-AIO:8080 with trusted HTTPS. Never forward port 8446 or 8080 to the internet; restrict 8446 at the host/router firewall to your LAN.
3. Start the container. Open **Logs** and follow the private **LOCAL SETUP** link (30 minutes). Check the temporary HTTPS certificate fingerprint against the log before accepting it.
4. Download the backup recovery key, save it off-server and confirm. Continue to Passbolt registration; save its personal recovery kit.

The temporary setup service stops after confirmation or expiry. Keep the log link private. Restart before registration is completed to get a new link. Blank LAN setting uses the [manual fallback](https://github.com/BlueNWild-maker/passbolt-aio-unraid/blob/main/INSTALLATION.md#manual-first-login-and-key-export).

**Updating?** Keep existing transport, paths and recipient. [Full setup / recovery](https://github.com/BlueNWild-maker/passbolt-aio-unraid/blob/main/INSTALLATION.md) · [Deutsch](https://github.com/BlueNWild-maker/passbolt-aio-unraid/blob/main/README.de.md) · [Security](https://github.com/BlueNWild-maker/passbolt-aio-unraid/blob/main/SECURITY.md)
