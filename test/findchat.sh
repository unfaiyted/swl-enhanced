#!/bin/sh
# Do src/chat.h, zoom.h, keep.h and legacy.h still find their places in the installed client? Only maps the file; run it after a game update.
cd "$(dirname "$0")/.." || exit 1; D="$HOME/.local/share/Steam/steamapps/common"; W="$D/Proton - Experimental/files/bin"; export WINEPREFIX="${TESTPFX:-$PWD/build/test/pfx}" WINEDEBUG=-all WINEDLLOVERRIDES="mscoree,mshtml="; mkdir -p "$WINEPREFIX"
toolchain/bin/i686-w64-mingw32-clang++ -O2 -static -Isrc -o build/test/findchat.exe test/findchat.cpp || exit 1
toolchain/bin/i686-w64-mingw32-clang++ -O2 -static -Isrc -o build/test/findperf.exe test/findperf.cpp || exit 1
env -u DISPLAY -u WAYLAND_DISPLAY nice -n 15 timeout 300 "$W/wine" build/test/findchat.exe "Z:$D/Secret World Legends/SecretWorldLegendsDX11.exe"; r=$?
env -u DISPLAY -u WAYLAND_DISPLAY nice -n 15 timeout 300 "$W/wine" build/test/findperf.exe "Z:$D/Secret World Legends/SecretWorldLegendsDX11.exe" || r=1; "$W/wineserver" -k; exit $r
