#!/bin/bash
# An ability that is placed on the ground, in the real DLL: set down with its own button or with Cross, given up with Circle, once each, however long the button is held; and a client that is not as expected is left alone.
cd "$(dirname "$0")/.."; T=build/test; U="$T/Data/Gui/Custom/Flash/SwlPad"; bad=0; ck() { if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; bad=1; fi; }
pad() { echo "$1 0 0 ${2:-0}" > "$T/p.new"; mv "$T/p.new" "$T/pad.txt"; }; till() { local i=0; until eval "$1" 2>/dev/null || [ $i -ge 80 ]; do sleep .1; i=$((i+1)); done; [ $i -lt 80 ] || { echo "FAIL gave up waiting for: $1"; bad=1; }; }
begin() { rm -rf "$T/Data"; mkdir -p "$U"; rm -f "$T/swlpad.log" "$T/out.txt"; cp test/test.ini "$T/swlpad.ini"; cp build/swlpad_core.dll "$T/"; rm -f "$T/ClientLog.txt"; pad 0; FAKE_PAD=front FAKE_DO=$1 FAKE_MS=$2 ./test/headless.sh > /dev/null & H=$!; till 'grep -q "controller 0 connected" $T/swlpad.log'; printf '[2026-12-27 16:52:07Z #1] [ID:0] WARNING: Scaleform.SwlPad - front 1 0\n' >> "$T/ClientLog.txt"; sleep 2; }
A=1000 B=2000 X=4000; cast() { pad 0 1; sleep .15; pad $X 1; sleep .15; pad 0 1; sleep .15; }; up() { grep -c "a circle is up" "$T/swlpad.log"; }; gone() { grep -c "circle is gone" "$T/swlpad.log"; }; got() { grep -E '^(key|click|circle|placed|dragged|given)' "$T/out.txt" | tr -d '\r' | sed 's/^click .*/click/' | paste -sd,; }
begin place 17000
cast; till '[ $(up) = 1 ]'; till 'grep -q "a=\"1\"" $U/state.xml'; ck "the UI is told" 'grep -q "a=\"1\"" $U/state.xml'; pad $X 1; till '[ $(gone) = 1 ]'; pad 0; sleep .2; ck "and that it is gone" 'grep -q "a=\"0\"" $U/state.xml'
cast; pad 0; till '[ $(up) = 2 ]'; pad $A; sleep .9; pad 0; till '[ $(gone) = 2 ]'
cast; pad 0; till '[ $(up) = 3 ]'; pad $B; till '[ $(gone) = 3 ]'; pad 0; sleep .2; pad $A; sleep .15; pad 0; sleep .1; pad $B; sleep .15; pad 0; wait $H
want="key 51 ext0,circle,click,placed,key 51 ext0,circle,click,placed,key 51 ext0,circle,given up, thread right,key BC ext0,key 65 ext0"; ck "set down twice, given up once, then as ever: $(got)" '[ "$(got)" = "$want" ]'
begin noplace 7000; cast; pad 0; sleep .2; pad $A; sleep .15; pad 0; wait $H; ck "another client: said so, and left alone: $(got)" 'grep -q "place: this client is not as expected" $T/swlpad.log && [ "$(got)" = "key 51 ext0,circle,key BC ext0" ]'
rm -rf "$T/Data" "$T/ClientLog.txt" "$T/pad.txt"; [ $bad = 0 ] && echo "PASS place" || { tail -30 "$T/swlpad.log"; exit 1; }
