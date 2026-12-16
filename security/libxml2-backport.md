# CVE-2026-6653 backport for 1.1.1

Status: investigation, not fixed or approved.

Debian tracker: https://security-tracker.debian.org/tracker/CVE-2026-6653
Exact Debian source: 2.12.7+dfsg+really2.9.14-2.1+deb13u3.
Upstream fix: https://gitlab.gnome.org/GNOME/libxml2/-/commit/463bbeeca1805b5c4828f50d0fefc4eebaf620df
Independent same-series reference: https://ubuntu.com/security/CVE-2026-6653 (noble 2.9.14+dfsg-1.3ubuntu3.8).

Acceptance criteria: retrieve authenticated Debian source and verify upstream patch provenance; review Ubuntu adaptation against exact Debian source; build Debian packages with distinct local version; retain source, patch, build logs and checksums; compare SONAME, exported symbols and package dependencies against baseline; run upstream tests and a CVE-specific regression under memory instrumentation; verify installed runtime library and PHP XML functionality; run existing smoke, proxy, backup/restore and full security scans. Keep raw scanner findings; only exact proven patched package may receive a documented remediation classification. No blanket ignore or artificial version bump. Keep current private-network restriction until remaining findings and exposure are reviewed. Do not overwrite published versions.
