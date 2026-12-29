#!/bin/bash
# Autorun in the real DLL: L1 + left stick keeps the key down after both are let go, the other way ends it, and so does a window; L3 is its switch and never reaches the game.
cd "$(dirname "$0")/.."; T=build/test; U="$T/Data/Gui/Custom/Flash/SwlPad"; rm -rf "$T/Data"; mkdir -p "$U"; rm -f "$T/swlpad.log" "$T/out.txt"; sed "s/^LB=CTRL.*/&\nL3=MOUSE3/" test/test.ini > "$T/swlpad.ini"; cp build/swlpad_core.dll "$T/"; : > "$T/ClientLog.txt"
pad() { echo "$1 $2 0" > "$T/p.new"; mv "$T/p.new" "$T/pad.txt"; }; bad=0; ck() { if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; bad=1; fi; }
till() { local i=0; until eval "$1" 2>/dev/null || [ $i -ge 80 ]; do sleep .1; i=$((i+1)); done; [ $i -lt 80 ] || { echo "FAIL gave up waiting for: $1"; bad=1; }; }
runs() { grep -c "autorun: on" "$T/swlpad.log"; }; ends() { grep -c "autorun: off" "$T/swlpad.log"; }; n() { grep -cE "^$1 $2( |$)" <(tr -d '\r' < "$T/out.txt"); }; down() { [ $(( $(n key $1) - $(n up $1) )) -gt 0 ]; }
L1=100 L3=40; pad 0 0; FAKE_PAD=front FAKE_MS=20000 ./test/headless.sh > /dev/null & H=$!; till 'grep -q "controller 0 connected" $T/swlpad.log'; sleep 1
pad 0 90; sleep .4; ck "walking: the key is down" 'down 44'; pad $L1 90; sleep .4; pad 0 0; sleep .4; ck "L1 while walking starts nothing" '[ $(runs) = 0 ] && ! down 44'
pad $L1 0; sleep .3; pad $L1 90; till '[ $(runs) = 1 ]'; pad 0 0; sleep .6; ck "L1 + left stick: runs on" 'down 44'
pad 0 -90; till '[ $(ends) = 1 ]'; pad 0 0; sleep .4; ck "the other way: stands still" '! down 44 && ! down 41'
pad $L3 0; till '[ $(runs) = 2 ]'; pad 0 0; sleep .4; pad $L3 0; till '[ $(ends) = 2 ]'; pad 0 0; sleep .4; ck "L3: forward, and again: stands" '[ $(grep -c "^UP W" $T/out.txt) = 1 ]'
pad $L3 0; till '[ $(runs) = 3 ]'; pad 0 0; sleep .3; printf '[2026-12-27 16:52:07Z #1] [ID:0] WARNING: Scaleform.SwlPad - screen 1 2\n' >> "$T/ClientLog.txt"; till '[ $(ends) = 3 ]'; sleep .4; ck "a window ends it" '[ $(grep -c "^UP W" $T/out.txt) = 2 ]'
wait $H; ck "forward it was, twice" 'grep -q "W downs 2 " $T/out.txt'; ck "L1 and L3 never reached the game" '! grep -qiE "mbutton|middle|^key (11|A2)" $T/out.txt'
rm -rf "$T/Data" "$T/ClientLog.txt" "$T/pad.txt"; [ $bad = 0 ] && echo "PASS autorun" || { tr -d '\r' < "$T/out.txt" | tail -20; tail -20 "$T/swlpad.log"; exit 1; }
