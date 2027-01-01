#!/bin/bash
# "Exit game", and: Circle goes back one step in the real DLL: handed to the UI while that says there is a step, closing otherwise, when held, and when nobody answers; nothing of it reaches the game, also over a swapped core.
cd "$(dirname "$0")/.."; T=build/test; U="$T/Data/Gui/Custom/Flash/SwlPad"; rm -rf "$T/Data"; mkdir -p "$U"; rm -f "$T/swlpad.log" "$T/out.txt"; cp test/test.ini "$T/swlpad.ini"; cp build/swlpad_core.dll "$T/"; : > "$T/ClientLog.txt"; q=0
say() { q=$((q+1)); printf '[2026-12-27 16:52:07Z #1] [ID:0] WARNING: Scaleform.SwlPad - %s\n' "${1/ / $q }" >> "$T/ClientLog.txt"; }
pad() { echo "$1 0 0" > "$T/p.new"; mv "$T/p.new" "$T/pad.txt"; }; bad=0; ck() { if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; bad=1; fi; }
till() { local i=0; until eval "$1" 2>/dev/null || [ $i -ge 80 ]; do sleep .1; i=$((i+1)); done; [ $i -lt 80 ] || { echo "FAIL gave up waiting for: $1"; bad=1; }; }
at() { echo $((10#$(sed "s/.* $1=\"\([0-9]*\)\".*/\1/" "$U/state.xml"))); }; shut() { grep -c "menu closed" "$T/swlpad.log"; }; open() { local n=$(grep -c "menu opened" "$T/swlpad.log"); say "screen 2"; till "[ \$(grep -c 'menu opened' $T/swlpad.log) -gt $n ] && [ \$(at m) = 2 ]"; id=$(at g); }
B=2000 START=10; pad 0; FAKE_PAD=front FAKE_MS=32000 ./test/headless.sh > /dev/null & H=$!; till 'grep -q "controller 0 connected" $T/swlpad.log'; sleep 1
open; say "quit now"; sleep .4; ck "exit game: only from the main menu" '! grep -q "exit game" $T/swlpad.log && [ "$(at m)" = 2 ]'; say "deep $id 1"; sleep .3; n=$(at n); pad $B; till "[ \$(at n) = $((n+1)) ]"; say "back $id $((n+1))"; sleep .2; pad 0; sleep .9; ck "handed to the UI, answered, still open" '[ "$(at m)" = 2 ] && [ "$(shut)" = 0 ] && grep -q "k=\"[0-9]*13\"" $U/state.xml'
pad $B; sleep .2; pad 0; till 'grep -q "did not answer Circle" $T/swlpad.log'; ck "no answer closes" '[ "$(at m)" = 0 ] && [ "$(at g)" = 0 ]'
old=$id; open; say "deep $old 1"; sleep .3; pad $B; till '[ $(shut) = 2 ]'; pad 0; sleep .2; ck "a late line about the last opening does nothing" '[ "$(at m)" = 0 ] && [ "$(at n)" = '$((n+2))' ]'
open; say "deep $id 1"; sleep .3; pad $B; till "[ \$(at n) = $((n+3)) ]"; say "back $id $((n+3))"; till 'grep -q "Circle was held" $T/swlpad.log'; sleep .6; pad 0; sleep .2; ck "held closes, and the UI hears of it" '[ "$(at m)" = 0 ] && [ "$(at n)" = '$((n+4))' ] && grep -q "k=\"[0-9]*98\"" $U/state.xml'
open; say "deep $id 1"; sleep .3; say "front 0"; sleep .2; pad $B; till '[ $(shut) = 4 ]'; pad 0; sleep .2; ck "forgotten when the UI starts again" '[ "$(at n)" = '$((n+4))' ]'
open; say "deep $id 1"; sleep .3; pad $START; till '[ $(shut) = 5 ]'; pad 0; sleep .2; ck "Options closes" '[ "$(at m)" = 0 ]'
say "screen 3"; till '[ $(at m) = 3 ]'; say "quit now"; till '[ $(shut) = 6 ]'; sleep .3; ck "exit game: the menu goes" 'grep -q "exit game: asked" $T/swlpad.log && [ "$(at m)" = 0 ]'
open; say "deep $id 1"; sleep .3; r=$(grep -c RELOADED "$T/swlpad.log"); cp build/swlpad_core.dll "$T/c.new"; mv "$T/c.new" "$T/swlpad_core.dll"; till "[ \$(grep -c RELOADED $T/swlpad.log) -gt $r ] && [ \$(at m) = 0 ]"; sleep 1
ck "none of it reached the game" '! grep -qE "^(key|up)" $T/out.txt'; pad $B; sleep .3; pad 0; wait $H
ck "exit game: the window was asked to close, once" '[ "$(grep -c "^close" $T/out.txt)" = 1 ]'
keys=$(grep -E '^key' $T/out.txt | tr -d '\r' | paste -sd,); ck "after a swapped core Circle is the game's again, once ($keys)" '[ "$keys" = "key 65 ext0" ]'
# another window is in front for a moment, from 3.2 to 3.5 s, and Cross stays held
held() { tr -d '\r' < $T/out.txt | grep -c "^key BC"; }; focus() { grep -c "game focus: 1" "$T/swlpad.log"; }; rm -f build/test/swlpad.log build/test/out.txt; pad 0; FAKE_PAD=front FAKE_DO=focus FAKE_MS=9000 ./test/headless.sh > /dev/null & H=$!; till '[ $(focus) = 1 ]'; sleep .5; pad 1000; till '[ $(held) = 1 ]'; till '[ $(focus) = 2 ]'; sleep 1; ck "held while another window was in front: no second press" '[ $(held) = 1 ]'
pad 0; sleep .3; pad 1000; sleep .5; ck "let go and pressed: it counts" '[ $(held) = 2 ]'; pad 0; wait $H
rm -rf "$T/Data" "$T/ClientLog.txt" "$T/pad.txt"; [ $bad = 0 ] && echo "PASS steps" || { tail -30 "$T/swlpad.log"; exit 1; }
