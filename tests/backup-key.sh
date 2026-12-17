#!/bin/bash
set -Eeuo pipefail
image=${1:-passbolt-aio:test}
docker run --rm -i --network none --entrypoint bash --tmpfs /config --tmpfs /etc/passbolt/gpg --tmpfs /etc/passbolt/jwt "$image" -s <<'SH'
set -Eeuo pipefail
source /usr/local/lib/aio/common.sh
mkdir -m 0700 /config/{secrets,backups}
touch /config/secrets/db-password
if initialize_backup_key; then echo 'Existing instance generated a key' >&2; exit 1; fi
rm /config/secrets/db-password
touch /config/restore.sql
if initialize_backup_key; then echo 'Restore generated a new key' >&2; exit 1; fi
rm /config/restore.sql
if (export AIO_BACKUP_AGE_RECIPIENT=age1invalid; initialize_backup_key); then exit 1; fi
test ! -e /config/secrets/backup-key
initialize_backup_key
load_backup_recipient
first=$AIO_BACKUP_AGE_RECIPIENT
initialize_backup_key
load_backup_recipient
test "$first" = "$AIO_BACKUP_AGE_RECIPIENT"
other=$(age-keygen 2>/dev/null | age-keygen -y)
if (export AIO_BACKUP_AGE_RECIPIENT="$other"; initialize_backup_key); then echo 'Silent rotation accepted' >&2; exit 1; fi
test "$(cat /config/secrets/backup-key/recipient)" = "$first"
rm /config/secrets/backup-key/recipient
if initialize_backup_key; then exit 1; fi
echo 'Backup key fail-closed tests passed'
SH
