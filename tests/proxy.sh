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
docker run -d --name "$name" --network "$name" -p 127.0.0.1::8080 -e AIO_TRANSPORT=proxy -e "AIO_TRUSTED_PROXY_IP=$ip" -e APP_FULL_BASE_URL=https://passbolt.test -e AIO_REQUIRE_ENCRYPTED_BACKUP=true -v "$data:/config" -v "$data/gpg:/etc/passbolt/gpg" -v "$data/jwt:/etc/passbolt/jwt" "$image" >/dev/null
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
# The host port is independently assigned; the backend stays at 8080.
mapped=$(docker port "$name" 8080/tcp)
[[ "$mapped" =~ ^127\.0\.0\.1:[0-9]+$ ]]
echo "Host mapping: $mapped"
# A browser at the host port may only receive the fixed HTTPS redirect.
headers=$(curl -sS --max-time 10 -D - -o /dev/null "http://$mapped/aio-webui?next=https://evil.test")
grep -qE '^HTTP/1\.[01] 302' <<< "$headers"
grep -Fiq 
for port in 80 443; do
  if docker exec "$name-denied" curl -ksS --max-time 3 "http://$name:$port/" >/dev/null 2>&1; then echo "Unexpected reachable backend port $port" >&2; exit 1; fi
  if docker exec "$name-denied" curl -ksS --max-time 3 "https://$name:$port/" >/dev/null 2>&1; then echo "Unexpected reachable backend port $port" >&2; exit 1; fi
done

# Real first-start automatic key lifecycle on the recommended proxy deployment.
identity=$(mktemp)
chmod 0600 "$identity"
trap 'rm -f -- "$identity"; cleanup' EXIT
docker exec "$name" passbolt-backup-key export > "$identity"
recipient=$(docker exec -i "$name" age-keygen -y < "$identity")
[[ $(docker exec "$name" passbolt-backup-key recipient) == "$recipient" ]]
docker exec "$name" test -f /config/secrets/backup-key/pending-identity
[[ $(docker exec "$name" stat -c %a /config/secrets/backup-key/pending-identity) == 600 ]]
if printf '%064d\n' 0 | docker exec -i "$name" passbolt-backup-key confirm; then
  echo 'Incorrect challenge was accepted' >&2; exit 1
fi
docker exec "$name" test -f /config/secrets/backup-key/pending-identity
echo 'Checking piped recovery-key confirmation'
export name identity image
timeout --kill-after=5s 60s bash -o pipefail -c '
  docker exec "$name" passbolt-backup-key challenge | docker run --rm -i --network none -v "$identity:/run/age-key:ro" --entrypoint age "$image" -d -i /run/age-key | docker exec -i "$name" passbolt-backup-key confirm
'
echo 'Piped confirmation completed'
docker exec "$name" test ! -e /config/secrets/backup-key/pending-identity
if docker exec "$name" passbolt-backup-key export >/dev/null 2>&1; then echo 'Private key still exportable' >&2; exit 1; fi
docker exec "$name" passbolt-backup
docker restart -t 60 "$name" >/dev/null
for ((i=0;i<180;i++)); do
  [[ $(docker inspect -f '{{.State.Health.Status}}' "$name") == healthy ]] && break
  [[ $(docker inspect -f '{{.State.Running}}' "$name") == true ]] || exit 1
  sleep 3
