#!/bin/bash
# A game that makes a second swap chain while an overlay that hooks as Steam's does is in it: until 0.1.0-pre.11 each picture then went round in circles between the overlay and our loader until the stack was full (test/twohooks.cpp, docs/architecture.md). Without a window. LOADER=<another faultrep.dll> shows the fault with an old one; cost: what one picture costs in the loader
cd "$(dirname "$0")/.."; D=build/test/twohooks; L=${LOADER:-build/faultrep.dll}; bad=0; ck() { if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; cat "$D/out.txt"; bad=1; fi; }
[ -f build/test/twohooks_core.dll ] || { echo "FAIL not built: ./build.sh test"; exit 1; }
W="$HOME/.local/share/Steam/steamapps/common/Proton - Experimental/files/bin"; export WINEPREFIX="${TESTPFX:-$PWD/build/test/pfx}" WINEDEBUG=-all WINEDLLOVERRIDES="mscoree,mshtml=;dxgi=n"; mkdir -p "$WINEPREFIX"; trap '"$W/wineserver" -k 2>/dev/null; tools/winedone' EXIT
run() { rm -rf "$D"; mkdir -p "$D"; cp "$L" "$D/faultrep.dll"; cp build/test/twohooks.exe "$D/SecretWorldLegendsDX11.exe"; cp build/test/twohooks_dxgi.dll "$D/dxgi.dll"; cp build/test/twohooks_core.dll "$D/swlpad_core.dll"; (cd "$D" && env -u DISPLAY -u WAYLAND_DISPLAY timeout -k 2 ${max:-20} "$W/wine" SecretWorldLegendsDX11.exe "$@" > out.txt 2>/dev/null); }
line() { tr -d '\r' < "$D/out.txt" | grep -q "^$1: 200 pictures, 200 shown, 200 drawn on by us, $2 by the overlay, $3 by one in the table$"; }; ends='tr -d "\r" < $D/out.txt | grep -q "^ends$"'
if [ "$1" = cost ]; then for i in 1 2 3; do max=60 run cost; cat "$D/out.txt"; done; exit; fi
run one; ck "one swap chain" "$ends && line 'the first' 200 0 && line afterwards 200 0"; [ "$(grep -c "Present hooked" $D/swlpad.log)" = 1 ] || { echo "FAIL hooked once"; bad=1; }
for h in two again many; do run $h; ck "a second swap chain ($h): each picture is shown once, with both of us on it" "$ends && line 'the first' 200 0 && line afterwards 200 0"; ck "$h: it did not go round" '! grep -q "leads back to us" $D/swlpad.log'; done
run table; ck "somebody else in the table, over us, so the overlay hooks that one: caught, each picture shown once" "$ends && line 'with one in the table' 200 200 && line afterwards 400 400"
run else; ck "a swap chain that did not come past us, so the overlay hooks us all the same: caught, shown, and said once" "$ends && line afterwards 400 0"' && [ "$(grep -c "leads back to us" $D/swlpad.log)" = 1 ]'
OLD_DXGI=1 run else; ck "the same where Windows has no other way to show it: it lives, and says so" "$ends"' && grep -q "no other way" $D/swlpad.log'
max=60 run long; ck "half a minute later the log says how much of the stack was used" "$ends"' && grep -qE "the main thread has used (29[0-9]|3[0-9][0-9]) of the [0-9]+ KB of its stack at most" $D/swlpad.log'
NO_OVERLAY=1 run two; ck "no overlay" "$ends && line afterwards 0 0"
[ $bad = 0 ] && echo "PASS no picture goes round in circles"; exit $bad
