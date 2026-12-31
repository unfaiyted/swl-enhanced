#!/bin/bash
# Mode=1, our hotbars for mouse and keyboard (docs/styles.md), with the real DLL: a key of a slot becomes the game's own key, once, down and up; never while somebody types, with a pointer of the game, before the UI has said so, or in another style.
cd "$(dirname "$0")/.."; T=build/test; L="$T/swlpad.log"; U="$T/Data/Gui/Custom/Flash/SwlPad"; S="$U/state.xml"; q=0; bad=0; rm -rf "$T/Data"; mkdir -p "$U"; rm -f "$L" "$T/out.txt" "$T/press.txt"; cp build/swlpad_core.dll build/faultrep.dll "$T/"; : > "$T/ClientLog.txt"
sed 's/^\[Settings\]/[Settings]\nMode=1\nHotbarTrial=1/' test/test.ini > "$T/swlpad.ini"; printf '\n[Style1]\nB1=ITEM7000001\nB2=E\n' >> "$T/swlpad.ini"
ck() { if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; bad=1; fi; }; till() { local i=0; until eval "$1" 2> /dev/null || [ $i -ge 120 ]; do sleep .1; i=$((i+1)); done; [ $i -lt 120 ] || { echo "FAIL gave up waiting for: $1"; bad=1; }; }
say() { q=$((q+1)); printf '[2026-12-28 16:52:07Z #1] [ID:0] WARNING: Scaleform.SwlPad - %s\n' "${1/ / $q }" >> "$T/ClientLog.txt"; }; out() { tr -d '\r' < "$T/out.txt"; }; n() { out | grep -cE "^$1( |$)"; }; at() { echo $((10#$(sed "s/.* $1=\"\([0-9]*\)\".*/\1/" "$S"))); }
key() { echo "$1" > "$T/p.new"; mv "$T/p.new" "$T/press.txt"; till '[ ! -e $T/press.txt ]'; sleep "${2:-.6}"; }
FAKE_PAD=front FAKE_DO=chat FAKE_MS=40000 ./test/headless.sh > /dev/null & H=$!; till 'grep -q "typing: ready" $L'; till 'grep -q "our hotbars for mouse and keyboard" $L'; key 803; say "front 0"; sleep 1
key 31; ck "before the UI has spoken the key is the game's" '[ $(n "key 31") = 1 ] && [ $(n "key 51") = 0 ]'
say "chatfocus 0"; sleep .5; key 31; ck "1 is the first ability: the game's Q once, and no 1" '[ $(n "key 31") = 1 ] && [ $(n "key 51") = 1 ] && [ $(n "up 51") = 1 ]'; ck "the UI hears which slot" '[ $(($(at p) % 64)) = 0 ]'
key 231 1; ck "held: one press, and one end" '[ $(n "key 51") = 2 ] && [ $(n "up 51") = 2 ] && [ $(n "key 31") = 1 ]'
key 33; ck "3 is the game's 1, which is not taken for ours again" '[ $(n "key 31") = 2 ] && [ $(n "key 33") = 0 ] && [ $(n "key 51") = 2 ]'
c=$(n "click [0-9,]*"); key 32; ck "2 is one left click" '[ $(n "click [0-9,]*") = $((c+1)) ] && [ $(n "key 32") = 0 ]'
u=$(at u); key 4031; ck "Alt and 1: the item of the second hotbar, once, and no key" '[ $(at u) = $((u+1)) ] && [ $(at i) = 7000001 ] && [ $(n "key 31") = 2 ]'; key 4032; ck "Alt and 2: the game's E" '[ $(n "key 45") = 1 ] || out | grep -q "^up 45"'
u=$(at u); key 09; ck "Tab is the next enemy for the UI, once, and the game hears nothing of it" '[ $(at u) = $((u+1)) ] && [ $(at i) = 3 ] && [ $(n "key 09") = 0 ]'; key 39; ck "9 is the potion: the game's Tab, and no enemy" '[ $(n "key 09") = 1 ] && [ $(at u) = $((u+1)) ]'
key 51; ck "Q itself goes on working" '[ $(n "key 51") = 3 ]'
say "chatfocus 1"; sleep .4; key "31 32"; ck "while somebody types every key is a letter" '[ $(n "key 31") = 3 ] && [ $(n "key 32") = 1 ] && [ $(n "key 51") = 3 ]'; say "chatfocus 0"; sleep .4; key "0D 31"; ck "nor just after Enter" '[ $(n "key 31") = 4 ] && [ $(n "key 51") = 3 ]'; sleep .5
key 804; key 31; ck "with a pointer of the game the keys are its own" '[ $(n "key 31") = 5 ] && [ $(n "key 51") = 3 ]'; key 803
say "act Q"; sleep .5; ck "a click on a slot is one press" '[ $(n "key 51") = 4 ] && [ $(n "up 51") = 4 ]'; say "act ENTER"; say "act MENU"; say "press M"; say "enter now"; say "screen 1"; sleep .6; ck "Enter, windows of the controller and the rest are refused" '[ $(n "key 0D") = 1 ] && [ $(n "key 4D") = 0 ] && ! grep -q "menu opened" $L'
ck "no controller is looked for" '! grep -q "controller 0 connected" $L'; say "set Style1.KeyA1=G"; till 'grep -q "^KeyA1=G" $T/swlpad.ini'; sleep 1.4; key 47; key 31; ck "another key at once, and the old one is the game's" '[ $(n "key 51") = 5 ] && [ $(n "key 47") = 0 ] && [ $(n "key 31") = 6 ]'
say "set Style1.TabKey=0"; till 'grep -q "^TabKey=0" $T/swlpad.ini'; sleep 1.4; u=$(at u); key 09; ck "switched off, Tab is the game's" '[ $(n "key 09") = 2 ] && [ $(at u) = $u ]'
say "set Settings.HotbarTrial=0"; till 'grep -q "hotbar: keys let go, another style" $L'; sleep .3; key "47 32"; ck "the trial is over: every key is the game's again" '[ $(n "key 47") = 1 ] && [ $(n "key 32") = 2 ] && [ $(n "key 51") = 5 ]'
wait $H; rm -rf "$T/Data" "$T/ClientLog.txt" "$T/press.txt"; cp test/test.ini "$T/swlpad.ini"; [ $bad = 0 ] && echo "PASS bars" || { tail -30 "$L"; out | tail -30; exit 1; }
