# Release 1.2.0 — publication and source record

Published 2026-12-17 on GHCR. [Successful promotion and verification](https://github.com/BlueNWild-maker/passbolt-aio-unraid/actions/runs/49981591328).

| Tag | Registry manifest digest |
| --- | --- |
| 1.2.0, latest at publication | sha256:c8b33e30764ca9cd713151c66b80b0ad720f071701a17645e7f579493630cc43 |
| 1.2.0-source | sha256:b8f437f57fa6c0b9b0ff9ff7607ed65237de404ad77bea6b577f36234a1d1369 |

The promotion verified the candidate checksums, exact source inventory and 532 archived source files, then verified anonymous retrieval of the source archive and exact tested image. The previous stable migration base matched before advancing latest. Prior version tags were not overwritten. Distribution is through the public container registry; the GitHub Releases API previously returned HTTP 403.

## Changes and evidence

- Automatic backup key generation, protected export and confirmation; proxy-first installation, direct HTTPS still supported.
- Tested wrapper commit: `9cb670df9e6dd8af7ce71466ea24c1d75e80ab16`; [successful build](https://github.com/BlueNWild-maker/passbolt-aio-unraid/actions/runs/49980708097), artifact 17082958575.
- Migration from 1.1.1, encrypted backup/restore, key lifecycle, proxy isolation and security checks passed. Gate reported 0 new/changed or fixable blockers, 0 inherited critical requiring review, 86 inherited findings (including the explicitly accepted critical finding), and 24 verified exceptions.
- Source manifest `e4535e485b840aa6e1153d9b58fb4388b1352e5c8b565f907ca3e8f3ca470b70` and exact upstream digest/package inventory matched the [1.1.1 consolidated source audit](https://github.com/BlueNWild-maker/passbolt-aio-unraid/actions/runs/49877229490). All archived source hashes verified; new tested wrapper and candidate evidence included.
- [Archived promotion workflow](https://github.com/BlueNWild-maker/passbolt-aio-unraid/blob/5966082f03098f091532ec7c0d303c6194f95b49/.github/workflows/promote.yml).
- The earlier review documents the unavailable upstream APT source index for Passbolt and separately archived matching Git sources and dependency evidence. No independent legal certification is asserted. Preserve source access and remedy omissions.

[Security and residual risks](../SECURITY.md) · [Source retrieval](../NOTICE)
