#!/bin/bash
# SPDX-License-Identifier: MIT
# Keep upstream HTTPS on loopback; provide standard or source-IP-restricted proxy listeners.
configure_transport() {
  case "${AIO_TRANSPORT:-direct}" in
    direct) export PASSBOLT_SECURITY_PROXIES_ACTIVE=false ;;
    proxy|proxy-standard)
      local acl=''
      if [[ ${AIO_TRANSPORT} == proxy ]]; then
      [[ ${AIO_TRUSTED_PROXY_IP:-} =~ ^[0-9]{1,3}(\.[0-9]{1,3}){3}$ ]] || fail 'Set AIO_TRUSTED_PROXY_IP to the fixed IPv4 address of your reverse proxy.'
      local octet
      IFS=. read -ra octets <<< "$AIO_TRUSTED_PROXY_IP"
      for octet in "${octets[@]}"; do [[ $octet =~ ^(0|[1-9][0-9]{0,2})$ ]] && (( 10#$octet <= 255 )) || fail 'Invalid proxy IPv4 address'; done
      [[ $AIO_TRUSTED_PROXY_IP != 0.0.0.0 && $AIO_TRUSTED_PROXY_IP != 127.* ]] || fail 'Invalid proxy address'
      acl="allow $AIO_TRUSTED_PROXY_IP; deny all;"
      else
        echo 'AIO: Standard reverse proxy mode: protect HTTP port 8080 with your network/firewall; never expose it publicly.'
      fi
      export PASSBOLT_SECURITY_PROXIES_ACTIVE=true
      # Upstream creates its own internal certificate; no host certificate is needed.
      # Rewrite only known listen directives; fail closed on unexpected upstream layout.
      local file found=0
      for file in /etc/nginx/sites-enabled/* /etc/nginx/conf.d/*.conf /etc/nginx/snippets/passbolt-ssl.conf; do
        [[ -f "$file" ]] || continue
        [[ "$file" != /etc/nginx/conf.d/aio-proxy.conf ]] || continue
        if grep -Eq '^[[:space:]]*listen[[:space:]]+(80|443|\[::\]:(80|443))([[:space:];])' "$file"; then
          sed -Ei 's/^([[:space:]]*listen[[:space:]]+)(80|443)([[:space:];])/\1127.0.0.1:\2\3/; s/^([[:space:]]*listen[[:space:]]+)\[::\]:(80|443)([[:space:];])/\1[::1]:\2\3/' "$file"
          found=1
        fi
        if grep -Eq '^[[:space:]]*listen[[:space:]]+127\.0\.0\.1:443([[:space:];])' "$file"; then found=1; fi
      done
      (( found == 1 )) || fail 'Unsupported upstream nginx layout'
      cat > /etc/nginx/conf.d/aio-proxy.conf <<EOF
server {
    listen 8080;
    server_name _;
    $acl
    client_max_body_size 20m;
    # A local Unraid WebUI shortcut. No application content, token or cookies
    # are served here. The fixed validated origin cannot be chosen by a client.
    # Return runs before the access phase; all other paths retain the proxy ACL.
    location = /aio-webui {
        if (\$request_method !~ ^(GET|HEAD)\$) { return 405; }
        add_header Cache-Control "no-store" always;
        return 302 ${APP_FULL_BASE_URL}/;
    }
    location / {
        proxy_pass https://127.0.0.1:443;
        proxy_ssl_verify off;
        proxy_set_header Host ${APP_FULL_BASE_URL#https://};
        proxy_set_header X-Forwarded-Host ${APP_FULL_BASE_URL#https://};
        proxy_set_header X-Forwarded-Proto https;
        proxy_set_header X-Forwarded-Port 443;
        proxy_set_header X-Forwarded-For \$remote_addr;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header Client-IP "";
        proxy_set_header X-Forwarded-Ssl "";
        proxy_set_header X-Forwarded-Server "";
        proxy_set_header Forwarded "";
    }
}
EOF
      ;;
    *) fail 'AIO_TRANSPORT must be direct, proxy or proxy-standard' ;;
  esac
}
