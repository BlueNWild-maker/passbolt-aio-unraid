#!/bin/bash
# SPDX-License-Identifier: MIT
source /usr/local/lib/aio/common.sh
load_db
normalize_optional_mail
if [[ -z ${PASSBOLT_GPG_SERVER_KEY_FINGERPRINT:-} ]]; then
  export PASSBOLT_GPG_SERVER_KEY_FINGERPRINT
  tmp_gpg=$(mktemp -d)
  trap 'rm -rf -- "$tmp_gpg"' EXIT
  PASSBOLT_GPG_SERVER_KEY_FINGERPRINT=$(gpg --homedir "$tmp_gpg" --batch --show-keys --with-colons /etc/passbolt/gpg/serverkey.asc | awk -F: '$1=="fpr" && !seen++ {print $10}')
  rm -rf -- "$tmp_gpg"
  trap - EXIT
fi
cd /usr/share/php/passbolt
exec runuser -u www-data --preserve-environment -- ./bin/cake passbolt "$@"
