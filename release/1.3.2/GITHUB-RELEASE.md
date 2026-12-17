## What's new

- Standard reverse-proxy mode supports the Unraid host IP and configurable published HTTP port without a fixed Docker IP or client certificate.
- The previous strict source-IP mode remains available and unchanged for existing installations.
- More readable startup logs, reduced database setup and OpenSSL progress noise.
- Automated published-host-port integration test, alongside strict proxy, backup, migration and setup tests.

## Install / update

Image: `ghcr.io/bluenwild-maker/passbolt-aio-unraid:1.3.2` (also published as `latest`).

Back up before updating and retain all appdata and keys. Existing strict installations can explicitly select `AIO_TRANSPORT=proxy-standard` and clear Trusted Proxy IPv4 if the HTTP backend is protected at the network/firewall. Configure the reverse proxy to use HTTP to the Unraid IP and chosen host web port (8080 by default), with trusted HTTPS externally. Never expose ports 8080 or 8446 to the Internet. Standard mode has no source-IP ACL and backend HTTP is unencrypted.

[Installation guide](https://github.com/BlueNWild-maker/passbolt-aio-unraid/blob/main/INSTALLATION.md) · [Deutsch](https://github.com/BlueNWild-maker/passbolt-aio-unraid/blob/main/INSTALLATION.de.md)

## Verification and sources

- [Successful qualification](https://github.com/BlueNWild-maker/passbolt-aio-unraid/actions/runs/50124494361)
- [Successful publication](https://github.com/BlueNWild-maker/passbolt-aio-unraid/actions/runs/50125714161)
- Published digest: `sha256:e8cc53e93e8902542aa16ea8b327520bcd8fa8ad78c5294f7275a87d848272f0`
- Matching source archive: `ghcr.io/bluenwild-maker/passbolt-aio-unraid:1.3.2-source`
- [Security and limitations](https://github.com/BlueNWild-maker/passbolt-aio-unraid/blob/main/SECURITY.md)

Actual Unraid CA name-prefill and remaining upstream Supervisor/Nginx warnings are not verified resolved. Independent project, not affiliated with Passbolt SA.
