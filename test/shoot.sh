#!/bin/bash
# The director in the real DLL, driven by the real tools/shoot with the real ffmpeg: scenes of the tool and of the player, buttons and chat commands, what is seen before a fight, no card in any film, nothing while names could be seen, and an end that leaves nothing behind.
# FMT=msaa|srgb: other kinds of picture. SHEET=<folder>: also a picture of the card in every state, on a large screen
cd "$(dirname "$0")/.."; T=$PWD/build/test; U="$T/Data/Gui/Custom/Flash/SwlPad"; A="$T/swlpad/addons"; rm -rf "$T/swlpad" "$T/Data" "$T/shootout" "$T/shootdocs"; mkdir -p "$U" "$A" "$T/shootdocs/docs"; rm -f "$T/swlpad.log" "$T/out.txt" "$T"/grab.* "$T/end.txt" "$T/press.txt"
cp -r build/addons/stage "$A/"; cp test/test.ini "$T/swlpad.ini"; cp build/swlpad_core.dll "$T/"; : > "$T/ClientLog.txt"; echo "1 0 0" > "$T/ui.play"; rm -f "$T/ui.off"; L="$T/swlpad.log"; bad=0; ck() { if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; bad=1; fi; }
export STAGE_DIR="$A/stage" SHOOT_OUT="$T/shootout" SHOOT_LIST="$T/scenes.txt" SHOOT_DOCS="$T/shootdocs" SHOOT_CODER=x264 XDG_RUNTIME_DIR="$T"; SIZE=${SHEET:+1800x1125}
cat > "$T/scenes.txt" <<'X'
[DEFAULT]
best = 0
take = clip
begin = button
before = 0
end = button
after = 0
length = 12
small = 0-1 w320
page = play
[menu]
title = Through the menus
best = 1
place = a quiet corner
who = tool
say = Stand where nobody is near and nothing attacks you. Hands off until the card comes to rest.
steps = open menu
  wait 500
  press down 2
  shot menu-one
  wait 700
  close
  wait 200
caption = The menu
page = windows
[bags]
title = Bags
place = a quiet corner
who = tool
say = Your bags.
take = steps
steps = open bags
  wait 200
  open shopping
  shot not-taken
  open bags
  shot bags
caption = Bags
page = windows
[fight]
title = A fight, with both sides of the hotbar
best = 1
place = Kingsmouth
who = you
say = Say that you are ready, then walk up to them and fight. It films by itself as soon as the fight begins. Use slots of L2 and of R2.
begin = fight
before = 2
end = fight
after = 1
length = 20
caption = A fight
[walk]
title = Autorun
place = Kingsmouth
who = you
say = Press L1 and push the left stick forward, let go, and look around.
length = 3
caption = Autorun
[look]
title = One picture
place = Kingsmouth
who = you
say = Look at something nice.
take = picture
caption = A picture
[never]
title = Skipped
place = Kingsmouth
who = you
say = Nobody does this.
caption = Never
[mouse]
title = The addons with the mouse
mode = own
place = a quiet corner
who = tool
say = Hands off.
steps = page open perf
  wait 400
  page tab 2
  shot perf-mouse
  page row 9
  wait 300
  page close
