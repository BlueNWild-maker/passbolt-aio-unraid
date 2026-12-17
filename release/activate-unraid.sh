#!/bin/bash
set -euo pipefail
version=$1
expected=$2
revision=$3
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]
[[ "$expected" =~ ^sha256:[a-f0-9]{64}$ ]]
[[ "$revision" =~ ^[a-f0-9]{40}$ ]]
image=ghcr.io/bluenwild-maker/passbolt-aio-unraid
for tag in "$version" latest; do
  digest=$(docker buildx imagetools inspect "$image:$tag" | awk '$1=="Digest:" && !seen++ {print $2}')
  test "$digest" = "$expected"
done
docker manifest inspect "$image:$version-source" >/dev/null
docker pull --platform linux/amd64 "$image@$expected"
test "$(docker image inspect -f '{{index .Config.Labels "org.opencontainers.image.revision"}}' "$image@$expected")" = "$revision"
stage="release/$version"
python3 - "$stage" "$version" <<'PY'
import pathlib, sys, xml.etree.ElementTree as ET
stage, version = pathlib.Path(sys.argv[1]), sys.argv[2]
root = ET.parse(stage / "template.xml.txt").getroot()
assert root.findtext("DefaultTagDescription") == f"Stable release {version}"
assert root.findtext("Repository") == "ghcr.io/bluenwild-maker/passbolt-aio-unraid:latest"
assert root.findtext("WebUI") == "http://[IP]:[PORT:8080]/aio-webui"
ports = {c.attrib["Target"]: c for c in root.findall("Config") if c.attrib.get("Type") == "Port"}
for port in ("8080", "8446"):
    assert ports[port].attrib["Display"] == "always" and ports[port].attrib["Mode"] == "tcp"
    assert ports[port].text == port
for name in ("README.en.md.txt","README.de.md.txt","INSTALLATION.en.md.txt","INSTALLATION.de.md.txt","READMEFIRST.md.txt","NOTICE.txt","SECURITY.md.txt"):
    content = (stage / name).read_text()
    assert content.strip()
    if name not in ("NOTICE.txt","SECURITY.md.txt"):
        assert "8080" in content and "8446" in content
PY
cp "$stage/template.xml.txt" unraid/my-Passbolt-AIO.xml
cp "$stage/README.en.md.txt" README.md
cp "$stage/README.de.md.txt" README.de.md
cp "$stage/INSTALLATION.en.md.txt" INSTALLATION.md
cp "$stage/INSTALLATION.de.md.txt" INSTALLATION.de.md
cp "$stage/READMEFIRST.md.txt" READMEFIRST.md
cp "$stage/NOTICE.txt" NOTICE
cp "$stage/SECURITY.md.txt" SECURITY.md
record="security/release-$version.md"
if ! grep -Fxq "Published stable digest: $expected" "$record"; then
  printf '\n## Published and verified\n\nPublished stable digest: %s\n\nTested wrapper revision: %s\n\nVersioned binary, matching source archive and latest verified before template activation.\n' "$expected" "$revision" >> "$record"
fi
