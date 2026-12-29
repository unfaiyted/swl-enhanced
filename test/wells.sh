#!/bin/bash
# Anima wells in the real DLL: listed when the UI asks, travelled to once per request and only to one that is in the list, on the game's own thread; not while the game does not allow it; and a client that is not as expected is left alone.
cd "$(dirname "$0")/.."; T=build/test; U="$T/Data/Gui/Custom/Flash/SwlPad"; bad=0; ck() { if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; bad=1; fi; }
till() { local i=0; until eval "$1" 2>/dev/null || [ $i -ge 60 ]; do sleep .1; i=$((i+1)); done; [ $i -lt 60 ] || { echo "FAIL gave up waiting for: $1"; bad=1; }; }
say() { printf '[2026-12-27 16:52:07Z #1] [ID:0] WARNING: Scaleform.SwlPad - %s\n' "$1" >> "$T/ClientLog.txt"; }; pad() { echo "$1 0 0 ${2:-0}" > "$T/p.new"; mv "$T/p.new" "$T/pad.txt"; }
begin() { rm -rf "$T/Data"; mkdir -p "$U"; rm -f "$T/swlpad.log" "$T/out.txt" "$T/ClientLog.txt"; cp test/test.ini "$T/swlpad.ini"; cp build/swlpad_core.dll "$T/"; pad 0; FAKE_PAD=front FAKE_DO=$1 FAKE_MS=$2 ./test/headless.sh > /dev/null & H=$!; till 'grep -q "controller 0 connected" $T/swlpad.log'; say "front 1 0"; sleep 2; }
went() { grep '^travel [0-9]' "$T/out.txt" | tr -d '\r' | paste -sd'|'; }
begin wells 11000; say "wells 41 3030"; till 'grep -q "n=\"41\"" $U/wells.xml'; ck "the list: $(cat "$U/wells.xml")" '[ "$(cat $U/wells.xml)" = "<wells n=\"41\" p=\"3030\" ok=\"1\" can=\"1\" cost=\"250\"><w i=\"7001\" x=\"320.2\" z=\"330.0\" r=\"0\"/><w i=\"7002\" x=\"520.0\" z=\"610.5\" r=\"0\"/><w i=\"7003\" x=\"9.0\" z=\"8.0\" r=\"1\"/></wells>" ]'
say "travel 42 7002"; till 'grep -q "handed to the game" $T/swlpad.log'; say "travel 43 9999"; till 'grep -q "not in the client" $T/swlpad.log'; pad 0 1; sleep .15; pad 4000 1; sleep .15; pad 0; sleep .5
if grep -q "travelling off" "$T/out.txt"; then say "travel 44 7001"; till 'grep -q "does not allow travelling" $T/swlpad.log'; say "wells 45 3030"; till 'grep -q "n=\"45\" p=\"3030\" ok=\"1\" can=\"0\"" $U/wells.xml'; else ck "the switch of the stand-in" false; fi; wait $H
ck "travelled once, to the chosen one: $(went)" '[ "$(went)" = "travel 7 7002, box right, thread right" ]'
begin nowells 6000; say "wells 51 3030"; till 'grep -q "n=\"51\" p=\"3030\" ok=\"0\"" $U/wells.xml'; say "travel 52 7002"; sleep .5; wait $H; ck "another client: said so, and left alone" 'grep -q "wells: this client is not as expected" $T/swlpad.log && [ -z "$(went)" ]'
rm -rf "$T/Data" "$T/ClientLog.txt" "$T/pad.txt"; [ $bad = 0 ] && echo "PASS wells" || { tail -30 "$T/swlpad.log"; exit 1; }
