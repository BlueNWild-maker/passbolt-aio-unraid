# Passbolt CE AIO für Unraid

Dein eigener Passbolt-Passwortmanager mit integrierter Datenbank, Ersteinrichtung im Browser und automatischen verschlüsselten Backups. Kein separater Datenbankcontainer oder Docker Compose nötig.

**Stabil: 1.3.2** · Community Applications · x86-64

[English](README.md) · [Vollständige Anleitung](INSTALLATION.de.md) · [Sicherheit](SECURITY.md) · [Quellen](NOTICE) · [Support](https://github.com/BlueNWild-maker/passbolt-aio-unraid/issues)

## Installation

1. Unraid **Apps → Passbolt-AIO → Install** öffnen. Standard-Bridge funktioniert über die Unraid-IP.
2. Die [drei Eingabefelder](INSTALLATION.de.md#drei-einstellungen) ausfüllen. Setup-Port 8446 beibehalten; bei belegtem Web-Port 8080 einen freien Host-Port wählen.
3. Vertrauenswürdiges HTTPS am Proxy einrichten, HTTP an Unraid-IP und gewählten Host-Web-Port (Standard 8080) weiterleiten. Keine feste Docker-IP im Standardmodus nötig. Backend auf Proxy/vertrauenswürdiges Netz beschränken; 8080 und 8446 niemals öffentlich freigeben.
4. Auf Apply klicken. **Logs** öffnen, den hervorgehobenen **LOCAL SETUP**-Link aufrufen und [temporäres Zertifikat prüfen](INSTALLATION.de.md#setup-zertifikat-prüfen).
5. Backup-Schlüssel herunterladen und sicher außerhalb von Unraid aufbewahren. Bestätigen und Registrierung abschließen. Auch das persönliche Passbolt-Recovery-Kit sichern.
6. **Vor dem ersten Abmelden** in der Passbolt-Weboberfläche **Administration → Email server** öffnen. SMTP einrichten, eine Testmail senden, den Empfang prüfen und die Einstellungen **speichern**. Kontowiederherstellung und Einladungen benötigen funktionierenden Mailversand.

Der **WebUI**-Button leitet zur konfigurierten HTTPS-Adresse weiter. Für die normale Einrichtung sind keine Terminalbefehle nötig. Der temporäre Dienst endet nach Bestätigung oder 30 Minuten. Bei Problemen hilft die [vollständige Anleitung](INSTALLATION.de.md).

## Backups und Updates

Tägliche verschlüsselte Backups sind aktiv (30 Tage Aufbewahrung geplanter Archive). Archive aus dem Appdata-Backupordner auf einen separaten Speicher kopieren. Vor Updates über den Docker-Tab sichern. Bisherige Einstellungen und Schlüssel beibehalten.

Image: `ghcr.io/bluenwild-maker/passbolt-aio-unraid:latest`

Unabhängiges Projekt, kein offizielles Produkt von Passbolt SA. MIT-Wrapper; Upstream- und Komponentenlizenzen gelten.
