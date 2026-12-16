# Release 1.1.1 — publication and source record

Published 2026-12-16 on GHCR. [Successful promotion and verification](https://github.com/BlueNWild-maker/passbolt-aio-unraid/actions/runs/49878874801).

| Tag | Registry manifest digest |
| --- | --- |
| 1.1.1, latest at publication | sha256:d29690d277aac3f867bd16f1c2294a42ff8e1aeda9c55cdb2938145623c72a5e |
| 1.1.1-source | sha256:a487dcaea164143d0be31966a160de7b4b536c0906439f95216fd2ee93ab99b1 |

The promotion verified anonymous source access and checksums before publishing the binary, then confirmed anonymous image access and the exact tested image identity. Prior version tags were not overwritten. GitHub Releases metadata could not be created (HTTP 403); distribution is through the public container registry.

## Provenance

- Tested wrapper commit: `29eeb1985d835ea1ddaccdae4320ba40a33e10d2`; [candidate build](https://github.com/BlueNWild-maker/passbolt-aio-unraid/actions/runs/49874131700), artifact 17035691412.
- [Consolidated source audit](https://github.com/BlueNWild-maker/passbolt-aio-unraid/actions/runs/49877229490), commit `ada6ebe58da2c19b852dffad160e6c86ae0b7651`, artifact 17036536741, package manifest `e4535e485b840aa6e1153d9b58fb4388b1352e5c8b565f907ca3e8f3ca470b70`.
- One-time release workflow: [archived workflow at publishing commit](https://github.com/BlueNWild-maker/passbolt-aio-unraid/blob/82138d767686e2a0901380bcc343c6fe83870c70/.github/workflows/promote.yml).
- 532 authenticated, hash-verified distribution source files; API v5.19.0, packaging 5.19.0 CE, styleguide v5.19.1, OpenPGP v5.11.3, shipped PHP vendor sources and lockfiles. 102 installed production PHP dependencies match the API lockfile; all 32 compared JS/CSS assets match the API tree.
- The upstream APT source index for passbolt-ce-server was unavailable. Separate matching Git sources and packaging evidence are included; this is not proof of a reproducible Debian package or independent legal certification. Retain the source archive publicly and remedy any identified source omissions.

[Security findings and residual risks](../SECURITY.md) · [License notices and source retrieval](../NOTICE)
