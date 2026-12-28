#!/bin/bash
# The developer's stage in the real DLL, driven by the real tools/stage: off by default, screens and presses, refusals, a picture of the swap chain, clips (with a stand-in recorder), and the end when anybody touches anything.
cd "$(dirname "$0")/.."; T=$PWD/build/test; U="$T/Data/Gui/Custom/Flash/SwlPad"; A="$T/swlpad/addons"; rm -rf "$T/swlpad" "$T/Data" "$T/stageout" "$T/stagebin"; mkdir -p "$U" "$A/spy" "$T/stagebin"; rm -f "$T/swlpad.log" "$T/out.txt" "$T/press.txt"
cp -r build/addons/stage "$A/"; cp "$T/testaddon.dll" "$A/spy/addon.dll"; cp test/test.ini "$T/swlpad.ini"; cp build/swlpad_core.dll "$T/"; : > "$T/ClientLog.txt"; echo 0 > "$T/ui.state"; rm -f "$T/ui.off"
export STAGE_DIR="$A/stage" STAGE_OUT="$T/stageout" STAGE_WAIT=5; bad=0; ck() { if eval "$2"; then echo "ok   $1"; else echo "FAIL $1 ($said)"; bad=1; fi; }; L="$T/swlpad.log"
line() { printf '[2026-12-28 16:52:07Z #1] [ID:0] WARNING: Scaleform.SwlPad - %s\n' "$1" >> "$T/ClientLog.txt"; }
till() { local i=0; until eval "$1" 2>/dev/null || [ $i -ge 100 ]; do sleep .1; i=$((i+1)); done; [ $i -lt 100 ] || { echo "FAIL gave up waiting for: $1"; bad=1; }; }
at() { sed "s/.* $1=\"\([0-9]*\)\".*/\1/" "$U/state.xml"; }; st() { said=$(tools/stage "$@" 2>&1); }
( n=100; while [ ! -e "$T/ui.off" ]; do s=$(cat "$U/state.xml" 2>/dev/null); if [[ "$s" =~ \ e=\"[12]\" ]] && [ ! -e "$T/ui.deaf" ]; then m=${s#* m=\"}; m=${m%%\"*}; c=${s#* n=\"}; c=${c%%\"*}; n=$((n+1)); line "stage $n $((10#$m)) 0 1 $((10#$c)) 1"; fi; sleep .1; done ) & UI=$! # plays the UI
pad() { echo "$1 0 0" > "$T/p.new"; mv "$T/p.new" "$T/pad.txt"; }; pad 0; FAKE_PAD=front FAKE_DO=chat FAKE_FMT=$FMT FAKE_MS=36000 ./test/headless.sh > /dev/null & H=$!
cat > "$T/stagebin/hyprctl" <<X
#!/bin/sh
[ "\$1" = monitors ] && echo '[{"id":1,"name":"TEST-1"}]' || { [ -e "$T/away" ] && c=other || c=steam_app_215280; echo "{\"class\":\"\$c\",\"monitor\":1,\"fullscreen\":2,\"at\":[0,0],\"size\":[640,360],\"title\":\"secret\"}"; }
X
cat > "$T/stagebin/wf-recorder" <<X
#!/bin/bash
echo "\$*" >> "$T/rec.txt"; trap 'exit 0' INT; for f; do :; done; echo film > "\$f"; while :; do sleep .05; done
X
printf '#!/bin/sh\nexit 1\n' > "$T/stagebin/gpu-screen-recorder"; chmod +x "$T"/stagebin/*; export PATH="$T/stagebin:$PATH"; rm -f "$T/rec.txt" "$T/away" "$T/ui.deaf"
till 'grep -q "controller 0 connected" $L'; sleep .5; line "front 1 0"; sleep .5; ck "off until it is switched on" '[ ! -e $A/stage/done.txt ] && ! grep -q "\[stage\]\|addon stage" $L'; st open bags; ck "the tool says so" '[[ "$said" = *"does not run"* ]]'
line "set 1 Addons.stage=1"; line "set 2 Addons.spy=1"; till '[ -e $A/stage/done.txt ] && grep -q "\[spy\] hello" $L'; ck "only the addon called stage gets it" 'grep -q "\[spy\] stage 0" $L'; sleep .5
st open bags; ck "opens a screen, clean by itself" '[ "$(at m)" = 02 ] && [ "$(at e)" = 2 ]'; st press right 2; ck "presses, marked as its own" '[ "$(at m)" = 02 ] && grep -q "k=\"0*5353\"" $U/state.xml'
st press l2; ck "L2 in the bags is refused" '[[ "$said" = *"not allowed in bags"* ]] && ! grep -q "66\"/>" $U/state.xml'; st press cross; ck "Cross is no button of the stage" '[[ "$said" = *"not a button"* ]]'; st open shop; ck "a shop is no screen of the stage" '[[ "$said" = *"no such screen"* ]] && [ "$(at m)" = 02 ]'
st state; ck "tells how things are" '[[ "$said" = *"stage=clean"*"screen=bags"*"ready=1"*"front=1"*"size=640x360"* ]]'
st shot one; ck "a picture" '[ -s $T/stageout/one.png ] && [ ! -e $A/stage/shots/one.bmp ]'; st shot ../two; ck "no path in a name" '[[ "$said" = *"small letters"* ]] && ! ls $A/*.bmp $A/stage/*.bmp 2>/dev/null'
st clip film 1; ck "a clip" '[ -s $T/stageout/film.mp4 ] && grep -q "^-o TEST-1 -f" $T/rec.txt && ! grep -q -- "-a" $T/rec.txt'; touch "$T/away"; st clip gone 1; ck "no clip of another window" '[ ! -e $T/stageout/gone.mp4 ] && [ $(wc -l < $T/rec.txt) = 1 ]'; rm "$T/away"
( sleep .8; touch "$T/away" ) & st clip gone 5; ck "a clip is thrown away when the game leaves the front" '[ ! -e $T/stageout/gone.mp4 ] && [[ "$said" = *"thrown away"* ]] && ! ls $T/stageout/.*.mp4 2>/dev/null'; rm -f "$T/away"
line "press 70 I"; line "quit 71 now"; line "enter 72 now"; sleep .4; ck "the UI can press nothing meanwhile" '[ "$(at m)" = 00 ] && [ "$(at e)" = 2 ] && ! grep -q "exit game\|tapped key\|Enter for" $L'
st hold l2 700; sleep .1; ck "a held trigger is shown" '[ "$(at t)" = 1 ]'; sleep .9; ck "and let go" '[ "$(at t)" = 0 ]'
printf 'open menu\nwait 100\nshot tour-menu\nopen shop\nshot tour-shop\nopen gear # comment\npress r1 2\nshot tour-gear\n' > "$T/tour.txt"; st tour "$T/tour.txt"; ck "a tour, without what cannot be opened" '[ -s $T/stageout/tour-menu.png ] && [ -s $T/stageout/tour-gear.png ] && [ ! -e $T/stageout/tour-shop.png ] && [ "$(at e)" = 0 ] && [ "$(at m)" = 00 ]'
ck "nothing reached the game" '! grep -qE "^(key|up|xbutton|wheel|close)" $T/out.txt'
ends() { why="$2"; till '[ "$(at e)" = 0 ] && grep "stage: o" $L | tail -1 | grep -q "off, .*$why"'; sleep .3; ck "ends: $1" '[ "$(at m)" = 00 ] && tail -20 $L | grep -q "stage: off, .*$why"'; }
st start; st open gear; pad 1; sleep .3; pad 0; ends "a button of the controller" "used the controller"; ck "the press that ended it does not reach the game" '! grep -qE "^(key|up)" $T/out.txt'; st open bags; ck "and it needs a start again" '[[ "$said" = *"it ended"* ]] && [ "$(at m)" = 00 ]'
sleep .8; st start; st open bags; echo 48 > "$T/k.new"; mv "$T/k.new" "$T/press.txt"; ends "a key" "keyboard or the mouse"; sleep 1; st start names; st open bags; ck "names stay if asked" '[ "$(at e)" = 1 ]'; echo 10a00a0 10a40a0 10a80a0 10ac0a0 10b00a0 10b40a0 10b80a0 > "$T/k.new"; mv "$T/k.new" "$T/press.txt"; ends "the mouse" "moved the mouse"
sleep 1; st start; st open bags; line "stage 900 stop combat"; ends "a fight" combat; sleep 1; st start; st open bags; line "screen 901 9"; till '[ "$(at m)" = 09 ]'; ck "ends: a shop, which stays open" '[ "$(at e)" = 0 ] && [ "$(at m)" = 09 ]'; pad 2000; sleep .3; pad 0; sleep .3
st start; st open bags; touch "$T/ui.deaf"; ends "no word from the UI" "no word"; rm "$T/ui.deaf"; sleep .8; st start; st open bags; line "set 3 Addons.stage=0"; ends "switched off" "switched off"; till '[ ! -e $A/stage/done.txt ]'
wait $H; touch "$T/ui.off"; wait $UI; ck "the game's own drawing is untouched" 'grep -q "state kept 1" $T/out.txt && grep -q "resize 00000000" $T/out.txt'; ck "names and words of the chat are not in our log" '! grep -q "Ann\|of the talk" $L'
magick "$T/stageout/one.png" -crop 1x1+45+315 txt:- | tail -1 > "$T/px.a"; magick "$T/frame.ppm" -crop 1x1+45+315 txt:- | tail -1 > "$T/px.b"; magick "$T/stageout/one.png" -crop 1x1+400+200 txt:- | tail -1 >> "$T/px.a"; magick "$T/frame.ppm" -crop 1x1+400+200 txt:- | tail -1 >> "$T/px.b"
python3 -I - "$T/px.a" "$T/px.b" <<'P' || bad=1
import re, sys
a, b = ([tuple(int(int(v) / (257 if '65535' in l or max(map(int, re.findall(r'\((\d+),(\d+),(\d+)', l)[0])) > 255 else 1)) for v in re.findall(r'\((\d+),(\d+),(\d+)', l)[0]) for l in open(f)] for f in sys.argv[1:])
ok = a[0] != a[1] and all(abs(p - q) <= 2 for x, y in zip(a, b) for p, q in zip(x, y)); print('ok  ' if ok else 'FAIL', 'the picture shows what the game drew, the right way up', '' if ok else (a, b)); sys.exit(not ok)
P
[ "$(magick "$T/stageout/one.png" -crop 1x1+110+60 -format '%[hex:p{0,0}]' info:)" = "$(magick "$T/stageout/one.png" -crop 1x1+400+200 -format '%[hex:p{0,0}]' info:)" ] && echo "ok   other addons are not in the picture" || { echo "FAIL another addon is in the picture"; bad=1; }
[ "$(magick identify -format %wx%h "$T/stageout/one.png")" = 640x360 ] || { echo "FAIL size"; bad=1; }
rm -rf "$T/swlpad" "$T/Data" "$T/ClientLog.txt" "$T/pad.txt" "$T/stagebin" "$T/tour.txt" "$T/rec.txt" "$T"/px.? "$T"/ui.*; cp test/test.ini "$T/swlpad.ini"; [ $bad = 0 ] && echo "PASS stage" || { tail -60 "$L"; exit 1; }
