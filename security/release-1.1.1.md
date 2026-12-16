# 1.1.1 one-time release authorization and source review

Owner explicitly requested publication using the automatic commit-triggered mechanism after reviewing the remaining source evidence and the security results. This authorization applies only to the exact candidate and source archive below, and is not a general waiver or a legal certification.

- Tested commit: 29eeb1985d835ea1ddaccdae4320ba40a33e10d2; candidate run 49874131700, image artifact 17035691412; successful security gate, zero new/worsened or fixable HIGH/CRITICAL blockers.
- Source run 49877229490, commit ada6ebe58da2c19b852dffad160e6c86ae0b7651, consolidated artifact 17036536741, exact package manifest e4535e485b840aa6e1153d9b58fb4388b1352e5c8b565f907ca3e8f3ca470b70.
- Distribution sources: 532 authenticated, hash-verified files; API v5.19.0, packaging 5.19.0 CE, styleguide v5.19.1, OpenPGP v5.11.3, actual shipped PHP vendor source and lockfiles. 102 installed production PHP dependencies match the official lockfile and 32 shipped JS/CSS files match the API tree. Upstream package-source lookup returned no deb-src source index for passbolt-ce-server. The separate Git sources and packaging evidence are provided instead; this does not prove a reproducible Debian package or constitute independent legal certification. The archive retains the audit records and references. Publish those files alongside the tested wrapper source, retain them publicly and remedy any subsequently identified omissions.
- Security: see SECURITY.md at the tested commit. Public trusted HTTPS supported; inherited libxml2 residual risk remains documented and exact acceptance expires 2027-01-15.
- Existing versions must not be overwritten. Release environment protections remain in effect. Publish source evidence before making the binary available. Verify anonymous pull and exact image ID before advancing latest.
- No changes to the previously tested container or its configuration. This commit changes release orchestration only.

## Registry delivery

The initial promotion failed at GitHub Releases creation with HTTP 403 despite Contents: write. No release or binary was created by that attempt. The source archive and evidence will instead be delivered through the same public GHCR package at the dedicated, non-runnable `1.1.1-source` tag. The workflow verifies an anonymous pull and source checksums before publishing `1.1.1`, and checks the exact tested image ID before updating `latest`. GitHub Releases metadata remains a separate unavailable action; no permission controls are removed.
