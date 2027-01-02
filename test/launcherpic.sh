#!/bin/bash
# The picture of our panel in Funcom's launcher for the README: launcherpic.sh [version], SIGNS=1 PlayStation, 2 Xbox. Like launchersheet.sh, with the page of the news closed, as with "Show news" off. By hand, needs a build with "test". Result: build/launcher.png, then: tools/shoot add launcher build/launcher.png
cd "$(dirname "$0")/.."; T=build/test; D=build/launch; V=${1:-$(sed -n 's/^## \(0[^, ]*\).*/\1/p' CHANGELOG.md | head -1)}; exec 7>build/wine.lock; flock -w 1700 7 || exit 1
[ -e "$D/own-h-nonews.black.png" ] || SHEET=1 ./test/launcherui.sh | grep -E "PASS|FAIL"
cp "$T/launcher_standin.dll" "$T/standin.keep"; trap 'mv "$T/standin.keep" "$T/launcher_standin.dll"; rm -f "$T"/back-*.raw "$T/ClientPatcher.exe" "$T/swlpad_launcher.dll" "$T/pad.txt"' EXIT
toolchain/bin/i686-w64-mingw32-clang++ -O2 -static -DSTANDIN "-DSWLPAD_VERSION=\"$V\"" -shared -o "$T/launcher_standin.dll" src/launcher.cpp -luser32 -lgdi32 -lshell32 -lole32 -lhid -lsetupapi 2> /dev/null || exit 1
cp build/faultrep.dll "$T/"; cp "$T/fakelauncher.exe" "$T/ClientPatcher.exe"; cp "$T/launcher_standin.dll" "$T/swlpad_launcher.dll"; for s in start options list question quit licence; do python3 -I test/launch/pictures.py raw "$D/own-h-nonews" "$T/back-$s.raw"; done
rm -f "$T/out.txt" "$T/swlpad_launcher.log" "$T/mouse.txt" "$T"/shot.*; cp test/test.ini "$T/swlpad.ini"; sed -i "/^ButtonPictures=/d; s/^\[Settings\]/[Settings]\nButtonPictures=${SIGNS:-1}/" "$T/swlpad.ini"; echo "0 0 0" > "$T/pad.txt"; FAKE_MAP="1 0 1.0255 0" FAKE_MS=9000 FAKE_MAX=60 FAKE_PAD=f FAKE_EXE=ClientPatcher.exe ./test/headless.sh > /dev/null 7>&- & H=$!
for i in {1..80}; do grep -q "our panel is there" "$T/swlpad_launcher.log" 2>/dev/null && break; sleep .1; done; sleep .3
touch "$T/shot.txt"; for i in {1..40}; do [ -e "$T/shot.bmp" ] && break; sleep .1; done; magick "$T/shot.bmp" -crop 760x676+16+16 +repage build/launcher.png; wait $H; magick identify build/launcher.png
