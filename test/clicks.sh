#!/bin/bash
# Is every press in a menu felt? The real DLL and the real addon with a stand-in pad; test/clicks.py presses quickly, in turn and held, plays the UI, and counts what the motors are told. FRAME=33: the UI at 30 pictures a second.
cd "$(dirname "$0")/.."; T=build/test; U="$T/Data/Gui/Custom/Flash/SwlPad"; A="$T/swlpad/addons"; rm -rf "$T/swlpad" "$T/Data" "$T/Scripts"; mkdir -p "$U" "$A/rumble" "$T/Scripts"; rm -f "$T/swlpad.log" "$T/rumble.txt" "$T/pad.txt" "$T/presses.txt"
cp build/addons/rumble/* "$A/rumble/"; printf '[Settings]\nMenu=1\n' > "$A/rumble/addon.ini"; { cat test/test.ini; printf '\n[Addons]\nrumble=1\n'; } > "$T/swlpad.ini"; : > "$T/ClientLog.txt"; cp build/swlpad_core.dll "$T/"; L="$T/swlpad.log"
till() { local i=0; until eval "$1" 2>/dev/null || [ $i -ge 120 ]; do sleep .05; i=$((i+1)); done; }; echo "0 0 0" > "$T/pad.txt"
FAKE_FEEL=1 FAKE_PAD=front FAKE_MS=${LONG:-38000} FAKE_MAX=70 ./test/headless.sh > /dev/null & H=$!
till 'grep -q "addon rumble: started" $L'; till 'grep -q "game focus: 1" $L'; sleep 1; printf '[2026-12-30 16:52:07Z #1] [ID:0] WARNING: Scaleform.SwlPad - screen 1 2\n' >> "$T/ClientLog.txt"; till 'grep -q "menu opened (2" $L'
python3 -I test/clicks.py "$T"; bad=$?; grep -c "menu opened" "$L" > /dev/null; grep -q "menu opened (2" "$L" || { echo "FAIL the menu never opened"; bad=1; }; wait $H
[ $bad = 0 ] || tail -20 "$L"; rm -rf "$T/swlpad" "$T/Data" "$T/ClientLog.txt" "$T/Scripts" "$T/pad.txt"; cp test/test.ini "$T/swlpad.ini"; [ $bad = 0 ] && echo "PASS clicks" || exit 1
