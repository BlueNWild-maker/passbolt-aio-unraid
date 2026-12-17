# Passbolt-AIO — Read Me First

**Before installing:** You need a reverse proxy (e.g. Nginx Proxy Manager) with HTTPS. Use its dedicated Docker network.

1. Fill in the four fields: **Application URL**, **Initial Admin Email**, **Trusted Proxy IPv4**, **Unraid LAN IP**. Leave the other settings unchanged.
2. In your proxy, forward your HTTPS address to Passbolt-AIO, HTTP port 8080. Keep setup port 8446 accessible only from your home network. Never forward either port from the internet.
3. Click Apply. Open the container's **Logs** and follow **LOCAL SETUP** from a computer on the same local network. Verify the temporary certificate using the [certificate guide](https://github.com/BlueNWild-maker/passbolt-aio-unraid/blob/main/INSTALLATION.md#check-the-setup-certificate).
4. Download the backup key, save it away from Unraid, confirm and finish Passbolt registration. Save the personal recovery kit too.

Link expired? Restart before finishing registration. Keep the link private.

**Updating?** Back up first; keep existing settings and keys.

[Full guide / troubleshooting / recovery](https://github.com/BlueNWild-maker/passbolt-aio-unraid/blob/main/INSTALLATION.md) · [Deutsch](https://github.com/BlueNWild-maker/passbolt-aio-unraid/blob/main/README.de.md)
