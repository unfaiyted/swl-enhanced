#!/bin/sh
# src/inifile.h: changing addon.ini while a second process holds it or writes it anew. No game. About 20 s.
cd "$(dirname "$0")/.." || exit 1; trap "\"$PWD/tools/winedone\"" EXIT; W="$HOME/.local/share/Steam/steamapps/common/Proton - Experimental/files/bin"; export WINEPREFIX="${TESTPFX:-$PWD/build/test/pfx}" WINEDEBUG=-all WINEDLLOVERRIDES="mscoree,mshtml="; mkdir -p "$WINEPREFIX"
toolchain/bin/i686-w64-mingw32-clang++ -O2 -static -Wall -std=c++17 -Isrc -o build/test/findini.exe test/findini.cpp || exit 1
t=$(mktemp build/test/said.XXXXXX); env -u DISPLAY -u WAYLAND_DISPLAY nice -n 15 timeout 120 "$W/wine" build/test/findini.exe > "$t"; r=$?; cat "$t"; grep -q '^PASS' "$t" || r=1; rm -f "$t"; "$W/wineserver" -k; exit $r
