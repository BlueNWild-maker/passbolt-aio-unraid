#!/bin/bash
# SPDX-License-Identifier: MIT
set -Eeuo pipefail
umask 077
CONFIG=/config
SOCKET=/run/mysqld/mysqld.sock
DB=(mariadb --no-defaults --protocol=socket --socket="$SOCKET" -uroot)
fail() { echo "AIO: $*" >&2; exit 1; }
load_db() {
  [[ -f $CONFIG/secrets/db-password && ! -L $CONFIG/secrets/db-password ]] || fail 'Missing database credential'
  local pw; pw=$(<"$CONFIG/secrets/db-password")
  [[ $pw =~ ^[0-9a-f]{64}$ ]] || fail 'Invalid database credential'
  export DATASOURCES_DEFAULT_HOST=127.0.0.1 DATASOURCES_DEFAULT_PORT=3306
  export DATASOURCES_DEFAULT_USERNAME=passbolt DATASOURCES_DEFAULT_DATABASE=passbolt
  export DATASOURCES_DEFAULT_PASSWORD="$pw"
}

# Unraid can pass empty optional form values. An empty sender/SMTP host
# overrides CakePHP's defaults and can cause a mailer initialization error.
normalize_optional_mail() {
  local name
  for name in EMAIL_DEFAULT_FROM EMAIL_DEFAULT_FROM_NAME EMAIL_TRANSPORT_DEFAULT_HOST EMAIL_TRANSPORT_DEFAULT_PORT EMAIL_TRANSPORT_DEFAULT_TLS EMAIL_TRANSPORT_DEFAULT_USERNAME EMAIL_TRANSPORT_DEFAULT_PASSWORD; do
    if [[ -z ${!name:-} ]]; then unset "$name"; fi
  done
}
validate_backup_policy() {
  case "${AIO_REQUIRE_ENCRYPTED_BACKUP:-false}" in
    true) [[ -n ${AIO_BACKUP_AGE_RECIPIENT:-} ]] || fail 'Encrypted backups require an age public recipient.' ;;
    false) ;;
    *) fail 'Invalid AIO_REQUIRE_ENCRYPTED_BACKUP; use true or false.' ;;
  esac
  if [[ -n ${AIO_BACKUP_AGE_RECIPIENT:-} ]]; then
    [[ $AIO_BACKUP_AGE_RECIPIENT =~ ^age1[0-9a-z]+$ ]] || fail 'Expected an age public recipient.'
    printf test | age -r "$AIO_BACKUP_AGE_RECIPIENT" >/dev/null || fail 'Invalid age public recipient.'
  fi
}

# Persist the recipient, never silently regenerate or rotate an existing key.
backup_key_state() { printf '%s/secrets/backup-key\n' "$CONFIG"; }
load_backup_recipient() {
  local state saved
  state=$(backup_key_state)
  [[ -d "$state" && ! -L "$state" && -f "$state/recipient" && ! -L "$state/recipient" ]] || fail 'Backup key state is missing; restore it or supply the original public recipient at startup.'
  saved=$(<"$state/recipient")
  [[ -z ${AIO_BACKUP_AGE_RECIPIENT:-} || $AIO_BACKUP_AGE_RECIPIENT == "$saved" ]] || fail 'Configured age recipient differs from saved recipient. Refusing silent key rotation.'
  export AIO_BACKUP_AGE_RECIPIENT="$saved"
  [[ -n $saved ]] || fail 'Empty saved backup recipient'
  validate_backup_policy
}
initialize_backup_key() (
  local state temp recipient token
  state=$(backup_key_state)
  [[ -d "$CONFIG/secrets" && ! -L "$CONFIG/secrets" ]] || fail 'Invalid secrets directory'
  [[ ! -L "$CONFIG/secrets/backup-key.lock" ]] || fail 'Invalid backup key lock'
  exec 7>"$CONFIG/secrets/backup-key.lock"
  flock -x 7 || fail 'Cannot lock backup key state'
  if [[ -e "$state" || -L "$state" ]]; then
    load_backup_recipient
    exit 0
  fi
  if [[ -n ${AIO_BACKUP_AGE_RECIPIENT:-} ]]; then
    validate_backup_policy
  else
    [[ ! -e "$CONFIG/secrets/db-password" && ! -e "$CONFIG/secrets/db-initialized" &&
       ! -e "$CONFIG/restore.sql" && ! -e "$CONFIG/restore.sql.imported" &&
       -z $(ls -A "$CONFIG/database" 2>/dev/null || true) &&
       -z $(find "$CONFIG/backups" -maxdepth 1 -type f ! -name .lock -print -quit) &&
       -z $(ls -A /etc/passbolt/gpg) && -z $(ls -A /etc/passbolt/jwt) ]] ||
      fail 'Existing or restored instance has no saved backup recipient. Supply the original public age recipient; no new key will be generated.'
    [[ -z $(find "$CONFIG/secrets" -maxdepth 1 -name '.backup-key.*' -print -quit) ]] ||
      fail 'Incomplete backup key setup found; inspect private secrets directory before continuing.'
  fi
  temp=$(mktemp -d "$CONFIG/secrets/.backup-key.XXXXXXXX") || fail 'Cannot create private key state'
  trap 'rm -rf -- "$temp"' EXIT
  if [[ -n ${AIO_BACKUP_AGE_RECIPIENT:-} ]]; then
    printf '%s\n' "$AIO_BACKUP_AGE_RECIPIENT" > "$temp/recipient" || fail 'Cannot save recipient'
  else
    age-keygen -o "$temp/pending-identity" 2>/dev/null || fail 'Cannot generate backup identity'
    recipient=$(age-keygen -y "$temp/pending-identity") || fail 'Cannot derive public recipient'
    export AIO_BACKUP_AGE_RECIPIENT="$recipient"
    validate_backup_policy
    printf '%s\n' "$recipient" > "$temp/recipient" || fail 'Cannot save recipient'
    # Prove possession of the saved identity without transmitting it back.
    token=$(openssl rand -hex 32) || fail 'Cannot generate confirmation challenge'
    printf '%s\n' "$token" | sha256sum | cut -d' ' -f1 > "$temp/challenge.sha256" || fail 'Cannot save challenge hash'
    printf '%s\n' "$token" | age -r "$recipient" -o "$temp/challenge.age" || fail 'Cannot encrypt challenge'
    unset token
  fi
  chmod 0700 "$temp" || fail 'Cannot protect key directory'
  chmod 0600 "$temp"/* || fail 'Cannot protect key files'
  mv -T -- "$temp" "$state" || fail 'Cannot persist key state'
)
warn_pending_backup_key() {
  if [[ -f "$(backup_key_state)/pending-identity" ]]; then
    if [[ -n ${AIO_SETUP_LAN:-} && -n ${AIO_ADMIN_EMAIL:-} ]]; then
      echo 'AIO: Backup recovery key generated. For first-time setup, look for LOCAL SETUP in this log. If no link appears, see the manual key export guide.'
    else
      echo 'AIO: Backup recovery key awaits offline export and confirmation. See README or run passbolt-backup-key status.'
    fi
  fi
}
