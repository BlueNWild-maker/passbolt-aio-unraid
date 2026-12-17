# Release 1.3.2 — qualification and publication record

Candidate: `c9424b5c82f12bdd25811d1bc5cb075c10e700eb`, [successful qualification run 50124494361](https://github.com/BlueNWild-maker/passbolt-aio-unraid/actions/runs/50124494361). Tested amd64 configuration: `sha256:0716aa8dd307dd036d0e92e27410929b2bf9cc1f1d28c2aff238d4e145a20b5f`. Previous stable: `sha256:f199bd8a022b0624900dc72c6bfcff9f14acf72f80c1d26db8e3f4f5663b2516`.

Static, smoke, encrypted backup, strict proxy isolation, standard proxy via a published Docker host port, local TLS wizard, and migration from the actual previous stable passed. Security comparison: 0 new/changed or fixable blockers, 0 inherited critical requiring review, 86 inherited high findings without listed fixes, 24 verified exceptions. Existing exact libxml2 acceptance expires 2027-01-15; not a security certification.

Upstream digest: `sha256:ee3dc28a605c4a9a08637e506cf976abec68eabd58b8c96796acd8addd78a8de`. The promotion workflow must freshly verify corresponding-source inventory, archive hashes, pinned upstream references, PHP and frontend comparisons and the exact tested image before publication. Previously documented missing APT source is limited to Passbolt 5.19.0-1; no independent legal certification is asserted.

Standard mode deliberately removes the additional source-IP ACL, not application authentication. HTTP backend traffic is unencrypted; restrict port 8080 at the network/host firewall (including IPv6) and never forward it publicly. Existing strict installations retain their configuration. Fixed forwarded host/protocol and overwritten forwarding headers reduce reliance on client-supplied values. The test exercises the published Docker host port and fixed redirect; it does not certify every possible deployment or the actual Unraid CA GUI. Name prefill and remaining upstream Supervisor/Nginx warnings are not verified resolved; keep open. Real Unraid deployment confirmation remains outstanding.

## Published and verified

Published stable digest: sha256:e8cc53e93e8902542aa16ea8b327520bcd8fa8ad78c5294f7275a87d848272f0

Tested wrapper revision: c9424b5c82f12bdd25811d1bc5cb075c10e700eb

Versioned binary, matching source archive and latest verified before template activation.
