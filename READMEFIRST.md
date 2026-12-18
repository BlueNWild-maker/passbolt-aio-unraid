# Passbolt-AIO — Read Me First

**Before installing:** You need a reverse proxy (e.g. Nginx Proxy Manager) with trusted HTTPS. The standard bridge network is supported.

1. Fill in the three settings: **Application URL**, **Initial Admin Email**, **Unraid LAN IP**. Keep **Local Setup Port** at 8446. If **Passbolt Web Port** 8080 is occupied, choose a free host port (e.g. 18080).
2. In Nginx Proxy Manager select **http**, **Unraid IP**, and the chosen host web port (default **8080**). Enable trusted HTTPS at the proxy. No fixed Docker IP is needed in standard mode. Restrict backend access to the proxy/trusted network; never forward 8080 or 8446 publicly.
3. Click Apply. Open the container's **Logs**, find the highlighted **LOCAL SETUP** link and open it locally. [Verify the temporary certificate](https://github.com/BlueNWild-maker/passbolt-aio-unraid/blob/main/INSTALLATION.md#check-the-setup-certificate).
4. Download the backup key, store it away from Unraid, confirm and finish registration. Save the personal recovery kit too. **WebUI** opens your configured HTTPS address via a local redirect.
5. **Before signing out**, open **Administration → Email server** in the Passbolt web UI. Configure SMTP, send a test email, check your inbox and **save** the settings. Account recovery and invitations need working email.

Link expired? Restart before finishing registration. Keep the link private. Updating? Back up first and preserve keys and storage.

[Full guide / troubleshooting / recovery](https://github.com/BlueNWild-maker/passbolt-aio-unraid/blob/main/INSTALLATION.md) · [Deutsch](https://github.com/BlueNWild-maker/passbolt-aio-unraid/blob/main/README.de.md)
