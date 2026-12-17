# Passbolt-AIO – Einrichtung und Wiederherstellung

Inoffizielles Passbolt CE mit integrierter MariaDB, automatischen verschlüsselten Backups und direkter Installation über Unraid Community Applications. Kein separater Datenbankcontainer oder Docker Compose erforderlich. AMD64 (x86-64).

**Community Applications** · **Version 1.2.0** · `ghcr.io/bluenwild-maker/passbolt-aio-unraid:latest`

[Schnellstart](README.de.md) · [English](INSTALLATION.md) · [Sicherheit](SECURITY.md) · [Lizenzen und Quellen](NOTICE) · [Support](https://github.com/BlueNWild-maker/passbolt-aio-unraid/issues)

## Installation

### Community Applications (empfohlen)

1. In Unraid den Tab **Apps** öffnen.
2. Nach **Passbolt-AIO** suchen (BlueN.Wild's Repository).
3. Auf **Install** klicken und das Template wie nachfolgend beschrieben konfigurieren.

Falls die App nicht angezeigt wird, Community Applications aktualisieren.

<details>
<summary>Alternative: manuelle Template-Installation</summary>

Im Unraid-Terminal ausführen:

```sh
mkdir -p /boot/config/plugins/dockerMan/templates-user
curl -fL https://raw.githubusercontent.com/BlueNWild-maker/passbolt-aio-unraid/main/unraid/my-Passbolt-AIO.xml -o /boot/config/plugins/dockerMan/templates-user/my-Passbolt-AIO.xml
```

Unter **Docker → Add Container → Passbolt-AIO** das Template auswählen.

</details>

### Konfiguration

Dediziertes Docker-Netzwerk des Reverse Proxys auswählen, endgültige HTTPS-Adresse (ohne abschließenden Schrägstrich), Admin-E-Mail und feste IPv4 des Proxys eintragen. Appdata-Standardpfade beibehalten. Weitere Einstellungen unter Advanced View. MariaDB und die Unraid-Verwaltungsoberfläche nicht öffentlich freigeben. Öffentlicher HTTPS-Betrieb wird unterstützt; VPN ist optional. Vor dem Betrieb SECURITY.md beachten.

### Verschlüsselte Backups – automatisch

Bei Neuinstallationen **Backup age Recipient** leer lassen. Der Container erzeugt das Schlüsselpaar und schützt den temporären privaten Wiederherstellungsschlüssel in einem nur für root zugänglichen Appdata-Verzeichnis. Auf einem separaten vertrauenswürdigen Rechner über authentifiziertes SSH mit geprüftem Hostschlüssel exportieren (YOUR_UNRAID_IP ersetzen; neuen Dateinamen wählen, keine vorhandenen Schlüssel überschreiben):

```sh
umask 077
set -o noclobber
ssh root@YOUR_UNRAID_IP 'docker exec Passbolt-AIO passbolt-backup-key export' > passbolt-backup.key
```

[age](https://github.com/FiloSottile/age) auf diesem Rechner installieren. Nach einer separaten sicheren Kopie des Schlüssels die gesicherte Identität durch Entschlüsseln der Prüfaufgabe bestätigen:

```sh
ssh root@YOUR_UNRAID_IP 'docker exec Passbolt-AIO passbolt-backup-key challenge' | age -d -i passbolt-backup.key | ssh root@YOUR_UNRAID_IP 'docker exec -i Passbolt-AIO passbolt-backup-key confirm'
```

Erst nach erfolgreichem Nachweis entfernt der Container seine temporäre private Kopie. Datei sicher außerhalb des Servers verwahren und separat sichern. Status: `docker exec Passbolt-AIO passbolt-backup-key status`. Alternativ kann ein Serveradministrator den Schlüssel über eine private lokale Konsole abrufen. Niemals veröffentlichen oder in Docker-Logs ausgeben. Das Löschen einer Datei garantiert auf SSDs oder bei Snapshots keine sichere physische Löschung; temporäre private Schlüssel aus gewöhnlichen Appdata-Snapshots ausschließen und vorhandene Kopien vertraulich behandeln.

Erweitert: Eigenen öffentlichen age1-Empfänger eintragen; dann wird kein privater Schlüssel erzeugt. Bestehende Installationen behalten ihren Empfänger. Wiederherstellung in neuem Appdata mit ursprünglichem öffentlichen Schlüssel (`age-keygen -y passbolt-backup.key`). Ein gespeicherter Empfänger wird nicht unbemerkt gewechselt. Fehlt der gespeicherte Zustand, den ursprünglichen öffentlichen Empfänger angeben. Bei älteren Installationen ohne gespeicherten Empfänger muss dieser vor dem Start eingetragen sein.

### HTTPS – Reverse Proxy (empfohlener Standard)

- `AIO_TRANSPORT=proxy` setzen und unter `AIO_TRUSTED_PROXY_IP` die feste IPv4-Adresse des Reverse Proxys im dedizierten Docker-Netz eintragen.
- Beide Container in dieses Netzwerk aufnehmen. Host-Port- und TLS-Datei-Mappings von Passbolt entfernen.
- Im Reverse Proxy (z. B. Nginx Proxy Manager) HTTP zum Passbolt-Containernamen bzw. dessen IP auf Port 8080 konfigurieren. Dort vertrauenswürdiges HTTPS erzwingen und die endgültige HTTPS-Adresse in Passbolt hinterlegen.
- Den internen HTTP-Port nicht öffentlich freigeben und nicht über ungeschützte Netze oder fremde Hosts verwenden. Nur die konfigurierte Proxy-IP ist zugelassen.

### HTTPS – Direktbetrieb (erweitert)

In Advanced View `AIO_TRANSPORT=direct` setzen. Port-Mapping für Container-TCP 443 (Host-Port z. B. 8445) und zwei schreibgeschützte Path-Mappings ergänzen: vertrauenswürdige Zertifikatskette (PEM) nach `/etc/ssl/certs/certificate.crt` und passenden privaten TLS-Schlüssel (PEM) nach `/etc/ssl/certs/certificate.key`. Exakte Browser-HTTPS-Adresse einschließlich abweichender Ports verwenden und Zertifikate extern erneuern.

### Erstanmeldung

Sobald der Container bereit (healthy) ist, den privaten Registrierungslink im Unraid-Terminal abrufen (falls die Datei noch fehlt, nach Abschluss der Initialisierung erneut prüfen):

```sh
docker exec Passbolt-AIO cat /config/secrets/admin-setup.txt
docker exec -it Passbolt-AIO passbolt-cli healthcheck
```

Registrierung abschließen, persönliches Recovery Kit separat sichern, Einladungsdatei anschließend entfernen und SMTP in Passbolt konfigurieren. Geheimnisse im Unraid-Template werden auf dem Bootmedium gespeichert.

## Erweiterte Einstellungen

Die vorkonfigurierten Appdata-, GPG- und JWT-Mounts sind erforderlich. Bei Änderung des Appdata-Pfads auch die Host-Pfade für GPG und JWT anpassen. Bei normalen Installationen nicht ändern. SMTP-Felder sind optional; die Einrichtung in Passbolt ist vorzuziehen. Vor- und Nachname des Administrators gelten nur für die Erstanmeldung. TZ kann auf eine IANA-Zeitzone gesetzt werden (Standard Etc/UTC). Backup-Verschlüsselung aktiviert lassen.

## Backups und Updates

Bei Updates von 1.1.1 den bisherigen Betriebsmodus, die Mounts und den ursprünglichen öffentlichen age-Empfänger beibehalten. Neue Template-Standardwerte gelten für Neuinstallationen. Vorher sichern.

Alle drei persistenten Mounts schützen und bei Updates beibehalten: `/config`, `/etc/passbolt/gpg`, `/etc/passbolt/jwt`. Standard-Appdata: `/mnt/user/appdata/passbolt-aio`.

Backups werden mit dem age-Empfänger verschlüsselt, standardmäßig täglich und vor dem Start mit einer vorhandenen Datenbank erstellt. Archive aus `/config/backups` extern sichern. Tägliche Archive werden standardmäßig 30 Tage aufbewahrt; manuelle und Vorstart-Archive separat kontrollieren. Manuelles Backup:

```sh
docker exec Passbolt-AIO passbolt-backup
```

Updates über die Unraid-Docker-GUI nach Prüfung der [Sicherheitshinweise](SECURITY.md) installieren. Vorher sichern; eine bereits migrierte Datenbank niemals direkt auf eine ältere Version zurücksetzen.

## Wiederherstellung

Alten Container stoppen und dessen Appdata unverändert sichern. Ein neues, leeres Appdata-Verzeichnis, ein kompatibles Image (vorzugsweise den ursprünglichen Digest), die ursprüngliche URL und vertrauenswürdiges HTTPS verwenden.

Ein bekanntes, vertrauenswürdiges Backup auf einem sicheren Rechner als root in ein neues privates Verzeichnis entschlüsseln (keine fremden Archive entpacken). In Bash die Fehlererkennung für Pipelines aktivieren:

```sh
set -o pipefail
umask 077
mkdir -m 0700 /private/extract
age -d -i /secure/offline/passbolt-backup.key archive.tar.gz.age | tar -xz -C /private/extract
```

`gpg/` und `jwt/` in das neue Appdata-Verzeichnis kopieren, `database.sql` dort als `restore.sql` ablegen. Alle drei Mounts auf die neuen Pfade umstellen, ursprünglichen öffentlichen age-Empfänger eintragen und Container starten. Der Import ist nur in eine leere Datenbank möglich. Externe Einstellungen bei Bedarf erneut konfigurieren. Healthcheck, Anmeldung und wiederhergestellte Einträge prüfen; danach `restore.sql.imported` und entschlüsselte temporäre Dateien sicher entfernen. Persönliche Recovery Kits und Unraid-Template separat sichern. Wiederherstellung testen, bevor man sich auf Backups verlässt.

## Quellen und Lizenz

MIT-Wrapper; Passbolt AGPL-3.0 und weitere Komponentenlizenzen. Kein offizielles Produkt von Passbolt SA. [Quellenarchiv und Lizenzhinweise](NOTICE).
