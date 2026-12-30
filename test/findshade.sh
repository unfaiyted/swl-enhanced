#!/bin/sh
# shade, lampfar, passes and twice of the addon "perf" against the installed client. Only maps the file and runs its one function that gathers figures for a lamp; the game is not started. Run it after a game update.
cd "$(dirname "$0")/.." || exit 1; trap "\"$PWD/tools/winedone\"" EXIT; D="$HOME/.local/share/Steam/steamapps/common"; W="$D/Proton - Experimental/files/bin"; export WINEPREFIX="${TESTPFX:-$PWD/build/test/pfx}" WINEDEBUG=-all WINEDLLOVERRIDES="mscoree,mshtml="; mkdir -p "$WINEPREFIX"
toolchain/bin/i686-w64-mingw32-clang++ -O2 -static -Wall -Wno-misleading-indentation -Isrc -o build/test/findshade.exe test/findshade.cpp || exit 1
env -u DISPLAY -u WAYLAND_DISPLAY nice -n 15 timeout 120 "$W/wine" build/test/findshade.exe "Z:$D/Secret World Legends/SecretWorldLegendsDX11.exe"; r=$?; "$W/wineserver" -k; exit $r
