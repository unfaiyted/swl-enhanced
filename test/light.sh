#!/bin/bash
# Screens beside the game, while walking and the hotbar go on. The loot window: Cross and Circle belong to it. The menu for a person: Cross only after the D-pad, and the hotbar closes it.
cd "$(dirname "$0")/.."; T=build/test; U="$T/Data/Gui/Custom/Flash/SwlPad"; mkdir -p "$U"; rm -f "$T/swlpad.log" "$U"/*; cp test/test.ini "$T/swlpad.ini"; : > "$T/ClientLog.txt"
FAKE_PAD=light FAKE_MS=6500 ./test/headless.sh > /dev/null & H=$!
until grep -q "controller 0 connected" "$T/swlpad.log" 2>/dev/null || ! kill -0 $H 2>/dev/null; do sleep .05; done; sleep 1.5
printf '[2026-12-27 16:52:07Z #1] [ID:0] WARNING: Scaleform.SwlPad - screen 1 21+\r\n' >> "$T/ClientLog.txt"; wait $H; bad=0; ck() { if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; bad=1; fi; }
ck "opened beside the game, closed by Circle" 'grep -q "menu opened (21, beside the game)" $T/swlpad.log && grep -q "menu closed" $T/swlpad.log'
ck "the UI heard Cross" 'grep -q "k=\"[0-9]*12\"" $U/state.xml'
keys=$(grep -E '^key' $T/out.txt | tr -d '\r' | paste -sd,); ck "ability on R2 during it, then Cross and Circle again ($keys)" '[ "$keys" = "key 51 ext0,key BC ext0,key 65 ext0" ]'
ck "walking never stopped" '! sed "/^key 65/,\$d" $T/out.txt | grep -q "UP W"'
rm -f "$T/swlpad.log" "$U"/*; : > "$T/ClientLog.txt"; FAKE_PAD=walker FAKE_MS=7000 ./test/headless.sh > /dev/null & H=$!
until grep -q "controller 0 connected" "$T/swlpad.log" 2>/dev/null || ! kill -0 $H 2>/dev/null; do sleep .05; done; sleep 1.5
printf '[2026-12-27 16:52:07Z #1] [ID:0] WARNING: Scaleform.SwlPad - screen 1 12+\r\n' >> "$T/ClientLog.txt"; wait $H
ck "person: beside the game, closed by the hotbar" 'grep -q "menu opened (12, beside the game)" $T/swlpad.log && grep -q "menu closed, the hotbar was used" $T/swlpad.log'
ck "person: the UI heard the D-pad and then Cross, nothing before" 'grep -q "k=\"0*0112\"" $U/state.xml'
keys=$(grep -E '^key' $T/out.txt | tr -d '\r' | paste -sd,); ck "person: Cross for the game before the choice, the ability on R2, Cross again ($keys)" '[ "$keys" = "key BC ext0,key 51 ext0,key BC ext0" ]'
ck "person: walking never stopped, no pointer" '! sed -n "/^key BC/,/^key 51/p" $T/out.txt | grep -q "UP W" && ! grep -q "pointer mode" $T/swlpad.log'
rm -rf "$T/Data" "$T/ClientLog.txt"; [ $bad = 0 ] && echo "PASS light" || { tail -20 $T/swlpad.log; exit 1; }
