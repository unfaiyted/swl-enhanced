#!/bin/bash
# Renders and drives the real UI against a stand-in game API, invisibly. usage: test/ui.sh [scene ...]   (default: every file in test/ui/scenes)
# Screenshots and logs land in build/uitest. One run at a time on this machine, two scenes at once.
cd "$(dirname "$0")/.." || exit 1; B=$PWD/build/uitest; R=toolchain/ruffle; M=toolchain-as2/x/usr; rm -rf "$B/src"; mkdir -p "$B/src"
exec 9>"/tmp/swlpad-ui-$(id -u).lock"; flock -w 1700 9 || { echo "another UI test is still running"; exit 1; }
cp ui/SwlPad*.as "$B/src/"; for f in Bar Login; do sed 's/static function main(/static function run(/' ui/SwlPad$f.as > "$B/src/SwlPad$f.as"; done
"$M/bin/mtasc" -cp $M/share/mtasc/std -cp $M/share/mtasc/std8 -cp test/ui/stubs -cp "$B/src" -cp test/ui -version 8 -header 1200:750:30 -main -swf "$B/t.swf" test/ui/Harness.as || exit 1
F="$HOME/.local/share/Steam/steamapps/common/Secret World Legends/Data/Gui/Default/Flash"; python3 -I ui/addfonts.py "$F/gfxfontlib.swf" "$B/t.swf" || exit 1
G="$HOME/.local/share/Steam/steamapps/common/Secret World Legends"; python3 -I ui/addmapicons.py "$G/Data/Gui/Default/gfx/WorldmapGUI" "$B/t.swf" && python3 -I ui/addmaps.py "$G" "$B/maps" 3030 1100 || exit 1
[ -n "$NOICONS" ] || python3 -I ui/addicons.py "$F" "$B/t.swf" || exit 1   # NOICONS=1: how it looks when the game's icons are not found
printf '#include "../src/mapper.h"\n#include "../src/settings.h"\nint main(){static char t[32768],x[32768];fread(t,1,32767,stdin);pad::exportConfig(t,x,sizeof x);fputs(x,stdout);}' > build/export.cpp && g++ -w -o build/export build/export.cpp && build/export < src/swlpad.ini | sed 's#</Config>#<V k="Addons.status" v="0" t="Status: clock, frame rate, target"/>\n&#' > "$B/bar.xml"
for i in $(seq 0 11); do [ -f "$B/icon$i.png" ] || magick -size 100x100 "xc:hsl($((i*30)),55%,38%)" -fill white -draw 'circle 50,50 50,20' "$B/icon$i.png"; done
for i in 0 1 2 3 4 5; do [ -f "$B/place$i.png" ] || magick -size 300x169 "gradient:hsl($((i*60)),45%,45%)-hsl($((i*60+30)),60%,12%)" "$B/place$i.png"; done   # as wide as the game's pictures of places
[ $# -gt 0 ] || set -- $(basename -s .mjs test/ui/scenes/*.mjs)
printf '%s\n' "$@" | nice -n 10 xargs -P 2 -I{} sh -c 'timeout 200 node test/ui/drive.mjs "$0" "$1" "$0/bar.xml" {} > "$0/{}.out" 2>&1 9>&-; r=$?; cat "$0/{}.out"; [ $r != 124 ] || echo "{}: UI FAILED, stopped after 200 s"; exit $r' "$B" "$R"
