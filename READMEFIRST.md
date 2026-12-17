# Passbolt-AIO — Read Me First

**Before installing:** You need a reverse proxy (e.g. Nginx Proxy Manager) with trusted HTTPS. Choose the Docker network shared with that proxy.

1. Fill in the four settings: **Application URL**, **Initial Admin Email**, **Trusted Proxy IPv4**, **Unraid LAN IP**. Keep **Local Setup Port** at 8446. If **Passbolt Web Port** 8080 is occupied, choose a free host port (e.g. 18080).
2. In Nginx Proxy Manager, select **http**, the **Unraid IP**, and the chosen host web port (default **8080**). Alternatively use the Passbolt container IP/name on internal port **8080**. Do not use 8446. Keep the trusted proxy container IPv4; if Docker NAT changes the observed source IP, use direct container addressing. Never forward either port from the internet.
3. Click Apply. Open the container's **Logs**, find the highlighted **LOCAL SETUP** link and open it locally. [Verify the temporary certificate](https://github.com/BlueNWild-maker/passbolt-aio-unraid/blob/main/INSTALLATION.md#check-the-setup-certificate).
4. Download the backup key, store it away from Unraid, confirm and finish registration. Save the personal recovery kit too. **WebUI** opens your configured HTTPS address via a local redirect.

Link expired? Restart before finishing registration. Keep the link private. Updating? Back up first and preserve keys and storage.

[Full guide / troubleshooting / recovery](https://github.com/BlueNWild-maker/passbolt-aio-unraid/blob/main/INSTALLATION.md) · [Deutsch](https://github.com/BlueNWild-maker/passbolt-aio-unraid/blob/main/README.de.md)
