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
# Deliberately start the confirmation reader before the challenge producer.
# The old implementation deadlocks here because confirm holds the lock
# while reading stdin. The timeout must fail the test, not skip it.
identity=$(mktemp)
trap 'rm -f -- "$identity"' EXIT
passbolt-backup-key export > "$identity"
export TEST_IDENTITY="$identity"
echo 'Testing piped key confirmation with delayed producer'
timeout --kill-after=5s 20s bash -o pipefail -c '
  { sleep 2; passbolt-backup-key challenge | age -d -i "$TEST_IDENTITY"; } | passbolt-backup-key confirm
'
test ! -e /config/secrets/backup-key/pending-identity
test ! -e /config/secrets/backup-key/challenge.age
test ! -e /config/secrets/backup-key/challenge.sha256
test "$(passbolt-backup-key recipient)" = "$first"
if passbolt-backup-key export >/dev/null 2>&1; then exit 1; fi
echo 'Delayed producer regression passed'
rm /config/secrets/backup-key/recipient
if initialize_backup_key; then exit 1; fi
echo 'Backup key fail-closed tests passed'
SH
