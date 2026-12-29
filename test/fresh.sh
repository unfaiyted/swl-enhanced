#!/bin/bash
# A new version of our UI arrives while the game runs: the real DLL waits for the end of the fight, presses the reload keys once, and says what was updated, also after a swap of the core.
cd "$(dirname "$0")/.."; T=build/test; L="$T/swlpad.log"; U="$T/Data/Gui/Custom/Flash/SwlPad"; rm -rf "$T/Data"; mkdir -p "$U"; rm -f "$L" "$T/out.txt"; cp test/test.ini "$T/swlpad.ini"; cp build/swlpad_core.dll "$T/"; : > "$T/ClientLog.txt"; echo one > "$U/SwlPadBar.swf"
echo "0 0 0" > "$T/pad.txt"; bad=0; ck() { if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; bad=1; fi; }
till() { local i=0; until eval "$1" 2>/dev/null || [ $i -ge 80 ]; do sleep .1; i=$((i+1)); done; [ $i -lt 80 ] || { echo "FAIL gave up waiting for: $1"; bad=1; }; }
say() { printf '[2026-12-27 16:52:07Z #1] [ID:0] WARNING: Scaleform.SwlPad - %s\n' "$@" >> "$T/ClientLog.txt"; }; put() { cp "$1" "$2.new"; mv "$2.new" "$2"; }
said() { grep -c "notice: $1" $L; }; keys() { grep -cE '^key 70( |$)' <(tr -d '\r' < "$T/out.txt"); }
FAKE_PAD=front FAKE_MS=26000 ./test/headless.sh > /dev/null & H=$!; till 'grep -q "controller 0 connected" $L'; at=$SECONDS; sleep 1; say "front 1 0" "data 1 combat=1" "started, potion icon true, 65 bag slots"; sleep 2; ck "the first start is no news" '[ $(said "") = 0 ]'
echo two > $T/two; put $T/two "$U/SwlPadBar.swf"; till '[ $(said "New controller UI") = 1 ]'; sleep .5; ck "in a fight it waits, and says so" '[ $(keys) = 0 ]'
say "data 2 combat=0"; till '[ $(keys) = 1 ]'; sleep .4; say "started, potion icon true, 65 bag slots"; till '[ $(said "Controller UI updated and reloaded") = 1 ]'; ck "after the fight: Ctrl + Shift + F1" 'grep -qE "^key (11|A2)" $T/out.txt && grep -qE "^key (10|A0)" $T/out.txt && grep -q "new UI: reloading" $L'
put build/swlpad_core.dll $T/swlpad_core.dll; till '[ $(said "Controller core updated") = 1 ]'; sleep 4; ck "the new core knows which UI runs, and does not reload again" '[ $(keys) = 1 ]'
while [ $((SECONDS-at)) -lt 22 ]; do sleep .2; done; put build/swlpad_core.dll $T/swlpad_core.dll # so that its line is there in the last picture
wait $H; ck "once is once" '[ $(keys) = 1 ] && [ $(said "Controller UI") = 1 ]'; ck "drawing the lines left the game's own state alone" 'grep -q "state kept 1" $T/out.txt'
python3 -I - "$T/frame.ppm" <<'P' || bad=1
import sys
d = open(sys.argv[1], 'rb').read(); W, H = map(int, d.split(None, 3)[1:3]); d = d[d.index(b'255\n') + 4:]; at = lambda x, y: tuple(d[(y * W + x) * 3:(y * W + x) * 3 + 3])
bg = at(W - 1, 0); n = [sum(at(x, y) != bg for y in range(int(H * .1), int(H * .2))) for x in range(W)]; on = [x for x in range(W) if n[x] > 5]; ok = bool(on) and abs(on[0] + on[-1] - W) < 6 and 60 < on[-1] - on[0] < W * .8
print('ok  ' if ok else 'FAIL', 'the line is on the screen, in the middle at the top', (on[0], on[-1], W) if on else 'nothing'); sys.exit(not ok)
P
command -v magick > /dev/null && magick "$T/frame.ppm" "$T/frame-fresh.png"
rm -rf "$T/Data" "$T/ClientLog.txt" "$T/pad.txt" "$T/two"; [ $bad = 0 ] && echo "PASS fresh" || { tr -d '\r' < "$T/out.txt" | tail -20; tail -25 $L; exit 1; }
