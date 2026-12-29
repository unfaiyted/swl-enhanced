#!/bin/bash
# Funcom's launcher (ClientPatcher.exe) loads our DLL as well. There it must do nothing: no log, no addon started, no mark of an unfinished start. The same program under its own name is the control.
cd "$(dirname "$0")/.."; T=build/test; A="$T/swlpad/addons/test"; bad=0; ck() { if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; bad=1; fi; }
fresh() { rm -rf "$T/swlpad" "$T/swlpad.log" "$T/marked"; mkdir -p "$A"; cp "$T/testaddon.dll" "$A/addon.dll"; { cat test/test.ini; printf '\n[Addons]\ntest=1\n'; } > "$T/swlpad.ini"; cp build/swlpad_core.dll build/faultrep.dll "$T/"; }
go() { fresh; FAKE_MS=4000 FAKE_EXE=$1 ./test/headless.sh > /dev/null & local h=$!; for i in {1..70}; do [ -e "$A/starting" ] && touch "$T/marked"; kill -0 $h 2>/dev/null || break; sleep .1; done; wait $h; }
cp "$T/fakegame.exe" "$T/ClientPatcher.exe"; go ClientPatcher.exe; ck "the launcher runs" 'grep -q "^frames " $T/out.txt'; ck "nothing of ours in the launcher" '[ ! -e $T/swlpad.log ] && [ ! -e $T/marked ] && [ ! -e $A/starting ]'
go fakegame.exe; ck "in the game the addon starts" 'grep -q "\[test\] hello" $T/swlpad.log'
rm -rf "$T/ClientPatcher.exe" "$T/swlpad" "$T/marked"; cp test/test.ini "$T/swlpad.ini"; [ $bad = 0 ] && echo "PASS launcher" || exit 1
