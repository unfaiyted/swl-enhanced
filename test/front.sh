#!/bin/bash
# The screens before the world in the real DLL: the buttons there, handing them to the UI, the pointer, and the change to the world and back, also over a swapped core.
cd "$(dirname "$0")/.."; T=build/test; U="$T/Data/Gui/Custom/Flash/SwlPad"; rm -rf "$T/Data"; mkdir -p "$U"; rm -f "$T/swlpad.log" "$T/out.txt"; sed "s/PointerMode=0/PointerMode=1/; /FrontEnd=0/d" test/test.ini > "$T/swlpad.ini"; cp build/swlpad_core.dll "$T/"
say() { printf '[2026-12-27 16:52:07Z #1] [ID:0] WARNING: Scaleform.SwlPad - %s\n' "$@" >> "$T/ClientLog.txt"; }
pad() { echo "$*" > "$T/p.new"; mv "$T/p.new" "$T/pad.txt"; }; tap() { pad "$1" 0 0; sleep .25; pad 0 0 0; sleep .25; }
till() { local i=0; until eval "$1" 2>/dev/null || [ $i -ge 120 ]; do sleep .1; i=$((i+1)); done; [ $i -lt 120 ] || { echo "gave up waiting for: $1"; bad=1; }; }
bad=0; ck() { if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; bad=1; fi; }; got() { grep -E '^(key|click|wheel)' "$T/out.txt" | tr -d '\r' | sed 's/^click .*/click/' | paste -sd,; }; swap() { local n=$(grep -c RELOADED "$T/swlpad.log"); cp build/swlpad_core.dll "$T/c.new"; mv "$T/c.new" "$T/swlpad_core.dll"; till "[ \$(grep -c RELOADED $T/swlpad.log) -gt $n ]"; sleep .8; }
A=1000 B=2000 Y=8000 L3=40 DOWN=2 START=10; pad 0 0 0; rm -f "$T/ClientLog.txt"; say "front 1 0"; sleep 1.2 # said in the last session
FAKE_PAD=front FAKE_MS=30000 ./test/headless.sh > /dev/null & H=$!; till 'grep -q "before the world" $T/swlpad.log && grep -q "pointer mode: on" $T/swlpad.log'; sleep .5
tap $A; tap $B; tap $Y; tap $L3; tap $DOWN; cp "$U/state.xml" "$T/s1"; say "front 2 1"; till 'grep -q "l=\"2\"" $U/state.xml'; tap $A; tap $DOWN; cp "$U/state.xml" "$T/s2"; pad 0 0 90; till 'grep -q "l=\"1\"" $U/state.xml'; pad 0 0 0; sleep .2; tap $A
say "front 3 2"; sleep .3; tap $START; say "enter 9 now"; sleep .3; swap; tap $DOWN; say "front 4 0"; till 'grep -q "l=\"0\"" $U/state.xml'; sleep .2; tap $A; swap; tap $A; say "front 5 3"; till '[ $(tail -n 5 $T/swlpad.log | grep -c "before the world") = 1 ]'; sleep .3; tap $A; say "front 6 0"; sleep .3; tap $A
wait $H; ck "unknown at first, although an old log says world" 'grep -q "l=\"1\"" $T/s1'; ck "the UI gets the presses" 'grep -q "l=\"2\" .*k=\"[0-9]*1201\"" $T/s2'
want="click,key 1B ext0,key 28 ext1,click,key 1B ext0,key 28 ext1,key BC ext0,key BC ext0,click,key BC ext0"; ck "keys and clicks: $(got)" '[ "$(got)" = "$want" ]'
rm -rf "$T/Data" "$T/ClientLog.txt" "$T/pad.txt" "$T/s1" "$T/s2"; cp test/test.ini "$T/swlpad.ini"; [ $bad = 0 ] && echo "PASS front" || { tail -30 "$T/swlpad.log"; exit 1; }
