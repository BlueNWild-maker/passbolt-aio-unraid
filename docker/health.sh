#!/bin/bash
# SPDX-License-Identifier: MIT
source /usr/local/lib/aio/common.sh
"${DB[@]}" -Nse 'SELECT 1' >/dev/null
# Bypass certificate trust only for loopback liveness.
curl --insecure --fail --silent --show-error --max-time 8 \
  -H "Host: ${APP_FULL_BASE_URL#https://}" https://127.0.0.1/healthcheck/status.json >/dev/null
