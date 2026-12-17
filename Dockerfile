# SPDX-License-Identifier: MIT
ARG PASSBOLT_BASE=passbolt/passbolt:5.19.0-1-ce
FROM ${PASSBOLT_BASE}
ARG PASSBOLT_BASE
LABEL org.opencontainers.image.title="Passbolt CE AIO for Unraid (unofficial)" \
      org.opencontainers.image.source="https://github.com/bluenwild-maker/passbolt-aio-unraid" \
      org.opencontainers.image.base.name="${PASSBOLT_BASE}"
USER root
RUN printf '#!/bin/sh\nexit 101\n' > /usr/sbin/policy-rc.d && chmod +x /usr/sbin/policy-rc.d \
    && apt-get update \
    && DEBIAN_FRONTEND=noninteractive apt-get -y --with-new-pkgs -o Dpkg::Options::=--force-confold upgrade \
    && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends ca-certificates curl gnupg age tini util-linux openssl python3 \
    && . /etc/os-release && test "$VERSION_CODENAME" = trixie \
    # Targeted Debian backports, never a distribution-wide testing/unstable upgrade.
    && printf '%s\n' 'deb [signed-by=/usr/share/keyrings/debian-archive-keyring.gpg] https://deb.debian.org/debian trixie-backports main' > /etc/apt/sources.list.d/aio-backports.list \
    && apt-get update -o APT::Update::Error-Mode=any \
    && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends curl/trixie-backports libcurl4t64/trixie-backports \
    && for package in curl libcurl4t64; do version=$(dpkg-query -W -f='${Version}' "$package") && dpkg --compare-versions "$version" ge '8.21.0' || exit 1; done \
    && install -d -m 0755 /etc/apt/keyrings \
    && curl --fail --silent --show-error --location --proto '=https' --retry 3 https://supplychain.mariadb.com/mariadb-keyring-2019.gpg -o /tmp/mariadb-keyring.gpg \
    && keyhome=$(mktemp -d) \
    && gpg --homedir "$keyhome" --batch --import /tmp/mariadb-keyring.gpg \
    && gpg --homedir "$keyhome" --batch --export 177F4010FE56CA3336300305F1656F24C74CD1D8 > /etc/apt/keyrings/mariadb-community.gpg \
    && test -s /etc/apt/keyrings/mariadb-community.gpg \
    && chmod 0644 /etc/apt/keyrings/mariadb-community.gpg \
    && rm -rf "$keyhome" /tmp/mariadb-keyring.gpg \
    && printf '%s\n' 'deb [arch=amd64 signed-by=/etc/apt/keyrings/mariadb-community.gpg] https://mirror.mariadb.org/repo/11.8/debian trixie main' > /etc/apt/sources.list.d/mariadb-community.list \
    && printf '%s\n' 'Package: mariadb-* libmariadb* galera-4 mysql-common' 'Pin: origin mirror.mariadb.org' 'Pin-Priority: 700' '' 'Package: *' 'Pin: origin mirror.mariadb.org' 'Pin-Priority: -1' > /etc/apt/preferences.d/mariadb-community \
    && apt-get update -o APT::Update::Error-Mode=any \
    && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends mariadb-server-core mariadb-client \
    && for package in mariadb-client mariadb-server-core mariadb-client-core; do \
         version=$(dpkg-query -W -f='${Version}' "$package") && dpkg --compare-versions "$version" ge '1:11.8.10' && dpkg --compare-versions "$version" lt '1:11.9~' || exit 1; \
       done \
    # The core server supplies mariadbd and the database bootstrap, without systemd/Galera tools.
    && (getent group mysql >/dev/null || groupadd --system mysql) \
    && (id mysql >/dev/null 2>&1 || useradd --system --gid mysql --home-dir /nonexistent --shell /usr/sbin/nologin mysql) \
    && install -d -m 0755 /usr/lib/mysql/plugin \
    && for cmd in mariadbd mariadb-install-db mariadb mariadb-admin mariadb-dump; do command -v "$cmd" >/dev/null || exit 1; done \
    && dpkg --audit \
    && apt-get check \
    # Omit unused archive and terminal diagnostics code, not package records.
    && printf '%s\n' 'path-exclude=/usr/share/perl/*/Archive/Tar.pm' 'path-exclude=/usr/share/perl/*/Archive/Tar/*' 'path-exclude=/usr/bin/ptar' 'path-exclude=/usr/bin/ptardiff' 'path-exclude=/usr/bin/ptargrep' 'path-exclude=/usr/bin/infocmp' > /etc/dpkg/dpkg.cfg.d/99-aio-unused-tools \
    && find /usr/share/perl -type f -path '*/Archive/Tar.pm' -delete \
    && find /usr/share/perl -type d -path '*/Archive/Tar' -prune -exec rm -rf -- {} + \
    && rm -f /usr/bin/ptar /usr/bin/ptardiff /usr/bin/ptargrep /usr/bin/infocmp \
    && rm -rf /var/lib/apt/lists/* /var/lib/mysql/* \
    && test -x /docker-entrypoint.sh
COPY docker/ /usr/local/lib/aio/
RUN chmod 0755 /usr/local/lib/aio/*.sh \
    && ln -s /usr/local/lib/aio/cli.sh /usr/local/bin/passbolt-cli \
    && ln -s /usr/local/lib/aio/backup.sh /usr/local/bin/passbolt-backup \
    && ln -s /usr/local/lib/aio/backup-key.sh /usr/local/bin/passbolt-backup-key
ENV PASSBOLT_SSL_FORCE=true DEBUG=false PASSBOLT_SECURITY_PROXIES_ACTIVE=false \
    PASSBOLT_SECURITY_FULLBASEURL_ENFORCE=true AIO_BACKUP_INTERVAL=86400 AIO_BACKUP_RETENTION=30 AIO_REQUIRE_ENCRYPTED_BACKUP=true
EXPOSE 443 8080 8446
HEALTHCHECK --interval=30s --timeout=10s --start-period=180s --retries=5 CMD ["/usr/local/lib/aio/health.sh"]
STOPSIGNAL SIGTERM
ENTRYPOINT ["/usr/bin/tini","--","/usr/local/lib/aio/start.sh"]
CMD []
