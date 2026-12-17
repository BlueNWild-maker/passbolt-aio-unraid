# Passbolt CE AIO für Unraid

Dein eigener Passbolt-Passwortmanager mit integrierter Datenbank, Ersteinrichtung im Browser und automatischen verschlüsselten Backups. Kein separater Datenbankcontainer oder Docker Compose nötig.

**Stabil: 1.3.1** · Community Applications · x86-64

[English](README.md) · [Vollständige Anleitung](INSTALLATION.de.md) · [Sicherheit](SECURITY.md) · [Quellen](NOTICE) · [Support](https://github.com/BlueNWild-maker/passbolt-aio-unraid/issues)

## Installation

1. Unraid **Apps → Passbolt-AIO → Install** öffnen. Das gemeinsame Docker-Netzwerk des Reverse Proxys auswählen (z. B. Nginx Proxy Manager).
2. Die [vier Eingabefelder](INSTALLATION.de.md#vier-einstellungen) ausfüllen. Setup-Port 8446 beibehalten; bei belegtem Web-Port 8080 einen freien Host-Port wählen.
3. Am Proxy HTTPS einrichten; HTTP an die Unraid-IP und den gewählten Host-Web-Port (Standard 8080) weiterleiten. Alternativ die Passbolt-Container-IP bzw. den Namen und internen Port 8080 verwenden. Die feste Proxy-Container-IP bleibt für die Zugriffskontrolle erforderlich; bei NAT-Problemen den Container direkt adressieren. Beide Host-Ports privat halten und niemals aus dem Internet weiterleiten.
4. Auf Apply klicken. **Logs** öffnen, den hervorgehobenen **LOCAL SETUP**-Link aufrufen und [temporäres Zertifikat prüfen](INSTALLATION.de.md#setup-zertifikat-prüfen).
5. Backup-Schlüssel herunterladen und sicher außerhalb von Unraid aufbewahren. Bestätigen und Registrierung abschließen. Auch das persönliche Passbolt-Recovery-Kit sichern.

Der **WebUI**-Button leitet zur konfigurierten HTTPS-Adresse weiter. Für die normale Einrichtung sind keine Terminalbefehle nötig. Der temporäre Dienst endet nach Bestätigung oder 30 Minuten. Bei Problemen hilft die [vollständige Anleitung](INSTALLATION.de.md).

## Backups und Updates

Tägliche verschlüsselte Backups sind aktiv (30 Tage Aufbewahrung geplanter Archive). Archive aus dem Appdata-Backupordner auf einen separaten Speicher kopieren. Vor Updates über den Docker-Tab sichern. Bisherige Einstellungen und Schlüssel beibehalten.

Image: `ghcr.io/bluenwild-maker/passbolt-aio-unraid:latest`

Unabhängiges Projekt, kein offizielles Produkt von Passbolt SA. MIT-Wrapper; Upstream- und Komponentenlizenzen gelten.
