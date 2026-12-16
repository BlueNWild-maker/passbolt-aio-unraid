# Maintenance

The daily GitHub Actions workflow checks the current upstream CE digest, builds a candidate with signed package updates, compares it with the published stable image, and runs the existing security and functional tests. It also scans the actual published image independently with current vulnerability data.

A changed candidate must pass the upgrade test from the exact current stable digest, including encrypted backup and recovery. Identical upstream, package inventory and runtime wrapper content do not trigger another release. A security-eligible changed candidate is saved with checksums, previous stable digest, source inventory and raw scans. Source evidence is not by itself a complete corresponding-source archive.

Publication is a separate, reviewed operation: use only the successful saved candidate, review source coverage (including exact Passbolt API, build/packaging, frontend and dependencies), verify durable public corresponding sources, allocate an unused version tag, and confirm the current stable still matches the migration base. Publish sources first, verify anonymous retrieval and hashes, publish the tested image, verify its ID anonymously, then advance latest. Never overwrite versioned tags, publish a beta or relax security gates. Failed checks leave the published image unchanged.

A scheduled maintenance agent can review eligible candidates and complete routine publications under the existing owner authorization. An unresolved source gap, incompatible migration, changed/expired critical acceptance, or other substantive blocker requires maintainer review. No automatic extension of exceptions. The workflow and agent are independent of any individual Unraid installation; no direct server changes are made.

Community Applications approved the submission on 2026-12-16. Community Applications is the primary installation channel. Keep the canonical Unraid XML template and developer profile available and valid; manual template installation is a fallback.
