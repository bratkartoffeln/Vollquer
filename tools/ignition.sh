#!/bin/sh
set -eu
cd "$(dirname "$0")"
if [ ! -f "Original/Blei_win.exe" ]; then cd ../build/ignition; fi
case "${1:-}" in
    "") game=Klassik ;;
    --mod) game=Spiel ;;
    *) echo "Aufruf: $0 [--mod]" >&2; exit 2 ;;
esac
test -f "$game/Blei_win.exe" || { echo "Bitte tools/local_game.py einrichten." >&2; exit 1; }
export WINEPREFIX="$PWD/wine"
export WINEARCH=win32
export WINEDLLOVERRIDES='dsound=n;ddraw=n,b'
export WINEFSYNC=0 WINEESYNC=0
cd "$game"
runner="$HOME/.local/share/lutris/runners/wine/wine-ge-8-26-x86_64/bin/wine"
if [ ! -x "$runner" ]; then runner=wine; fi
exec "$runner" Blei_win.exe
