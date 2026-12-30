#!/bin/bash
# Funcom's launcher (ClientPatcher.exe) loads our DLL as well. Of the core and the addons nothing may happen there; the controller has a DLL of its own (swlpad_launcher.dll), here with a stand-in for the launcher. And whatever is wrong with that DLL, the launcher runs.
cd "$(dirname "$0")/.."; T=build/test; A="$T/swlpad/addons/test"; bad=0; ck() { if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; bad=1; fi; }
LD=$T/swlpad_launcher.dll; LL=$T/swlpad_launcher.log; O=$T/out.txt
fresh() { rm -rf "$T/swlpad" "$T/swlpad.log" "$T/marked" "$LD" "$LL" "$O" "$T"/shot.*; mkdir -p "$A"; cp "$T/testaddon.dll" "$A/addon.dll"; { cat test/test.ini; printf '\n[Addons]\ntest=1\n'; } > "$T/swlpad.ini"; cp build/swlpad_core.dll build/faultrep.dll "$T/"; echo "0 0 0" > "$T/pad.txt"; }
go() { fresh; FAKE_MS=4000 FAKE_EXE=$1 ./test/headless.sh > /dev/null & local h=$!; for i in {1..70}; do [ -e "$A/starting" ] && touch "$T/marked"; kill -0 $h 2>/dev/null || break; sleep .1; done; wait $h; }
cp "$T/fakegame.exe" "$T/ClientPatcher.exe"; go ClientPatcher.exe; ck "the launcher runs" 'grep -q "^frames " $O'; ck "nothing of ours in the launcher" '[ ! -e $T/swlpad.log ] && [ ! -e $T/marked ] && [ ! -e $A/starting ] && [ ! -e $LL ]'
go fakegame.exe; ck "in the game the addon starts" 'grep -q "\[test\] hello" $T/swlpad.log'; ck "and the part for the launcher does not" '[ ! -e $LL ]'
# --- whatever is wrong with it, the launcher runs to its end
cp "$T/fakelauncher.exe" "$T/ClientPatcher.exe"; run() { FAKE_MS=${ms:-2500} FAKE_PAD=f FAKE_EXE=ClientPatcher.exe ./test/headless.sh > /dev/null; }; whole='grep -q "time is up" $O && grep -q "^frames [1-9][0-9]" $O'; nothing="$whole"' && ! grep -qE "entries taken|click|something" $O'
fresh; echo "1000 0 0" > "$T/pad.txt"; run; ck "without the DLL" "$nothing"
fresh; head -c 60000 "$T/launcher_standin.dll" > "$LD"; run; ck "half a DLL" "$nothing && [ ! -e \$LL ]"
fresh; echo "not a program" > "$LD"; run; ck "something else under its name" "$nothing"
fresh; cp "$T/xinput1_4.dll" "$LD"; run; ck "another DLL under its name" "$nothing"
fresh; cp "$T/launcher_standin.dll" "$LD"; sed -i 's/^\[Settings\]/[Settings]\nLauncher=0/' "$T/swlpad.ini"; run; ck "Launcher=0" "$nothing && [ ! -e \$LL ]"
fresh; cp "$T/launcher_standin.dll" "$LD"; sed -i 's/^Mode=.*//; s/^\[Settings\]/[Settings]\nMode=2/' "$T/swlpad.ini"; run; ck "the game's own controls" "$nothing && grep -q 'no controller is read' \$LL"
fresh; cp build/swlpad_launcher.dll "$LD"; run; ck "the real one in a program it does not know" "$nothing && grep -q 'another version' \$LL"
fresh; cp "$T/launcher_standin.dll" "$LD"; FAKE_WRONG=code run; ck "other code" "$nothing && grep -q 'not as expected (a piece of code)' \$LL"
fresh; cp "$T/launcher_standin.dll" "$LD"; ms=9000 FAKE_WRONG=place run; ck "a button in another place: it lets go again" "$whole && ! grep -qE 'click|something' \$O && grep -q 'another launcher' \$LL && grep -q 'entries as before: yes' \$O"
# --- the controller. pad.txt: buttons, left stick sideways, right stick sideways
pad() { echo "$1 ${2:-0} 0" > "$T/pad.new"; mv "$T/pad.new" "$T/pad.txt"; }; tap() { pad "$1"; sleep .12; pad 0; sleep ${2:-.7}; }; sees() { for i in {1..60}; do grep -qE "$1" "$O" 2>/dev/null && return 0; sleep .1; done; return 1; }; logs() { for i in {1..60}; do grep -qE "$1" "$LL" 2>/dev/null && return 0; sleep .1; done; return 1; }
clicks() { grep -oE "click .*|START.*|ACCEPTED|box: .*|MAIL.*|mail.*" "$O" | tr -d '\r' | paste -sd,; }; shot() { rm -f "$T/shot.bmp"; touch "$T/shot.txt"; for i in {1..30}; do [ -e "$T/shot.bmp" ] && break; sleep .1; done; [ ! -e "$T/shot.bmp" ] || mv "$T/shot.bmp" "$T/launcher-$1.bmp"; }
begin() { fresh; cp "$T/launcher_standin.dll" "$LD"; [ -z "$1" ] || pad "$1"; FAKE_MS=${ms:-40000} FAKE_MAX=60 FAKE_PAD=f FAKE_EXE=ClientPatcher.exe ./test/headless.sh > /dev/null & H=$!; sees "entries taken" && logs "as expected"; }
cases() {
begin 1000; sleep 1.5; ck "Cross held since before: nothing is pressed" '[ -z "$(clicks)" ]'; ck "what is chosen can be seen" 'sees "something is drawn"'; pad 0; sleep .5; shot start
tap 4000 .8; ck "Square opens the options" '[ "$(clicks)" = "click m_OptionsButton" ]'; shot options; tap 1000 .8; tap 2; tap 1000 .8; ck "a line further down in the list of resolutions" '[ "$(clicks)" = "click m_OptionsButton,click m_Options.m_ResolutionDropdown,click row3" ]'
tap 2000 1; pad 0 100; sleep .15; pad 0 -100; sleep .15; pad 0; sleep .3; tap 2; tap 1000 1; ck "Circle back; down, Cross: a message box" 'grep -q "message box" $LL || [ -n "$(clicks | grep Account)" ]'; tap 1000 1; ck "Cross confirms the button chosen there: no" 'sees "box: 7"'
tap 8; tap 1000 1; tap 1000 .3; tap 2000 .3; ck "a window with a field in it is left alone" 'sees "mail left alone" && ! grep -q MAIL $O'; sleep .5
for i in 1 1 8 8 8 1; do tap $i .2; done; pad 1000; sleep .1; pad 0; sleep .1; pad 1000; sleep .1; pad 0; sleep .1; pad 1000; sleep .1; pad 0; sleep 1; ck "Cross three times on the corner: it asks once and nothing is answered" '[ "$(clicks | grep -o i_Exit | wc -l)" = 1 ] && ! grep -qE "click (YES|NO)" $O'; shot question
tap 1000 1; ck "Cross: no" 'grep -q "click NO" $O && ! grep -q "click YES" $O'; tap 1000 1; tap 4 .3; tap 1000 .5; ck "again, left, Cross: yes, and it ends" 'sees "click YES"'; wait $H
ck "the controller is let go and both entries are back in a moment" 'grep -q "entries as before: yes, after a moment" $O && grep -q "is let go" $LL'; ck "the launcher's own picture was never written to, and every text was given back" 'grep -q "untouched: yes, texts not given back: 0" $O'; ck "the first frame is around Start, and every one around a button" 'grep -q "first frame around m_StartButton" $O && ! grep -q ASTRAY $O && [ "$(grep -c "frame around" $O)" -gt 8 ]'; ck "the log has the numbers, once" '[ "$(grep -c "where things are" $LL)" = 1 ] && [ "$(grep -c "own numbers" $LL)" = 1 ]'; ck "nothing but known values was asked for" '! grep -q "ASKED FOR" $O'
export FAKE_LICENCE=1; begin; unset FAKE_LICENCE; sleep .8; for i in 1 2 3 4 5; do tap 1000 .1; done; sleep 1; tap 1000; ck "Cross again and again on Start: the licence is not accepted" '[ "$(clicks)" = "click m_StartButton" ]'; shot licence; tap 4 .3; tap 1000 1; ck "chosen by the player it is" 'sees ACCEPTED'; wait $H
begin; sleep .8; tap 1000 1; wait $H; ck "Start: the game starts once" '[ "$(clicks)" = "click m_StartButton,START THE GAME" ] && grep -q "entries as before: yes, after a moment" $O'
}
for m in "1 0 1 0" "1 0 1.025 0" "0.97 9 1.06 -11"; do echo "--- the Flash in the window: $m"; export FAKE_MAP=$m; cases; done
FAKE_MAP="1 0 1.6 0" ms=16000 begin; for i in {1..14}; do tap 1000 .8; done; wait $H; ck "far too large: nothing is drawn or pressed, both entries are back, the log says why" '! grep -qE "click|something" $O && grep -q "cannot be told" $LL && grep -q "entries as before: yes" $O'; unset FAKE_MAP
rm -rf "$T/ClientPatcher.exe" "$T/swlpad" "$T/marked" "$T/pad.txt" "$LD"; cp test/test.ini "$T/swlpad.ini"; [ $bad = 0 ] && echo "PASS launcher" || exit 1
