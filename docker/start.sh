#!/bin/bash
# SPDX-License-Identifier: MIT
source /usr/local/lib/aio/common.sh
[[ ${APP_FULL_BASE_URL:-} =~ ^https://[A-Za-z0-9.-]+(:[0-9]+)?$ ]] || fail 'Set APP_FULL_BASE_URL to the final HTTPS origin, without trailing slash.'
[[ ${AIO_BACKUP_INTERVAL:-} =~ ^[0-9]{1,8}$ ]] || fail 'Invalid backup interval'
[[ ${AIO_BACKUP_RETENTION:-} =~ ^[1-9][0-9]{0,3}$ ]] || fail 'Invalid backup retention'
normalize_optional_mail
printf '\033[1;36mAIO: INITIALIZING STORAGE AND BACKUP KEYS\033[0m\n'
export PASSBOLT_SSL_FORCE=true DEBUG=false PASSBOLT_SECURITY_FULLBASEURL_ENFORCE=true
source /usr/local/lib/aio/transport.sh
configure_transport
mountpoint -q /config || fail 'Mount persistent /config'
mountpoint -q /etc/passbolt/gpg || fail 'Mount persistent /etc/passbolt/gpg'
mountpoint -q /etc/passbolt/jwt || fail 'Mount persistent /etc/passbolt/jwt'
# Bind mounts hide the permissions shipped in the upstream image.
# Upstream generates and imports the GPG server key as www-data.
# Keep the entire key directory private instead of granting world write access.
chown www-data:www-data /etc/passbolt/gpg
chmod 0700 /etc/passbolt/gpg
for key in /etc/passbolt/gpg/serverkey.asc /etc/passbolt/gpg/serverkey_private.asc; do
  [[ ! -L "$key" ]] || fail 'Refusing symlink for server key'
  if [[ -e "$key" ]]; then
    [[ -s "$key" && -f "$key" ]] || fail 'Invalid or empty server key; inspect or restore'
    chown www-data:www-data "$key"
    chmod 0600 "$key"
  fi
done
if [[ -e /etc/passbolt/gpg/serverkey.asc && ! -e /etc/passbolt/gpg/serverkey_private.asc ]] ||
   [[ ! -e /etc/passbolt/gpg/serverkey.asc && -e /etc/passbolt/gpg/serverkey_private.asc ]]; then
  fail 'Incomplete GPG key pair; restore both keys rather than regenerate'
fi
# The official entrypoint creates JWT keys and adjusts ownership itself.
chown root:www-data /etc/passbolt/jwt
chmod 0750 /etc/passbolt/jwt
chown root:mysql /config
chmod 0710 /config
[[ ! -L /config/secrets && ! -L /config/backups ]] || fail 'Refusing symlink for secrets or backups directory'
install -d -m 0700 /config/secrets /config/backups
initialize_backup_key
load_backup_recipient
warn_pending_backup_key
install -d -o mysql -g mysql -m 0700 /config/database /run/mysqld
if [[ ! -f /config/secrets/db-password ]]; then
  [[ -z $(ls -A /config/database) ]] || fail 'Database exists but its password file is missing; restore from backup.'
  openssl rand -hex 32 > /config/secrets/db-password.tmp
  mv /config/secrets/db-password.tmp /config/secrets/db-password
fi
load_db
if [[ ! -d /config/database/mysql ]]; then
  [[ -z $(ls -A /config/database) ]] || fail 'Incomplete database directory; inspect or restore, do not delete automatically.'
  echo 'AIO: Initializing MariaDB system tables.'
  db_init_log=$(mktemp /tmp/aio-db-init.XXXXXXXX)
  if ! mariadb-install-db --no-defaults --user=mysql --datadir=/config/database --auth-root-authentication-method=socket --skip-test-db >"$db_init_log"; then
    cat "$db_init_log" >&2; rm -f "$db_init_log"; fail 'MariaDB initialization failed'
  fi
  # Keep unexpected diagnostics even on success; omit the stock post-install instructions.
  sed '/^To start mariadbd at boot time/,$d' "$db_init_log"
  rm -f "$db_init_log"
fi
mariadbd --no-defaults --user=mysql --datadir=/config/database --socket="$SOCKET" --pid-file=/run/mysqld/mysqld.pid --bind-address=127.0.0.1 --port=3306 --skip-name-resolve &
db_pid=$!; app_pid=; backup_pid=; setup_pid=
shutdown() {
  trap - TERM INT EXIT
  set +e
  if [[ -n $setup_pid ]]; then kill "$setup_pid" 2>/dev/null; wait "$setup_pid" 2>/dev/null; fi
  if [[ -n $backup_pid ]]; then kill "$backup_pid" 2>/dev/null; wait "$backup_pid" 2>/dev/null; fi
  if [[ -n $app_pid ]]; then kill -TERM "$app_pid" 2>/dev/null; wait "$app_pid" 2>/dev/null; fi
  if kill -0 "$db_pid" 2>/dev/null; then
    mariadb-admin --no-defaults --protocol=socket --socket="$SOCKET" -uroot shutdown >/dev/null 2>&1 || kill -TERM "$db_pid" 2>/dev/null
    wait "$db_pid" 2>/dev/null
  fi
}
trap 'shutdown; exit 0' TERM INT
trap shutdown EXIT
ready=false
for ((i=0;i<120;i++)); do
  kill -0 "$db_pid" 2>/dev/null || fail 'MariaDB exited during startup'
  if "${DB[@]}" -Nse 'SELECT 1' >/dev/null 2>&1; then ready=true; break; fi
  sleep 1
done
$ready || fail 'MariaDB startup timed out'
printf '\033[1;32mAIO: DATABASE READY\033[0m\n'
if [[ ! -f /config/secrets/db-initialized ]]; then
  "${DB[@]}" <<SQL
CREATE DATABASE IF NOT EXISTS passbolt CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
CREATE USER IF NOT EXISTS 'passbolt'@'127.0.0.1' IDENTIFIED BY '${DATASOURCES_DEFAULT_PASSWORD}';
ALTER USER 'passbolt'@'127.0.0.1' IDENTIFIED BY '${DATASOURCES_DEFAULT_PASSWORD}';
GRANT ALL PRIVILEGES ON passbolt.* TO 'passbolt'@'127.0.0.1';
SQL
  touch /config/secrets/db-initialized
fi
if [[ -f /config/restore.sql ]]; then
  [[ $("${DB[@]}" -Nse "SELECT COUNT(*) FROM information_schema.tables WHERE table_schema='passbolt'") == 0 ]] || fail 'Refusing restore into non-empty schema'
  "${DB[@]}" passbolt < /config/restore.sql
  mv /config/restore.sql /config/restore.sql.imported
fi
if [[ $("${DB[@]}" -Nse "SELECT COUNT(*) FROM information_schema.tables WHERE table_schema='passbolt'") != 0 ]]; then
  [[ -s /etc/passbolt/gpg/serverkey.asc && -s /etc/passbolt/gpg/serverkey_private.asc ]] || fail 'Existing database but GPG key files missing'
  /usr/local/lib/aio/backup.sh prestart
fi
printf '\033[1;36mAIO: STARTING PASSBOLT (initial migrations may take several minutes)\033[0m\n'
# Keep diagnostics while summarizing a complete generic HTML 500 page.
(umask 022; exec /docker-entrypoint.sh) > >(python3 -u /usr/local/lib/aio/log-filter.py) 2>&1 & app_pid=$!
if [[ -n ${AIO_ADMIN_EMAIL:-} ]]; then
  /usr/local/lib/aio/bootstrap.sh & setup_pid=$!
fi
if (( 10#${AIO_BACKUP_INTERVAL} > 0 )); then
  (while sleep "$AIO_BACKUP_INTERVAL"; do /usr/local/lib/aio/backup.sh daily || echo 'AIO: scheduled backup failed' >&2; done) & backup_pid=$!
fi
set +e
wait -n "$db_pid" "$app_pid"
rc=$?
set -e
echo "AIO: critical child exited ($rc)" >&2
exit 1
