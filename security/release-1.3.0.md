# Release 1.3.0 — publication record

Candidate: `dd0d028334b5cc8e64ab2b3e519a912f9afc3872`. [Successful qualification run 49995260449](https://github.com/BlueNWild-maker/passbolt-aio-unraid/actions/runs/49995260449), job 154108474354. Tested amd64 configuration digest (not necessarily the Docker image-store ID): `sha256:7aa7dc3692a203e0d528c0b140cc99e12acdf1ccc38ef1975b94c33cf420ffcc`. Migration base: 1.2.0, `sha256:c8b33e30764ca9cd713151c66b80b0ad720f071701a17645e7f579493630cc43`.

Passed: static validation, backup-key fail-closed and delayed-producer regression, smoke, reverse proxy isolation, local TLS wizard integration (network rejection, token and origin checks, key download, confirmation, redirect, shutdown and encrypted backup), mandatory migration and recovery, vulnerability gate and source audit. Gate output: 0 new/changed or fixable blockers; 0 inherited critical requiring review; 86 inherited high (no fix listed); 24 verified exceptions. Existing exact time-limited libxml2 acceptance remains subject to expiry on 2027-01-15 or earlier invalidation; this is not a security certification.

Upstream immutable digest: `passbolt/passbolt:latest-ce@sha256:9831ab62e03c1c5ce1450f7e3b7feb8d59f85965aea5fb82e32089534bf18ba3`. Build output confirms python3 was already present at version 3.13.5-1. Promotion confirmed the exact package inventory and upstream digest matched the previously authenticated source archive (manifest e4535e485b840aa6e1153d9b58fb4388b1352e5c8b565f907ca3e8f3ca470b70); all 532 archived source files were verified. The previously documented upstream APT source-index limitation remains; no independent legal certification is asserted.

Artifacts: tested image 17089093207, source audit 17089511127, security report 17088207764. Promotion verified public source access before publishing the binary and advancing latest. Version and source tags must never be overwritten.

The local wizard requires the server's plain private IPv4, a LAN-only firewall restriction and verification of its temporary HTTPS certificate fingerprint. Log link is a temporary credential; never share it. File deletion is not guaranteed physical erasure. Actual Community Applications rendering on a physical Unraid server has not been independently verified.

First promotion run 49998218589 verified exact source manifest, package inventory, upstream and 532 archived source hashes, then stopped at the image identity checks before registry publication. The build log's config digest and Docker's image-store ID need not be equal. The corrected promotion compares the artifact's recorded ID with the separate source-audit image inspection and the loaded image ID, and independently hashes the tagged amd64 config in the saved tested archive against the pinned build-log configuration digest. No source or security check is removed. The corrected promotion succeeded.

## Published and anonymously verified

[Successful promotion run 49998621405](https://github.com/BlueNWild-maker/passbolt-aio-unraid/actions/runs/49998621405), job 154119223231, 2026-12-17 07:14 UTC. Recorded, independently audited and loaded image-store IDs were identical: `sha256:a9c6884c097385b5fabbfc28ae76136734c5c2afe9f06e567da7588b11e913f7`. Independently verified amd64 config digest as above.

- `1.3.0-source`: `sha256:883ec5d243a4779203746e8f5550a32a1df87c99de4a1c693e180a250f08e462` (anonymous pull and archive checksums verified).
- `1.3.0` and `latest`: `sha256:a9c6884c097385b5fabbfc28ae76136734c5c2afe9f06e567da7588b11e913f7` (anonymous pull and exact image ID verified).

GitHub Releases API remains unavailable; matching binary and source archive are publicly distributed through GHCR. Previous tags remain unchanged.
