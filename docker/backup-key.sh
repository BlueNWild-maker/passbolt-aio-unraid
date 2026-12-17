#!/bin/bash
# SPDX-License-Identifier: MIT
source /usr/local/lib/aio/common.sh
[[ $(id -u) == 0 ]] || fail 'Backup key management requires container root'
[[ $# == 1 ]] || fail 'Usage: passbolt-backup-key status|export|challenge|confirm|recipient'
state=$(backup_key_state)
load_backup_recipient
[[ ! -L "$CONFIG/secrets/backup-key.lock" ]] || fail 'Invalid backup key lock'
exec 7>"$CONFIG/secrets/backup-key.lock"
flock -x 7
case "$1" in
  recipient) printf '%s\n' "$AIO_BACKUP_AGE_RECIPIENT" ;;
  status)
    if [[ -f "$state/pending-identity" ]]; then
      echo 'PENDING: save the private identity off-host and confirm using the encrypted challenge. See README.'
    else
      echo 'No private identity stored. Keep your external backup recovery identity safe.'
    fi ;;
  export)
    [[ -f "$state/pending-identity" && ! -L "$state/pending-identity" ]] || fail 'No pending private identity; use your previously saved key'
    cat "$state/pending-identity" ;;
  challenge)
    [[ -f "$state/pending-identity" && -f "$state/challenge.age" && ! -L "$state/challenge.age" ]] || fail 'No pending confirmation challenge'
    cat "$state/challenge.age" ;;
  confirm)
    [[ -f "$state/pending-identity" && -f "$state/challenge.sha256" && ! -L "$state/challenge.sha256" ]] || fail 'No pending confirmation'
    IFS= read -r token || fail 'Provide the decrypted challenge on stdin'
    [[ $token =~ ^[0-9a-f]{64}$ ]] || fail 'Invalid confirmation challenge'
    actual=$(printf '%s\n' "$token" | sha256sum | cut -d' ' -f1)
    [[ $actual == "$(<"$state/challenge.sha256")" ]] || fail 'Confirmation failed; pending private identity retained'
    unset token
    rm -- "$state/pending-identity"
    rm -f -- "$state/challenge.age" "$state/challenge.sha256"
    echo 'Backup recovery identity confirmed; server copy removed. Keep your external copy safe.'
    ;;
  *) fail 'Usage: passbolt-backup-key status|export|challenge|confirm|recipient' ;;
esac
