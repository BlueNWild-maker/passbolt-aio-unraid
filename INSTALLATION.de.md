# Passbolt-AIO – Einrichtung und Wiederherstellung

Inoffizielles Passbolt CE mit integrierter MariaDB, automatischen verschlüsselten Backups und direkter Installation über Unraid Community Applications. Kein separater Datenbankcontainer oder Docker Compose erforderlich. AMD64 (x86-64).

**Community Applications** · **Version 1.3.2** · `ghcr.io/bluenwild-maker/passbolt-aio-unraid:latest`

[Schnellstart](README.de.md) · [English](INSTALLATION.md) · [Sicherheit](SECURITY.md) · [Lizenzen und Quellen](NOTICE) · [Support](https://github.com/BlueNWild-maker/passbolt-aio-unraid/issues)

## Installation über Community Applications

Voraussetzungen: Unraid auf x86-64, ein eingerichteter Reverse Proxy mit vertrauenswürdigem HTTPS. Der Reverse Proxy stellt die sichere Adresse bereit, unter der du Passbolt im Browser öffnest. Falls noch keiner eingerichtet ist, wende dich an den Netzwerkadministrator oder nutze den erweiterten HTTPS-Direktbetrieb unten.

Unter **Apps** nach **Passbolt-AIO** suchen und **Install** wählen.

### Drei Einstellungen

| Feld | Was muss ich eingeben? |
| --- | --- |
| Application URL | Die sichere Adresse von Passbolt, z. B. https://vault.example.org (ohne Schrägstrich am Ende). |
| Initial Admin Email | Deine E-Mail-Adresse für das erste Administratorkonto. |

| Unraid LAN IP | Die lokale IP, mit der du Unraid normalerweise öffnest, z. B. 192.168.1.10. |

### Zwei Ports

| Feld | Zweck |
| --- | --- |
| Passbolt Web Port | HTTP auf Container-Port 8080. Host-Port standardmäßig 8080; bei Konflikt freien Port wählen, z. B. 18080. |
| Local Setup Port | Temporärer HTTPS-Assistent. Host- und Container-Port 8446 beibehalten. |

Im Nginx Proxy Manager: Scheme **http**, Forward Hostname/IP **Unraid-IP**, Forward Port **gewählter Host-Web-Port** (Standard 8080). Vertrauenswürdiges HTTPS für die Application URL aktivieren. Im Standardmodus sind keine feste Docker-IP und kein Clientzertifikat erforderlich. HTTP-Backend per Host-/Netzwerk-Firewall (IPv4 und IPv6) auf Proxy bzw. vertrauenswürdiges Netz beschränken; Ports 8080 und 8446 niemals aus dem Internet weiterleiten. Backend-Verkehr ist unverschlüsselt; direkter Zugriff kann den Reverse Proxy umgehen.

Der **WebUI**-Button nutzt den gemappten Web-Port für diese Weiterleitung. Im Standardmodus ist der direkte HTTP-Zugriff durch Netzwerkregeln zu beschränken.

### Einrichtungsseite öffnen

1. Auf **Apply** klicken. Im Docker-Tab auf das Passbolt-AIO-Symbol klicken und **Logs** wählen.
2. Sobald der hervorgehobene **LOCAL SETUP**-Link erscheint, den vollständigen Link auf einem Gerät mit denselben ersten drei IP-Adressblöcken wie Unraid öffnen. Link geheim halten: Er ermöglicht 30 Minuten lang Zugriff auf den Backup-Schlüssel.
3. [Temporäres Zertifikat prüfen](#setup-zertifikat-prüfen). Auf **Download recovery key** klicken. Datei außerhalb von Unraid sicher speichern und eine zweite sichere Kopie anlegen. Bestätigung anhaken und fortfahren. Bei eigenem öffentlichen Backup-Schlüssel entfällt der Download.
4. Nach Bestätigung wird die temporäre Schlüsseldatei entfernt und der Setup-Dienst beendet. Passbolt-Registrierung abschließen und persönliches Recovery Kit sichern. Der Haken kann den Speicherort der Datei nicht überprüfen.
5. **Vor dem ersten Abmelden** in der Passbolt-Weboberfläche **Administration → Email server** öffnen. SMTP einrichten, eine Testmail senden, den Empfang prüfen und die Einstellungen **speichern**. Kontowiederherstellung und Einladungen benötigen funktionierenden Mailversand.

**Zwei verschiedene Schlüssel:** Der Backup-Schlüssel entschlüsselt Server-Backups. Das persönliche Passbolt-Recovery-Kit stellt den Kontozugriff wieder her. Beide sicher verwahren und nicht weitergeben. Das Löschen der Datei garantiert keine physische Löschung auf SSDs oder in Snapshots; vorhandene Kopien des temporären Schlüssels schützen.

### Setup-Zertifikat prüfen

Die temporäre Einrichtungsseite verwendet ein eigenes, selbstsigniertes HTTPS-Zertifikat. Deshalb kann der Browser eine Warnung anzeigen. In den Zertifikatsinformationen des Browsers den SHA-256-Fingerabdruck (eindeutiges Erkennungsmerkmal des Zertifikats) mit dem Fingerabdruck im privaten Docker-Log vergleichen. Nur bei exakter Übereinstimmung akzeptieren. Kann der Browser den Fingerabdruck nicht vorab anzeigen oder stimmt er nicht überein, abbrechen und die manuelle Einrichtung unten nutzen. Keine ungeprüfte Zertifikatswarnung ignorieren.

### Wenn etwas nicht funktioniert

| Problem | Lösung |
| --- | --- |
| 502 Bad Gateway | Im Proxy HTTP und aktuelle Container-IP bzw. Namen mit Port 8080 prüfen, nicht 8446. Bei Unraid-IP gemappten Host-Port nutzen. Im strikten Modus zusätzlich gemeinsames Netz und vertrauenswürdige Proxy-IP prüfen. |
| HTTP 500 im Log | Vorherige Anwendungsfehler und SMTP-Einstellungen prüfen. Die generische HTML-Seite wird kompakt dargestellt; die Ursache ist damit nicht automatisch behoben. |
| Kein LOCAL SETUP-Link | Start abwarten; E-Mail, lokale IP und Log prüfen. |
| Link abgelaufen | Vor Abschluss der Admin-Registrierung neu starten; neuen Link und neues Zertifikat verwenden. |
| Seite nicht erreichbar | Port 8446, LAN-Firewall und lokalen IP-Adressbereich prüfen. Bekannte Proxy-/Gateway-IP-Adressen werden abgewiesen. NAT/Routing kann die sichtbare Quell-IP ändern. |
| Port belegt oder besonderes Netzwerk | Manuelle Einrichtung unten nutzen. Das Standardmapping setzt ein gemeinsames Bridge-Netz voraus, nicht macvlan/ipvlan. |
| Admin bereits registriert | Normale Application URL verwenden. Bei noch offenem Backup-Schlüssel den manuellen Export nutzen. |

Setup-Port nach der Registrierung bei Bedarf entfernen. Log-Link, Einladung und Schlüssel nie weitergeben. MariaDB und Unraid-Verwaltungsoberfläche nicht öffentlich freigeben.

<details>
<summary>Erweitert: Unraid-Template manuell installieren</summary>

```sh
mkdir -p /boot/config/plugins/dockerMan/templates-user
curl -fL https://raw.githubusercontent.com/BlueNWild-maker/passbolt-aio-unraid/main/unraid/my-Passbolt-AIO.xml -o /boot/config/plugins/dockerMan/templates-user/my-Passbolt-AIO.xml
```

Unter **Docker → Add Container → Passbolt-AIO** auswählen.

</details>

### Manueller Backup-Schlüsselexport

Bei normalen Neuinstallationen den Assistenten oben nutzen. Der folgende manuelle Export mit Entschlüsselungsnachweis bleibt als Alternative für erfahrene Nutzer oder nicht sicher erreichbare lokale Netze.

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

Bei diesem manuellen Verfahren entfernt der Container die temporäre private Kopie erst nach erfolgreichem Nachweis. Datei sicher außerhalb des Servers verwahren und separat sichern. Status: `docker exec Passbolt-AIO passbolt-backup-key status`. Alternativ kann ein Serveradministrator den Schlüssel über eine private lokale Konsole abrufen. Niemals veröffentlichen oder in Docker-Logs ausgeben. Das Löschen einer Datei garantiert auf SSDs oder bei Snapshots keine sichere physische Löschung; temporäre private Schlüssel aus gewöhnlichen Appdata-Snapshots ausschließen und vorhandene Kopien vertraulich behandeln.

Erweitert: Eigenen öffentlichen age1-Empfänger eintragen; dann wird kein privater Schlüssel erzeugt. Bestehende Installationen behalten ihren Empfänger. Wiederherstellung in neuem Appdata mit ursprünglichem öffentlichen Schlüssel (`age-keygen -y passbolt-backup.key`). Ein gespeicherter Empfänger wird nicht unbemerkt gewechselt. Fehlt der gespeicherte Zustand, den ursprünglichen öffentlichen Empfänger angeben. Bei älteren Installationen ohne gespeicherten Empfänger muss dieser vor dem Start eingetragen sein.

### Erweitert: strikte Reverse-Proxy-Einstellungen (optional)

- `AIO_TRANSPORT=proxy` setzen und unter `AIO_TRUSTED_PROXY_IP` die feste IPv4-Adresse des Reverse Proxys im dedizierten Docker-Netz eintragen.
- Beide Container in dieses Netzwerk aufnehmen. Das Web-Port-Mapping (Host-Port → Container-Port 8080) für Unraid-IP/WebUI beibehalten; keine TLS-Datei-Mappings im Proxy-Modus. Bei direkter Container-Adressierung ist das Host-Mapping optional, ohne Mapping funktioniert die lokale WebUI-Verknüpfung nicht.
- Im Reverse Proxy (z. B. Nginx Proxy Manager) HTTP zum Passbolt-Containernamen bzw. dessen IP auf Port 8080 konfigurieren. Dort vertrauenswürdiges HTTPS erzwingen und die endgültige HTTPS-Adresse in Passbolt hinterlegen.
- Den internen HTTP-Port nicht öffentlich freigeben und nicht über ungeschützte Netze oder fremde Hosts verwenden. Nur die konfigurierte Proxy-IP ist zugelassen.

### Erweitert: HTTPS-Direktbetrieb

In Advanced View `AIO_TRANSPORT=direct` setzen, HTTP-Web-Port-Mapping entfernen und WebUI auf die endgültige HTTPS-Adresse setzen. Port-Mapping für Container-TCP 443 (Host-Port z. B. 8445) und zwei schreibgeschützte Path-Mappings ergänzen: vertrauenswürdige Zertifikatskette (PEM) nach `/etc/ssl/certs/certificate.crt` und passenden privaten TLS-Schlüssel (PEM) nach `/etc/ssl/certs/certificate.key`. Exakte Browser-HTTPS-Adresse einschließlich abweichender Ports verwenden und Zertifikate extern erneuern.

### Manuelle Erstanmeldung und Schlüsselsicherung

Unraid LAN IP leer lassen und Port-Mapping 8446 entfernen, um den Assistenten zu deaktivieren. Den [manuellen Backup-Schlüsselexport](#manueller-backup-schlüsselexport) oben nutzen. Sobald der Container bereit (healthy) ist, den privaten Registrierungslink im Unraid-Terminal abrufen (falls die Datei noch fehlt, nach Abschluss der Initialisierung erneut prüfen):

```sh
docker exec Passbolt-AIO cat /config/secrets/admin-setup.txt
docker exec -it Passbolt-AIO passbolt-cli healthcheck
```

Registrierung abschließen, persönliches Recovery Kit separat sichern, Einladungsdatei anschließend entfernen und SMTP in Passbolt konfigurieren. Geheimnisse im Unraid-Template werden auf dem Bootmedium gespeichert.

## Erweiterte Einstellungen

Die vorkonfigurierten Appdata-, GPG- und JWT-Mounts sind erforderlich. Bei Änderung des Appdata-Pfads auch die Host-Pfade für GPG und JWT anpassen. Bei normalen Installationen nicht ändern. SMTP-Felder sind optional; die Einrichtung in Passbolt ist vorzuziehen. Vor- und Nachname des Administrators gelten nur für die Erstanmeldung. TZ kann auf eine IANA-Zeitzone gesetzt werden (Standard Etc/UTC). Backup-Verschlüsselung aktiviert lassen.

**Alternative für Administratoren ohne Webzugriff**

Falls du dich nicht anmelden kannst, nutze die erweiterten SMTP-Felder in Unraid. Wenn SMTP in Passbolt eingerichtet ist, kannst du diese Felder überspringen. Verwende die von deinem E-Mail-Anbieter vorgeschriebene Kombination. Beide Beispiele verschlüsseln die SMTP-Verbindung; bei implizitem TLS ist kein zusätzlicher STARTTLS-Befehl erforderlich.

| Verschlüsselung beim Anbieter | SMTP Host | SMTP Port | SMTP STARTTLS |
| --- | --- | --- | --- |
| STARTTLS | `smtp.example.com` | `587` | `true` |
| SSL/TLS (SMTPS) | `ssl://smtp.example.com` | `465` | `0` (Null) |

Trage den tatsächlichen Hostnamen, die Zugangsdaten und die zugelassene Absenderadresse deines Anbieters ein. Bei SSL/TLS das Präfix `ssl://` verwenden und SMTP STARTTLS ausdrücklich auf `0` setzen. Ein leeres Feld kann den Unraid-Standardwert `true` wiederherstellen. Sende nach dem Übernehmen eine Testmail mit `docker exec Passbolt-AIO passbolt-cli send_test_email --recipient=du@example.com` (Adresse ersetzen). Bereits in Passbolt gespeicherte SMTP-Einstellungen können Vorrang vor den Container-Variablen haben. Siehe die [offizielle SMTP-Fehlerbehebung](https://www.passbolt.com/docs/hosting/email/troubleshooting/).

## Backups und Updates

Bei Updates bestehender Installationen den bisherigen Betriebsmodus, die Mounts und den ursprünglichen öffentlichen age-Empfänger beibehalten. Neue Template-Standardwerte gelten für Neuinstallationen. Bei bestehenden Proxy-Installationen in Docker → Passbolt-AIO → Edit prüfen, ob der Port 8080 vorhanden ist; falls nicht, Add another Path, Port, Variable, Label or Device → Port, Container Port 8080, Host Port 8080 (oder frei), TCP. Bei Bedarf WebUI in Advanced View auf `http://[IP]:[PORT:8080]/aio-webui` setzen. Vorher sichern.

Alle drei persistenten Mounts schützen und bei Updates beibehalten: `/config`, `/etc/passbolt/gpg`, `/etc/passbolt/jwt`. Standard-Appdata: `/mnt/user/appdata/passbolt-aio`.

Backups werden mit dem age-Empfänger verschlüsselt, standardmäßig täglich und vor dem Start mit einer vorhandenen Datenbank erstellt. Archive aus `/config/backups` (Unraid-Standardpfad: `/mnt/user/appdata/passbolt-aio/backups`) auf einen separaten Speicher kopieren. Tägliche Archive werden standardmäßig 30 Tage aufbewahrt; manuelle und Vorstart-Archive separat kontrollieren. Manuelles Backup:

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


### Wechsel vom bisherigen strikten Modus

Bei bestehenden Installationen bleibt `AIO_TRANSPORT=proxy` strikt. Nach Backup bewusst auf `proxy-standard` umstellen und die Trusted Proxy IPv4 leeren, wenn der HTTP-Backend-Port im vertrauenswürdigen Netz geschützt ist. Keine Daten oder Schlüssel löschen. Danach Proxy auf Unraid-IP und Host-Port umstellen. Der lokale HTTPS-Setup-Assistent bleibt unverändert.
