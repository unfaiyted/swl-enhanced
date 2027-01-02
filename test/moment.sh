#!/bin/sh
# "Mark this moment" without a recording: what it costs, and what a mark writes. Needs no game: test/moment_cost.cpp
cd "$(dirname "$0")/.." || exit 1; trap "\"$PWD/tools/winedone\"" EXIT; W="$HOME/.local/share/Steam/steamapps/common/Proton - Experimental/files/bin"; export WINEPREFIX="${TESTPFX:-$PWD/build/test/pfx}" WINEDEBUG=-all WINEDLLOVERRIDES="mscoree,mshtml="; T=build/test; mkdir -p "$WINEPREFIX"
toolchain/bin/i686-w64-mingw32-clang++ -std=c++20 -O2 -static -w -Isrc -o $T/moment.exe test/moment_cost.cpp -luser32 || exit 1
t=$(mktemp $T/said.XXXXXX); env -u DISPLAY -u WAYLAND_DISPLAY timeout 120 "$W/wine" $T/moment.exe > "$t"; s=$?; cat "$t"; grep -q '^PASS' "$t" || s=1; rm -f "$t"; "$W/wineserver" -k; exit $s
