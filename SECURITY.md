# Security and release policy

This project is independent packaging of Passbolt CE with an embedded MariaDB LTS server. It is not a new password-manager implementation and it is not an official Passbolt image.

## Current release blockers (15 December 2026)

The [native-test run 49556915135](https://github.com/BlueNWild-maker/passbolt-aio-unraid/actions/runs/49556915135) completed the signed-source Ubuntu patch backport, upstream regression suite, ABI and package payload checks, Docker smoke tests including encrypted restore, and a restricted Docker runtime with trusted TLS. The maintainer subsequently confirmed a successful installation on actual Unraid, HTTPS browser access, administrator setup, encrypted manual backup (mode 0600), and restart with the existing session retained. Verification of test records after restart and independent off-host decryption of the actual Unraid archive remain outstanding. This is not a security certification or permission to publish.

The native candidate is limited to synthetic data. Debian's security tracker still marks the original Trixie libxml2 source version as vulnerable; Ubuntu records its 2.9.14-based fix in 2.9.14+dfsg-1.3ubuntu3.8, and our test uses the patch from the later signed 3.10 source. The raw scanner continues to report CVE-2026-6653 against the locally rebuilt package. Production and registry release decisions are unchanged until the exact patch and regression evidence are reviewed and integrated into the main build. Other inherited HIGH findings also remain visible and require review.

| Component | Evidence and remediation |
| --- | --- |
| gawk | CVE-2026-40468, CVE-2026-40467 and CVE-2026-40553. The full vendor MariaDB server package requires gawk; the vendor server-core package contains mariadbd, bootstrap SQL and mariadb-install-db without that explicit dependency. The AIO now tries server-core plus the full client (required for mariadb-admin and mariadb-dump), using a dedicated mysql system user. If gawk remains present, its unresolved findings remain blocking. No gawk findings have been newly exempted. |
| Perl | CVE-2026-9538 affects Archive::Tar, not the Perl interpreter generally. AIO backups use GNU tar. The unused vulnerable module and ptar frontends are removed, with dpkg path exclusions to prevent accidental reinstallation; CI independently checks runtime absence. The original scan remains intact. A failed absence check or a different version/CVE is not an exception. |
| ncurses | CVE-2025-69720 is in the infocmp utility. The unused utility is removed without replacing the ncurses libraries, and CI checks absence. Other ncurses CVEs remain subject to normal policy. |
| libxml2 | CVE-2026-6653 remains a public release blocker. An experimental Debian-source rebuild using the signed Ubuntu patch passed the native-test workflow. Review the exact patch against the vendor advisory and upstream fix, including regression coverage and package provenance, before integrating a narrowly scoped, verified fixed-package rule or using an official supported update. Never waive based only on urgency. |

Sources:
- https://github.com/MariaDB/server/blob/mariadb-11.8.10/debian/control
- https://github.com/MariaDB/server/blob/mariadb-11.8.10/debian/mariadb-server-core.install
- https://security-tracker.debian.org/tracker/CVE-2026-40468
- https://security-tracker.debian.org/tracker/CVE-2026-40467
- https://security-tracker.debian.org/tracker/CVE-2026-40553
- https://security-tracker.debian.org/tracker/CVE-2026-9538
- https://security-tracker.debian.org/tracker/CVE-2025-69720
- https://security-tracker.debian.org/tracker/CVE-2026-6653
- https://ubuntu.com/security/CVE-2026-6653

The slim runtime and absence checks are experimental until the candidate CI completes. Removing unused files does not remove package metadata; scanner reports remain available and exact, expiring exceptions require runtime proof.

## Before publishing

- Successful build, complete security scans and explicit release eligibility.
- Review inherited findings and exact exceptions, including expiration and fix availability.
- Test actual Unraid deployment, trusted HTTPS, browser registration/login, permissions and off-host encrypted restore.
- Verify MariaDB upgrade/restore compatibility and distribution licensing/source obligations.
- Review all privileged code and pin third-party CI actions to reviewed immutable SHAs.
- Keep publication disabled until these steps have been completed. Do not store real credentials in development builds.

Report packaging vulnerabilities privately to the maintainer using GitHub private vulnerability reporting if enabled. Report upstream Passbolt vulnerabilities through Passbolt's official security channel. Do not include passwords, recovery kits, secret keys or installation tokens in public issues.
