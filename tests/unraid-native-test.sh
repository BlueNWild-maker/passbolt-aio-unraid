#!/bin/bash
# SPDX-License-Identifier: MIT
# Native Unraid development test; only use the verified native-test artifact from the project workflow.
set -Eeuo pipefail
umask 077
die(){ printf '%s\n' "$*" >&2; exit 1; }
[[ $# == 5 ]] || die 'Usage: bash unraid-native-test.sh ARTIFACT_DIRECTORY TEST_FQDN FULLCHAIN_PEM PRIVATE_KEY_PEM AGE_PUBLIC_RECIPIENT'
[[ $(id -u) == 0 ]] || die 'Run in the Unraid root terminal.'
[[ -e /etc/unraid-version ]] || die 'This launcher is intended for Unraid only.'
artifact=$(realpath -- "$1")
host=$2
cert=$(realpath -- "$3")
key=$(realpath -- "$4")
recipient=$5
[[ $host =~ ^[A-Za-z0-9]([A-Za-z0-9.-]*[A-Za-z0-9])?\.[A-Za-z]{2,}$ && $host != *..* ]] || die 'Use a dedicated DNS hostname.'
[[ $recipient =~ ^age1[0-9a-z]+$ ]] || die 'An age public recipient is required.'
[[ -f $cert && -f $key ]] || die 'Provide a trusted fullchain and its matching private key.'
# Verify integrity, then independently verify the image identity against the reviewed run.
cd "$artifact"
sha256sum -c SHA256SUMS
[[ $(<native-test-eligible.txt) == true ]] || die 'No native-test approval in this bundle.'
image=$(<image-id.txt)
revision=$(<source-commit.txt)
[[ $image =~ ^sha256:[0-9a-f]{64}$ && $revision =~ ^[0-9a-f]{40}$ ]] || die 'Invalid image or source identity.'
# Do not replace an existing image tag. Use the ID exclusively after loading.
docker load -i passbolt-aio.tar.gz
[[ $(docker image inspect -f '{{.Id}}' "$image") == "$image" ]] || die 'Image identity mismatch.'
[[ $(docker image inspect -f '{{index .Config.Labels "org.opencontainers.image.revision"}}' "$image") == "$revision" ]] || die 'Commit label mismatch.'
[[ $(docker image inspect -f '{{index .Config.Labels "org.opencontainers.image.source"}}' "$image") == https://github.com/bluenwild-maker/passbolt-aio-unraid ]] || die 'Unexpected image source.'
[[ $(docker image inspect -f '{{.Architecture}}' "$image") == amd64 ]] || die 'Expected amd64.'
# Validate certificate chain, hostname, expiry and key match without changing system trust.
openssl verify -purpose sslserver -verify_hostname "$host" -untrusted "$cert" "$cert"
openssl x509 -in "$cert" -checkend 86400 -noout || die 'Certificate expires within one day.'
certpub=$(openssl x509 -in "$cert" -pubkey -noout | openssl pkey -pubin -outform DER | sha256sum)
keypub=$(openssl pkey -in "$key" -passin pass: -pubout -outform DER | sha256sum)
[[ $certpub == "$keypub" ]] || die 'Certificate and private key do not match.'
printf test | docker run --rm -i --pull never --network none --entrypoint age "$image" -r "$recipient" >/dev/null || die 'Invalid age public recipient.'
name=Passbolt-AIO-Native-Test
net=passbolt-aio-native-test-internal
root=/mnt/user/appdata/passbolt-aio-native-test
[[ ! -e $root && ! -L $root ]] || die 'Dedicated test appdata already exists. Never reuse existing data.'
docker container inspect "$name" >/dev/null 2>&1 && die 'Test container already exists.'
docker network inspect "$net" >/dev/null 2>&1 && die 'Test network already exists.'
mkdir -m 0700 -- "$root"
mkdir -m 0700 "$root"/{appdata,tls}
mkdir -m 0700 "$root/appdata"/{gpg,jwt}
install -m 0644 "$cert" "$root/tls/server.crt"
install -m 0600 "$key" "$root/tls/server.key"
docker network create --driver bridge --internal "$net" >/dev/null
[[ $(docker network inspect -f '{{.Internal}}' "$net") == true ]] || die 'Internal network creation failed.'
docker run -d --pull never --name "$name" --network "$net" \
  --restart no --security-opt no-new-privileges:true --stop-timeout 60 \
  --add-host "$host:127.0.0.1" \
  -e "APP_FULL_BASE_URL=https://$host" \
  -e AIO_ADMIN_EMAIL=admin@example.test \
  -e "AIO_BACKUP_AGE_RECIPIENT=$recipient" \
  --mount "type=bind,src=$root/appdata,dst=/config" \
  --mount "type=bind,src=$root/appdata/gpg,dst=/etc/passbolt/gpg" \
  --mount "type=bind,src=$root/appdata/jwt,dst=/etc/passbolt/jwt" \
  --mount "type=bind,src=$root/tls/server.crt,dst=/etc/ssl/certs/certificate.crt,readonly" \
  --mount "type=bind,src=$root/tls/server.key,dst=/etc/ssl/certs/certificate.key,readonly" \
  "$image"
ip=$(docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' "$name")
[[ -n $ip ]] || die 'No internal test IP; inspect Docker network.'
printf '\nNo published ports. Use the existing authenticated SSH access to Unraid from the test PC:\n'
printf 'ssh -N -o ExitOnForwardFailure=yes -L 127.0.0.1:443:%s:443 root@YOUR_UNRAID_IP\n' "$ip"
printf 'Map %s to 127.0.0.1 in the TEST PC hosts file, then open https://%s in a disposable browser profile.\n' "$host" "$host"
printf 'Validate from Unraid with: curl --resolve %s:443:%s https://%s/healthcheck/status.json\n' "$host" "$ip" "$host"
printf 'Registration: docker exec %s cat /config/secrets/admin-setup.txt\n' "$name"
printf 'Use synthetic data only. No router, Cloudflare or reverse-proxy changes are needed.\n'
