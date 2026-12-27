#!/bin/bash
# The real DLL's half of the settings menu: opens it, plays the UI's log lines, checks swlpad.ini, bar.xml, state.xml and that nothing leaks into the game.
cd "$(dirname "$0")/.."; T=build/test; U="$T/Data/Gui/Custom/Flash/SwlPad"; mkdir -p "$U"; rm -f "$T/swlpad.log" "$U"/*; sed "s/PointerMode=0/PointerMode=1/" test/test.ini > "$T/swlpad.ini"; printf "[Cursor]\nA=QUOTE\n" >> "$T/swlpad.ini"
P='[2026-12-27 16:52:07Z #1] [ID:0] '; printf '%sWARNING: Scaleform.SwlPad - set 1 Bar.Scale=55\n' "$P" > "$T/ClientLog.txt" # written before the menu opened: must be ignored
FAKE_PAD=menu FAKE_MS=6500 ./test/headless.sh > /dev/null & H=$!
until grep -q "menu opened" "$T/swlpad.log" 2>/dev/null || ! kill -0 $H 2>/dev/null; do sleep .05; done; sleep .5; cp "$U/state.xml" "$T/state.open"
printf '%sWARNING: Scaleform.SwlPad - set 2 HoldRT.X=ITEM7000001\r\n%sChat: WARNING: Scaleform.SwlPad - set 3 Bar.Scale=66\n%sWARNING: Scaleform.SwlPad - set 4 Bar.' "$P" "$P" "$P" >> "$T/ClientLog.txt"; sleep .3; printf 'Grow=30\n%sWARNING: Scaleform.SwlPad - press 5 SHIFT+P\n' "$P" >> "$T/ClientLog.txt"
wait $H; bad=0; ck() { if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; bad=1; fi; }
ck "menu open was reported, with the press" 'grep -q "m=\"01\".*k=\"[0-9]*01[0-9]*\"" $T/state.open'
ck "binding saved, comment kept" 'grep -q "^X=ITEM7000001" $T/swlpad.ini && grep -q "keep this comment" $T/swlpad.ini'
ck "line split across writes" 'grep -q "^Grow=30" $T/swlpad.ini'
ck "old and quoted lines ignored" 'grep -q "^Scale=100" $T/swlpad.ini'
ck "UI told about the change" 'grep -q "HoldRT.X\" v=\"ITEM7000001" $U/bar.xml'
ck "closed, R2 reported" 'grep -q "menu closed" $T/swlpad.log && grep -q "t=\"2\" m=\"00\"" $U/state.xml'
keys=$(grep -E '^key' $T/out.txt | tr -d '\r' | paste -sd,); ck "window hotkey tapped once, then Circle and a pointer-mode Cross ($keys)" '[ "$keys" = "key 10 ext0,key 50 ext0,key 65 ext0,key DE ext0" ]'
rm -rf "$T/Data" "$T/ClientLog.txt" "$T/state.open"; cp test/test.ini "$T/swlpad.ini"; [ $bad = 0 ] && echo "PASS menu" || { tail -20 $T/swlpad.log; exit 1; }
