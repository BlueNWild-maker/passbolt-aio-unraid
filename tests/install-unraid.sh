#!/bin/bash
# SPDX-License-Identifier: MIT
# Interactive installer for the exact native-test artifact of run 49556915135.
set -Eeuo pipefail
umask 077
die(){ printf 'Fehler: %s\n' "$*" >&2; exit 1; }
[[ $(id -u) == 0 && -e /etc/unraid-version ]] || die 'Im Unraid-Root-Terminal ausführen.'
for tool in docker openssl unzip sha256sum realpath mktemp; do command -v "$tool" >/dev/null || die "Fehlendes Programm: $tool"; done
docker info >/dev/null || die 'Docker-Dienst ist nicht gestartet.'
[[ ! -e /mnt/user/appdata/passbolt-aio-native-test && ! -L /mnt/user/appdata/passbolt-aio-native-test ]] || die 'Test-Appdata existieren bereits. Keine Daten werden überschrieben.'
if docker container inspect Passbolt-AIO-Native-Test >/dev/null 2>&1 || docker network inspect passbolt-aio-native-test-internal >/dev/null 2>&1; then
  die 'Testcontainer oder Testnetz existiert bereits.'
fi
zip=${1:-}
if [[ -z $zip ]]; then read -erp 'Pfad zur heruntergeladenen ZIP-Datei: ' zip; fi
zip=$(realpath -- "$zip")
[[ -f $zip ]] || die 'ZIP-Datei nicht gefunden.'
expected=8a9df0c0bca062842b3be900a1a4fcd0f1cf6946d061840d2c1c71e351f732c9
actual=$(sha256sum -- "$zip"); actual=${actual%% *}
[[ $actual == "$expected" ]] || die 'ZIP-Prüfsumme stimmt nicht mit dem freigegebenen GitHub-Testartefakt überein.'
work=$(mktemp -d "$(dirname "$zip")/.passbolt-test.XXXXXXXX")
tls=
cleanup(){ rm -rf -- "$work"; if [[ -n $tls ]]; then rm -rf -- "$tls"; fi; }
trap cleanup EXIT
unzip -q "$zip" -d "$work"
(cd "$work"; sha256sum -c SHA256SUMS)
[[ $(<"$work/native-test-eligible.txt") == true && $(<"$work/source-commit.txt") == 955721439f2c4581c6923e161aa65491bc94ed10 ]] || die 'Kein freigegebenes natives Testartefakt dieses Builds.'
image=$(<"$work/image-id.txt")
[[ $image =~ ^sha256:[0-9a-f]{64}$ ]] || die 'Ungültige Image-ID.'
printf '\nNur Testdaten. Kein Internetzugriff, kein öffentliches Port-Mapping, kein produktiver Einsatz.\n'
read -rp 'Unraid-IP oder SSH-Hostname (für die angezeigten Client-Befehle): ' server
[[ $server =~ ^[A-Za-z0-9][A-Za-z0-9.-]*$ ]] || die 'Ungültige IPv4-Adresse oder Hostname.'
read -rp 'TLS: eigenes gültiges Testzertifikat vorhanden? [j/N]: ' custom
ca=
if [[ $custom =~ ^[jJyY]$ ]]; then
  read -rp 'DNS-Name des Testzertifikats: ' host
  read -erp 'Geschützter Pfad zur Fullchain-PEM: ' cert
  read -erp 'Geschützter Pfad zum Private-Key-PEM: ' key
  cert=$(realpath -- "$cert"); key=$(realpath -- "$key")
