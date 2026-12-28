#!/bin/bash
# Renders and drives the real UI against a stand-in game API, invisibly. usage: test/ui.sh [scene ...]   (default: every file in test/ui/scenes)
# Screenshots and logs land in build/uitest. One run at a time on this machine, two scenes at once.
cd "$(dirname "$0")/.." || exit 1; B=$PWD/build/uitest; R=toolchain/ruffle; M=toolchain-as2/x/usr; rm -rf "$B/src"; mkdir -p "$B/src"
exec 9>"/tmp/swlpad-ui-$(id -u).lock"; flock -w 1700 9 || { echo "another UI test is still running"; exit 1; }
cp ui/SwlPad*.as "$B/src/"; for f in Bar Login; do sed 's/static function main(/static function run(/' ui/SwlPad$f.as > "$B/src/SwlPad$f.as"; done
compile() { "$M/bin/mtasc" -cp $M/share/mtasc/std -cp $M/share/mtasc/std8 -cp test/ui/stubs -cp "$B/src" -cp test/ui -version 8 -header 1200:750:30 -main -swf "$B/t.swf" "$@" test/ui/Harness.as 2>&1; }
O=$(compile); r=$?
if [ "$O" = zlib_deflate_end ]; then # the compiler cannot write files of certain sizes: make it a little larger
  python3 -c 'import random; random.seed(5); print("class SwlPadFiller {" + "".join("static var p%d:String = \"%s\"; " % (i, "%030x" % random.getrandbits(120)) for i in range(150)) + "}")' > "$B/src/SwlPadFiller.as"; O=$(compile "$B/src/SwlPadFiller.as"); r=$?
fi
[ -z "$O" ] || echo "$O"; [ $r = 0 ] || exit 1
F="$HOME/.local/share/Steam/steamapps/common/Secret World Legends/Data/Gui/Default/Flash"; python3 -I ui/addfonts.py "$F/gfxfontlib.swf" "$B/t.swf" || exit 1
G="$HOME/.local/share/Steam/steamapps/common/Secret World Legends"; python3 -I ui/addmapicons.py "$G/Data/Gui/Default/gfx/WorldmapGUI" "$B/t.swf" && python3 -I ui/addmaps.py "$G" "$B/maps" 3030 1100 || exit 1
[ -n "$NOICONS" ] || python3 -I ui/addicons.py "$F" "$B/t.swf" || exit 1   # NOICONS=1: how it looks when the game's icons are not found
printf '#include "../src/mapper.h"\n#include "../src/settings.h"\nint main(){static char t[32768],x[32768];fread(t,1,32767,stdin);pad::exportConfig(t,x,sizeof x);fputs(x,stdout);}' > build/export.cpp && g++ -w -o build/export build/export.cpp && build/export < src/swlpad.ini | sed 's#</Config>#<V k="Addons.status" v="0" t="Status: clock, frame rate, target"/>\n&#' > "$B/bar.xml"
for i in $(seq 0 11); do [ -f "$B/icon$i.png" ] || magick -size 100x100 "xc:hsl($((i*30)),55%,38%)" -fill white -draw 'circle 50,50 50,20' "$B/icon$i.png"; done
# pictures of items as the game has them: white on nothing, so that the ground shows (GearStub): gadget, luck, waist, occult, finger, neck, wrist, head, weapon, other; and a badge
n=0; for d in 'circle 50,30 50,12 line 50,48 50,90 line 50,70 70,55' 'polygon 20,30 50,18 66,70 34,84 polygon 56,30 80,36 70,80 50,74' 'rectangle 6,42 94,60 ellipse 50,51 18,20 0,360' 'polygon 50,26 74,84 26,84 circle 50,20 50,10' 'ellipse 50,58 34,26 0,360 polygon 36,30 64,30 50,12' 'line 16,10 50,46 line 84,10 50,46 polygon 50,44 70,66 50,88 30,66' 'circle 50,50 50,24 rectangle 40,4 60,26 rectangle 40,74 60,96' 'polygon 14,30 32,52 50,18 68,52 86,30 78,82 22,82' 'polygon 10,88 22,94 90,16 84,8' 'rectangle 24,34 76,82 line 36,34 50,16 line 64,34 50,16'; do
  [ -f "$B/glyph$n.png" ] || magick -size 100x100 xc:none -fill '#ffffffb0' -stroke white -strokewidth 4 -draw "$d" "$B/glyph$n.png"; n=$((n+1)); done
[ -f "$B/rank.png" ] || magick -size 220x150 xc:none -fill '#c8ccd2' -draw 'polygon 4,20 80,50 80,90 polygon 216,20 140,50 140,90' -fill '#b3202a' -stroke '#e8e8e8' -strokewidth 5 -draw 'roundrectangle 70,20 150,120 12,12' "$B/rank.png"
[ $# -gt 0 ] || set -- $(basename -s .mjs test/ui/scenes/*.mjs)
printf '%s\n' "$@" | nice -n 10 xargs -P 2 -I{} sh -c 'timeout 200 node test/ui/drive.mjs "$0" "$1" "$0/bar.xml" {} > "$0/{}.out" 2>&1 9>&-; r=$?; cat "$0/{}.out"; [ $r != 124 ] || echo "{}: UI FAILED, stopped after 200 s"; exit $r' "$B" "$R"
