#!/bin/sh
# Do src/chat.h, zoom.h, keep.h and legacy.h still find their places in the installed client? Only maps the file; run it after a game update.
# ONLY=onceonly: only that switch, against the client's own code. ONLY=together, ONLY=backwards: all switches of Perf on at the same time.
cd "$(dirname "$0")/.." || exit 1; trap "\"$PWD/tools/winedone\"" EXIT; D="$HOME/.local/share/Steam/steamapps/common"; W="$D/Proton - Experimental/files/bin"; export WINEPREFIX="${TESTPFX:-$PWD/build/test/pfx}" WINEDEBUG=-all WINEDLLOVERRIDES="mscoree,mshtml="; mkdir -p "$WINEPREFIX"
[ -n "$ONLY" ] || toolchain/bin/i686-w64-mingw32-clang++ -O2 -static -Isrc -o build/test/findchat.exe test/findchat.cpp || exit 1
toolchain/bin/i686-w64-mingw32-clang++ -O2 -static -Isrc -o build/test/findperf.exe test/findperf.cpp || exit 1
toolchain/bin/i686-w64-mingw32-clang++ -O2 -static -shared -Isrc -o build/test/shiptwin.dll test/shiptwin.cpp || exit 1 # for the part about shaders
toolchain/bin/i686-w64-mingw32-clang++ -O2 -static -mwindows -o build/test/swlpad_shaders.exe addons/perf/helper.cpp || exit 1
r=0; [ -n "$ONLY" ] || env -u DISPLAY -u WAYLAND_DISPLAY nice -n 15 timeout 300 "$W/wine" build/test/findchat.exe "Z:$D/Secret World Legends/SecretWorldLegendsDX11.exe" || r=$?
# A run that was cut off (its Wine ended by somebody else) can answer 0: only one that says PASS at its end has passed.
perf() { t=$(mktemp build/test/said.XXXXXX); env -u DISPLAY -u WAYLAND_DISPLAY nice -n 15 timeout "$1" "$W/wine" build/test/findperf.exe "Z:$D/Secret World Legends/SecretWorldLegendsDX11.exe" $2 > "$t"; s=$?; cat "$t"; grep -q '^PASS' "$t" || { [ $s != 0 ] || echo "FAIL findperf $2: ended without a result"; s=1; }; rm -f "$t"; return $s; }
perf ${LONGEST:-300} "$ONLY" || r=1
[ -n "$ONLY" ] || for o in together backwards downloads; do perf 120 $o || r=1; done; "$W/wineserver" -k; [ -n "$ONLY" ] || { test/findwatch.sh || r=1; test/findini.sh || r=1; }; exit $r
