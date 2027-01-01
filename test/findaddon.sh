#!/bin/sh
# The Perf addon itself with a made-up host, no game and no window: lines before each hook, what is off on real Windows, a switch that is slow to go out, addresses that get short. About a minute.
cd "$(dirname "$0")/.." || exit 1; trap "\"$PWD/tools/winedone\"" EXIT; W="$HOME/.local/share/Steam/steamapps/common/Proton - Experimental/files/bin"; export WINEPREFIX="${TESTPFX:-$PWD/build/test/pfx}" WINEDEBUG=-all WINEDLLOVERRIDES="mscoree,mshtml="; mkdir -p "$WINEPREFIX"
toolchain/bin/i686-w64-mingw32-clang++ -std=c++20 -O2 -static -w -Isrc -o build/test/findaddon.exe test/findaddon.cpp -luser32 -lgdi32 -lws2_32 || exit 1
t=$(mktemp build/test/said.XXXXXX); env -u DISPLAY -u WAYLAND_DISPLAY nice -n 15 timeout 180 "$W/wine" build/test/findaddon.exe > "$t"; r=$?; cat "$t"; grep -q '^PASS' "$t" || r=1; rm -f "$t"; "$W/wineserver" -k; exit $r
