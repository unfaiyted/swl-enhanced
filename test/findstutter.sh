#!/bin/sh
# The client's statistics and the switch "scratch" with the installed client: maps its file and runs two small functions of it, never the game.
cd "$(dirname "$0")/.." || exit 1; trap "\"$PWD/tools/winedone\"" EXIT; D="$HOME/.local/share/Steam/steamapps/common"; W="$D/Proton - Experimental/files/bin"; export WINEPREFIX="${TESTPFX:-$PWD/build/test/pfx}" WINEDEBUG=-all WINEDLLOVERRIDES="mscoree,mshtml="; mkdir -p "$WINEPREFIX"
toolchain/bin/i686-w64-mingw32-clang++ -O2 -static -Isrc -o build/test/findstutter.exe test/findstutter.cpp || exit 1
env -u DISPLAY -u WAYLAND_DISPLAY nice -n 15 timeout 100 "$W/wine" build/test/findstutter.exe "Z:$D/Secret World Legends/SecretWorldLegendsDX11.exe"; r=$?; "$W/wineserver" -k; exit $r
