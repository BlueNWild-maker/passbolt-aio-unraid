#!/bin/bash
# SPDX-License-Identifier: MIT
source /usr/local/lib/aio/common.sh
validate_backup_policy
[[ $(id -u) == 0 ]] || fail 'Backup requires container root'
kind=${1:-manual}; [[ $kind =~ ^(manual|daily|prestart)$ ]] || fail 'Invalid backup type'
[[ ${AIO_BACKUP_RETENTION:-30} =~ ^[1-9][0-9]{0,3}$ ]] || fail 'Invalid retention'
install -d -m 0700 /config/backups
exec 9>/config/backups/.lock
flock -w 60 9 || fail 'Backup already in progress'
[[ -s /etc/passbolt/gpg/serverkey_private.asc && -s /etc/passbolt/gpg/serverkey.asc ]] || fail 'GPG keys not ready'
[[ -d /etc/passbolt/jwt && -n $(ls -A /etc/passbolt/jwt) ]] || fail 'JWT keys not ready'
tmp=$(mktemp -d /config/backups/.tmp.XXXXXXXX)
trap 'rm -rf -- "$tmp"' EXIT
mariadb-dump --no-defaults --protocol=socket --socket="$SOCKET" -uroot --single-transaction --quick --hex-blob --skip-lock-tables --no-tablespaces passbolt > "$tmp/database.sql"
[[ -s $tmp/database.sql ]] || fail 'Empty dump'
cp -a /etc/passbolt/gpg "$tmp/gpg"
cp -a /etc/passbolt/jwt "$tmp/jwt"
printf '%s\n' "${APP_FULL_BASE_URL:-unknown}" > "$tmp/base-url.txt"
base="/config/backups/passbolt-${kind}-$(date -u +%Y%m%dT%H%M%SZ)-${tmp##*.}.tar.gz"
if [[ -n ${AIO_BACKUP_AGE_RECIPIENT:-} ]]; then
  tar -C "$tmp" -czf - database.sql gpg jwt base-url.txt | age -r "$AIO_BACKUP_AGE_RECIPIENT" -o "$tmp/archive.age"
  mv "$tmp/archive.age" "$base.age"
else
  tar -C "$tmp" -czf "$tmp/archive" database.sql gpg jwt base-url.txt
  mv "$tmp/archive" "$base"
fi
find /config/backups -maxdepth 1 -type f \( -name 'passbolt-daily-*.tar.gz' -o -name 'passbolt-daily-*.tar.gz.age' \) -mtime "+${AIO_BACKUP_RETENTION:-30}" -delete
printf 'AIO: backup completed (%s)\n' "$kind"
