#!/bin/sh
# src/settingsfile.h: the game and our part of the launcher change swlpad.ini at the same time. Two processes, no game. About 30 s.
cd "$(dirname "$0")/.." || exit 1; trap "\"$PWD/tools/winedone\"" EXIT; W="$HOME/.local/share/Steam/steamapps/common/Proton - Experimental/files/bin"; export WINEPREFIX="${TESTPFX:-$PWD/build/test/pfx}" WINEDEBUG=-all WINEDLLOVERRIDES="mscoree,mshtml="; mkdir -p "$WINEPREFIX"
toolchain/bin/i686-w64-mingw32-clang++ -O2 -static -Wall -Wno-misleading-indentation -Wno-unused-function -std=c++17 -Isrc -o build/test/bothini.exe test/bothini.cpp || exit 1
cd build/test || exit 1; env -u DISPLAY -u WAYLAND_DISPLAY nice -n 15 timeout 120 "$W/wine" bothini.exe > bothini.said; r=$?; cat bothini.said; grep -q '^PASS' bothini.said || r=1; rm -f bothini.said; "$W/wineserver" -k; exit $r
