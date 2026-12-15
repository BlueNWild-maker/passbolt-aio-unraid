# Passbolt AIO – nativer Unraid-Testkandidat

**Nur Testdaten. Kein produktiver Einsatz und keine öffentliche Freigabe.**

Dieses Paket enthält genau das Docker-Image aus dem zugehörigen GitHub-Actions-Lauf, die Prüfsummen, beide vollständigen Trivy-Berichte, die Patch-Provenienz und das Installationsskript. Der native Testkandidat wird erst erzeugt, wenn die signierte Patch-Quelle, Bibliotheks-/ABI-Prüfungen, vollständige Sicherheitsanalyse, verschlüsselter Restore und der eingeschränkte native Docker-Funktionstest erfolgreich waren. Der Debian-Scanner kann den lokal rückportierten libxml2-Fix weiterhin als CVE-2026-6653 melden. Die unveränderte Produktionsfreigabe bleibt davon getrennt.

## Voraussetzungen
- Unraid amd64 mit laufendem normalem Docker-Dienst.
- Ein dedizierter Testhostname, z. B. passbolt-test.example.org, und ein dafür gültiges TLS-Zertifikat mit vollständiger Zertifikatskette und passendem Schlüssel. Keine produktiven Zertifikate wiederverwenden.
- Eine age-Empfängeradresse (age1...). Die private age-Recovery-Identität bleibt auf einem anderen, gesicherten Gerät.
- Bereits vorhandener SSH-Zugang zum Unraid-Server, falls der Browser auf einem anderen Gerät läuft. Keine neue öffentliche Portfreigabe.

## Installation
1. In GitHub Actions den erfolgreich abgeschlossenen Run mit dem Artefakt **passbolt-aio-native-test** öffnen. Prüfen, dass es wirklich zum Repository BlueNWild-maker/passbolt-aio-unraid und diesem Run gehört. ZIP herunterladen, nach Unraid übertragen und in ein eigenes nicht öffentlich freigegebenes Verzeichnis entpacken.
2. Im Unraid-Terminal in dieses Verzeichnis wechseln und ausführen (Beispielwerte ersetzen):

~~~bash
sha256sum -c SHA256SUMS
bash unraid-native-test.sh "$PWD" passbolt-test.example.org \
  /sicherer/pfad/test-fullchain.pem /sicherer/pfad/test-privkey.pem \
  age1DEIN_OEFFENTLICHER_RECIPIENT
~~~

Das Skript lädt das geprüfte Image, verifiziert dessen ID, Quell- und Commitlabels, prüft das Zertifikat und den Backup-Empfänger, erzeugt ein separates internes Netzwerk und startet den Container **Passbolt-AIO-Native-Test**. Dieser erscheint ganz normal in der Unraid-Docker-Übersicht. Es gibt keine veröffentlichten Ports, kein Host-Netzwerk, keinen Docker-Socket und keinen Privileged Mode. Der Container kann über die Docker-Übersicht gestoppt und gestartet werden; dieses lokale Testimage hat bewusst keine Registry-Updatefunktion. Die Appdata sind getrennt und werden niemals automatisch überschrieben.

3. Den vom Skript ausgegebenen SSH-Tunnel auf dem Test-PC öffnen. Den Testhostname in der lokalen hosts-Datei auf 127.0.0.1 setzen und über ein separates Browserprofil mit Passbolt-Erweiterung aufrufen. Zertifikatsprüfung nicht abschalten. Der Tunnel nutzt einen freien lokalen Port 443 und bindet nur an die Loopback-Adresse.
4. Registrierungslink im Unraid-Terminal abrufen:

~~~bash
docker exec Passbolt-AIO-Native-Test cat /config/secrets/admin-setup.txt
~~~

Nur mit fiktiven Benutzerdaten testen. Den einmaligen Link und das Test-Recovery-Kit nicht weitergeben.

## Prüfen
~~~bash
docker inspect -f '{{.State.Health.Status}}' Passbolt-AIO-Native-Test
docker exec Passbolt-AIO-Native-Test passbolt-cli healthcheck
docker exec Passbolt-AIO-Native-Test passbolt-backup
~~~

Die verschlüsselten Archive liegen unter /mnt/user/appdata/passbolt-aio-native-test/appdata/backups. Für einen Restore die private age-Identität nur auf einem separaten sicheren Gerät einsetzen. SMTP und externe Integrationen sind beim isolierten Test absichtlich nicht erreichbar.

## Beenden
~~~bash
docker stop Passbolt-AIO-Native-Test
docker rm Passbolt-AIO-Native-Test
docker network rm passbolt-aio-native-test-internal
~~~

SSH-Tunnel schließen und lokalen hosts-Eintrag zurücknehmen. Test-Appdata werden aus Sicherheitsgründen nicht automatisch gelöscht. Nach eigener Kontrolle kannst du ausschließlich dieses Testverzeichnis entfernen.

Der native Launcher wurde in CI mit einer entsprechenden Docker-Konfiguration geprüft, aber noch nicht auf deinem konkreten Unraid-System ausgeführt. Container-Isolation ersetzt keine VM-Isolation. Verwende keine echten Zugangsdaten, solange die Produktionsfreigabe aussteht.
