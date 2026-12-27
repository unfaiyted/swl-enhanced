#!/bin/bash
# Renders and drives the real UI against a stand-in game API, invisibly. usage: test/ui.sh [work dir] [ruffle dir]; screenshots land in the work dir (default build/uitest)
cd "$(dirname "$0")/.." || exit 1; B=${1:-$PWD/build/uitest}; R=${2:-toolchain/ruffle}; M=toolchain-as2/x/usr; mkdir -p "$B/src"
sed 's/static function main(/static function run(/' ui/SwlPadBar.as > "$B/src/SwlPadBar.as"; cp ui/SwlPad{Art,Cfg,Menu,Bag,Hub,QuestData,Quests,Track,Travel}.as "$B/src/"
"$M/bin/mtasc" -cp $M/share/mtasc/std -cp $M/share/mtasc/std8 -cp test/ui/stubs -cp "$B/src" -cp test/ui -version 8 -header 1200:750:30 -main -swf "$B/t.swf" test/ui/Harness.as || exit 1
python3 -I ui/addfonts.py "$HOME/.local/share/Steam/steamapps/common/Secret World Legends/Data/Gui/Default/Flash/gfxfontlib.swf" "$B/t.swf" || exit 1
printf '#include "../src/mapper.h"\n#include "../src/settings.h"\nint main(){static char t[32768],x[32768];fread(t,1,32767,stdin);pad::exportConfig(t,x,sizeof x);fputs(x,stdout);}' > build/export.cpp && g++ -w -o build/export build/export.cpp && build/export < src/swlpad.ini > "$B/bar.xml"
for i in $(seq 0 11); do [ -f "$B/icon$i.png" ] || magick -size 100x100 "xc:hsl($((i*30)),55%,38%)" -fill white -draw 'circle 50,50 50,20' "$B/icon$i.png"; done
timeout 100 node test/ui/drive.mjs "$B" "$R" "$B/bar.xml"
