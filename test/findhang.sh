#!/bin/sh
# addons/perf/hang.h, which writes down where a game stands that has stopped for good. Made-up threads, no game. About 30 s.
cd "$(dirname "$0")/.." || exit 1; trap "\"$PWD/tools/winedone\"" EXIT; W="$HOME/.local/share/Steam/steamapps/common/Proton - Experimental/files/bin"; export WINEPREFIX="${TESTPFX:-$PWD/build/test/pfx}" WINEDEBUG=-all WINEDLLOVERRIDES="mscoree,mshtml="; mkdir -p "$WINEPREFIX"
toolchain/bin/i686-w64-mingw32-clang++ -O2 -static -Wall -Wno-unused-function -Isrc -o build/test/findhang.exe test/findhang.cpp || exit 1
t=$(mktemp build/test/said.XXXXXX); env -u DISPLAY -u WAYLAND_DISPLAY nice -n 15 timeout 120 "$W/wine" build/test/findhang.exe > "$t"; r=$?; cat "$t"; grep -q '^PASS' "$t" || r=1; rm -f "$t"; "$W/wineserver" -k; exit $r
