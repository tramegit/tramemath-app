#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
rm -rf "$ROOT/build"
find "$ROOT/bin" -maxdepth 1 -type f -name 'test*' -delete
find "$ROOT/bin" -maxdepth 1 -type f \( -name auditsmath -o -name captureimportvideo -o -name capturesitegui -o -name capturedocgui \) -delete
# FPC linker response files are not application resources.
find "$ROOT/bin" -maxdepth 1 -type f -name 'link[0-9]*.res' -delete
# Preview folders are disposable, but a running application may still use one.
set -- "$ROOT"
if [ -d "$ROOT/../validation" ]; then set -- "$@" "$ROOT/../validation"; fi
find "$@" -type d -name .calc-build -prune | while IFS= read -r CACHE; do
  find "$CACHE" -mindepth 1 -maxdepth 1 -type d | while IFS= read -r ITEM; do
    NAME=${ITEM##*/}
    case "$NAME" in preview-*|render-*) REST=${NAME#*-}; PID=${REST%%-*};; *) PID=${NAME%%-*};; esac
    case "$PID" in ''|*[!0-9]*) rm -rf "$ITEM";; *) if ! kill -0 "$PID" 2>/dev/null; then rm -rf "$ITEM"; fi;; esac
  done
  rmdir "$CACHE" 2>/dev/null || true
done
find "$ROOT" -type d -name __pycache__ -prune -exec rm -rf -- {} +
find "$ROOT" -type f \( -name '*.bak' -o -name '*.lps' -o -name '*.o' -o -name '*.ppu' -o -name '*.or' -o -name '*.compiled' \) -delete
