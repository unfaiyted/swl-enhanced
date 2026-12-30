#!/bin/sh
# Does "stacks" leave the threads of a 32-bit program as they were, under the installed Proton? No game, no window. By hand after an update of Proton: if all is well with one that is not in the list yet, it prints the line to add to g_known in addons/perf/t_stacks.h.
# PROTON="<folder of another Proton>" test/stacks.sh: with that one, in a prefix of its own.
cd "$(dirname "$0")/.." || exit 1; trap "\"$PWD/tools/winedone\"" EXIT; P="${PROTON:-$HOME/.local/share/Steam/steamapps/common/Proton - Experimental}"; W="$P/files/bin"; T=build/test; export WINEPREFIX="${TESTPFX:-$PWD/$T/pfx${PROTON:+-other}}" WINEDEBUG=-all WINEDLLOVERRIDES="mscoree,mshtml="; mkdir -p "$WINEPREFIX"
toolchain/bin/i686-w64-mingw32-clang++ -O2 -static -shared -DTWIN -o $T/stacktwin.dll test/stacks.cpp && toolchain/bin/i686-w64-mingw32-clang++ -O2 -static -o $T/stacks.exe test/stacks.cpp || exit 1
cd $T || exit 1; run() { env -u DISPLAY -u WAYLAND_DISPLAY nice -n 15 timeout 200 "$W/wine" stacks.exe $1 | tr -d '\r' > stacks.txt; "$W/wineserver" -k; cat stacks.txt; grep -q "^PASS" stacks.txt; }
run; r=$?; export WINEPREFIX="$WINEPREFIX-wow64" WINEARCH=wow64; mkdir -p "$WINEPREFIX"; run wow64 || r=1; exit $r # the second: the other way Proton has for 32-bit programs, where it must stay off
