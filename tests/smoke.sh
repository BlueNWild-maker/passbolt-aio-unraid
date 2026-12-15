#!/bin/bash
set -Eeuo pipefail
image=${1:-passbolt-aio:test}
name="passbolt-aio-test-$$"; restore="$name-restore"; data=$(mktemp -d)
cleanup(){ docker rm -f "$name" "$restore" >/dev/null 2>&1 || true; sudo rm -rf "$data"; }
trap cleanup EXIT
trap 'docker logs "$name" 2>&1 | sed -E "s@(/setup/(install|recover)/)[^[:space:]]+@\1[REDACTED]@g" | tail -100 >&2 || true; docker logs "$restore" 2>&1 | tail -80 >&2 || true' ERR
start(){ local n=$1 path=$2 img=$3; sudo mkdir -p "$path"/{gpg,jwt}; docker run -d --name "$n" --stop-timeout 60 -e APP_FULL_BASE_URL=https://passbolt.test -e AIO_ADMIN_EMAIL=admin@example.test -e AIO_BACKUP_INTERVAL=0 -v "$path:/config" -v "$path/gpg:/etc/passbolt/gpg" -v "$path/jwt:/etc/passbolt/jwt" "$img" >/dev/null; }
healthy(){ local n=$1; for ((i=0;i<180;i++)); do [[ $(docker inspect -f '{{.State.Health.Status}}' "$n") == healthy ]] && return 0; [[ $(docker inspect -f '{{.State.Running}}' "$n") == true ]] || return 1; sleep 3; done; return 1; }
query(){ docker exec "$1" mariadb --no-defaults --protocol=socket --socket=/run/mysqld/mysqld.sock -uroot -Nse "$2"; }
start "$name" "$data/original" "${PREVIOUS_IMAGE:-$image}"
healthy "$name"
for ((i=0;i<90;i++)); do
  if docker exec "$name" test -s /config/secrets/admin-setup.txt; then break; fi; sleep 2
done
docker exec "$name" test -s /config/secrets/admin-setup.txt
[[ $(query "$name" "SELECT COUNT(*) FROM passbolt.users WHERE username='admin@example.test'") == 1 ]]
keyhash=$(docker exec "$name" sha256sum /etc/passbolt/gpg/serverkey.asc)
docker exec "$name" passbolt-backup
docker stop "$name" >/dev/null; docker rm "$name" >/dev/null
start "$name" "$data/original" "$image"; healthy "$name"
[[ $(docker exec "$name" sha256sum /etc/passbolt/gpg/serverkey.asc) == "$keyhash" ]]
[[ $(query "$name" "SELECT COUNT(*) FROM passbolt.users WHERE username='admin@example.test'") == 1 ]]
docker exec "$name" passbolt-backup
docker exec "$name" bash -c 'ip=$(hostname -i | awk "{print \$1}"); ! timeout 2 bash -c "</dev/tcp/$ip/3306" 2>/dev/null'
mkdir -p "$data/restored" "$data/extract"
archive=$(sudo find "$data/original/backups" -name 'passbolt-manual-*.tar.gz' -type f | sort | tail -1)
sudo tar -xzf "$archive" -C "$data/extract"
sudo test -s "$data/extract/database.sql"
sudo test -s "$data/extract/gpg/serverkey_private.asc"
# Generate an ephemeral recovery identity outside the tested container.
# Verify the encrypted backup can be decrypted and restored without storing the private identity in appdata.
(umask 077; docker run --rm --network none --entrypoint age-keygen "$image" > "$data/age-key.txt" 2>/dev/null)
recipient=$(docker run --rm -i --network none --entrypoint age-keygen "$image" -y < "$data/age-key.txt")
docker exec -e AIO_BACKUP_AGE_RECIPIENT="$recipient" "$name" passbolt-backup
encrypted=$(sudo find "$data/original/backups" -name 'passbolt-manual-*.tar.gz.age' -type f | sort | tail -1)
sudo test -s "$encrypted"
if sudo tar -tzf "$encrypted" >/dev/null 2>&1; then echo 'Encrypted archive readable without decryption' >&2; exit 1; fi
mkdir -p "$data/extract-encrypted"
sudo cat "$encrypted" | docker run --rm -i --network none -v "$data/age-key.txt:/run/age-key:ro" --entrypoint age "$image" -d -i /run/age-key | sudo tar -xzf - -C "$data/extract-encrypted"
sudo test -s "$data/extract-encrypted/database.sql"
sudo cmp "$data/extract/gpg/serverkey.asc" "$data/extract-encrypted/gpg/serverkey.asc"
sudo cmp "$data/extract/gpg/serverkey_private.asc" "$data/extract-encrypted/gpg/serverkey_private.asc"
sudo mv "$data/extract-encrypted/database.sql" "$data/restored/restore.sql"
sudo mv "$data/extract-encrypted/gpg" "$data/extract-encrypted/jwt" "$data/restored/"
start "$restore" "$data/restored" "$image"; healthy "$restore"
[[ $(query "$restore" "SELECT COUNT(*) FROM passbolt.users WHERE username='admin@example.test'") == 1 ]]
[[ $(docker exec "$restore" sha256sum /etc/passbolt/gpg/serverkey.asc) == "$keyhash" ]]
echo 'Smoke test passed (initialization, registration, replacement, plain and encrypted backup, encrypted restore, DB isolation).'
