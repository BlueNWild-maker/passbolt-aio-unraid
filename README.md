# Passbolt CE AIO for Unraid (unofficial)

**Development preview — automated Docker smoke tests have passed; real Unraid/browser testing and security review are still outstanding. Do not store real credentials yet.**

One Unraid Docker application, based on the official root-based Passbolt CE image. A MariaDB LTS server from the signed MariaDB package repository runs inside the same container and listens only on 127.0.0.1. The original upstream entrypoint handles Passbolt installation, migrations, nginx, PHP and key generation. No changes to the Passbolt API and no Docker socket or privileged mode. This is not an official Passbolt image.

[Deutsche Anleitung](README.de.md)

## Installation (after a tested public release)

1. Install Passbolt-AIO from Community Applications (once approved). Choose the final HTTPS origin, e.g. https://vault.example.org, and HTTPS host port (default 8445). Keep all three persistent paths. Use a private LAN/VPN and DNS that resolves from clients and the container. Configure trusted TLS; the upstream default self-signed certificate is not trusted automatically. For a trusted reverse proxy, forward to backend HTTPS, verify its certificate, preserve Host, and restrict direct access. Do not disable HTTPS enforcement. To use your own certificate, mount the upstream certificate and private key paths as documented by Passbolt.
2. Optionally enter the first administrator email. The invitation is generated only for a database with no users; registration output is saved in /config/secrets/admin-setup.txt (root-only) rather than Docker logs. Read it on the Unraid host or through the container console, open the registration URL, and securely remove the file after setup. If no email was entered, use manual registration below. Save the user recovery kit separately.
3. Configure SMTP in the Passbolt admin UI and send a test message. Unraid variables are also available, but secrets entered there are stored in the Docker template (including on the boot device). Prefer the UI where supported. Verify NTP, TLS, API status and user login.

~~~sh
docker exec Passbolt-AIO cat /config/secrets/admin-setup.txt
docker exec -it Passbolt-AIO passbolt-cli register_user -u admin@example.org -f IT -l Admin -r admin
docker exec -it Passbolt-AIO passbolt-cli healthcheck
~~~

The WebUI shortcut is intentionally omitted: the canonical HTTPS origin can differ from the Unraid IP and mapped port. Use the configured URL, not a bypass of certificate validation. All sample names and URLs must be replaced.

## Persistent data, backups, restore

Default host directory: /mnt/user/appdata/passbolt-aio. Bind mounts: /config, /etc/passbolt/gpg, /etc/passbolt/jwt (the last two map to gpg and jwt subdirectories by default). Keep the entire directory private, on a suitable local appdata pool; avoid SMB/NFS for database storage. The database directory is owned by mysql. Do not recursively change appdata ownership. Do not share it over SMB.

A logical SQL dump plus server GPG and JWT keys is taken before each restart of an existing database and every 24 hours by default. Scheduled snapshots are retained for 30 days; prestart and manual archives are never pruned automatically. Monitor storage and logs. Backups without an AIO_BACKUP_AGE_RECIPIENT are **not encrypted** and contain private server keys and potentially sensitive metadata. Use an age public recipient, keep the private identity off-host, and copy archives to a protected external destination. Backups on the same host are not disaster recovery. Temporary unencrypted files are used during backup creation. Manual backup:

~~~sh
docker exec Passbolt-AIO passbolt-backup
~~~

Restore into a **new empty appdata** directory only, with the old container stopped and the original data preserved. Use a known compatible image (preferably the original image digest), the original URL and configuration, and the same trusted TLS setup. On the host, as root, extract a trusted archive into a private temporary directory (umask 077). For an encrypted archive, decrypt with age -d -i /secure/offline/identity.txt archive.tar.gz.age | tar -xz -C /private/extract; otherwise tar -xzf archive.tar.gz -C /private/extract. Never extract untrusted archives. Copy gpg/ and jwt/ into the new host appdata directory, copy database.sql as restore.sql in that directory, and start with all three mounts pointing to the new paths. Import is allowed only into an empty database. After confirming the instance is working, securely remove restore.sql.imported and extracted private files. Re-enter external SMTP/proxy/TLS settings as needed. Backups do not contain personal recovery kits or the Unraid template; retain these separately. Test restore before relying on backups. Never downgrade a migrated database in place.

## Maintainer: GitHub and releases

The build.yml workflow runs on main pushes and daily, resolves the upstream CE image to a digest, builds a fresh image, runs Docker smoke tests (installation, admin setup, restart, backup and restore, DB isolation), and runs a full HIGH/CRITICAL Trivy scan. Both the exact upstream image and the AIO candidate are scanned, and both original JSON reports are retained. The security decision blocks new or worsened HIGH/CRITICAL findings, available fixes, and inherited CRITICAL findings pending specific review. Inherited HIGH findings without a listed fix are reported, not silently ignored. Exact, evidence-backed exceptions in `security/exceptions.json` remain scoped to package/version, Debian release, verified conditions and expiry date; they cannot waive an available fix. A successful CI run means the build, tests and analysis completed, not that the image was approved for publication. The summary explicitly reports publication eligibility; beta and stable publication are skipped unless the security decision permits release. Scanner or policy errors fail CI. Docker and the upstream entrypoint are required for runtime validation. For real upgrade coverage, set PREVIOUS_STABLE_IMAGE to the immutable previous stable image digest in repository Actions variables; refresh it for each new release. Review unfixed CVEs, source availability, release notes, and MariaDB major-version changes; a failed check must block publication, not be bypassed. Pin third-party Actions to reviewed commit SHAs before public release (the draft uses version tags).

Before enabling publication: verify distribution and source obligations in NOTICE, audit the build and upstream source, test actual Unraid networking/browser login/email/restore, and protect the release environment with required reviewers (if your GitHub plan supports this; otherwise do not enable unattended stable publication). Set Actions repository variable ENABLE_PUBLICATION to true only after review. Passing builds then publish beta and a run-specific tag to GHCR. latest is updated only by manually dispatching the workflow with release_stable=true and satisfying the configured environment protection. GHCR packages may be private initially; make the package public before CA submission. Unraid will detect new tags/digests and can update the container; this workflow does not modify user servers. Unattended host updates are discouraged for a credential vault.

For a local test build:

~~~sh
docker build -t passbolt-aio:test .
bash tests/smoke.sh passbolt-aio:test
~~~

Test script assumes a Linux Docker host with sudo, bash and bind mounts. Production TLS, actual browser setup and upstream version-to-version upgrades need additional tests. A Docker healthcheck only checks service availability, not overall security or backup recovery.

## CA submission

After the first reviewed public stable image: submit the public GitHub repository at https://ca.unraid.net/submit, validate XML, scan, review preview and send for moderation. Check existing listings and category. ca_profile.xml and templates/passbolt-aio.xml are included. Keep Beta marked until proven stable. Actual publication requires an account and Unraid approval. Support: project issues (not official Passbolt support).

## Upstream references

- https://www.passbolt.com/docs/hosting/install/ce/docker/
- https://www.passbolt.com/docs/hosting/environment-reference/
- https://github.com/passbolt/passbolt_docker
- https://github.com/passbolt/passbolt_api
- https://ca.unraid.net/submit/help

The wrapper is MIT; upstream and packaged software keep their respective licenses. See NOTICE before distributing the image.
