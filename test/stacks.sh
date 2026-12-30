#!/bin/sh
# Does "stacks" leave the threads of a 32-bit program as they were, under the installed Proton? No game, no window. Run it after an update of Proton.
cd "$(dirname "$0")/.." || exit 1; W="$HOME/.local/share/Steam/steamapps/common/Proton - Experimental/files/bin"; T=build/test; export WINEPREFIX="${TESTPFX:-$PWD/$T/pfx}" WINEDEBUG=-all WINEDLLOVERRIDES="mscoree,mshtml="; mkdir -p "$WINEPREFIX"
toolchain/bin/i686-w64-mingw32-clang++ -O2 -static -shared -DTWIN -o $T/stacktwin.dll test/stacks.cpp && toolchain/bin/i686-w64-mingw32-clang++ -O2 -static -o $T/stacks.exe test/stacks.cpp || exit 1
cd $T || exit 1; env -u DISPLAY -u WAYLAND_DISPLAY nice -n 15 timeout 200 "$W/wine" stacks.exe | tr -d '\r' > stacks.txt; "$W/wineserver" -k; cat stacks.txt; grep -q "^PASS" stacks.txt