else
  host=passbolt-test.test
  tls=$(mktemp -d /dev/shm/passbolt-test-tls.XXXXXXXX)
  ca="$tls/ca.crt"; cert="$tls/server.crt"; key="$tls/server.key"
  openssl req -x509 -newkey rsa:3072 -nodes -days 7 -sha256 \
    -subj '/CN=Passbolt temporary test CA' \
    -addext 'basicConstraints=critical,CA:TRUE,pathlen:0' \
    -addext 'keyUsage=critical,keyCertSign,cRLSign' \
    -keyout "$tls/ca.key" -out "$ca" >/dev/null 2>&1
  openssl req -new -newkey rsa:3072 -nodes -sha256 -subj "/CN=$host" \
    -keyout "$key" -out "$tls/server.csr" >/dev/null 2>&1
  printf '%s\n' 'basicConstraints=critical,CA:FALSE' 'keyUsage=critical,digitalSignature,keyEncipherment' \
    'extendedKeyUsage=serverAuth' "subjectAltName=DNS:$host" > "$tls/server.ext"
  openssl x509 -req -in "$tls/server.csr" -CA "$ca" -CAkey "$tls/ca.key" \
    -CAcreateserial -days 7 -sha256 -extfile "$tls/server.ext" -out "$cert"
  openssl verify -CAfile "$ca" -purpose sslserver -verify_hostname "$host" "$cert"
  rm -f -- "$tls/ca.key" "$tls/server.csr" "$tls/server.ext" "$tls/ca.srl"
fi
read -rp 'Vorhandener öffentlicher age-Empfänger (age1...), Enter falls noch keiner: ' recipient
if [[ -z $recipient ]]; then
  docker load -i "$work/passbolt-aio.tar.gz"
  docker image inspect "$image" >/dev/null
  printf '\nErzeuge den Recovery-Schlüssel einmal auf deinem Windows-PC (PowerShell):\n\n'
  printf 'ssh root@%s "docker run --rm --pull never --network none --entrypoint age-keygen %s" | Set-Content -Encoding ascii "$env:USERPROFILE\\passbolt-test-age-key.txt"\n\n' "$server" "$image"
  printf 'Die private age-Identität wird dadurch auf dem PC gespeichert, nicht auf Unraid.\n'
  printf 'Sichere die Datei separat. Kopiere nur die angezeigte Public key: age1... hierher.\n'
  read -rp 'Öffentlicher age-Empfänger: ' recipient
fi
[[ $recipient =~ ^age1[0-9a-z]+$ ]] || die 'Kein gültiger öffentlicher age-Empfänger.'
if [[ -n $ca ]]; then
  # Scope the extra trust anchor to this one child process, never the system trust store.
  SSL_CERT_FILE="$ca" bash "$work/unraid-native-test.sh" "$work" "$host" "$cert" "$key" "$recipient"
  install -m 0644 "$ca" /mnt/user/appdata/passbolt-aio-native-test/tls/test-ca.crt
  printf '\nAuf dem Windows-PC einmal die ÖFFENTLICHE Test-CA herunterladen:\n'
  printf 'scp root@%s:/mnt/user/appdata/passbolt-aio-native-test/tls/test-ca.crt "$env:USERPROFILE\\passbolt-test-ca.crt"\n' "$server"
  printf 'Diese CA NUR in einem separaten Firefox-Testprofil importieren (Zertifikate > Zertifizierungsstellen).\n'
  printf 'Die CA ist 7 Tage gültig. Nicht in den produktiven Browser oder Windows-Zertifikatsspeicher importieren.\n'
else
  bash "$work/unraid-native-test.sh" "$work" "$host" "$cert" "$key" "$recipient"
fi
ip=$(docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' Passbolt-AIO-Native-Test)
[[ -n $ip ]] || die 'Keine interne Container-IP.'
printf '\nContainer: Passbolt-AIO-Native-Test (normale Unraid-Docker-Übersicht)\n'
printf 'Windows-Hosts-Datei (als Administrator): 127.0.0.1 %s\n' "$host"
printf 'PowerShell: ssh -N -o ExitOnForwardFailure=yes -L 127.0.0.1:443:%s:443 root@%s\n' "$ip" "$server"
printf 'Browser: https://%s\n' "$host"
printf 'Registrierungslink nach erfolgreichem Start: docker exec Passbolt-AIO-Native-Test cat /config/secrets/admin-setup.txt\n'
if [[ -n $ca ]]; then
  printf 'HTTPS-Prüfung: curl --noproxy "*" --cacert /mnt/user/appdata/passbolt-aio-native-test/tls/test-ca.crt --resolve %s:443:%s https://%s/healthcheck/status.json\n' "$host" "$ip" "$host"
fi
printf 'Nur fiktive Zugangsdaten. Keine Zertifikatsausnahme verwenden. Keine öffentliche Freigabe.\n'