done
[[ $(docker inspect -f '{{.State.Health.Status}}' "$name") == healthy ]]
[[ $(docker exec "$name" passbolt-backup-key recipient) == "$recipient" ]]
docker exec "$name" test ! -e /config/secrets/backup-key/pending-identity
docker exec "$name" passbolt-backup
archive=$(sudo find "$data/backups" -name 'passbolt-manual-*.tar.gz.age' -type f | sort | tail -1)
sudo cat "$archive" | docker run --rm -i --network none -v "$identity:/run/age-key:ro" --entrypoint age "$image" -d -i /run/age-key | tar -tzf - | grep -Fx database.sql
if docker logs "$name" 2>&1 | grep 'AGE-SECRET-KEY-' >/dev/null; then echo 'Secret leaked into logs' >&2; exit 1; fi
echo 'Automatic backup key generated, exported, challenge-verified, removed and reused after restart.'
Location: https://passbolt.test/\r' <<< "$headers"
[[ $(curl -sS --max-time 10 -o /dev/null -w '%{http_code}' "http://$mapped/healthcheck/status.json") == 403 ]]
[[ $(curl -sS --max-time 10 -X POST -o /dev/null -w '%{http_code}' "http://$mapped/aio-webui") == 405 ]]
echo "Proxy isolation and local WebUI shortcut passed; checking backend listener exposure"
for port in 80 443; do
  if docker exec "$name-denied" curl -ksS --max-time 3 "http://$name:$port/" >/dev/null 2>&1; then echo "Unexpected reachable backend port $port" >&2; exit 1; fi
  if docker exec "$name-denied" curl -ksS --max-time 3 "https://$name:$port/" >/dev/null 2>&1; then echo "Unexpected reachable backend port $port" >&2; exit 1; fi
done

# Real first-start automatic key lifecycle on the recommended proxy deployment.
identity=$(mktemp)
chmod 0600 "$identity"
trap 'rm -f -- "$identity"; cleanup' EXIT
docker exec "$name" passbolt-backup-key export > "$identity"
recipient=$(docker exec -i "$name" age-keygen -y < "$identity")
[[ $(docker exec "$name" passbolt-backup-key recipient) == "$recipient" ]]
docker exec "$name" test -f /config/secrets/backup-key/pending-identity
[[ $(docker exec "$name" stat -c %a /config/secrets/backup-key/pending-identity) == 600 ]]
if printf '%064d\n' 0 | docker exec -i "$name" passbolt-backup-key confirm; then
  echo 'Incorrect challenge was accepted' >&2; exit 1
fi
docker exec "$name" test -f /config/secrets/backup-key/pending-identity
echo 'Checking piped recovery-key confirmation'
export name identity image
timeout --kill-after=5s 60s bash -o pipefail -c '
  docker exec "$name" passbolt-backup-key challenge | docker run --rm -i --network none -v "$identity:/run/age-key:ro" --entrypoint age "$image" -d -i /run/age-key | docker exec -i "$name" passbolt-backup-key confirm
'
echo 'Piped confirmation completed'
docker exec "$name" test ! -e /config/secrets/backup-key/pending-identity
if docker exec "$name" passbolt-backup-key export >/dev/null 2>&1; then echo 'Private key still exportable' >&2; exit 1; fi
docker exec "$name" passbolt-backup
docker restart -t 60 "$name" >/dev/null
for ((i=0;i<180;i++)); do
  [[ $(docker inspect -f '{{.State.Health.Status}}' "$name") == healthy ]] && break
  [[ $(docker inspect -f '{{.State.Running}}' "$name") == true ]] || exit 1
  sleep 3
done
[[ $(docker inspect -f '{{.State.Health.Status}}' "$name") == healthy ]]
[[ $(docker exec "$name" passbolt-backup-key recipient) == "$recipient" ]]
docker exec "$name" test ! -e /config/secrets/backup-key/pending-identity
docker exec "$name" passbolt-backup
archive=$(sudo find "$data/backups" -name 'passbolt-manual-*.tar.gz.age' -type f | sort | tail -1)
sudo cat "$archive" | docker run --rm -i --network none -v "$identity:/run/age-key:ro" --entrypoint age "$image" -d -i /run/age-key | tar -tzf - | grep -Fx database.sql
if docker logs "$name" 2>&1 | grep 'AGE-SECRET-KEY-' >/dev/null; then echo 'Secret leaked into logs' >&2; exit 1; fi
echo 'Automatic backup key generated, exported, challenge-verified, removed and reused after restart.'
