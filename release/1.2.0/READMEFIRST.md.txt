# Passbolt-AIO — Read me first

**Before installing:** A reverse proxy with trusted HTTPS is recommended.

1. Select the dedicated Docker network shared with your reverse proxy.
2. Enter your HTTPS URL, administrator email and the proxy's fixed IPv4 address.
3. Configure the proxy to forward HTTP to `Passbolt-AIO:8080`. Do not publish backend ports. Keep the default storage paths.
4. Start the container. In the Unraid terminal, retrieve the private invitation:

   `docker exec Passbolt-AIO cat /config/secrets/admin-setup.txt`

5. Complete registration and save your personal recovery kit. Save and confirm the automatically generated backup recovery key off-server as described in the [backup key instructions](https://github.com/BlueNWild-maker/passbolt-aio-unraid/blob/main/INSTALLATION.md#encrypted-backups--automatic). Do not use logs to retrieve secrets.

Existing installations: retain your transport mode, storage paths and original backup recipient. Direct HTTPS and custom settings are available in Advanced View.

[Setup and recovery](https://github.com/BlueNWild-maker/passbolt-aio-unraid/blob/main/INSTALLATION.md) · [Deutsch](https://github.com/BlueNWild-maker/passbolt-aio-unraid/blob/main/README.de.md) · [Security](https://github.com/BlueNWild-maker/passbolt-aio-unraid/blob/main/SECURITY.md)
