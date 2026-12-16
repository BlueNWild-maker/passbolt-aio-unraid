# Passbolt CE AIO für Unraid

Inoffizielles Passbolt CE mit integrierter MariaDB, automatischen verschlüsselten Backups und direkter Installation über Unraid Community Applications. Kein separater Datenbankcontainer oder Docker Compose erforderlich. AMD64 (x86-64).

**Community Applications** · **Stabile Version: 1.1.1** · `ghcr.io/bluenwild-maker/passbolt-aio-unraid:latest`

[English](README.md) · [Sicherheit](SECURITY.md) · [Lizenzen und Quellen](NOTICE) · [Support](https://github.com/BlueNWild-maker/passbolt-aio-unraid/issues)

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

Die endgültige HTTPS-Adresse (ohne abschließenden Schrägstrich), persistenten Pfade, Admin-E-Mail und den öffentlichen age-Schlüssel eintragen. Einen der folgenden Betriebsmodi wählen. MariaDB und die Unraid-Verwaltungsoberfläche nicht öffentlich freigeben. Öffentlicher HTTPS-Betrieb wird unterstützt; VPN ist optional. Für öffentliche Installationen mindestens Version 1.1.1 verwenden.

### Verschlüsselte Backups

Auf einem separaten, vertrauenswürdigen Rechner mit installiertem [age](https://github.com/FiloSottile/age) ein Schlüsselpaar erzeugen:

```sh
age-keygen -o passbolt-backup.key
age-keygen -y passbolt-backup.key
```

Nur den öffentlichen Schlüssel, beginnend mit `age1`, unter **Backup age Recipient** eintragen. Privatschlüssel sicher außerhalb des Servers aufbewahren und separat sichern. Verschlüsselte Backups aktiviert lassen.

### HTTPS – Direktbetrieb (Standard)

- `AIO_TRANSPORT=direct` verwenden.
- Vertrauenswürdige Zertifikatskette und passenden privaten TLS-Schlüssel über die Template-Felder schreibgeschützt einbinden.
- Host-Port 8445 auf Container-Port 443 abbilden oder einen anderen freien Host-Port wählen.
- Exakt die von außen verwendete HTTPS-Adresse einschließlich eines abweichenden Ports konfigurieren. DNS, Zertifikatserneuerung und erforderliche Portweiterleitung sicherstellen.

### HTTPS – Reverse Proxy

- `AIO_TRANSPORT=proxy` setzen und unter `AIO_TRUSTED_PROXY_IP` die feste IPv4-Adresse des Reverse Proxys im dedizierten Docker-Netz eintragen.
- Beide Container in dieses Netzwerk aufnehmen. Host-Port- und TLS-Datei-Mappings von Passbolt entfernen.
- Im Reverse Proxy (z. B. Nginx Proxy Manager) HTTP zum Passbolt-Containernamen bzw. dessen IP auf Port 8080 konfigurieren. Dort vertrauenswürdiges HTTPS erzwingen und die endgültige HTTPS-Adresse in Passbolt hinterlegen.
- Den internen HTTP-Port nicht öffentlich freigeben und nicht über ungeschützte Netze oder fremde Hosts verwenden. Nur die konfigurierte Proxy-IP ist zugelassen.

### Erstanmeldung

Container starten und den privaten Registrierungslink abrufen:

```sh
docker exec Passbolt-AIO cat /config/secrets/admin-setup.txt
docker exec -it Passbolt-AIO passbolt-cli healthcheck
```

Registrierung abschließen, persönliches Recovery Kit separat sichern, Einladungsdatei anschließend entfernen und SMTP in Passbolt konfigurieren. Geheimnisse im Unraid-Template werden auf dem Bootmedium gespeichert.

## Backups und Updates

Alle drei persistenten Mounts schützen und bei Updates beibehalten: `/config`, `/etc/passbolt/gpg`, `/etc/passbolt/jwt`. Standard-Appdata: `/mnt/user/appdata/passbolt-aio`.

Backups werden mit dem age-Empfänger verschlüsselt, standardmäßig täglich und vor dem Start mit einer vorhandenen Datenbank erstellt. Archive aus `/config/backups` extern sichern. Tägliche Archive werden standardmäßig 30 Tage aufbewahrt; manuelle und Vorstart-Archive separat kontrollieren. Manuelles Backup:

```sh
docker exec Passbolt-AIO passbolt-backup
```

Updates über die Unraid-Docker-GUI nach Prüfung der [Sicherheitshinweise](SECURITY.md) installieren. Vorher sichern; eine bereits migrierte Datenbank niemals direkt auf eine ältere Version zurücksetzen.

## Wiederherstellung

Alten Container stoppen und dessen Appdata unverändert sichern. Ein neues, leeres Appdata-Verzeichnis, ein kompatibles Image (vorzugsweise den ursprünglichen Digest), die ursprüngliche URL und vertrauenswürdiges HTTPS verwenden.

Ein bekanntes, vertrauenswürdiges Backup auf einem sicheren Rechner als root in ein privates Verzeichnis entschlüsseln (keine fremden Archive entpacken):

```sh
umask 077
mkdir -p /private/extract
age -d -i /secure/offline/passbolt-backup.key archive.tar.gz.age | tar -xz -C /private/extract
```

`gpg/` und `jwt/` in das neue Appdata-Verzeichnis kopieren, `database.sql` dort als `restore.sql` ablegen. Alle drei Mounts auf die neuen Pfade umstellen und den Container starten. Der Import ist nur in eine leere Datenbank möglich. Externe Einstellungen bei Bedarf erneut konfigurieren. Healthcheck, Anmeldung und wiederhergestellte Einträge prüfen; danach `restore.sql.imported` und entschlüsselte temporäre Dateien sicher entfernen. Persönliche Recovery Kits und Unraid-Template separat sichern. Wiederherstellung testen, bevor man sich auf Backups verlässt.

## Quellen und Lizenz

MIT-Wrapper; Passbolt AGPL-3.0 und weitere Komponentenlizenzen. Kein offizielles Produkt von Passbolt SA. [Quellenarchiv und Lizenzhinweise](NOTICE).
