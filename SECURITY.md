# Security

Private LAN/VPN only. Trusted HTTPS and encrypted off-host backups are required.

## 1.0.0

[CI and raw Trivy reports](https://github.com/BlueNWild-maker/passbolt-aio-unraid/actions/runs/49608335950). The gate passed with 78 inherited HIGH findings without listed fixes, 24 verified exceptions and one explicitly accepted inherited CRITICAL finding: [CVE-2026-6653](https://security-tracker.debian.org/tracker/CVE-2026-6653), Debian libxml2 2.12.7+dfsg+really2.9.14-2.1+deb13u3, expires 2027-01-15. Not fixed; reachability unverified. Any available fix or changed version invalidates this acceptance.

Native Unraid startup, registration, HTTPS browser access, encrypted backup and restart with session retention were confirmed. Native record persistence and independent off-host decryption remain unconfirmed; test recovery before storing real credentials. Distribution/source compliance review remains outstanding (NOTICE).

## Updates

Keep full scans, exact exceptions, pinned actions and strict gate. Review inherited findings, source obligations, upgrades and restore before publishing. Use PREVIOUS_STABLE_IMAGE (immutable digest), ENABLE_PUBLICATION and RELEASE_VERSION for reviewed future releases; never overwrite 1.0.0.

Report vulnerabilities privately to the maintainer; never post credentials or keys. Upstream issues belong to Passbolt.
