#!/bin/bash
set -Eeuo pipefail
image=${1:-passbolt-aio:test}
name=aio-standard-$$
data=$(mktemp -d)
cleanup(){ docker rm -f "$name" "$name-client" >/dev/null 2>&1 || true; sudo rm -rf "$data"; }
trap cleanup EXIT
mkdir -p "$data"/{gpg,jwt}
docker run -d --name "$name" --network bridge -p 0.0.0.0::8080 -e AIO_TRANSPORT=proxy-standard -e APP_FULL_BASE_URL=https://passbolt.test -v "$data:/config" -v "$data/gpg:/etc/passbolt/gpg" -v "$data/jwt:/etc/passbolt/jwt" "$image" >/dev/null
for ((i=0;i<180;i++)); do
  [[ $(docker inspect -f '{{.State.Health.Status}}' "$name") == healthy ]] && break
  [[ $(docker inspect -f '{{.State.Running}}' "$name") == true ]] || exit 1
  sleep 3
done
[[ $(docker inspect -f '{{.State.Health.Status}}' "$name") == healthy ]]
port=$(docker port "$name" 8080/tcp | sed -n 's/^0\.0\.0\.0://p')
[[ $port =~ ^[0-9]+$ ]]
gateway=$(docker inspect -f '{{range .NetworkSettings.Networks}}{{.Gateway}}{{end}}' "$name")
docker run -d --name "$name-client" --network bridge --entrypoint sleep "$image" 600 >/dev/null
url="http://$gateway:$port"
docker exec "$name-client" curl -fsS --max-time 10 "$url/healthcheck/status.json" | grep -q '"code":200'
headers=$(docker exec "$name-client" curl -fsS -D - -o /dev/null --max-time 10 -H 'Host: evil.test' -H 'X-Forwarded-Host: evil.test' -H 'X-Forwarded-Proto: http' "$url/aio-webui")
tr -d '\r' <<< "$headers" | grep -Fxi 'Location: https://passbolt.test/'
[[ $(docker exec "$name-client" curl -sS -X POST -o /dev/null -w '%{http_code}' --max-time 10 "$url/aio-webui") == 405 ]]
# Backend HTTPS stays private even in standard mode.
ip=$(docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' "$name")
for p in 80 443; do
  if docker exec "$name-client" curl -ksS --max-time 3 "https://$ip:$p/" >/dev/null 2>&1; then exit 1; fi
  if docker exec "$name-client" curl -sS --max-time 3 "http://$ip:$p/" >/dev/null 2>&1; then exit 1; fi
done
echo 'Standard proxy through published Docker host port passed.'
