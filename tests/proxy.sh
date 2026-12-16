#!/bin/bash
set -Eeuo pipefail
image=${1:-passbolt-aio:test}
name=aio-proxy-$$
data=$(mktemp -d)
cleanup(){ docker rm -f "$name" "$name-client" "$name-denied" >/dev/null 2>&1 || true; docker network rm "$name" >/dev/null 2>&1 || true; sudo rm -rf "$data"; }
trap cleanup EXIT
trap 'docker logs "$name" 2>&1 | tail -60 >&2 || true' ERR
docker network create "$name" >/dev/null
docker run -d --name "$name-client" --network "$name" --entrypoint sleep "$image" 600 >/dev/null
docker run -d --name "$name-denied" --network "$name" --entrypoint sleep "$image" 600 >/dev/null
ip=$(docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' "$name-client")
mkdir -p "$data"/{gpg,jwt}
recipient=$(docker run --rm --network none --entrypoint bash "$image" -ec 'age-keygen 2>/dev/null | age-keygen -y')
docker run -d --name "$name" --network "$name" -e AIO_TRANSPORT=proxy -e "AIO_TRUSTED_PROXY_IP=$ip" -e APP_FULL_BASE_URL=https://passbolt.test -e AIO_REQUIRE_ENCRYPTED_BACKUP=true -e "AIO_BACKUP_AGE_RECIPIENT=$recipient" -v "$data:/config" -v "$data/gpg:/etc/passbolt/gpg" -v "$data/jwt:/etc/passbolt/jwt" "$image" >/dev/null
for ((i=0;i<180;i++)); do
  [[ $(docker inspect -f '{{.State.Health.Status}}' "$name") == healthy ]] && break
  [[ $(docker inspect -f '{{.State.Running}}' "$name") == true ]] || exit 1
  sleep 3
done
[[ $(docker inspect -f '{{.State.Health.Status}}' "$name") == healthy ]]
docker exec "$name-client" curl -fsS --max-time 10 "http://$name:8080/healthcheck/status.json"
status=$(docker exec "$name-denied" curl -sS -o /dev/null -w '%{http_code}' --max-time 10 "http://$name:8080/healthcheck/status.json")
echo "Denied client HTTP status: $status"
[[ $status == 403 ]] || { docker exec "$name" nginx -T; exit 1; }
docker exec "$name" nginx -T
for port in 80 443; do
  if docker exec "$name-denied" curl -ksS --max-time 3 "http://$name:$port/" >/dev/null 2>&1; then echo "Unexpected reachable backend port $port" >&2; exit 1; fi
  if docker exec "$name-denied" curl -ksS --max-time 3 "https://$name:$port/" >/dev/null 2>&1; then echo "Unexpected reachable backend port $port" >&2; exit 1; fi
done
