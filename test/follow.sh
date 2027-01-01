#!/bin/bash
# The addon "follow" in the real DLL, over a stand-in for the game's own /follow: stands near them, goes on with them, and ends for everything that has to end it; then nothing is held and nothing of it is left in the client. And another client is left alone.
cd "$(dirname "$0")/.."; T=build/test; U="$T/Data/Gui/Custom/Flash/SwlPad"; A="$T/swlpad/addons"; L="$T/swlpad.log"; bad=0; ck() { if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; bad=1; fi; }
pad() { echo "$1 ${2:-0} ${3:-0}" > "$T/p.new"; mv "$T/p.new" "$T/pad.txt"; }; till() { local i=0; until eval "$1" 2>/dev/null || [ $i -ge 80 ]; do sleep .1; i=$((i+1)); done; [ $i -lt 80 ] || { echo "FAIL gave up waiting for: $1"; bad=1; }; }
say() { printf '[2026-12-28 16:52:07Z #1] [ID:0] WARNING: Scaleform.SwlPad - %s\n' "$@" >> "$T/ClientLog.txt"; }; do_() { till '[ ! -e $T/follow.txt ]'; echo "$*" > "$T/f.new"; mv "$T/f.new" "$T/follow.txt"; till '[ ! -e $T/follow.txt ]'; }
n() { grep -c "\[follow\] $1" "$L"; }; out() { tr -d '\r' < "$T/out.txt"; }; keys() { out | grep -c '^key'; }
begin() { rm -rf "$T/Data" "$T/swlpad"; mkdir -p "$U" "$A"; cp -r build/addons/follow "$A/"; rm -f "$L" "$T/out.txt" "$T/follow.txt"; cp test/test.ini "$T/swlpad.ini"; cp build/swlpad_core.dll "$T/"; : > "$T/ClientLog.txt"; pad 0; FAKE_PAD=front FAKE_DO=$1 FAKE_MS=$2 ./test/headless.sh > /dev/null & H=$!; till 'grep -q "controller 0 connected" $L'; say "front 1 0" "data 1 combat=0"; sleep 2; }
go() { local b=$(n begins); say "data 1 combat=0"; do_ jump 0; do_ them 10; do_ start; till "[ \$(n begins) -gt $b ]"; sleep .3; }                        # 10 m away, on the way
ended() { local e=${3:-$E}; till "[ \$(n ends) -gt $e ]"; till '[ "$(out | grep "^follows\|^nobody" | tail -1)" = nobody ]'; ck "ends: $1" "grep '\[follow\] ends' \$L | tail -1 | grep -q '$2' && [ \$(n ends) = $((e+1)) ]"; }
ends() { E=$(n ends); go; "${@:3}"; ended "$1" "$2"; }
over() { do_ end; wait $H; said=$(out | grep "W async/kbd/key frames"); ck "$1" "[ -n \"\$said\" ] && ! grep -q \"reported a crash\" \$L"; }; on() { begin follow 36000; say "set 1 Addons.follow=1"; till 'grep -q "\[follow\] ready" $L'; } # headless.sh allows 40 s in all, so it goes in parts, each of which ends when it is done
begin follow 36000
do_ start; sleep .5; ck "off until it is switched on: the game's own follow is as it was" 'out | grep -q "stands 2\.[45] from them" || { sleep 2; out | grep -q "stands 2\.[45] from them"; }'; ck "and nothing of ours in it" '! grep -q "\[follow\]" $L'
say "set 1 Addons.follow=1"; till 'grep -q "\[follow\] ready" $L'; till '[ $(n begins) = 1 ]'; ck "takes over what goes on already" '[ $(n begins) = 1 ]'; ck "the UI is told whom" 'till "grep -q \"\[follow\] 1 50000 42\" $U/say.xml"; grep -q "\[follow\] 1 50000 42" $U/say.xml'
E=0; pad 1000; ended "a button" "you did something"; pad 0; sleep .3
say "data 1 combat=0"; do_ jump 0; do_ them 10; do_ start; till 'out | grep -q "stands \(2\.9\|3\.0\) from them"'; ck "stands 3 m from them" 'out | grep -q "stands [23]\.[90] from them"'; do_ them 14; till '[ $(out | grep -c "stands") -ge 3 ]'; ck "goes on when they do" '[ $(out | grep -c "stands [23]\.[90] from them") -ge 2 ]'; pad 4000; sleep .2; pad 0; sleep .3
K=$(keys); ends "Circle, which then does nothing else" "you did something" pad 2000; sleep .3; pad 0; sleep .3; ck "no key of Circle reached the game" '[ $(keys) = $K ]'
say "data 1 combat=0"; pad 2000; sleep .2; pad 0; sleep .2; ck "without following Circle is as ever" '[ $(keys) -gt $K ]'
E=$(n ends); go; pad 0100 0 0; sleep .3; pad 0 0 60; sleep .5; pad 0; ck "L1 and the camera do not end it" '[ $(n ends) = $E ]'; pad 0 90; ended "the left stick" "you did something"; pad 0; sleep .3
over "the first part runs to its end"; on
ends "a fight" "a fight began" say "data 2 combat=1"; do_ start; till '[ $(n ends) -gt $((E+1)) ]'; ck "and does not begin in one" '[ $(n ends) -gt $((E+1)) ]'; say "data 3 combat=0"; sleep .3
ends "you died" "you died" say "data 4 fallen=1"; say "data 5 fallen=0"; sleep .3; ends "they died" "they died" say "data 6 fallen=2"; say "data 7 fallen=0"; sleep .3
E=$(n ends); go; sleep .8; say "screen 8 4"; ended "a window of ours" "a window opened"; say "press 9 NONE"; sleep .4
far() { do_ them 24.7; sleep .3; do_ them 100; }; ends "they are too far away" "too far away" far; ends "nobody there any more" "the game ended it" do_ alone; ends "put somewhere else" "another place" do_ jump -12
E=$(n ends); go; do_ load 1; till "[ \$(n ends) -gt $E ]"; ck "ends: the client loads" 'grep "\[follow\] ends" $L | tail -1 | grep -q "another place"'; do_ load 0; till '[ "$(out | grep "^follows\|^nobody" | tail -1)" = nobody ]'; ck "and is let go of as soon as it asks again" '[ "$(out | grep "^follows\|^nobody" | tail -1)" = nobody ]'; sleep .2
over "the second part runs to its end"; on
E=$(n ends); do_ wall 1; go; ended "something in the way" "in the way"; do_ wall 0
ends "the game is not in front" "not in front" do_ away; do_ back; sleep 1
E=$(n ends); go; id=$(sed -n 's/.*SwlPadCommand //p' "$T/Scripts/padfollow" | tr -d '\r'); say "command 20 $id stop"; ended "/padfollow stop" "you did something"; say "command 21 $id"; till 'grep -q "\[follow\] start" $U/say.xml'; ck "/padfollow asks the UI to begin" 'grep -q "\[follow\] start" $U/say.xml'
till 'grep -q "t=\"Follow\"" $U/bar.xml'; id=$(sed -n 's/.*<E e="\([0-9]*\)" w="2" t="Follow".*/\1/p' "$U/bar.xml"); say "command 22 $id 50000 43 1"; till 'grep -q "\[follow\] start 50000 43 1" $U/say.xml'; ck "Follow in the menu for a player: the UI is told whom" 'grep -q "\[follow\] start 50000 43 1" $U/say.xml'
B=$(n ready); go; cp build/swlpad_core.dll "$T/c.new"; mv "$T/c.new" "$T/swlpad_core.dll"; till '[ $(n ready) -gt $B ]'; ck "a new core: ended, and back" '[ "$(out | grep "^follows\|^nobody" | tail -1)" = nobody ] && ! grep -q "still busy\|asks no more" $L'; till '[ $(grep -c "controller 0 connected" $L) = 2 ]'; say "data 10 combat=0"; sleep 1
go; say "set 11 Addons.follow=0"; till 'grep "addon follow: stopped" $L | wc -l | grep -q 2'; ck "switched off: ended, taken out" '[ "$(out | grep "^follows\|^nobody" | tail -1)" = nobody ] && ! grep -q "still busy\|asks no more" $L'
M=$(out | grep -c stands); do_ jump 0; do_ them 10; do_ start; till "[ \$(out | grep -c stands) -gt $M ]"; ck "and the game's own is as it was" 'out | grep stands | tail -1 | grep -q "2\.[45]"'
over "the third part runs to its end"
begin nofollow 7000; say "set 1 Addons.follow=1"; till 'grep -q "addon follow: refused" $L'; do_ start; sleep 2; ck "another client: said so, and left alone" 'grep -q "\[follow\] this client is not as expected" $L && out | grep -q "^follows"'; wait $H
rm -rf "$T/Data" "$T/swlpad" "$T/Scripts" "$T/ClientLog.txt" "$T/pad.txt" "$T/follow.txt"; cp test/test.ini "$T/swlpad.ini"; [ $bad = 0 ] && echo "PASS follow" || { tail -60 "$L"; exit 1; }
