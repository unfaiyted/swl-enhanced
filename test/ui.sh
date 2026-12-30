#!/bin/bash
# Renders and drives the real UI against a stand-in game API, invisibly. usage: test/ui.sh [scene ...]   (default: every file in test/ui/scenes)
# GROUND=bright|busy|dark: pictures over that scenery instead of plain brown. LIGHT=1: also measure in every picture whether the texts can be read over all of them (slower).
# FEEL=1: the clicks of the rumble addon on, and each "nothing more in that direction" is held against the picture (slower; not for the scene rumble).
# Screenshots and logs land in build/uitest. Every scene needs one core and has a clock of its own, so a busy computer makes it slower, never different.
# All copies of the repository share SLOTS places for scenes, so a short run gets in as soon as any scene of a long one ends. A run takes five of them at most (JOBS=12: twelve). The longest scenes start first.
cd "$(dirname "$0")/.." || exit 1; B=$PWD/build/uitest; R=toolchain/ruffle; M=toolchain-as2/x/usr; mkdir -p "$B"
exec 9>"build/uitest.lock"; flock -w 1700 9 || { echo "another UI test is still running in this copy"; exit 1; }   # it would overwrite the same files
export PLACES="${XDG_RUNTIME_DIR:-/tmp}/swlpad-ui-places" SLOTS="${SLOTS:-12}"; mkdir -p "$PLACES" build/uitimes; rm -rf "$B/src"; mkdir -p "$B/src"
cp ui/SwlPad*.as "$B/src/"; for f in Bar Login Small; do sed 's/static function main(/static function run(/' ui/SwlPad$f.as > "$B/src/SwlPad$f.as"; done
ui/compile.sh "$M" "$B/t.swf" -cp $M/share/mtasc/std -cp $M/share/mtasc/std8 -cp test/ui/stubs -cp "$B/src" -cp test/ui -version 8 -header 1200:750:30 -main test/ui/Harness.as || exit 1
F="$HOME/.local/share/Steam/steamapps/common/Secret World Legends/Data/Gui/Default/Flash"; python3 -I ui/addfonts.py "$F/gfxfontlib.swf" "$B/t.swf" || exit 1
G="$HOME/.local/share/Steam/steamapps/common/Secret World Legends"; python3 -I ui/addmapicons.py "$G/Data/Gui/Default/gfx/WorldmapGUI" "$B/t.swf" && python3 -I ui/addmaps.py "$G" "$B/maps" 3030 1100 || exit 1
[ -n "$NOICONS" ] || python3 -I ui/addicons.py "$F" "$B/t.swf" || exit 1   # NOICONS=1: how it looks when the game's icons are not found
printf '#include "../src/mapper.h"\n#include "../src/settings.h"\nint main(){static char t[32768],x[32768];fread(t,1,32767,stdin);pad::exportConfig(t,x,sizeof x);fputs(x,stdout);}' > build/export.cpp && g++ -w -o build/export build/export.cpp && build/export < src/swlpad.ini | sed 's#</Config>#<V k="Addons.status" v="0" t="Status: clock, frame rate, target"/>\n&#' > "$B/bar.xml"
for i in $(seq 0 11); do [ -f "$B/icon$i.png" ] || magick -size 100x100 "xc:hsl($((i*30)),55%,38%)" -fill white -draw 'circle 50,50 50,20' "$B/icon$i.png"; done
# pictures of items as the game has them: white on nothing, so that the ground shows (GearStub): gadget, luck, waist, occult, finger, neck, wrist, head, weapon, other; and a badge
n=0; for d in 'circle 50,30 50,12 line 50,48 50,90 line 50,70 70,55' 'polygon 20,30 50,18 66,70 34,84 polygon 56,30 80,36 70,80 50,74' 'rectangle 6,42 94,60 ellipse 50,51 18,20 0,360' 'polygon 50,26 74,84 26,84 circle 50,20 50,10' 'ellipse 50,58 34,26 0,360 polygon 36,30 64,30 50,12' 'line 16,10 50,46 line 84,10 50,46 polygon 50,44 70,66 50,88 30,66' 'circle 50,50 50,24 rectangle 40,4 60,26 rectangle 40,74 60,96' 'polygon 14,30 32,52 50,18 68,52 86,30 78,82 22,82' 'polygon 10,88 22,94 90,16 84,8' 'rectangle 24,34 76,82 line 36,34 50,16 line 64,34 50,16'; do
  [ -f "$B/glyph$n.png" ] || magick -size 100x100 xc:none -fill '#ffffffb0' -stroke white -strokewidth 4 -draw "$d" "$B/glyph$n.png"; n=$((n+1)); done
