#!/bin/bash
# The dodge is Shift alone, and to the client Shift with another key that is down is something else (Shift+1 an item). So an ability key that is held goes up first, walking goes on, and Shift is short.
cd "$(dirname "$0")/.."; T=build/test; bad=0; ck() { if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; bad=1; fi; }; got() { grep -E '^(key|UP)' "$T/out.txt" | tr -d '\r' | sed 's/ ext.*//' | paste -sd,; }
till() { local i=0; until eval "$1" 2>/dev/null || [ $i -ge 150 ]; do sleep .05; i=$((i+1)); done; }; pad() { echo "$*" > "$T/p.new"; mv "$T/p.new" "$T/pad.txt"; }
sed 's/^A=COMMA/A=1\nRB=SHIFT/' test/test.ini > "$T/swlpad.ini"; cp build/swlpad_core.dll "$T/"; rm -f "$T/swlpad.log" "$T/out.txt"; pad 0 0 0; FAKE_PAD=front FAKE_MS=6500 ./test/headless.sh > /dev/null & H=$!
A=1000 R1=200 AR=1200; till 'grep -q "game focus: 1" $T/swlpad.log'; sleep .8; pad $R1 0 0; sleep .08; pad 0 0 0; sleep .1; pad $R1 0 0; sleep .3; pad 0 0 0; sleep .7
pad $A 0 0; sleep .3; pad $AR 0 0; sleep .08; pad $A 0 0; sleep .1; pad $AR 0 0; sleep .3; pad 0 0 0; sleep .3; wait $H
ck "Shift alone, then with a key down: that one goes up before ($(got))" '[ "$(got)" = "key 10,key 31,UP 1,key 10" ]'; ck "said in the log" 'grep -q "dodge: sent, presses [0-9]* ms apart, standing$" <(tr -d "\r" < $T/swlpad.log) && grep -q "let go of an ability key first" $T/swlpad.log'
rm -f "$T/pad.txt"; cp test/test.ini "$T/swlpad.ini"; [ $bad = 0 ] && echo "PASS dodge" || { grep -E "dodge|focus|error" "$T/swlpad.log"; echo "FAIL dodge"; exit 1; }
