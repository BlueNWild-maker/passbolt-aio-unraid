#!/bin/bash
# SPDX-License-Identifier: MIT
# Run only inside a dedicated, disconnected test VM. Never on the Unraid host.
set -Eeuo pipefail
umask 077
die(){ printf '%s\n' "$*" >&2; exit 1; }
[[ $# == 2 ]] || die 'Usage: bash tests/isolated-vm.sh IMAGE_ID NEW_TEST_DIRECTORY'
image=$1
[[ $image =~ ^sha256:[0-9a-f]{64}$ ]] || die 'Use a local immutable Docker image ID, not a mutable tag.'
[[ $(id -u) == 0 ]] || die 'Run with sudo inside the disposable VM.'
systemd-detect-virt --vm --quiet || die 'Refusing to run outside a VM.'
[[ -z $(ip route show default) && -z $(ip -6 route show default) ]] || die 'Disconnect the VM network adapter at the hypervisor first.'
for nic in /sys/class/net/*; do
  if [[ -e "$nic/device" ]]; then
    flags=$(<"$nic/flags")
    (( (flags & 1) == 0 )) || die "Physical/virtual NIC still up: $nic. Disconnect or remove it first."
  fi
done
docker image inspect "$image" >/dev/null || die 'Image must already exist locally.'
[[ $(docker image inspect -f '{{.Architecture}}' "$image") == amd64 ]] || die 'Expected amd64 image.'
[[ $(docker image inspect -f '{{index .Config.Labels "org.opencontainers.image.source"}}' "$image") == https://github.com/bluenwild-maker/passbolt-aio-unraid ]] || die 'Unexpected image source label.'
[[ ! -e $2 && ! -L $2 ]] || die 'Test directory must not exist; production data is never reused.'
[[ $2 == /* ]] || die 'Use an absolute test directory path.'
docker container inspect Passbolt-AIO-Isolated-Test >/dev/null 2>&1 && die 'Test container already exists.'
mkdir -m 0700 -- "$2"
root=$(realpath -- "$2")
mkdir -m 0700 "$root"/{appdata,tls,offline-key}
mkdir -m 0700 "$root/appdata"/{gpg,jwt}
# Unique short-lived CA, usable only within the disposable browser profile.
openssl req -x509 -newkey rsa:3072 -nodes -days 7 -sha256 \
  -subj '/CN=Passbolt isolated test CA' \
  -addext 'basicConstraints=critical,CA:TRUE,pathlen:0' \
  -addext 'keyUsage=critical,keyCertSign,cRLSign' \
  -keyout "$root/tls/ca.key" -out "$root/tls/ca.crt"
openssl req -new -newkey rsa:3072 -nodes -sha256 -subj '/CN=localhost' \
  -keyout "$root/tls/server.key" -out "$root/tls/server.csr"
printf '%s\n' 'basicConstraints=critical,CA:FALSE' 'keyUsage=critical,digitalSignature,keyEncipherment' \
  'extendedKeyUsage=serverAuth' 'subjectAltName=DNS:localhost,IP:127.0.0.1' > "$root/tls/server.ext"
openssl x509 -req -in "$root/tls/server.csr" -CA "$root/tls/ca.crt" \
  -CAkey "$root/tls/ca.key" -CAcreateserial -days 7 -sha256 \
  -extfile "$root/tls/server.ext" -out "$root/tls/server.crt"
openssl verify -CAfile "$root/tls/ca.crt" -purpose sslserver -verify_hostname localhost "$root/tls/server.crt"
rm -f -- "$root/tls/ca.key" "$root/tls/server.csr" "$root/tls/server.ext" "$root/tls/ca.srl"
# No recovery identity is mounted into Passbolt.
docker run --rm --pull never --network none --entrypoint age-keygen "$image" \
  > "$root/offline-key/age-key.txt" 2>/dev/null
recipient=$(docker run --rm --pull never -i --network none --entrypoint age-keygen "$image" -y \
  < "$root/offline-key/age-key.txt")
[[ $recipient == age1* ]] || die 'Invalid age recipient.'
# Private test VM, loopback HTTPS only, no Docker socket or privileged mode.
docker run -d --pull never --name Passbolt-AIO-Isolated-Test \
  --restart no --security-opt no-new-privileges:true --stop-timeout 60 \
  -p 127.0.0.1:443:443 \
  -e APP_FULL_BASE_URL=https://localhost \
  -e AIO_ADMIN_EMAIL=admin@example.test \
  -e "AIO_BACKUP_AGE_RECIPIENT=$recipient" \
  -e AIO_BACKUP_INTERVAL=86400 \
  --mount "type=bind,src=$root/appdata,dst=/config" \
  --mount "type=bind,src=$root/appdata/gpg,dst=/etc/passbolt/gpg" \
  --mount "type=bind,src=$root/appdata/jwt,dst=/etc/passbolt/jwt" \
  --mount "type=bind,src=$root/tls/server.crt,dst=/etc/ssl/certs/certificate.crt,readonly" \
  --mount "type=bind,src=$root/tls/server.key,dst=/etc/ssl/certs/certificate.key,readonly" \
  "$image"
printf '\nTest URL (inside VM): https://localhost\nCA for disposable Firefox profile: %s/tls/ca.crt\n' "$root"
printf 'Use only synthetic credentials. Verify certificate with curl --cacert "%s/tls/ca.crt" https://localhost/healthcheck/status.json\n' "$root"
printf 'Registration (VM terminal): sudo docker exec Passbolt-AIO-Isolated-Test cat /config/secrets/admin-setup.txt\n'
printf 'Do not reconnect this VM while the test container is running. Destroy the VM after testing.\n'
