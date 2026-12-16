# Security

For release 1.1.1, trusted HTTPS and encrypted off-host backups are required. Public HTTPS deployment is permitted; a LAN/VPN is optional defense in depth. Earlier releases retain their original deployment guidance. Do not expose the database, backend HTTP port, Unraid management or other internal services.

## 1.1.1 release candidate

[Security comparison and tests](https://github.com/BlueNWild-maker/passbolt-aio-unraid/actions/runs/49869533379): zero new/worsened or fixable HIGH/CRITICAL blockers, 79 inherited HIGH findings without a listed fix, 24 verified exceptions and one explicitly accepted inherited CRITICAL finding. The owner accepts the exact inherited libxml2 CVE-2026-6653 risk for HTTPS deployments until 2027-01-15. Debian classifies the issue as minor/no-dsa; crafted XML can cause denial of service if the affected code is reachable. The package is not fixed, and application reachability is unverified. This is not a security certification or proof that all risks match upstream. Review the final release's raw reports, install updates promptly, restrict access to internal ports and consider rate limiting and network access controls. Any available fix, changed package version or expired acceptance invalidates this exact acceptance. See [Debian tracker](https://security-tracker.debian.org/tracker/CVE-2026-6653) and [Passbolt HTTPS instructions](https://www.passbolt.com/docs/hosting/tls/ce/docker-auto/).

## 1.0.0

[CI and raw Trivy reports](https://github.com/BlueNWild-maker/passbolt-aio-unraid/actions/runs/49608335950). The gate passed with 78 inherited HIGH findings without listed fixes, 24 verified exceptions and one explicitly accepted inherited CRITICAL finding: [CVE-2026-6653](https://security-tracker.debian.org/tracker/CVE-2026-6653), Debian libxml2 2.12.7+dfsg+really2.9.14-2.1+deb13u3, expires 2027-01-15. Not fixed; reachability unverified. Any available fix or changed version invalidates this acceptance.

Native Unraid startup, registration, HTTPS browser access, encrypted backup and restart with session retention were confirmed. Native record persistence and independent off-host decryption remain unconfirmed; test recovery before storing real credentials. Distribution/source compliance review remains outstanding (NOTICE).

## Updates

Keep full scans, exact exceptions, pinned actions and strict gate. Review inherited findings, source obligations, upgrades and restore before publishing. Use PREVIOUS_STABLE_IMAGE (immutable digest), ENABLE_PUBLICATION and RELEASE_VERSION for reviewed future releases; never overwrite 1.0.0.

Report vulnerabilities privately to the maintainer; never post credentials or keys. Upstream issues belong to Passbolt.