caption = Perf
page = mouse
[hand]
title = By hand
place = outside
who = hand
take = picture
say = Take it yourself.
caption = By hand
X
printf '# x\n<!-- shoot:mouse -->\n<!-- /shoot -->\n<!-- shoot:play -->\n<!-- /shoot -->\n<!-- shoot:windows -->\n<!-- /shoot -->\n<!-- shoot:settings -->\n<!-- /shoot -->\nend\n' > "$T/shootdocs/README.md"
line() { printf '[2026-12-28 16:52:07Z #1] [ID:0] WARNING: Scaleform.SwlPad - %s\n' "$1" >> "$T/ClientLog.txt"; }
till() { local i=0; until eval "$1" 2>/dev/null; do [ $i -lt "${2:-150}" ] || { echo "FAIL gave up waiting for: $1"; bad=1; return; }; sleep .1; i=$((i+1)); done; }
at() { sed "s/.* $1=\"\([0-9]*\)\".*/\1/" "$U/state.xml"; }; play() { echo "$1" > "$T/ui.p"; mv "$T/ui.p" "$T/ui.play"; }; card() { sed -n "s/^$1=//p" "$A/stage/card.txt"; }; stands() { [ "$(card state)" = "$1" ] && [[ "$(card title)" = $2* ]]; }
( n=100; while [ ! -e "$T/ui.off" ]; do s=$(cat "$U/state.xml" 2>/dev/null); if [[ "$s" =~ \ e=\"[12]\" ]]; then m=${s#* m=\"}; m=${m%%\"*}; c=${s#* n=\"}; c=${c%%\"*}; n=$((n+1)); if [ -e "$T/ui.small" ]; then o=$(grep -o '<D n="[0-9]*" i="[0-9]*" c="stage [^"]*"' "$U/say.xml" 2>/dev/null | tail -1); c=$(sed 's/.* i="\([0-9]*\)".*/\1/' <<< "$o"); m=0; [[ "$o" != *"row 9"* ]] || line "stage $n no $c no such row"; fi; line "stage $n $((10#$m)) 0 1 $((10#${c:-0})) $([[ "${o-}" = *"row 9"* ]] && echo 0 || echo 1)"; elif [[ "$s" = *' e="3"'* ]]; then n=$((n+1)); line "stage $n play $(cat "$T/ui.play")"; fi; sleep .1; done ) & UI=$! # plays the UI
pad() { echo "$1 0 0" > "$T/p.new"; mv "$T/p.new" "$T/pad.txt"; }; go() { pad 20; sleep .15; pad 21; sleep .2; pad 20; sleep .1; pad 0; }; again() { pad 20; sleep .15; pad 22; sleep .2; pad 0; }
no=500; say() { local id; id=$(sed -n "s/.*SwlPadCommand //p" "$T/Scripts/$1" | tr -d '\r'); no=$((no+1)); line "command $no $id $2"; }
grab() { [ -n "$SHEET" ] || return 0; sleep "${2:-.3}"; : > "$T/grab.txt"; till '[ ! -e $T/grab.txt ]'; sleep .4; mkdir -p "$SHEET"; magick "$T/grab.ppm" "$SHEET/$1.png"; }
shoot() { tools/shoot "$@" > "$T/shoot.out" 2>&1 & S=$!; }; clean() { ! ls /dev/shm/swlpad-film-$S 2>/dev/null && [ ! -e "$T/shootout/.film" ]; }; len() { ffprobe -v error -show_entries format=duration -of csv=p=0 "$1"; }
pad 0; FAKE_SIZE=$SIZE FAKE_PAD=front FAKE_DO=chat FAKE_FMT=$FMT FAKE_MAX=230 FAKE_MS=200000 ./test/headless.sh > /dev/null & H=$!
till 'grep -q "controller 0 connected" $L'; sleep .5; line "front 1 0"; line "set 1 Addons.stage=1"; till '[ -e $A/stage/done.txt ]'; sleep 1

say take ""; sleep .5; ck "a command while nobody films only says so" 'grep -rq "Nobody is filming" $U'; pad 20; sleep .1; go; ck "and the buttons are the game's" '[ ! -e $A/stage/card.txt ]'
shoot; till 'stands ready Through'; ck "begins with the first scene, and says that the next follows" '[[ "$(card note)" = "2 scenes go by themselves"* ]] && [ "$(card no)" = "1 of 7" ] && [ "$(card best)" = 1 ] && [ "$(at e)" = 0 ]'; grab 1-ready 2
go; till 'stands busy Through'; grab 2-tool .2; till '[ "$(at e)" = 2 ] && [ "$(at m)" = 03 ]'; till 'stands saved Bags' 300; ck "scenes of the tool: a film and pictures, one after the other" '[ -s $T/shootout/menu.mp4 ] && [ -s $T/shootout/menu-one.png ] && [ -s $T/shootout/bags.png ] && [ ! -e $T/shootout/not-taken.png ]'; ck "then the controls are given back" '[ "$(at e)" = 0 ] && [ "$(at m)" = 00 ]'; ck "what was left out is remembered" 'grep -q "no such screen" $T/shootout/taken.json'
# a fight: waits, and has what was before it
go; till 'stands ready "A fight"'; go; till 'stands waits "A fight"'; till '[ "$(at e)" = 3 ]'; sleep 4; ck "waits, and films already" '[ -n "$(ls $T/shootout/.film/*.ts)" ] && stands waits "A fight"'; grab 3-waits; play "1 1 0"; till 'stands records'; grab 4-records 2; sleep 1.5; play "1 0 0"; till 'stands saved "A fight"' 200; n=$(len $T/shootout/fight.mp4); ck "a fight films itself: $n s" 'awk "BEGIN{exit !($n > 4 && $n < 11)}"'; grab 5-saved
ck "sixty pictures a second, an even size, no sound" '[[ "$(ffprobe -v error -show_entries stream=codec_type,r_frame_rate,height -of csv=p=0 $T/shootout/fight.mp4)" =~ ^video,(360|1124),60/1$ ]]'
again; till 'stands ready "A fight"'; grab 7-again; ck "again: the first one is kept aside" 'ls $T/shootout/old/*-fight.mp4 && [ ! -e $T/shootout/fight.mp4 ]'
play "0 0 0"; go; till 'stands trouble "A fight"' 200; ck "nothing is filmed while names could be seen: $(card note)" '[ ! -e $T/shootout/.film ] && [ "$(at e)" = 0 ]'; grab 6-trouble; play "1 0 0"
go; till 'stands waits "A fight"'; till 'ls $T/shootout/.film/*.ts'; sleep 1; go; till 'stands records'; sleep 1; play "0 0 0"; sleep 2; play "1 0 0"; sleep 1; say done ""; till 'stands saved "A fight"' 200; ck "begun and ended by hand" '[ -s $T/shootout/fight.mp4 ]'
# from the chat, by number, skipped
say scenes ""; till 'grep -rq "5 One picture" $U'; ck "/scenes lists them all, taken ones marked" 'grep -rq "+ 3 A fight" $U && grep -rq "\* 1\|+ 1 Through" $U'; say scenes 5; till 'stands ready "One picture"'; go; till 'stands saved "One picture"'; ck "a picture at the moment you say" '[ -s $T/shootout/look.png ]'
go; till 'stands ready Skipped'; say skip ""; till 'stands change Play'; sleep 1; ck "another way to play: asks for it, and changes nothing" 'stands change Play && [[ "$(card say)" = *"/padmode game"* ]] && ! grep -q "^Mode=2" $T/swlpad.ini'; grab 9-change; say skip ""; till 'stands ready Autorun'; ck "skip goes on to the next that is missing, from the start too" true; say take ""; till 'stands records Autorun'; till 'stands saved Autorun' 100; n=$(len $T/shootout/walk.mp4); ck "ends by itself when its time is over: $n s" 'awk "BEGIN{exit !($n > 2.5 && $n < 3.6)}"'
say cut ""; wait $S; till 'grep -q "director has gone" $L' 50; ck "cut: over, and nothing is left behind" 'clean && grep -q "What is taken stays" $T/shoot.out && grep -q "director has gone" $L'; sleep .4; go; ck "the buttons are the game's again" '! grep -q "Traceback" $T/shoot.out'
# goes on another day; killed; and the player touches something in a scene of the tool
shoot; till 'stands ready Skipped'; ck "goes on where it stopped" '[ "$(card no)" = "6 of 7" ]'; go; till 'stands records Skipped'; kill -9 $S; wait $S 2>/dev/null; till '[ "$(at e)" = 0 ]'; till 'grep -q "no word for six seconds" $L' 50; ck "killed: the addon takes everything back by itself" 'grep -q "no word for six seconds" $L'
ck "a killed one's memory is given back by the next" 'ls /dev/shm/swlpad-film-$S'; old=$S; tools/shoot forget menu > /dev/null; shoot; till 'stands ready Through'; ck "forgotten: comes again" '! ls /dev/shm/swlpad-film-$old 2>/dev/null'; go; till '[ "$(at m)" = 03 ]'; pad 1; sleep .2; pad 0; till 'stands trouble Through'; ck "a button ends a scene of the tool: $(card note)" '[ ! -e $T/shootout/menu.mp4 ] && [ "$(at m)" = 00 ]'
kill -INT $S; wait $S; : > "$T/ui.small"; shoot mouse; till 'stands change Play'; line "set 2 Settings.Mode=2"; till 'grep -q "own controls: no controller" $L'; till 'stands ready "The addons"' 200; ck "with mouse and keyboard the keys on the card are others" '[[ "$(card next)" = F8* ]]'; say take ""; till 'stands saved "The addons"' 300; ck "pages of the small interface: a film and a picture, what is refused is left out" '[ -s $T/shootout/mouse.mp4 ] && [ -s $T/shootout/perf-mouse.png ] && grep -q "no such row" $T/shootout/taken.json && grep -q "stage page open perf" $U/say.xml && [ "$(at e)" = 0 ]'
say cut ""; wait $S; ck "at the end it says how to get back, and does not do it" 'grep -q "type /padmode controller" $T/shoot.out && ! grep -q Traceback $T/shoot.out'; line "set 3 Settings.Mode=0"; rm -f "$T/ui.small"; till '[ "$(grep -c "controller 0 connected" $L)" -ge 2 ]'; shoot; till 'stands ready Through'; kill -INT $S; wait $S; ck "Ctrl+C: stopped, nothing is left behind" 'clean && ! grep -q Traceback $T/shoot.out'; ck "no key reached the game" '! grep -q "tapped key\|exit game" $L'
if [ -n "$SHEET" ]; then # too short to be caught above
    cmd() { echo "$1 $2" > "$A/stage/do.new"; mv "$A/stage/do.new" "$A/stage/do.txt"; till "grep -q '^$1 ' $A/stage/done.txt"; }; printf 'no=3 of 6\ntitle=A fight, with both sides of the hotbar\nbest=1\nsay=Say that you are ready, then walk up to them and fight. It films by itself as soon as the fight begins. Use slots of L2 and of R2.\nstate=saves\n' > "$A/stage/card.txt"; cmd 11 "shoot on"; cmd 12 card; grab 8-saves; cmd 13 "shoot off"; fi
touch "$T/ui.off" "$T/end.txt"; wait $H; wait $UI; rm -f "$T/end.txt"; ck "the game's own drawing is untouched" 'grep -q "state kept 1" $T/out.txt'
# the card in no film: a row of the top middle is what the game drew there, in all of them
python3 -I - "$T/shootout" <<'P' || bad=1
import subprocess, sys, pathlib
bad = 0
for f in sorted(pathlib.Path(sys.argv[1]).rglob("*.mp4")) + sorted(pathlib.Path(sys.argv[1]).glob("*.png")):
    d = subprocess.run(["ffmpeg", "-v", "error", "-i", str(f), "-vf", "scale=64:36:flags=neighbor,format=gray", "-f", "rawvideo", "-"], capture_output=True).stdout; n = len(d) // 2304
    top = [abs(d[i * 2304 + y * 64 + x] - d[i * 2304 + 12 * 64 + 60]) for i in range(n) for y in range(1, 9) for x in range(18, 46)]; block = [abs(d[i * 2304 + 31 * 64 + 4] - d[i * 2304 + 12 * 64 + 60]) for i in range(n)] if d and f.suffix == ".mp4" and "1124" not in str(f) else [99]
    ok = n > 0 and max(top) <= 4; bad |= not ok; print("ok  " if ok else "FAIL", "nothing of ours in", f.name, f"({n} pictures)")
sys.exit(bad)
P
# afterwards
tools/shoot make fight 0-1 w320 0.25,0.25,0.5,0.5 > "$T/make.out" 2>&1; tools/shoot make look >> "$T/make.out" 2>&1; ck "small moving pictures: $(ffprobe -v error -show_entries stream=width -of csv=p=0 $T/shootout/small/fight-clip.webp 2>/dev/null; tail -2 $T/make.out | head -1 | sed 's/.*small.//')" '[ -s $T/shootout/small/fight-clip.webp ] && [ -s $T/shootout/small/look.webp ] && [ "$(magick identify -format "%w\n" $T/shootout/small/fight-clip.webp | head -1)" = 320 ]'
tools/shoot page; ck "pages before anything is used: no made-up picture" '! grep -q "!\[" $T/shootdocs/README.md && grep -q "still to be taken" $T/shootdocs/docs/gallery.md'; tools/shoot use fight look > /dev/null; ck "used: in the README and the gallery, the rest still missing" 'grep -q "](docs/pictures/fight-clip.webp)<br>A fight<br><sub>With a controller</sub>" $T/shootdocs/README.md && grep -q "](pictures/look.webp)" $T/shootdocs/docs/gallery.md && grep -q "still to be taken\*<br>Autorun" $T/shootdocs/docs/gallery.md && [ "$(tail -1 $T/shootdocs/README.md)" = end ]'; cp "$T/shootdocs/README.md" "$T/r1"; tools/shoot page; ck "written twice, the same" 'cmp $T/r1 $T/shootdocs/README.md'
magick -size 90x60 xc:red "$T/hand.png"; tools/shoot add hand "$T/hand.png" > /dev/null; tools/shoot sheet > /dev/null 2>&1; tools/shoot look fight > /dev/null 2>&1; ck "one page with all, and one of a film" '[ -s $T/shootout/sheet.png ] && [ -s $T/shootout/look-fight.png ] && [ -s $T/shootout/hand.png ]'
ck "the real list can be read" 'env -u SHOOT_LIST tools/shoot list | grep -q "^44 scenes"'; magick -size 320x200 xc:black "$T/shootout/look.png"; ck "what has gone wrong is found" '! tools/shoot verify > $T/verify.out && grep -q "WRONG  look: look.png: nearly black" $T/verify.out && grep -q "scenes looked at" $T/verify.out'
rm -rf "$T/swlpad" "$T/Data" "$T/ClientLog.txt" "$T/pad.txt" "$T/shootdocs" "$T/scenes.txt" "$T/Scripts" "$T/r1" "$T/hand.png" "$T"/ui.* "$T"/grab.*; cp test/test.ini "$T/swlpad.ini"; [ $bad = 0 ] && echo "PASS shoot" || { cat "$T/shoot.out"; tail -40 "$L"; exit 1; }
