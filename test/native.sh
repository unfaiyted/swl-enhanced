#!/bin/bash
# Mode=2, the game's own controls (docs/native.md), with the real DLL: no controller is used and no key pressed; that a button of one is pressed is only told to the UI, commands and settings go on working, and switching both ways works while the game runs.
cd "$(dirname "$0")/.."; T=build/test; L="$T/swlpad.log"; U="$T/Data/Gui/Custom/Flash/SwlPad"; rm -rf "$T/Data"; mkdir -p "$U"; rm -f "$L" "$T/out.txt"; cp build/swlpad_core.dll "$T/"; : > "$T/ClientLog.txt"
sed 's/^\[Settings\]/[Settings]\nMode=2/' test/test.ini > "$T/swlpad.ini"
bad=0; ck() { if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; bad=1; fi; }
till() { local i=0; until eval "$1" 2>/dev/null || [ $i -ge 80 ]; do sleep .1; i=$((i+1)); done; [ $i -lt 80 ] || { echo "FAIL gave up waiting for: $1"; bad=1; }; }
say() { printf '[2026-12-27 16:52:07Z #1] [ID:0] WARNING: Scaleform.SwlPad - %s\n' "$@" >> "$T/ClientLog.txt"; }
keys() { tr -d '\r' < "$T/out.txt" | grep -cE '^(key|xbutton|wheel)'; }; pad() { echo "$1" > "$T/pad.tmp"; mv "$T/pad.tmp" "$T/pad.txt"; }; times() { grep -c "$1" "$L"; }
A=1000; pad "$A 90 90"; FAKE_PAD=front FAKE_MS=30000 ./test/headless.sh > /dev/null & H=$!
till 'grep -q "own controls: no controller" $L'; sleep 2; say "front 1 0" "press 2 SHIFT+P" "screen 3 1" "enter 4 now" "act 5 Q" "hidden 6 2" "look 7 use" "type 8 /tell Somebody "; sleep 1.5
ck "started so: the controller is not even looked for" '[ $(times "controller 0 connected") = 0 ]'; ck "no key, no mouse, whatever the UI asks for ($(keys))" '[ $(keys) = 0 ]'; ck "no window of ours" 'grep -q "m=\"00\"" $U/state.xml && ! grep -q "menu opened" $L'
r() { sed 's/.* r="\([0-9]*\)".*/\1/' $U/state.xml; }; opened() { times "a controller is there. Only its buttons"; }
pad "0 0 0"; till '[ $(opened) = 1 ]'; sleep .5; r0=$(r); pad "0 90 90"; sleep .5; ck "a stick is no press ($r0)" '[ "$r0" -gt 0 ] && [ "$(r)" = "$r0" ]'; pad "$A 0 0"; sleep .5; pad "0 0 0"; sleep .3; ck "PickUp: the UI hears of one press, and nobody else ($(r))" '[ "$(r)" = "$(printf %02d $((10#$r0 % 99 + 1)))" ] && [ $(keys) = 0 ] && [ $(times "controller 0 connected") = 0 ]'
say "set 90 Settings.PickUp=0"; till '[ "$(r)" = 00 ]'; ck "PickUp=0: no controller is looked for" '[ $(opened) = 1 ]'; say "set 91 Settings.PickUp=1"; till '[ $(opened) = 2 ]'
say "set 9 Bar.Scale=77"; till 'grep -q "^Scale=77" $T/swlpad.ini'; till 'grep -q "Bar.Scale\" v=\"77\"" $U/bar.xml'; ck "settings are still saved" 'grep -q "Bar.Scale\" v=\"77\"" $U/bar.xml'
pad "0 0 0"; say "screen 20 33"; till 'grep -q "menu opened (33)" $L'; till 'grep -q "controller 0 connected" $L'; sleep .8; c=$(sed 's/.* n="0*\([0-9]*\)".*/\1/' $U/state.xml); pad "$A 90 90"; sleep .4; pad "0 0 0"; sleep .3
ck "a window of the small UI: the controller chooses in it, and the game hears nothing ($(keys))" '[ "$(sed "s/.* n=\"0*\([0-9]*\)\".*/\1/" $U/state.xml)" -gt ${c:-0} ] && [ $(keys) = 0 ] && grep -q "m=\"33\"" $U/state.xml'
pad "2000 0 0"; till 'grep -q "m=\"00\"" $U/state.xml'; pad "$A 90 90"; sleep .4; pad "0 0 0"; till 'grep -q "the controller is let go of" $L'; pad "$A 90 90"; sleep 1.2; ck "closed with Circle: the controller is let go of, and nothing of it has reached the game" '[ $(keys) = 0 ] && [ $(times "controller 0 connected") = 1 ]'
pad "$A 0 0"; sleep .2; say "set 10 Settings.Mode=0"; till '[ $(times "controller 0 connected") = 2 ]'; sleep .8; ck "the button that woke the controller does nothing in the game ($(keys))" '[ $(keys) = 0 ]'; pad "0 0 0"; sleep .3; pad "$A 0 0"; sleep .3; pad "0 0 0"; till '[ $(keys) -gt 0 ]'; ck "controller mode: the controller works at once" 'grep -q "Settings.Mode\" v=\"0\"" $U/bar.xml'
say "screen 11 1"; till 'grep -q "menu opened" $L'; pad "0 90 0"; sleep .3; say "set 12 Settings.Mode=2"; till '[ $(times "own controls: no controller") = 2 ]'; sleep .3; n=$(keys); ck "and back: our window closes" 'grep -q "m=\"00\"" $U/state.xml'
pad "$A 90 90"; sleep 1.5; ck "no key any more ($n, $(keys))" '[ $(keys) = $n ]'; pad "0 0 0"
say "set 13 Settings.Mode=0"; till '[ $(times "controller 0 connected") = 3 ]'; sleep .8; pad "0 90 0"; sleep .5; say "set 14 Settings.Mode=2"; till '[ $(times "own controls: no controller") = 3 ]'; sleep .3
ck "walking when it is switched: the key is let go of" '[ "$(tr -d "\r" < $T/out.txt | grep -c "^key 44")" -ge 1 ] && tr -d "\r" < $T/out.txt | grep -q "^up 44"'
wait $H; rm -rf "$T/Data" "$T/ClientLog.txt" "$T/pad.txt"; cp test/test.ini "$T/swlpad.ini"; [ $bad = 0 ] && echo "PASS native" || { tr -d '\r' < "$T/out.txt" | tail -20; tail -25 $L; exit 1; }
