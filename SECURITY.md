# Security

Trusted HTTPS and encrypted off-host backups are required. Version 1.3.2 supports public HTTPS; VPN is optional. Expose only the HTTPS service, isolate the proxy backend, and do not expose MariaDB or Unraid management.

## 1.3.2

[Final tested image and security reports](https://github.com/BlueNWild-maker/passbolt-aio-unraid/actions/runs/50124494361) · [Release and source evidence](security/release-1.3.2.md)

The final candidate passed the comparison against the exact upstream Passbolt CE image: 0 new, worsened or fixable HIGH/CRITICAL blockers; 86 inherited high findings without a listed fix; 24 verified exceptions. No inherited critical finding requiring additional review.

[Debian CVE-2026-6653](https://security-tracker.debian.org/tracker/CVE-2026-6653) affects the unchanged libxml2 package, version `2.12.7+dfsg+really2.9.14-2.1+deb13u3`. Debian marks it minor/no-dsa; crafted XML can cause denial of service if the affected code is reachable. The vulnerability is not fixed and application reachability is unverified. The exact risk acceptance expires **2027-01-15**, and is invalidated by an available fix or a changed package version. Security comparison is not a security certification or proof of internet safety.

Previous releases: [1.3.1](security/release-1.3.1.md) · [1.3.0](security/release-1.3.0.md) · [1.2.0](security/release-1.2.0.md) · [1.1.1](security/release-1.1.1.md).

Earlier release 1.0.0 retains its original private LAN/VPN guidance: [original CI and reports](https://github.com/BlueNWild-maker/passbolt-aio-unraid/actions/runs/49608335950). Upgrade to the current reviewed release; do not treat older releases as approved for public deployment.

## Standard reverse proxy mode

The new template defaults to `proxy-standard`, which intentionally has no source-IP ACL. HTTP traffic on port 8080 is unencrypted and directly reachable by clients with network access; it can bypass the external proxy. Restrict backend access at the network/host firewall, including IPv6, and never publish port 8080 directly to the Internet. Use trusted HTTPS at the reverse proxy. The legacy `proxy` mode keeps its mandatory source-IP ACL and remains appropriate for stronger isolation. Existing installations are not silently migrated. The local setup service and encrypted backup requirements remain unchanged.

## Local setup

Keep temporary port 8446 restricted to the LAN at the host/router firewall. Do not forward it through a public proxy or router. Treat the setup URL in the private Docker logs as a credential. Verify the SHA-256 fingerprint of the temporary HTTPS certificate before accepting it. The setup service expires after 30 minutes or closes after confirmation. Save both recovery keys off-server; deletion of a temporary key file is not guaranteed physical erasure. See the [setup guide](INSTALLATION.md#check-the-setup-certificate).

## Maintenance

[Automated maintenance and release rules](security/MAINTENANCE.md).

Use the exact upstream digest as baseline, apply signed distribution updates, and keep complete scanner reports. Block new, worsened or fixable HIGH/CRITICAL findings. Inherited findings must remain disclosed; inherited critical risks require exact time-limited review. No blanket exclusions. Prefer official distribution fixes over custom library forks. Review source obligations, functionality and restore tests before each publication; retain versioned sources and never overwrite existing release tags. Verify public source access and the exact binary before advancing `latest`.

Install security updates promptly. Follow [upstream HTTPS guidance](https://www.passbolt.com/docs/hosting/tls/ce/docker-auto/). Test recovery on your own Unraid server. Consider rate limiting and network access controls.

Report vulnerabilities privately to the maintainer; never post credentials or keys in a public issue. Upstream issues belong to Passbolt.
