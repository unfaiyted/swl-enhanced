#!/bin/bash
# The Escape key of the keyboard closes whatever of ours is open, once, and the game hears nothing of that press. With nothing open it is the game's, and so is the controller's own Escape always.
cd "$(dirname "$0")/.."; T=build/test; U="$T/Data/Gui/Custom/Flash/SwlPad"; S="$U/state.xml"; L="$T/swlpad.log"; rm -rf "$T/Data"; mkdir -p "$U"; rm -f "$L" "$T/out.txt" "$T/press.txt"; sed 's/^B=NUM5/B=ESC/' test/test.ini > "$T/swlpad.ini"; cp build/swlpad_core.dll "$T/"; : > "$T/ClientLog.txt"; q=0; bad=0
say() { q=$((q+1)); printf '[2026-12-28 16:52:07Z #1] [ID:0] WARNING: Scaleform.SwlPad - %s\n' "${1/ / $q }" >> "$T/ClientLog.txt"; }; key() { echo "$1" > "$T/p.new"; mv "$T/p.new" "$T/press.txt"; }; ck() { if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; bad=1; fi; }
till() { local i=0; until eval "$1" 2>/dev/null || [ $i -ge 60 ]; do sleep .1; i=$((i+1)); done; [ $i -lt 60 ] || { echo "FAIL gave up waiting for: $1"; bad=1; }; }; at() { echo $((10#$(sed "s/.* $1=\"\([0-9]*\)\".*/\1/" "$S"))); }; last() { sed 's/.*\(..\)"\/>/\1/' "$S"; }
hit() { key "$1"; till '[ ! -e $T/press.txt ]'; till "[ \$(at m) = ${2:-0} ]"; sleep .5; }; open() { say "screen $1"; till "[ \$(at m) = ${1%+} ]"; sleep .1; }; shut() { grep -c "Escape: closes ours" "$L"; }
echo "0 0 0" > "$T/pad.txt"; FAKE_PAD=front FAKE_DO=chat FAKE_MS=32000 ./test/headless.sh > /dev/null & H=$!; till 'grep -q "game focus: 1" $L'; till 'grep -q "typing: ready" $L'; sleep .6
open 9; n=$(at n); hit 1B; ck "a full screen, and the UI hears of it" '[ "$(at n)" = $((n+1)) ] && [ "$(last)" = 99 ] && [ "$(shut)" = 1 ]'
open 9; say "deep $(at g) 1"; sleep .3; hit 21B; ck "a question in it, the key held: once" '[ "$(at n)" = $((n+2)) ] && [ "$(shut)" = 2 ]'
open 21+; hit 1B; ck "one beside the game" '[ "$(shut)" = 3 ]'; open 14; hit 1B; ck "the on-screen keyboard is only left" '[ "$(shut)" = 4 ] && [ "$(at n)" = $((n+3)) ]'
say "beside 1"; sleep .4; hit 1B; ck "the map beside the game" '[ "$(shut)" = 5 ] && [ "$(at n)" = $((n+4)) ]'; open 15; hit 1B; ck "the chat window" '[ "$(shut)" = 6 ]'
say "hidden 2"; sleep .4; open 21+; say "type /tell Ann "; till 'grep -q "v=\"1\"" $U/typed.xml'; hit 1B 21; ck "while something is typed it only ends that" 'grep -q "v=\"0\"" $U/typed.xml && [ "$(shut)" = 6 ]'; hit 1B; ck "the next one closes" '[ "$(shut)" = 7 ]'
E1=$(tr -d '\r' < "$T/out.txt" | grep -cE '^(key|up) 1B|polled Esc'); ck "none of them reached the game" '[ $E1 = 0 ]'
open 21+; say "press ESC"; till '[ $(at m) = 0 ]'; sleep .5; ck "the Escape of the controller is the game's" '[ "$(tr -d "\r" < $T/out.txt | grep -c "^key 1B")" = 1 ] && [ "$(shut)" = 7 ]'
hit 1B; ck "nothing open: the key is the game's" '[ "$(tr -d "\r" < $T/out.txt | grep -c "^key 1B")" = 2 ] && [ "$(tr -d "\r" < $T/out.txt | grep -c "^up 1B")" = 2 ] && [ "$(shut)" = 7 ]'
say "chatfocus 1"; open 21+; say "beside 1"; sleep .4; hit 1B 21; ck "a text field of the game comes first" '[ "$(tr -d "\r" < $T/out.txt | grep -c "^key 1B")" = 3 ] && [ "$(shut)" = 7 ]'; say "press NONE"; till '[ $(at m) = 0 ]'; sleep .3; open 9; hit 1B; ck "but not before a full screen of ours" '[ "$(shut)" = 8 ]'
wait $H; rm -rf "$T/Data" "$T/ClientLog.txt" "$T/pad.txt" "$T/press.txt"; cp test/test.ini "$T/swlpad.ini"; [ $bad = 0 ] && echo "PASS escape" || { tail -40 "$L"; tr -d '\r' < "$T/out.txt" | grep -E "1B|Esc"; exit 1; }
