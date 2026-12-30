#!/bin/sh
# first of the addon "perf": does Wine hand a thread's priority on to Linux, and does it help on a contested processor? Needs no client.
cd "$(dirname "$0")/.." || exit 1; trap "\"$PWD/tools/winedone\"" EXIT; W="$HOME/.local/share/Steam/steamapps/common/Proton - Experimental/files/bin"; export WINEPREFIX="${TESTPFX:-$PWD/build/test/pfx}" WINEDEBUG=-all WINEDLLOVERRIDES="mscoree,mshtml="; mkdir -p "$WINEPREFIX" build/test
toolchain/bin/i686-w64-mingw32-clang++ -O2 -static -Wall -Wno-misleading-indentation -Isrc -o build/test/findfirst.exe test/findfirst.cpp || exit 1
env -u DISPLAY -u WAYLAND_DISPLAY timeout 120 "$W/wine" build/test/findfirst.exe; r=$?; "$W/wineserver" -k; exit $r
