# Lokaler Sicherheitstest auf Unraid

**Noch keine Produktionsfreigabe.** Der Hauptbuild hat die Docker-Funktionstests einschließlich verschlüsseltem Restore bestanden, aber die Freigabe ist wegen eines geerbten kritischen libxml2-Befunds weiterhin gesperrt. Der Test darf bis zu dessen Behebung nur in einer vollständig getrennten, wegwerfbaren VM stattfinden. Keine echten Zugangsdaten, keine vorhandenen Passbolt-Daten, keine Verbindung zum produktiven Netz während der Ausführung. Ein Test eliminiert kein Restrisiko.

## 1. Test-VM vorbereiten

In Unraid eine neue Linux-Desktop-VM (amd64, z. B. Ubuntu Desktop, 2–4 vCPU, 4–8 GB RAM, 30 GB virtuelle Platte) anlegen. Keine Host-Verzeichnisse, SMB/NFS-Freigaben, USB-Geräte, Docker-Socket oder produktive Datenträger durchreichen. Ein separates Testnetz mit Internetzugriff, aber ohne Zugriff auf produktive Netze, verwenden. Docker Engine, Git, OpenSSL, iproute2, Firefox und die offizielle Passbolt-Browsererweiterung installieren, während die VM noch online ist. Docker-Dienst starten. Für den Test die Unraid-VM-Konsole/VNC benutzen; keine Portweiterleitung aus dem Gast.

## 2. Image vorbereiten, bevor der Netzwerkadapter entfernt wird

### Bevorzugt: exakt getestetes Image

Sobald der Sicherheitsvergleich die Veröffentlichung zulässt, in GitHub Actions unter "Build, test and scan Passbolt AIO" -> "Run workflow" die Option local_test aktivieren und release_stable deaktiviert lassen. ENABLE_PUBLICATION nicht ändern. Nach erfolgreicher Sicherheitsentscheidung das Artefakt passbolt-aio-local-test des konkreten Runs herunterladen und in die Test-VM übertragen. Die SHA256SUMS dienen der Integritätskontrolle; die Herkunft zusätzlich anhand des richtigen Repositorys, Runs und Commit prüfen.

~~~bash
unzip passbolt-aio-local-test.zip -d ~/passbolt-local-test
cd ~/passbolt-local-test
sha256sum -c SHA256SUMS
sudo docker load -i passbolt-aio.tar.gz
IMAGE_ID=$(cat image-id.txt)
sudo docker image inspect "$IMAGE_ID"
~~~

Der Workflow erstellt kein solches Artefakt, solange die Sicherheitssperre besteht. Ein grüner Workflow allein ist keine Freigabe.

### Gepatchter Entwicklungskandidat für die getrennte VM

Der experimentelle Branch `security/libxml2-backport` hat den Ubuntu-Quellcodepatch gegen Debian kompiliert. ABI-/Symbolprüfung, PHP-DOM-Test und Docker-Smoke-Tests waren erfolgreich. Der zusätzliche Workflow scannt nun den gepatchten Kandidaten erneut vollständig gegen das exakte Basisimage. Nur bei erfolgreichem Build, vollständigen Scans, ohne neue/verschärfte Blocker und bei höchstens dem noch nicht unabhängig freigegebenen, exakt gepatchten libxml2-Befund wird das Artefakt `passbolt-aio-isolated-vm-only` angeboten. Es ist **keine native Unraid- oder Produktionsfreigabe** und enthält keine Freigabedatei für den nativen Launcher.

