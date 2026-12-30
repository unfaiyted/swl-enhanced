#!/bin/bash
# Lines that go straight to the game (DirectChat=1), in the real DLL: each one once, with its Enter, never without a press of send, also after a new core, and not at all if the client is not as expected.
cd "$(dirname "$0")/.." || exit 1; T=build/test; U="$T/Data/Gui/Custom/Flash/SwlPad"; S="$U/state.xml"; Y="$U/typed.xml"; L="$T/swlpad.log"; bad=0; ck() { if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; bad=1; fi; }; N=0
say() { for s in "$@"; do N=$((N+1)); printf '[2026-12-27 16:52:07Z #1] [ID:0] WARNING: Scaleform.SwlPad - %s\n' "${s/@/$N}" >> "$T/ClientLog.txt"; done; }
till() { local i=0; until eval "$1" 2>/dev/null || [ $i -ge 120 ]; do sleep .1; i=$((i+1)); done; [ $i -lt 120 ] || { echo "FAIL gave up waiting for: $1"; tail -15 "$L"; kill $H; wait $H 2>/dev/null; exit 1; }; }
key() { echo "$1" > "$T/p.new"; mv "$T/p.new" "$T/press.txt"; }; q() { till "grep -q 'q=\"$1\"' \$S"; }; give() { printf '%s' "$1" > "$T/s.new"; mv "$T/s.new" "$T/say.txt"; till '[ ! -e $T/say.txt ]'; }
written() { key "0D 48 0D"; till "grep -q 'v=\"0\".*s=\"$1\"' \$Y"; } # the player writes h and presses Enter
tidy() { rm -f build/test/press.txt build/test/say.txt build/test/go.txt build/test/notab.txt build/test/closed.txt; }
begin() {
  rm -rf build/test/Data; mkdir -p "$U"; tidy; rm -f build/test/swlpad.log; sed "s/^FreeCamera/DirectChat=1\nFreeCamera/" test/test.ini > "$T/swlpad.ini"; : > "$T/ClientLog.txt"; cp build/swlpad_core.dll build/faultrep.dll "$T/"; sleep 1.1
  FAKE_DO=$1 FAKE_MS=$2 ./test/headless.sh > /dev/null & H=$!; till 'grep -q "typing: ready" $L'; till '[ $((i%8)) != 0 ] || say "front @ 0" "hidden @ 2"; grep -q "w=\"[26]\"" $S'; sleep .3 # said again until it is heard, as the UI does
}
begin direct 26000; q 000001; give "/tell Ann "; give "/swlpaddirect 1 /padecho"; say "enter @ now"; q 000012
give "/swlpaddirect 2 /say nobody wrote this"; say "enter @ now"; q 000023; sleep .3
written 1; give "/swlpaddirect 3 /tell Ann-Marie grüß dich, привет 你好 <b> & 100%"; sleep .3; early=$(grep -c 'q="000012"\|q="000032"' "$S"); say "enter @ now"; q 000032; give "/swlpaddirect 3 /tell Ann-Marie again"; say "enter @ now"; sleep .4
written 2; : > "$T/notab.txt"; sleep .3; give "/swlpaddirect 4 /sit"; say "enter @ now"; q 000042; rm -f build/test/notab.txt; written 3; give "/swlpaddirect 5 /say too late"; q 000053
cp build/swlpad_core.dll "$T/c.new"; mv "$T/c.new" "$T/swlpad_core.dll"; till '[ $(grep -c "chat: listening" $L) -ge 2 ]'; till '[ $((i%8)) != 0 ] || say "front @ 0" "hidden @ 2"; grep -q "q=\"000001\"" $S'; sleep .3; give "/swlpaddirect 1 /padecho"; say "enter @ now"; q 000012; written 1; give "/swlpaddirect 2 /reply after a new core"; say "enter @ now"; q 000022
sed -i "s/^DirectChat=1/DirectChat=0/" "$T/swlpad.ini"; q 000000; give "/tell Bob "; wait $H; O=$(tr -d '\r' < "$T/out.txt")
ck "each line once, in order, letter for letter" '[ "$(grep "^said" <<< "$O")" = "said 1: /padecho
said 2: /tell Ann-Marie grüß dich, привет 你好 <b> & 100%
said 3: /sit
said 4: /padecho
said 5: /reply after a new core" ]'; ck "not before its Enter" '[ $early = 0 ]'
ck "without a tab in use the first one takes it" '[ $(grep -c "^first tab" <<< "$O") = 1 ]'
I=$(grep "^chat input" <<< "$O" | paste -sd";"); ck "the game sees none of it in its chat input, and all of its own ($I)" '[ "$I" = "chat input: /tell Ann ;chat input: /tell Bob " ]'
ck "no Enter for a line of ours goes on to a window" '! grep -q "window key 0D" <<< "$O"'
ck "the log counts them" '[ $(grep -c "line [0-9]* went straight to the game, once" $L) = 5 ] && [ $(grep -c "was not taken" $L) = 2 ]'
ck "no text and no name in the log" '! grep -q "Ann\|Bob\|padecho\|/sit\|nobody\|too late" $L'
begin moved 9000; sleep 2; say "enter @ now"; sleep .5; wait $H; O=$(tr -d '\r' < "$T/out.txt")
ck "another client: both ways refused, nothing touched" 'grep -q "direct way was not found" $L && grep -q "own links were not found" $L && grep -q "cannot be kept unseen" $L && grep -q "q=\"000000\"" $S && grep -q "window key 0D" <<< "$O"'
rm -rf build/test/Data; tidy; rm -f build/test/ClientLog.txt; cp test/test.ini "$T/swlpad.ini"; [ $bad = 0 ] && echo "PASS direct" || { cat "$L"; tail -40 <<< "$O"; exit 1; }
