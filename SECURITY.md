# Security

Trusted HTTPS and encrypted off-host backups are required. Version 1.1.1 supports public HTTPS; VPN is optional. Expose only the HTTPS service, isolate the proxy backend, and do not expose MariaDB or Unraid management.

## 1.1.1

[Final tested image and security reports](https://github.com/BlueNWild-maker/passbolt-aio-unraid/actions/runs/49874131700) · [Release and source evidence](security/release-1.1.1.md)

The final candidate passed the comparison against the exact upstream Passbolt CE image: 0 new, worsened or fixable HIGH/CRITICAL blockers; 79 inherited HIGH findings without a listed fix; 24 verified exceptions; and one explicitly accepted inherited CRITICAL finding.

[Debian CVE-2026-6653](https://security-tracker.debian.org/tracker/CVE-2026-6653) affects the unchanged libxml2 package, version `2.12.7+dfsg+really2.9.14-2.1+deb13u3`. Debian marks it minor/no-dsa; crafted XML can cause denial of service if the affected code is reachable. The vulnerability is not fixed and application reachability is unverified. The exact risk acceptance expires **2027-01-15**, and is invalidated by an available fix or a changed package version. Security comparison is not a security certification or proof of internet safety.

Earlier release 1.0.0 retains its original private LAN/VPN guidance: [original CI and reports](https://github.com/BlueNWild-maker/passbolt-aio-unraid/actions/runs/49608335950). Upgrade to the reviewed release when available; do not treat older releases as approved for public deployment.

## Maintenance

[Automated maintenance and release rules](security/MAINTENANCE.md).

Use the exact upstream digest as baseline, apply signed distribution updates, and keep complete scanner reports. Block new, worsened or fixable HIGH/CRITICAL findings. Inherited findings must remain disclosed; inherited critical risks require exact time-limited review. No blanket exclusions. Prefer official distribution fixes over custom library forks. Review source obligations, functionality and restore tests before each publication; retain versioned sources and never overwrite existing release tags. Verify public source access and the exact binary before advancing `latest`.

Install security updates promptly. Follow [upstream HTTPS guidance](https://www.passbolt.com/docs/hosting/tls/ce/docker-auto/). Test recovery on your own Unraid server. Consider rate limiting and network access controls.

Report vulnerabilities privately to the maintainer; never post credentials or keys in a public issue. Upstream issues belong to Passbolt.
