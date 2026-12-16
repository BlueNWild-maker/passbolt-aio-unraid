# Passbolt CE AIO für Unraid

Inoffizielles Passbolt CE mit integrierter MariaDB. Kein separater Datenbankcontainer erforderlich.

Image: `ghcr.io/bluenwild-maker/passbolt-aio-unraid:latest`.

## Installation

~~~sh
mkdir -p /boot/config/plugins/dockerMan/templates-user
curl -fL https://raw.githubusercontent.com/BlueNWild-maker/passbolt-aio-unraid/main/unraid/my-Passbolt-AIO.xml -o /boot/config/plugins/dockerMan/templates-user/my-Passbolt-AIO.xml
~~~

Unraid: Docker → Add Container → Passbolt-AIO. HTTPS-Adresse, vertrauenswürdiges Zertifikat samt Schlüssel, öffentlichen age-Empfänger und persistente Pfade konfigurieren. Standardport 8445. Ab veröffentlichter Version 1.1.1 ist öffentlicher HTTPS-Betrieb zulässig; VPN ist optional. [Sicherheitshinweise](SECURITY.md) zu verbleibenden Risiken beachten. Nur vertrauenswürdiges HTTPS freigeben, Backend isolieren. Für frühere Versionen gelten die bisherigen Hinweise. CA-Listung geplant; bis zur Freigabe manuelle Installation.

Admin-E-Mail im Template eintragen. Registrierungslink abrufen:

~~~sh
docker exec Passbolt-AIO cat /config/secrets/admin-setup.txt
~~~

Recovery Kit separat sichern, Einladungsdatei entfernen und SMTP konfigurieren. Geheimnisse im Template werden auf dem Bootmedium gespeichert.

## Betrieb

Alle drei persistenten Mounts beibehalten. Verschlüsselte Backups täglich und vor Neustarts; age-Privatschlüssel extern verwahren, Archive extern kopieren. Manuell: `docker exec Passbolt-AIO passbolt-backup`. Updates über die Docker-GUI nach Prüfung der [Sicherheitshinweise](SECURITY.md). [Restore-Anleitung](README.md#backup-and-updates) beachten.

MIT-Wrapper; Passbolt AGPL-3.0. [Lizenzhinweise](NOTICE).

## Reverse Proxy (1.1.1)

Erst nach Veröffentlichung von 1.1.1 verwenden. `AIO_TRANSPORT=proxy`, `AIO_TRUSTED_PROXY_IP` auf die feste IPv4-Adresse des Nginx Proxy Managers setzen. Beide Container in ein dediziertes Docker-Netz aufnehmen. Keine Host-Portfreigabe für Passbolt; im NPM HTTP zum Container auf Port 8080 konfigurieren, öffentliches HTTPS mit gültigem Zertifikat erzwingen. Keine TLS-Dateien an Passbolt mounten. HTTPS-URL und age-Empfänger bleiben Pflicht. Standardmodus `direct` bleibt unverändert. Kein unverschlüsseltes Backend über fremde Hosts oder ungeschützte Netze.

## Quellarchiv (1.1.1)

Der öffentliche Registry-Tag `1.1.1-source` enthält archivierte Upstream- und Wrapper-Quellen sowie die Prüfberichte. Das Archiv-Image nicht starten. Nach Veröffentlichung abrufen mit:

```sh
docker pull ghcr.io/bluenwild-maker/passbolt-aio-unraid:1.1.1-source
cid=$(docker create ghcr.io/bluenwild-maker/passbolt-aio-unraid:1.1.1-source /not-executed)
docker cp "$cid:/corresponding-source.tar" .
docker cp "$cid:/release-evidence.tar.gz" .
docker cp "$cid:/SHA256SUMS" .
docker rm "$cid"
```

Der Prüfbericht dokumentiert das fehlende Passbolt-APT-Quellpaket und die separat archivierten passenden Git-Quellen. Eine unabhängige rechtliche Zertifizierung liegt nicht vor. Siehe [NOTICE](NOTICE).
