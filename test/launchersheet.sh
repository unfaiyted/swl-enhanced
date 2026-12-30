#!/bin/bash
# Pictures of our part in Funcom's launcher: the installed Flash (from Ruffle) as the stand-in's picture, ours drawn over it by the real DLL. By hand, needs a build with "test". Result: build/launcher-sheet.png
cd "$(dirname "$0")/.."; T=build/test; D=build/launch; mkdir -p build; exec 7>build/wine.lock; flock -w 1700 7 || exit 1
SHEET=1 ./test/launcherui.sh | grep -E "PASS|FAIL"; rm -rf "$D/sheet"; mkdir -p "$D/sheet"
pad() { echo "$1 0 0" > "$T/pad.new"; mv "$T/pad.new" "$T/pad.txt"; }; tap() { pad "$1"; sleep .12; pad 0; sleep ${2:-.8}; }; hand() { echo "$*" > "$T/mouse.new"; mv "$T/mouse.new" "$T/mouse.txt"; sleep .2; }
shot() { rm -f "$T/shot.bmp"; touch "$T/shot.txt"; for i in {1..40}; do [ -e "$T/shot.bmp" ] && break; sleep .1; done; mv "$T/shot.bmp" "$D/sheet/$lay-$1.bmp"; }
begin() { rm -f "$T/out.txt" "$T/swlpad_launcher.log" "$T/mouse.txt" "$T"/shot.*; cp test/test.ini "$T/swlpad.ini"; pad 0; FAKE_MS=${ms:-20000} FAKE_MAX=60 FAKE_PAD=${pad:-f} FAKE_EXE=ClientPatcher.exe ./test/headless.sh > /dev/null 7>&- & H=$!; for i in {1..80}; do grep -q "our panel is there" "$T/out.txt" 2> /dev/null && break; sleep .1; done; sleep 1.2; }
cp build/faultrep.dll "$T/"; cp "$T/fakelauncher.exe" "$T/ClientPatcher.exe"; cp "$T/launcher_standin.dll" "$T/swlpad_launcher.dll"
for lay in own 1_0_1_0; do for s in start:a-start options:b-options list:c-list question:e-question quit:f-quit licence:g-licence; do python3 -I test/launch/pictures.py raw "$D/$lay-${s#*:}" "$T/back-${s%%:*}.raw"; done
    [ $lay = own ] && export FAKE_MAP="1 0 1.0255 0" || export FAKE_MAP="1 0 1 0"
    export FAKE_SHAPES=1; ms=19000 begin; shot start; tap 2 .4; tap 2 .4; shot ours; tap 1 .3; tap 1 .3; tap 4000; shot options; tap 1000; shot list; tap 2000; tap 2000; tap 2000; shot quit; wait $H
    FAKE_LICENCE=1 ms=9000 begin; tap 1000 1; shot licence; tap 8 .3; shot licence2; wait $H; unset FAKE_SHAPES
    ms=9000 begin; shot letters; hand move 600 598; sleep .3; shot mouse; wait $H; pad=0 ms=7000 begin; hand move 300 300; sleep .4; shot nopad; wait $H; done
unset FAKE_MAP; rm -f "$T"/back-*.raw "$T/ClientPatcher.exe" "$T/swlpad_launcher.dll" "$T/pad.txt"; python3 -I test/launch/pictures.py sheet "$D/sheet" build/launcher-sheet.png