Wenn das Artefakt im [experimentellen Workflow](https://github.com/BlueNWild-maker/passbolt-aio-unraid/actions/workflows/libxml2-backport.yml) verfügbar ist, direkt aus dem richtigen Run laden:

~~~bash
unzip passbolt-aio-isolated-vm-only.zip -d ~/passbolt-local-test
cd ~/passbolt-local-test
sha256sum -c SHA256SUMS
cat ISOLATED-VM-ONLY.txt
sudo docker load -i passbolt-aio.tar.gz
sudo docker image inspect "$(cat image-id.txt)"
~~~

Danach Netzwerkadapter der VM entfernen und Abschnitt 3 für das CI-Artefakt verwenden. Die Sicherheitsberichte und die Patch-Provenienz befinden sich im Paket. Die Produktionsfreigabe bleibt unverändert gesperrt.

### Alternativ für den isolierten Entwicklungstest jetzt

Der unveröffentlichte Hauptbranch kann in der separaten VM lokal gebaut werden. Das ist **nicht** das byte-identische CI-Image: Paketquellen können seit dem geprüften Run aktualisiert worden sein. Das Image bleibt ausschließlich in der später getrennten VM. Es ist nicht für den produktiven Unraid-Docker-Dienst geeignet. Der folgende Commit enthält das Testskript und die zuvor erfolgreich getestete Container-Paketierung.

~~~bash
git clone https://github.com/BlueNWild-maker/passbolt-aio-unraid.git
cd passbolt-aio-unraid
git checkout --detach 81b1f77952fe3a52d5d60d6ee1d67994df2771a0
sudo docker build --pull --platform linux/amd64 \
  --build-arg PASSBOLT_BASE=passbolt/passbolt:latest-ce@sha256:9831ab62e03c1c5ce1450f7e3b7feb8d59f85965aea5fb82e32089534bf18ba3 \
  -t passbolt-aio:isolated-test .
IMAGE_ID=$(sudo docker image inspect -f '{{.Id}}' passbolt-aio:isolated-test)
~~~

## 3. VM vollständig trennen und Test starten

VM herunterfahren und im Unraid-VM-Editor den virtuellen Netzwerkadapter entfernen. Anschließend über die VM-Konsole neu starten. Die vorherige Shellvariable IMAGE_ID neu setzen (siehe oben, bei Artefakt aus image-id.txt). Keine Verbindung zum LAN oder Internet während der Ausführung. Das Startskript verweigert die Ausführung außerhalb einer VM, bei vorhandener Standardroute oder aktiven Netzwerkadaptern mit Gerätezuordnung; die tatsächliche Trennung muss zusätzlich im Hypervisor sichergestellt werden.

Für den lokalen Quellbuild:

~~~bash
cd ~/passbolt-aio-unraid
IMAGE_ID=$(sudo docker image inspect -f '{{.Id}}' passbolt-aio:isolated-test)
sudo bash tests/isolated-vm.sh "$IMAGE_ID" /var/lib/passbolt-isolated-test
~~~

Für das CI-Artefakt entsprechend:

~~~bash
cd ~/passbolt-local-test
sudo bash isolated-vm.sh "$(cat image-id.txt)" /var/lib/passbolt-isolated-test
~~~

Das Skript erzeugt eigene Appdata, eigene GPG-/JWT-Schlüssel beim Start, ein kurzlebiges TLS-Zertifikat mit SAN für localhost, eine getrennte age-Recovery-Identität und einen einmaligen Testadministrator. Es veröffentlicht ausschließlich HTTPS auf der Gast-Loopback-Adresse, ohne privileged, Host-Netzwerk, Docker-Socket oder produktive Host-Mounts. Die private age-Identität wird nicht in den Passwortmanager eingebunden.

## 4. Browserprüfung mit gültiger Zertifikatsprüfung

~~~bash
sudo install -m 0644 -o "$(id -u)" -g "$(id -g)" \
  /var/lib/passbolt-isolated-test/tls/ca.crt "$HOME/passbolt-test-ca.crt"
sudo curl --cacert /var/lib/passbolt-isolated-test/tls/ca.crt https://localhost/healthcheck/status.json
sudo docker inspect -f '{{.State.Health.Status}}' Passbolt-AIO-Isolated-Test
~~~

Nur im wegwerfbaren Firefox-Profil der VM: Einstellungen -> Datenschutz & Sicherheit -> Zertifikate anzeigen -> Zertifizierungsstellen -> Importieren, passbolt-test-ca.crt auswählen und Vertrauen zur Website-Identifikation aktivieren. Kein Import in den produktiven Browser oder Betriebssystem-Zertifikatsspeicher. Bei Zertifikatsfehlern nicht fortfahren und keine Ausnahmen hinzufügen.

~~~bash
sudo docker exec Passbolt-AIO-Isolated-Test cat /config/secrets/admin-setup.txt
~~~

Registrierungslink nur lokal öffnen, ein neues Test-Recovery-Kit erzeugen, anschließend die Registrierungsausgabe aus der Testinstanz entfernen. Dummy-Ressourcen anlegen und bearbeiten; keine echten E-Mail-Adressen oder Passwörter. Verschlüsselte Backups prüfen:

~~~bash
sudo docker exec Passbolt-AIO-Isolated-Test passbolt-backup
sudo ls -l /var/lib/passbolt-isolated-test/appdata/backups/
~~~

Die vollständige automatisierte Wiederherstellungsprüfung ist zusätzlich in tests/smoke.sh enthalten. Bei dieser VM sind Versand echter E-Mails und externe Integrationen absichtlich nicht möglich. Kein öffentliches CA-Paket, kein produktiver Betrieb.

## 5. Ende

~~~bash
sudo docker stop Passbolt-AIO-Isolated-Test
sudo docker rm Passbolt-AIO-Isolated-Test
~~~

Die gesamte Test-VM und ihre Testdatenträger nach Abschluss löschen, statt sie mit laufendem Testsystem wieder ans LAN anzuschließen. Bei Fehlern ausschließlich bereinigte Logs teilen, niemals Registrierungslinks, private Schlüssel, Datenbankdateien oder Recovery-Kits.

Die VM-Testprozedur und der Artefakt-Export sind neu und müssen noch im konkreten Unraid-System verifiziert werden. Die automatisierten CI-Funktionstests sind kein Ersatz für diese Prüfung.


## Nativer Unraid-Docker-Test nach bestandener Sicherheitsfreigabe

Erst wenn GitHub Actions die Veröffentlichung als zulässig bewertet und das Artefakt **passbolt-aio-local-test** bereitstellt, kann der gleiche geprüfte Container ohne VM im nativen Docker-Dienst von Unraid getestet werden. Das Artefakt direkt aus dem richtigen Repository und konkreten Run beziehen, den Commit und die Freigabe prüfen, nach Unraid übertragen und in ein eigenes, nicht öffentlich freigegebenes Verzeichnis entpacken.

Voraussetzungen: ein eigener Test-FQDN (nicht der produktive Passbolt-Hostname), ein für diesen Namen gültiges, vertrauenswürdiges TLS-Zertifikat samt privatem Schlüssel (z. B. via DNS-01, ohne öffentliche Portfreigabe), ein age-Public-Recipient, dessen private Identität getrennt/off-host gesichert ist, und bereits vorhandener administrativer SSH-Zugang zu Unraid. Keine Produktionszertifikate oder Datenbankdateien wiederverwenden. Den privaten Schlüssel nicht per Chat, GitHub oder öffentlichen Shares übertragen.

~~~bash
cd /pfad/zum/entpackten/test-artefakt
sha256sum -c SHA256SUMS
bash unraid-native-test.sh "$PWD" passbolt-test.example.org \
  /sicherer/pfad/test-fullchain.pem /sicherer/pfad/test-privkey.pem \
  age1DEIN_OEFFENTLICHER_RECIPIENT
~~~

Die Beispielwerte sind Platzhalter. Das Skript überprüft die Freigabedatei, die Image-ID, Commit- und Quelllabels, Zertifikatskette, Hostname und Schlüsselübereinstimmung. Es legt ausschließlich eine neue Testinstanz und ein eigenes internes Docker-Bridge-Netz ohne veröffentlichte Ports an; es ändert weder bestehende Container noch Reverse Proxy, DNS, Firewall oder System-Zertifikatsspeicher. Verschlüsselte Backups sind verpflichtend. Der ausgegebene SSH-Tunnel verbindet nur die lokale Loopback-Adresse des Test-PCs mit dem internen Container. Kein neuer SSH-Dienst muss aktiviert werden. In der Windows-hosts-Datei ausschließlich den dedizierten Testnamen temporär auf 127.0.0.1 zeigen lassen; anschließend mit einem separaten Browserprofil und unveränderter Zertifikatsprüfung testen. Port 443 am Test-PC muss frei sein. Bei SSH- oder TLS-Fehlern nicht auf eine offene Portfreigabe oder unsichere Zertifikatsausnahme ausweichen.

Nach dem Test:

~~~bash
docker stop Passbolt-AIO-Native-Test
docker rm Passbolt-AIO-Native-Test
docker network rm passbolt-aio-native-test-internal
~~~

SSH-Tunnel schließen, Test-hosts-Eintrag zurücknehmen und die ausschließlich dafür angelegte Appdata nach eigener Prüfung löschen. Der Launcher löscht bewusst keine vorhandenen Daten. Das native Verfahren wurde noch nicht auf einem echten Unraid-Host getestet. Bis zur Freigabe ist ausschließlich die oben dokumentierte getrennte VM vorgesehen.
