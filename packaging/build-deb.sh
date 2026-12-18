#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
VERSION=0.9.0-1
ARCH=$(dpkg --print-architecture)
[ "$ARCH" = amd64 ] || { echo 'This release targets amd64.' >&2; exit 1; }
STAGE="$ROOT/native/build/debian-package"
rm -rf "$STAGE"
mkdir -p "$STAGE/DEBIAN" "$STAGE/usr/lib/tramemath/bin" "$STAGE/usr/bin" "$STAGE/usr/share/tramemath/docs" "$STAGE/usr/share/doc/tramemath" "$STAGE/usr/share/applications" "$STAGE/usr/share/mime/packages" "$STAGE/usr/share/icons/hicolor/256x256/apps" "$ROOT/dist"
# Copy editable resource trees, preserving category folders and document assets.
# Hidden caches, compiler output and editor backups are not release resources.
copy_resources() {
    SOURCE=$1
    DESTINATION=$2
    mkdir -p "$DESTINATION"
    [ -d "$SOURCE" ] || return 0
    find "$SOURCE" \( -type d \( -name '.*' -o -name build -o -name bin -o -name __pycache__ \) \) -prune -o \
        -type f \( -iname '*.calc' -o -iname '*.calcstyle' -o -iname '*.png' -o -iname '*.svg' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' -o -iname '*.pdf' -o -iname '*.sm' -o -iname '*.txt' -o -iname '*.md' \) -print |
    while IFS= read -r FILE; do
        RELATIVE=${FILE#"$SOURCE"/}
        mkdir -p "$DESTINATION/$(dirname -- "$RELATIVE")"
        install -m644 "$FILE" "$DESTINATION/$RELATIVE"
    done
}
mkdir -p "$STAGE/usr/share/tramemath/assets"
install -m644 "$ROOT/native/assets/office-export.lua" "$STAGE/usr/share/tramemath/assets/"
copy_resources "$ROOT/native/functions" "$STAGE/usr/share/tramemath/functions"
copy_resources "$ROOT/native/styles" "$STAGE/usr/share/tramemath/styles"
copy_resources "$ROOT/native/tables" "$STAGE/usr/share/tramemath/tables"
for BIN in tramemath calccli typst pandoc; do install -m755 "$ROOT/native/bin/$BIN" "$STAGE/usr/lib/tramemath/bin/$BIN"; done
install -m755 "$ROOT/native/bin/libQt5Pas.so.1" "$STAGE/usr/lib/tramemath/bin/libQt5Pas.so.1"
install -m644 "$ROOT/native/qt5pas/COPYING.TXT" "$STAGE/usr/share/doc/tramemath/Qt5Pas-LGPL.txt"
strip "$STAGE/usr/lib/tramemath/bin/libQt5Pas.so.1" "$STAGE/usr/lib/tramemath/bin/tramemath" "$STAGE/usr/lib/tramemath/bin/calccli"
printf '#!/bin/sh\nexec /usr/lib/tramemath/bin/tramemath "$@"\n' > "$STAGE/usr/bin/tramemath"
printf '#!/bin/sh\nexec /usr/lib/tramemath/bin/calccli "$@"\n' > "$STAGE/usr/bin/tramemath-cli"
chmod 755 "$STAGE/usr/bin/"*
copy_resources "$ROOT/native/examples" "$STAGE/usr/share/tramemath/examples"
copy_resources "$ROOT/native/docs/tutorial-examples" "$STAGE/usr/share/tramemath/docs/tutorial-examples"
install -m644 "$ROOT/native/docs/TrameMath-Tutorial.pdf" "$STAGE/usr/share/doc/tramemath/"
install -m644 "$ROOT/native/docs/release-review.txt" "$STAGE/usr/share/doc/tramemath/"
install -m644 "$ROOT/native/docs/revisao-engenharia.md" "$STAGE/usr/share/doc/tramemath/"
ln -s ../../doc/tramemath/TrameMath-Tutorial.pdf "$STAGE/usr/share/tramemath/docs/TrameMath-Tutorial.pdf"
install -m644 "$ROOT/THIRD_PARTY_NOTICES.md" "$STAGE/usr/share/doc/tramemath/"
cp "$ROOT"/native/licenses/*.txt "$STAGE/usr/share/doc/tramemath/"
cp /usr/share/lazarus/4.8.0/COPYING.LGPL.txt "$STAGE/usr/share/doc/tramemath/Lazarus-LGPL.txt"
cp /usr/share/lazarus/4.8.0/COPYING.modifiedLGPL.txt "$STAGE/usr/share/doc/tramemath/Lazarus-modified-LGPL.txt"
cat > "$STAGE/usr/share/doc/tramemath/copyright" <<'COPYRIGHT'
TRAME Math: Copyright (c) 2026 Paulo C. Ormonde / TRAMETOOLS Engenharia e Tecnologia.
Application source: MIT; see TrameMath-MIT.txt. Third-party components retain their licences.
Bundled Pandoc: GPL-2.0-or-later; see Pandoc-GPL-2.0.txt and Pandoc-NOTICE.txt.
Bundled Typst: Apache-2.0; see Typst-Apache-2.0.txt and Typst-NOTICE.txt.
Linked Lazarus LCL: modified LGPL with linking exception; see Lazarus licence files.
SynEdit: MPL-1.1 or GPL-2.0-or-later, with upstream per-file notices.
COPYRIGHT
install -m644 "$ROOT/packaging/tramemath.desktop" "$STAGE/usr/share/applications/"
install -m644 "$ROOT/packaging/tramemath.xml" "$STAGE/usr/share/mime/packages/"
convert "$ROOT/native/assets/tramemath.ico[0]" -resize 256x256 "$STAGE/usr/share/icons/hicolor/256x256/apps/tramemath.png"
DEPSDIR="$ROOT/native/build/debian-deps"
mkdir -p "$DEPSDIR/debian"
printf 'Source: tramemath\nSection: science\nPriority: optional\nMaintainer: TRAME Math local build <noreply@example.invalid>\n\nPackage: tramemath\nArchitecture: amd64\nDescription: Offline engineering worksheets\n' > "$DEPSDIR/debian/control"
printf 'libQt5Pas 1 tramemath\n' > "$DEPSDIR/debian/shlibs.local"
LIBDIR="$STAGE/usr/lib/tramemath/bin"
DEPS=$(cd "$DEPSDIR" && dpkg-shlibdeps -O -xtramemath -l"$LIBDIR" -e"$LIBDIR/tramemath" -e"$LIBDIR/libQt5Pas.so.1")
DEPS=${DEPS#shlibs:Depends=}
test -n "$DEPS"
SIZE=$(du -sk "$STAGE/usr" | cut -f1)
cat > "$STAGE/DEBIAN/control" <<CONTROL
Package: tramemath
Homepage: https://trametools/tm
Version: $VERSION
Section: science
Priority: optional
Architecture: $ARCH
Maintainer: TRAME Math local build <noreply@example.invalid>
Installed-Size: $SIZE
Depends: $DEPS, fonts-dejavu-core, xdg-utils, libpoppler-glib8t64 | libpoppler-glib8
Recommends: atril | evince | okular | zathura, fonts-noto-cjk
Description: Offline engineering worksheets with editable document export
 Pascal/Lazarus calculation editor with unit-aware mathematics, matrices,
 programming, vector plots, bundled Typst PDF rendering and bundled Pandoc
 for DOCX/ODT export with editable equations, tables and embedded images.
 Includes a complete English tutorial and editable examples.
CONTROL
find "$STAGE/usr" -type d -exec chmod 755 {} +
desktop-file-validate "$STAGE/usr/share/applications/tramemath.desktop"
dpkg-deb --build --root-owner-group -Zxz "$STAGE" "$ROOT/dist/tramemath_${VERSION}_${ARCH}.deb"
