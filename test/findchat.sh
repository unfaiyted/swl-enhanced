#!/bin/sh
# Do src/chat.h, zoom.h, keep.h and legacy.h still find their places in the installed client? Only maps the file; run it after a game update, with all the others of its kind: test/wine.sh finds.
# ONLY=onceonly: only that switch of Perf (test/findperf.sh onceonly).
cd "$(dirname "$0")/.." || exit 1; [ -z "$ONLY" ] || exec test/findperf.sh "$ONLY"; trap "\"$PWD/tools/winedone\"" EXIT; D="$HOME/.local/share/Steam/steamapps/common"; W="$D/Proton - Experimental/files/bin"; export WINEPREFIX="${TESTPFX:-$PWD/build/test/pfx}" WINEDEBUG=-all WINEDLLOVERRIDES="mscoree,mshtml="; mkdir -p "$WINEPREFIX"
toolchain/bin/i686-w64-mingw32-clang++ -O2 -static -Isrc -o build/test/findchat.exe test/findchat.cpp || exit 1
env -u DISPLAY -u WAYLAND_DISPLAY nice -n 15 timeout 300 "$W/wine" build/test/findchat.exe "Z:$D/Secret World Legends/SecretWorldLegendsDX11.exe"; r=$?; "$W/wineserver" -k; exit $r
