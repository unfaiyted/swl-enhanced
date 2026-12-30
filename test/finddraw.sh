#!/bin/sh
# Do the switches about drawing find their places in the installed client, do they put everything back, and does our check of textures answer as the client's own? Nothing of the client is started or changed.
cd "$(dirname "$0")/.." || exit 1; trap "\"$PWD/tools/winedone\"" EXIT; D="$HOME/.local/share/Steam/steamapps/common"; W="$D/Proton - Experimental/files/bin"; mkdir -p build/test
toolchain/bin/i686-w64-mingw32-clang++ -O2 -static -Isrc -o build/test/finddraw.exe test/finddraw.cpp || exit 1
export WINEPREFIX="${TESTPFX:-$PWD/build/test/pfx}" WINEDEBUG=-all WINEDLLOVERRIDES="mscoree,mshtml="; mkdir -p "$WINEPREFIX"; r=0
env -u DISPLAY -u WAYLAND_DISPLAY nice -n 15 timeout 100 "$W/wine" build/test/finddraw.exe "Z:$D/Secret World Legends/SecretWorldLegendsDX11.exe" || r=1; "$W/wineserver" -k; exit $r
