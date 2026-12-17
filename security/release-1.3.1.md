# Release 1.3.1 — qualification and publication record

Candidate: `f8374137d521854f64d0037251624f0c0fc0b0eb`, [successful qualification run 50085596517](https://github.com/BlueNWild-maker/passbolt-aio-unraid/actions/runs/50085596517). Tested amd64 configuration: `sha256:1029ee122a80c59da8c8e47bd554496d33d74930740ed12ae84e4ace2daa9f82`. Previous stable: `sha256:a9c6884c097385b5fabbfc28ae76136734c5c2afe9f06e567da7588b11e913f7`.

Passed static checks, functional and migration tests, backup tests, proxy isolation and registration endpoint tests. Security gate: 0 new/changed or fixable blockers, 0 inherited critical requiring review, 86 inherited high without a listed fix, 24 verified exceptions. Existing exact libxml2 acceptance expires 2027-01-15; not a security certification.

Upstream digest changed to `sha256:ee3dc28a605c4a9a08637e506cf976abec68eabd58b8c96796acd8addd78a8de`. Fresh corresponding-source verification is required; the prior archive cannot be assumed to match. Publication workflow verifies the exact source inventory, archived hashes, pinned upstream source references, dependency/frontend comparisons, and exact tested image. The previously documented upstream APT limitation applies only to Passbolt 5.19.0-1; any other missing package source blocks publication. No independent legal certification is asserted.

Changes: configurable published web port (container 8080), local setup port 8446 visible, fixed WebUI HTTPS redirect, highlighted private setup link, generic HTML 500 log summarization and tests. Real Unraid host-IP NAT behavior still requires deployment verification; source-IP restriction remains unchanged.

## Published and verified

Published stable digest: sha256:f199bd8a022b0624900dc72c6bfcff9f14acf72f80c1d26db8e3f4f5663b2516

Tested wrapper revision: f8374137d521854f64d0037251624f0c0fc0b0eb

Versioned binary, matching source archive and latest verified before template activation.
