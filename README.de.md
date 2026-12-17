# Passbolt CE AIO für Unraid

Inoffizielles Passbolt CE mit integrierter MariaDB, automatischer Schlüsselerstellung und verschlüsselten Backups. Kein separater Datenbankcontainer oder Docker Compose erforderlich.

**Stabil: 1.2.0** · Community Applications · x86-64

[English](README.md) · [Einrichtung und Wiederherstellung](INSTALLATION.de.md) · [Sicherheit](SECURITY.md) · [Quellen und Lizenzen](NOTICE) · [Support](https://github.com/BlueNWild-maker/passbolt-aio-unraid/issues)

## Schnellstart

1. Unraid **Apps → Passbolt-AIO → Install** öffnen.
2. Das dedizierte Docker-Netzwerk des Reverse Proxys auswählen.
3. **Application URL**, **Initial Admin Email** und **Trusted Proxy IPv4** eintragen. Standard-Speicherpfade beibehalten.
4. Template übernehmen, im Reverse Proxy HTTP zu `Passbolt-AIO:8080` konfigurieren und vertrauenswürdiges HTTPS am Proxy einrichten. Internen Port nicht öffentlich freigeben.
5. Sobald der Container bereit (healthy) ist, privaten Registrierungslink im Unraid-Terminal abrufen:

```sh
docker exec Passbolt-AIO cat /config/secrets/admin-setup.txt
```

Registrierung abschließen und persönliches Recovery Kit sichern. **Automatisch erzeugten Backup-Wiederherstellungsschlüssel außerhalb des Servers sichern und bestätigen**, siehe [Anleitung zur Schlüsselsicherung](INSTALLATION.de.md#verschlüsselte-backups--automatisch). SMTP kann in Passbolt eingerichtet werden.

## Backups und Updates

Tägliche verschlüsselte Backups sind standardmäßig aktiv (30 Tage Aufbewahrung geplanter Backups). Archive aus `/config/backups` extern sichern. Bei Updates alle persistenten Pfade, den bisherigen Betriebsmodus und den ursprünglichen Backup-Empfänger beibehalten. Vor dem Update sichern; Updates über den Unraid-Docker-Tab installieren.

[Schlüsselsicherung, direktes HTTPS, erweiterte Einstellungen, manuelle Installation und Wiederherstellung](INSTALLATION.de.md).

Image: `ghcr.io/bluenwild-maker/passbolt-aio-unraid:latest`

Unabhängiges Projekt; kein offizielles Produkt von Passbolt SA. MIT-Wrapper; Upstream- und Komponentenlizenzen gelten.
