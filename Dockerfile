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
    && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends mariadb-server mariadb-client age tini util-linux openssl \
    && rm -rf /var/lib/apt/lists/* /var/lib/mysql/* \
    && test -x /docker-entrypoint.sh
COPY docker/ /usr/local/lib/aio/
RUN chmod 0755 /usr/local/lib/aio/*.sh \
    && ln -s /usr/local/lib/aio/cli.sh /usr/local/bin/passbolt-cli \
    && ln -s /usr/local/lib/aio/backup.sh /usr/local/bin/passbolt-backup
ENV PASSBOLT_SSL_FORCE=true DEBUG=false PASSBOLT_SECURITY_PROXIES_ACTIVE=false \
    PASSBOLT_SECURITY_FULLBASEURL_ENFORCE=true AIO_BACKUP_INTERVAL=86400 AIO_BACKUP_RETENTION=30
EXPOSE 443
HEALTHCHECK --interval=30s --timeout=10s --start-period=180s --retries=5 CMD ["/usr/local/lib/aio/health.sh"]
STOPSIGNAL SIGTERM
ENTRYPOINT ["/usr/bin/tini","--","/usr/local/lib/aio/start.sh"]
CMD []
