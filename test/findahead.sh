#!/bin/sh
# src/ahead.h with the installed client: maps its file, never starts the game and downloads nothing. Four minutes.
cd "$(dirname "$0")/.." || exit 1; trap "\"$PWD/tools/winedone\"" EXIT; D="$HOME/.local/share/Steam/steamapps/common"; W="$D/Proton - Experimental/files/bin"; export WINEPREFIX="${TESTPFX:-$PWD/build/test/pfx}" WINEDEBUG=-all WINEDLLOVERRIDES="mscoree,mshtml="; mkdir -p "$WINEPREFIX"
toolchain/bin/i686-w64-mingw32-clang++ -O2 -static -Isrc -o build/test/findahead.exe test/findahead.cpp || exit 1
env -u DISPLAY -u WAYLAND_DISPLAY nice -n 15 timeout 400 "$W/wine" build/test/findahead.exe "Z:$D/Secret World Legends/SecretWorldLegendsDX11.exe"; r=$?; "$W/wineserver" -k; exit $r
