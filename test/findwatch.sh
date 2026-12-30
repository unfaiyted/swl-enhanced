#!/bin/sh
# addons/perf/watch.h, which stops threads for a moment to see what they do: does it find the cause, and does nobody stay stopped? Made-up threads, no game. About 25 s.
cd "$(dirname "$0")/.." || exit 1; trap "\"$PWD/tools/winedone\"" EXIT; W="$HOME/.local/share/Steam/steamapps/common/Proton - Experimental/files/bin"; export WINEPREFIX="${TESTPFX:-$PWD/build/test/pfx}" WINEDEBUG=-all WINEDLLOVERRIDES="mscoree,mshtml="; mkdir -p "$WINEPREFIX"
toolchain/bin/i686-w64-mingw32-clang++ -O2 -static -Wall -Isrc -o build/test/findwatch.exe test/findwatch.cpp || exit 1
t=$(mktemp build/test/said.XXXXXX); env -u DISPLAY -u WAYLAND_DISPLAY nice -n 15 timeout 120 "$W/wine" build/test/findwatch.exe > "$t"; r=$?; cat "$t"; grep -q '^PASS' "$t" || r=1; rm -f "$t"; "$W/wineserver" -k; exit $r
