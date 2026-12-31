#!/bin/bash
# Rumble with the real DLL, the real addon and a stand-in XInput pad: events and /rumble test reach the motors, and these stop by themselves, with the addon and with the core.
cd "$(dirname "$0")/.."; T=build/test; U="$T/Data/Gui/Custom/Flash/SwlPad"; A="$T/swlpad/addons"; rm -rf "$T/swlpad" "$T/Data" "$T/Scripts"; mkdir -p "$U" "$A/rumble" "$T/Scripts"; rm -f "$T/swlpad.log" "$T/rumble.txt" "$T/pad.txt"
cp build/addons/rumble/* "$A/rumble/"; { cat test/test.ini; printf '\n[Addons]\nrumble=1\n'; } > "$T/swlpad.ini"; grep -q '^Source=xinput' "$T/swlpad.ini" || exit 1; : > "$T/ClientLog.txt"; cp build/swlpad_core.dll "$T/"; L="$T/swlpad.log"; R="$T/rumble.txt"
say() { printf '[2026-12-27 16:52:07Z #1] [ID:0] WARNING: Scaleform.SwlPad - %s\n' "$@" >> "$T/ClientLog.txt"; }
till() { local i=0; until eval "$1" 2>/dev/null || [ $i -ge 120 ]; do sleep .05; i=$((i+1)); done; }; seen() { grep -c . "$R" 2>/dev/null || echo 0; }; last() { tail -n 1 "$R" | cut -d' ' -f2-; }
FAKE_PAD=front FAKE_MS=17000 ./test/headless.sh > /dev/null & H=$!
till 'grep -q "addon rumble: started" $L'; till 'grep -q "game focus: 1" $L'; sleep .8; quiet=$(seen)
say "data 1 feelalive=1" "data 2 feellife=100"; sleep .2; say "data 3 feelhit=501 450"; till '[ $(seen) -ge 5 ]'; sleep .5; cp "$R" "$T/hit.txt"
id=$(sed -n "s/.*SwlPadCommand //p" "$T/Scripts/rumble" | tr -d "\r"); a=$(seen); say "command 4 $id test ready"; till '[ $(seen) -ge $((a+7)) ]'; sleep .3; tail -n +$((a+1)) "$R" > "$T/ready.txt"; till 'grep -q "Rumble 1 of 1" $U/say.xml'; cp "$U/say.xml" "$T/say.seen"
a=$(seen); say "command 5 $id test dead"; till '[ $(seen) -gt $a ]'; say "set 6 Addons.rumble=0"; till 'grep -q "addon rumble: stopped" $L'; sleep .3; off=$(last); say "set 7 Addons.rumble=1"; till '[ $(grep -c "addon rumble: started" $L) = 2 ]'; sleep .3
id=$(sed -n "s/.*SwlPadCommand //p" "$T/Scripts/rumble" | tr -d "\r"); a=$(seen); say "command 8 $id test dead"; till '[ $(seen) -gt $a ]'; cp build/swlpad_core.dll "$T/c.new"; mv "$T/c.new" "$T/swlpad_core.dll"; till 'grep -q "RELOADED" $L'; sleep .5; swap=$(last); mid=$(tail -n +$((a+1)) "$R" | cut -d' ' -f2- | paste -sd,)
wait $H; bad=0; ck() { if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; bad=1; fi; }
ck "nothing is written before something happens" '[ "$quiet" = 0 ]'
ck "a heavy hit is played and ends ($(cut -d' ' -f2- "$T/hit.txt" | paste -sd,))" '[ "$(cut -d" " -f2- "$T/hit.txt" | paste -sd,)" = "255 255,255 255,200 110,110 50,0 0,0 0" ]'
ck "/rumble test ready: light motor only, two taps, ends" '[ "$(cut -d" " -f2- "$T/ready.txt" | paste -sd,)" = "0 140,0 140,0 0,0 230,0 230,0 0,0 0" ]'
ck "and says which one" 'grep -q "Rumble 1 of 1, &quot;ready&quot;: the dodge is ready again" $T/say.seen'
ck "switched off in the middle: stops" '[ "$off" = "0 0" ]'
ck "core replaced in the middle: stops ($mid)" '[ "$swap" = "0 0" ] && [ "${mid%%,*}" = "255 255" ] && ! echo "$mid" | grep -q "70 0"'
rm -rf "$T/swlpad" "$T/Data" "$T/ClientLog.txt" "$T/Scripts" "$T/hit.txt" "$T/ready.txt" "$T/say.seen"; cp test/test.ini "$T/swlpad.ini"; [ $bad = 0 ] && echo "PASS rumble" || { cat "$L" "$R"; exit 1; }
