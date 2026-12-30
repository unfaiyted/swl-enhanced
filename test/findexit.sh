#!/bin/sh
# addons/perf/stand.h: a game that ends while one of our threads has stopped its main thread. Made-up processes, no game.
cd "$(dirname "$0")/.." || exit 1; trap "\"$PWD/tools/winedone\"" EXIT; W="$HOME/.local/share/Steam/steamapps/common/Proton - Experimental/files/bin"; export WINEPREFIX="${TESTPFX:-$PWD/build/test/pfx}" WINEDEBUG=-all WINEDLLOVERRIDES="mscoree,mshtml="; mkdir -p "$WINEPREFIX"
toolchain/bin/i686-w64-mingw32-clang++ -O2 -static -Wall -Isrc -o build/test/findexit.exe test/findexit.cpp || exit 1
t=$(mktemp build/test/said.XXXXXX); env -u DISPLAY -u WAYLAND_DISPLAY nice -n 15 timeout 600 "$W/wine" build/test/findexit.exe > "$t"; r=$?; cat "$t"; grep -q '^PASS' "$t" || r=1; rm -f "$t"; "$W/wineserver" -k; exit $r