[ -f "$B/rank.png" ] || magick -size 220x150 xc:none -fill '#c8ccd2' -draw 'polygon 4,20 80,50 80,90 polygon 216,20 140,50 140,90' -fill '#b3202a' -stroke '#e8e8e8' -strokewidth 5 -draw 'roundrectangle 70,20 150,120 12,12' "$B/rank.png"
for i in 0 1 2 3 4 5; do [ -f "$B/place$i.png" ] || magick -size 300x169 "gradient:hsl($((i*60)),45%,45%)-hsl($((i*60+30)),60%,12%)" "$B/place$i.png"; done   # as wide as the game's pictures of places
# abilities as the game has them: orange drawings on dark blue; passives and bonuses are white on nothing; and a capstone
n=0; for d in 'line 20,85 45,20 line 40,88 65,22 line 60,90 84,28' 'circle 50,50 50,22 circle 50,50 50,38' 'polygon 50,12 62,42 90,50 62,58 50,88 38,58 10,50 38,42' 'path "M20,70 Q50,5 80,70 Q50,45 20,70"' 'polygon 50,14 66,40 60,86 40,86 34,40 circle 50,26 50,14' 'polygon 20,80 50,12 80,80 50,60' 'path "M50,88 C5,55 20,15 50,34 C80,15 95,55 50,88"' 'polygon 14,50 50,24 86,50 50,76 circle 50,50 50,38' 'path "M50,10 L82,24 Q82,70 50,90 Q18,70 18,24 Z"' 'circle 50,50 50,16 polygon 50,24 72,68 28,68' 'path "M50,8 Q86,58 50,90 Q14,58 50,8"' 'polygon 12,22 88,22 62,50 88,78 12,78 38,50' 'rectangle 40,12 60,88 rectangle 12,40 88,60' 'line 14,14 86,86 line 86,14 14,86 circle 50,50 50,34' 'polygon 50,8 58,38 88,20 66,48 92,66 60,62 50,92 40,62 8,66 34,48 12,20 42,38'; do
  [ -f "$B/skill$n.png" ] || magick -size 100x100 'radial-gradient:#2c5f7e-#0b1420' -fill '#e38a70' -stroke '#5a1712' -strokewidth 3 -draw "$d" "$B/skill$n.png"; [ -f "$B/passive$n.png" ] || magick -size 100x100 xc:none -fill '#ffffffe8' -stroke white -strokewidth 5 -draw "$d" "$B/passive$n.png"; n=$((n+1)); done
n=0; for d in 'polygon 26,44 40,26 74,32 78,66 52,80 28,66' 'circle 46,54 46,24 circle 46,54 46,40 line 46,54 86,14' 'line 20,82 78,22 line 26,54 50,80 circle 34,66 34,60' 'rectangle 40,16 60,84 rectangle 16,40 84,60' 'path "M50,12 L80,24 Q80,68 50,88 Q20,68 20,24 Z"' 'path "M50,86 C8,54 22,16 50,34 C78,16 92,54 50,86"'; do
  [ -f "$B/bonus$n.png" ] || magick -size 100x100 xc:none -fill white -stroke white -strokewidth 6 -draw "$d" "$B/bonus$n.png"; n=$((n+1)); done
[ -f "$B/capstone.png" ] || magick -size 100x100 xc:none -fill '#c9793a' -stroke '#ffe0b0' -strokewidth 3 -draw 'path "M50,8 L88,22 Q88,70 50,94 Q12,70 12,22 Z"' -fill '#ffe9c4' -draw 'circle 50,60 50,44 circle 30,44 30,36 circle 43,34 43,26 circle 58,34 58,26 circle 71,44 71,36' "$B/capstone.png"
# grounds that look like the game's scenery: snow under a white sky, leaves and lit windows (both light and dark, and small), and night
[ -f "$B/ground-busy.png" ] || { magick -seed 4 -size 300x188 plasma:black-white -colorspace gray -blur 0x4 -auto-level -resize '1200x750!' +level-colors '#cfdbe6','#ffffff' -type TrueColor -depth 8 "$B/ground-bright.png"
  magick -size 1200x750 gradient:'#07090d'-'#15130f' -type TrueColor -depth 8 "$B/ground-dark.png"
  magick -seed 7 -size 240x150 xc:gray50 +noise Random -colorspace gray -blur 0x1.1 -auto-level -resize '1200x750!' -sigmoidal-contrast 14x50% +level-colors '#0b1208','#c3d684' "$B/leaves.png"
  magick -seed 9 -size 60x38 xc:gray50 +noise Random -colorspace gray -threshold 93% -transparent black -fill '#fff2c4' -opaque white -filter point -resize '1200x750!' "$B/lights.png"
  magick "$B/leaves.png" "$B/lights.png" -composite -type TrueColor -depth 8 "$B/ground-busy.png"; } || exit 1
[ $# -gt 0 ] || set -- $(basename -s .mjs test/ui/scenes/*.mjs)
for s in "$@"; do echo "$(cat "build/uitimes/$s" 2>/dev/null || echo 999) $s"; done | sort -rn | cut -d' ' -f2 | nice -n 19 xargs -P "${JOBS:-5}" -I{} bash -c '
B=$0 R=$1 s=$2; got=; while [ -z "$got" ]; do for i in $(seq "$SLOTS"); do exec 7>"$PLACES/$i"; flock -n 7 && { got=1; break; }; done; [ -n "$got" ] || sleep .4; done 9>&-
a=$SECONDS; timeout 400 node test/ui/drive.mjs "$B" "$R" "$B/bar.xml" "$s" > "$B/$s.out" 2>&1 9>&- 7>&-; r=$?; [ $r != 0 ] || echo $((SECONDS - a)) > "build/uitimes/$s"
cat "$B/$s.out"; [ $r != 124 ] || echo "$s: UI FAILED, stopped after 400 s"; exit $r' "$B" "$R" {}
