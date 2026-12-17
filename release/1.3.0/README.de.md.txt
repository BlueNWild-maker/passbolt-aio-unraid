# Passbolt CE AIO für Unraid

Inoffizielles Passbolt CE mit integrierter MariaDB, Ersteinrichtung im Browser und automatischen verschlüsselten Backups. Kein separater Datenbankcontainer oder Compose nötig.

**Stabil: 1.3.0** · Community Applications · x86-64

[English](README.md) · [Einrichtung und Wiederherstellung](INSTALLATION.de.md) · [Sicherheit](SECURITY.md) · [Quellen](NOTICE) · [Support](https://github.com/BlueNWild-maker/passbolt-aio-unraid/issues)

## Schnellstart

1. **Apps → Passbolt-AIO → Install**. Dediziertes Docker-Netzwerk des Reverse Proxys auswählen.
2. HTTPS-Adresse, Admin-E-Mail, Proxy-IPv4 und Unraid-LAN-IP mit Präfix eingeben (z. B. 192.168.1.10/24).
3. Standardpfade und Setup-Port 8446 beibehalten. Vertrauenswürdiges HTTPS am Proxy einrichten, HTTP an Passbolt-AIO:8080 weiterleiten. Setup-Port 8446 per Host-/Router-Firewall aufs LAN beschränken; beide internen Ports niemals ins Internet weiterleiten.
4. Container starten, **Logs** öffnen und privaten **LOCAL SETUP**-Link aufrufen. SHA-256-Fingerabdruck des temporären Zertifikats mit dem Log abgleichen, bevor es akzeptiert wird.
5. Backup-Schlüssel herunterladen, extern sichern, bestätigen und Passbolt-Registrierung abschließen. Auch das persönliche Recovery Kit sichern.

Der Setup-Link ist 30 Minuten gültig. Der Setup-Dienst endet nach Bestätigung oder Ablauf. Link vertraulich halten. [Vollständige Anleitung](INSTALLATION.de.md) für Neustart, Zertifikatsprüfung, Direktbetrieb und manuelle Alternative.

## Backups und Updates

Tägliche verschlüsselte Backups (30 Tage Aufbewahrung geplanter Archive) sind aktiv. Archive aus /config/backups extern sichern. Bei Updates persistente Pfade, bisherigen Betriebsmodus und ursprünglichen Backup-Empfänger beibehalten.

Image: `ghcr.io/bluenwild-maker/passbolt-aio-unraid:latest`

Unabhängiges Projekt; kein offizielles Produkt von Passbolt SA. MIT-Wrapper; Upstream- und Komponentenlizenzen gelten.
