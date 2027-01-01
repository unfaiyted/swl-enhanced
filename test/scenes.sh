#!/bin/sh
# addons/scenes: its places in the installed client, and the recorder from a scene to its lines in the log. No game. Then the addon in the real DLL: another client is left alone.
cd "$(dirname "$0")/.." || exit 1; trap "\"$PWD/tools/winedone\"" EXIT; D="$HOME/.local/share/Steam/steamapps/common"; W="$D/Proton - Experimental/files/bin"; export WINEPREFIX="${TESTPFX:-$PWD/build/test/pfx}" WINEDEBUG=-all WINEDLLOVERRIDES="mscoree,mshtml="; mkdir -p "$WINEPREFIX"
r=0; toolchain/bin/i686-w64-mingw32-clang++ -O2 -static -Wall -Wno-misleading-indentation -Wno-unused-function -Isrc -o build/test/findscenes.exe test/findscenes.cpp || exit 1
t=$(mktemp build/test/said.XXXXXX); env -u DISPLAY -u WAYLAND_DISPLAY nice -n 15 timeout 120 "$W/wine" build/test/findscenes.exe "Z:$D/Secret World Legends/SecretWorldLegendsDX11.exe" > "$t" || r=1; tr -d '\r' < "$t"; grep -q '^PASS' "$t" || { echo "FAIL findscenes: ended without a result"; r=1; }; rm -f "$t"; "$W/wineserver" -k
T=build/test; U="$T/Data/Gui/Custom/Flash/SwlPad"; A="$T/swlpad/addons"; L="$T/swlpad.log"; rm -rf "$T/swlpad" "$T/Data" "$T/Scripts"; mkdir -p "$U" "$A/scenes" "$T/Scripts"; rm -f "$L"; cp build/addons/scenes/* "$A/scenes/"; { cat test/test.ini; printf '\n[Addons]\nscenes=1\n'; } > "$T/swlpad.ini"; : > "$T/ClientLog.txt"; cp build/swlpad_core.dll "$T/"
say() { printf '[2026-12-27 16:52:07Z #1] [ID:0] WARNING: Scaleform.SwlPad - %s\n' "$1" >> "$T/ClientLog.txt"; }; till() { i=0; until eval "$1" 2> /dev/null || [ $i -ge 120 ]; do sleep .1; i=$((i+1)); done; }; ck() { if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; r=1; fi; }
FAKE_MS=7000 ./test/headless.sh > /dev/null & H=$!
till 'grep -q "addon scenes: refused" $L'; ck "as it comes: nothing is switched on, nothing is touched" 'grep -q "\[scenes\] nothing is switched on" $L && grep -q "addon scenes: refused" $L'; till 'grep -q "game focus: 1" $L'; sleep .8
say "set 4 Addon.scenes.Record=1"; till 'grep -q "\[scenes\] this client is not" $L'; ck "switched on in another client: says so and does nothing" 'grep -q "\[scenes\] this client is not as expected, nothing changed" $L'
wait $H; ck "and the program goes on" 'grep -q "^frames" $T/out.txt && ! grep -q "reported a crash" $L'
[ $r = 0 ] || cat "$L"; rm -rf "$T/swlpad" "$T/Data" "$T/ClientLog.txt" "$T/Scripts"; cp test/test.ini "$T/swlpad.ini"; [ $r = 0 ] && echo "PASS scenes"; exit $r
