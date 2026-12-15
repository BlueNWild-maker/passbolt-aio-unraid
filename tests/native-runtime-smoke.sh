#!/bin/bash
# Test the same restricted runtime options as the native Unraid launcher.
set -Eeuo pipefail
umask 077
image=$1
data=$(mktemp -d)
name="passbolt-native-ci-$$"
net="$name-internal"
cleanup(){ docker rm -f "$name" >/dev/null 2>&1 || true; docker network rm "$net" >/dev/null 2>&1 || true; sudo rm -rf "$data"; }
trap cleanup EXIT
mkdir -p "$data"/{appdata/gpg,appdata/jwt,tls}
openssl req -x509 -newkey rsa:3072 -nodes -days 2 -sha256 \
  -subj '/CN=Passbolt test CA' -addext 'basicConstraints=critical,CA:TRUE,pathlen:0' \
  -addext 'keyUsage=critical,keyCertSign,cRLSign' -keyout "$data/tls/ca.key" -out "$data/tls/ca.crt" >/dev/null 2>&1
openssl req -new -newkey rsa:3072 -nodes -sha256 -subj '/CN=passbolt.test' \
  -keyout "$data/tls/server.key" -out "$data/tls/server.csr" >/dev/null 2>&1
printf '%s\n' 'basicConstraints=critical,CA:FALSE' 'keyUsage=critical,digitalSignature,keyEncipherment' \
  'extendedKeyUsage=serverAuth' 'subjectAltName=DNS:passbolt.test' > "$data/tls/server.ext"
openssl x509 -req -in "$data/tls/server.csr" -CA "$data/tls/ca.crt" -CAkey "$data/tls/ca.key" \
  -CAcreateserial -days 2 -sha256 -extfile "$data/tls/server.ext" -out "$data/tls/server.crt"
openssl verify -CAfile "$data/tls/ca.crt" -purpose sslserver -verify_hostname passbolt.test "$data/tls/server.crt"
docker run --rm --network none --entrypoint age-keygen "$image" > "$data/age-key.txt" 2>/dev/null
recipient=$(docker run --rm -i --network none --entrypoint age-keygen "$image" -y < "$data/age-key.txt")
docker network create --driver bridge --internal "$net" >/dev/null
docker run -d --pull never --name "$name" --network "$net" --restart no --security-opt no-new-privileges:true \
  --stop-timeout 60 --add-host passbolt.test:127.0.0.1 \
  -e APP_FULL_BASE_URL=https://passbolt.test -e AIO_ADMIN_EMAIL=admin@example.test \
  -e "AIO_BACKUP_AGE_RECIPIENT=$recipient" \
  --mount "type=bind,src=$data/appdata,dst=/config" \
  --mount "type=bind,src=$data/appdata/gpg,dst=/etc/passbolt/gpg" \
  --mount "type=bind,src=$data/appdata/jwt,dst=/etc/passbolt/jwt" \
  --mount "type=bind,src=$data/tls/server.crt,dst=/etc/ssl/certs/certificate.crt,readonly" \
  --mount "type=bind,src=$data/tls/server.key,dst=/etc/ssl/certs/certificate.key,readonly" "$image" >/dev/null
[[ $(docker network inspect -f '{{.Internal}}' "$net") == true ]]
[[ $(docker inspect -f '{{.HostConfig.Privileged}}' "$name") == false ]]
[[ $(docker inspect -f '{{len .HostConfig.PortBindings}}' "$name") == 0 ]]
ip=$(docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' "$name")
ready=false
for ((i=0;i<120;i++)); do
  [[ $(docker inspect -f '{{.State.Running}}' "$name") == true ]] || { echo 'Native configuration stopped unexpectedly'; exit 1; }
  if [[ $(docker inspect -f '{{.State.Health.Status}}' "$name") == healthy ]] && curl --noproxy '*' --cacert "$data/tls/ca.crt" --resolve "passbolt.test:443:$ip" -fsS https://passbolt.test/healthcheck/status.json >/dev/null && docker exec "$name" test -s /config/secrets/admin-setup.txt; then ready=true; break; fi
  sleep 3
done
$ready
docker exec "$name" passbolt-backup
encrypted=$(sudo find "$data/appdata/backups" -name 'passbolt-manual-*.tar.gz.age' -type f -print -quit)
sudo test -s "$encrypted"
[[ -z $(sudo find "$data/appdata/backups" -name '*.tar.gz' -print -quit) ]]
sudo cat "$encrypted" | docker run --rm -i --network none --entrypoint age -v "$data/age-key.txt:/run/age-key:ro" "$image" -d -i /run/age-key | tar -tzf - | grep -Fx database.sql >/dev/null
echo 'Native runtime smoke test passed: restricted privileges, internal network, no published ports, verified TLS, admin setup, encrypted backup.'
