#!/bin/bash
set -euo pipefail
# Experimental builder only; never publish its output before independent review.
version='2.12.7+dfsg+really2.9.14-2.1+deb13u3'
commit=463bbeeca1805b5c4828f50d0fefc4eebaf620df
export DEBIAN_FRONTEND=noninteractive
# Bootstrap the CA bundle using the base image's existing signed Debian APT indexes.
# APT verifies Debian archive signatures and package hashes; never disable TLS checks.
apt-get update -o APT::Update::Error-Mode=any
apt-get install -y --no-install-recommends ca-certificates
update-ca-certificates
printf '%s\n' 'deb-src https://deb.debian.org/debian trixie main' 'deb-src https://deb.debian.org/debian-security trixie-security main' 'deb-src https://deb.debian.org/debian trixie-updates main' > /etc/apt/sources.list.d/aio-source.list
apt-get update -o APT::Update::Error-Mode=any
apt-get install -y --no-install-recommends build-essential devscripts quilt ca-certificates curl binutils
apt-get build-dep -y "libxml2=$version"
mkdir -p /work /evidence
cd /work
apt-get source "libxml2=$version"
src=$(find . -maxdepth 1 -type d -name 'libxml2-*' -print -quit)
test -n "$src"
curl --fail --show-error --silent --location --proto '=https' "https://gitlab.gnome.org/GNOME/libxml2/-/commit/$commit.patch" -o /evidence/upstream.patch
grep -F "$commit" /evidence/upstream.patch
cd "$src"
# Reject fuzzy or partial application. Adaptation, if needed, requires review.
test -s /evidence/ubuntu-backport.patch
sha256sum -c /evidence/ubuntu-patch.sha256
# Candidate adapted by Ubuntu for the same upstream 2.9.14 series; still requires independent review.
patch --dry-run --batch --forward --fuzz=0 -p1 < /evidence/ubuntu-backport.patch
mkdir -p debian/patches
cp /evidence/ubuntu-backport.patch debian/patches/aio-cve-2026-6653.patch
printf '%s\n' aio-cve-2026-6653.patch >> debian/patches/series
QUILT_PATCHES=debian/patches quilt push -a
# Apply additional fixes in authenticated Ubuntu source-package order. Fail closed on any mismatch.
(cd /evidence/ubuntu-security-patches && sha256sum -c SHA256SUMS)
while IFS= read -r name; do
    case "$name" in CVE-2026-86140.patch|CVE-2026-86138.patch|CVE-2026-86142.patch|CVE-2026-86143.patch|CVE-2026-86144.patch) ;; *) exit 1 ;; esac
    patch --dry-run --batch --forward --fuzz=0 -p1 < "/evidence/ubuntu-security-patches/$name"
    cp "/evidence/ubuntu-security-patches/$name" "debian/patches/aio-$name"
    printf "%s\n" "aio-$name" >> debian/patches/series
    QUILT_PATCHES=debian/patches quilt push --fuzz=0
done < /evidence/ubuntu-security-patches/series
DEBEMAIL=build@example.invalid DEBFULLNAME='AIO experimental build' dch --newversion "${version}+aio2" --distribution UNRELEASED 'Experimental upstream security backport; not release approved.'
## Build source first, before compilation generates binary files in the tree.
# Full dpkg-buildpackage produces matching source and binary artifacts.
dpkg-buildpackage -us -uc
cd /work
candidate="libxml2_${version}+aio2.dsc"
test -s "$candidate"
dpkg-source -x "$candidate" /work/source-verification
cmp /work/source-verification/debian/patches/aio-cve-2026-6653.patch /evidence/ubuntu-backport.patch
while IFS= read -r name; do
    cmp "/work/source-verification/debian/patches/aio-$name" "/evidence/ubuntu-security-patches/$name"
done < /evidence/ubuntu-security-patches/series
cp ./*.deb "$candidate" ./*.tar.* ./*.buildinfo ./*.changes /evidence/
(cd /evidence && sha256sum ./*.deb ./*.dsc ./*.tar.* ./*.buildinfo ./*.changes ./upstream.patch ./ubuntu-backport.patch ./ubuntu-security-patches/*.patch ./ubuntu-security-patches/series ./ubuntu-security-patches/SHA256SUMS > SHA256SUMS)
