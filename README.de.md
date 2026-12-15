# Passbolt CE AIO für Unraid

**Entwicklungsstand: automatisierte Docker-Funktionstests bestanden; praktische Unraid-/Browser-Tests und Sicherheitsfreigabe stehen noch aus. Keine echten Zugangsdaten hinterlegen.** Dieses inoffizielle Paket erweitert das offizielle Passbolt-CE-Image um eine interne MariaDB. Es ist kein separater DB-Container nötig. Die englische README enthält vollständige Betriebs-, Restore- und Release-Anleitungen.

## Einrichtung nach Veröffentlichung

In Community Applications Passbolt-AIO installieren (nach Freigabe). Endgültige HTTPS-Adresse ohne abschließenden Schrägstrich eintragen, HTTPS-Port wählen, alle drei persistenten Pfade erhalten. Vertrauenswürdiges TLS-Zertifikat und funktionierendes DNS einrichten; bei Reverse Proxy direkten Backendzugriff einschränken und Backend-Zertifikat überprüfen. Das Standardzertifikat des Herstellers ist selbstsigniert.

Optional Admin-E-Mail angeben. Der erste Registrierungslink wird bei leerer Datenbank erzeugt und ausschließlich in der geschützten Datei abgelegt:

~~~bash
docker exec Passbolt-AIO cat /config/secrets/admin-setup.txt
~~~

Link öffnen, Browser-Erweiterung einrichten und Recovery Kit getrennt sichern. Datei anschließend entfernen. SMTP über die Passbolt-Administration konfigurieren und testen. Manuelle Registrierung und Healthcheck:

~~~bash
docker exec -it Passbolt-AIO passbolt-cli register_user -u admin@example.org -f IT -l Admin -r admin
docker exec -it Passbolt-AIO passbolt-cli healthcheck
~~~

## Datensicherung

Appdata unter /mnt/user/appdata/passbolt-aio; separate GPG-/JWT-Mounts beibehalten. Täglicher SQL-Dump plus Serverschlüssel, zusätzlich vor jedem Neustart mit vorhandener Datenbank. Ohne age-Empfänger sind Archive unverschlüsselt; Schlüssel separat verwahren, Archive extern kopieren und Wiederherstellung testen. Manuell: docker exec Passbolt-AIO passbolt-backup. Wiederherstellung ausschließlich in neues leeres Appdata; genaue Schritte in README.md.

## Veröffentlichung und Updates

GitHub Actions prüft täglich das offizielle Image, baut, testet und scannt das exakte Basisimage und den AIO-Kandidaten. Neue oder verschärfte HIGH-/CRITICAL-Befunde, verfügbare Korrekturen und ungeprüfte geerbte CRITICAL-Befunde sperren die Veröffentlichung. Geerbte HIGH-Befunde ohne verfügbaren Fix werden separat dokumentiert. Ein grüner Build bestätigt die Funktionstests und abgeschlossene Sicherheitsanalyse, nicht automatisch die Freigabe. Der Workflow zeigt die Freigabeentscheidung separat an; bei einer Sperre wird kein Image veröffentlicht. Veröffentlichungen sind zunächst deaktiviert. Nach Sicherheits-/Lizenzprüfung und Unraid-Test ENABLE_PUBLICATION=true setzen, vorher geschützte Umgebung release mit erforderlichen Reviewern konfigurieren. Automatisch wird beta bereitgestellt, latest nur über manuellen Workflow-Aufruf und konfigurierte Freigabe. Für Migrationstests vorheriges Stable-Image als unveränderlichen Digest in PREVIOUS_STABLE_IMAGE setzen. GHCR-Paket öffentlich stellen. Danach Repository im offiziellen CA-Portal einreichen: https://ca.unraid.net/submit. Unraid selbst entscheidet über die Freigabe.
