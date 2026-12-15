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
