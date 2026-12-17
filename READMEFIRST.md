# Passbolt-AIO — Read Me First

**New installation (reverse proxy):**

1. Select the dedicated Docker network shared with your reverse proxy.
2. Enter **Application URL** (e.g. https://vault.example.org), **Initial Admin Email** and **Trusted Proxy IPv4** (the proxy container's fixed IP).
3. Keep the storage defaults. Apply the template; configure your proxy to forward HTTP to Passbolt-AIO:8080 with trusted HTTPS. Never publish port 8080.
4. Once the container is healthy, open the Unraid terminal and retrieve your private registration link:

   `docker exec Passbolt-AIO cat /config/secrets/admin-setup.txt`

5. Complete registration and save your personal recovery kit. **Export and confirm the automatically generated backup recovery key off-server** using the [backup key guide](https://github.com/BlueNWild-maker/passbolt-aio-unraid/blob/main/INSTALLATION.md#encrypted-backups--automatic). Never share either key or the invitation.

**Updating?** Keep your existing transport, storage paths and backup recipient.

[Full setup / direct HTTPS / recovery](https://github.com/BlueNWild-maker/passbolt-aio-unraid/blob/main/INSTALLATION.md) · [Deutsch](https://github.com/BlueNWild-maker/passbolt-aio-unraid/blob/main/README.de.md) · [Security](https://github.com/BlueNWild-maker/passbolt-aio-unraid/blob/main/SECURITY.md)
