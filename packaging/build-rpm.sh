#!/bin/sh
# Repackage the tested Debian binary payload without recompiling.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
VERSION=0.9.1
RELEASE=1
DEB="$ROOT/dist/tramemath_${VERSION}-${RELEASE}_amd64.deb"
OUT="$ROOT/dist/tramemath-${VERSION}-${RELEASE}.x86_64.rpm"
command -v rpmbuild >/dev/null
test "$(dpkg-deb -f "$DEB" Version)" = "$VERSION-$RELEASE"
test "$(dpkg-deb -f "$DEB" Architecture)" = amd64
TOP=$(mktemp -d "$ROOT/native/.rpm-build.XXXXXX")
trap 'rm -rf "$TOP"' EXIT HUP INT TERM
mkdir -p "$TOP/SOURCES" "$TOP/tmp" "$TOP/rpmdb"
cp "$DEB" "$TOP/SOURCES/"
rpmbuild -bb --dbpath "$TOP/rpmdb" --define "_tmppath $TOP/tmp" --define "_topdir $TOP" --define "_rpmconfigdir ${RPM_CONFIGDIR:-/usr/lib/rpm}" --define "_binary_payload w3.gzdio" "$ROOT/packaging/tramemath.spec"
install -m644 "$TOP/RPMS/x86_64/$(basename "$OUT")" "$OUT"
rpmkeys --dbpath "$TOP/rpmdb" --checksig --nosignature "$OUT"
rpm --dbpath "$TOP/rpmdb" -qp --qf '%{NAME} %{VERSION}-%{RELEASE} %{ARCH}\n' "$OUT"
