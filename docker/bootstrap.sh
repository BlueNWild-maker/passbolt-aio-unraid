#!/bin/bash
# SPDX-License-Identifier: MIT
source /usr/local/lib/aio/common.sh
exec 8>/config/secrets/admin-setup.lock
flock -n 8 || exit 0
[[ ! -e /config/secrets/admin-setup.txt ]] || exit 0
for ((i=0;i<240;i++)); do
  if /usr/local/lib/aio/health.sh >/dev/null 2>&1; then
    count=$("${DB[@]}" -Nse 'SELECT COUNT(*) FROM passbolt.users') || exit 1
    [[ $count == 0 ]] || exit 0
    tmp=$(mktemp /config/secrets/admin-setup.XXXXXXXX)
    if /usr/local/bin/passbolt-cli register_user -u "$AIO_ADMIN_EMAIL" -f "${AIO_ADMIN_FIRSTNAME:-IT}" -l "${AIO_ADMIN_LASTNAME:-Admin}" -r admin > "$tmp" 2>&1; then
      mv "$tmp" /config/secrets/admin-setup.txt
      echo 'AIO: initial admin registration saved in /config/secrets/admin-setup.txt (root only).'
    else
      mv "$tmp" /config/secrets/admin-setup-error.txt
      echo 'AIO: registration failed; see private admin-setup-error.txt or use passbolt-cli.' >&2
    fi
    exit 0
  fi
  sleep 2
done
fail 'Admin registration timed out; use passbolt-cli after readiness'
