#!/bin/bash
# While aiming with a controller, the real mouse is neither moved, nor held, nor heard, and the right stick turns the camera all the same. Nor do its buttons do anything. FreeMouse=0 and IgnoreMouseButtons=0 leave everything to the game.
cd "$(dirname "$0")/.."; T=build/test; bad=0
go() { # name, FreeMouse and IgnoreMouseButtons, right stick, button
    sed "s/^FreeCamera/FreeMouse=$2\nIgnoreMouseButtons=$2\nFreeCamera/" test/test.ini > "$T/swlpad.ini"; echo "${4:-0} 0 $3" > "$T/pad.txt"; FAKE_PAD=front FAKE_DO=aim FAKE_MS=5000 ./test/headless.sh > /dev/null
    python3 -I - "$T" "$1" <<'P' || bad=1
import re, sys
t, n = sys.argv[1:]; o = open(t + '/out.txt').read(); log = open(t + '/swlpad.log').read(); bad = 0
def ck(what, ok):
    global bad; print('ok  ' if ok else 'FAIL', f'{n}: {what}'); bad |= not ok
s = {m[1]: tuple(map(int, m.groups()[1:])) for m in re.finditer(r'aim ([a-z ]+): turned (-?\d+), real (-?\d+),(-?\d+), asked (-?\d+),(-?\d+)', o)}
if len(s) != 4: ck(f'the stand-in game ran to its end {s}', False); sys.exit(1)
a, b, c, d = (s[k] for k in ('before the hand', 'after the hand', 'with a pointer', 'moved with a pointer')); print('    ', a, b, c, d)
if n == 'game': ck('the hand turns the camera and the mouse is put back', b[0] > 20 and b[1:3] == a[1:3] and 'mouse: ready' in log)
else:
    ck('the mouse stays where the hand puts it', b[1] - a[1] > 20 and b[2] > a[2]); ck('the game believes it in the middle', n == 'stick' or b[3:] == a[3:] and b[3:] != b[1:3])
    ck('the stick turns the camera' if n == 'stick' else 'the camera does not move', (a[0] > 50 and b[0] > a[0] + 50) if n == 'stick' else b[0] == 0); ck('said in the log', 'a controller plays' in log and 'real movements kept' in log)
ck('with a pointer up the mouse is the real one again', c[1:3] == c[3:] and d[1:3] == d[3:] and (n == 'stick' or d[1] > c[1]) and 'aim heard 1' in o)
early, late = o.split('aim with a pointer')
if n == 'game': ck('a click is a click', 'click' in early and 'aim polled' in early)
else: ck('a click does nothing while you aim', 'click' not in early and 'aim polled' not in early and 'kept from the game' in log)
ck('with a pointer up a click is a click', 'click' in late)
if n == 'stick': ck("the controller's own mouse button still arrives", 'xbutton 1' in early)
sys.exit(bad)
P
}
seen() { # name, how long, all three settings: is there an arrow where the hand has put the mouse, on the last picture?
    sed "s/^FreeCamera/FreeMouse=$3\nIgnoreMouseButtons=$3\nShowMouse=$3\nOverlay=0\nFreeCamera/" test/test.ini > "$T/swlpad.ini"; echo "0 0 0" > "$T/pad.txt"; FAKE_KEEP=1 FAKE_PAD=front FAKE_DO=aim FAKE_MS=$2 ./test/headless.sh > /dev/null; cp "$T/frame.ppm" "$T/frame-$1.ppm"
    python3 -I - "$T" "$1" <<'P' || bad=1
import re, sys
t, n = sys.argv[1:]; o = open(t + '/out.txt').read(); c = re.search(r'client area (\d+)x(\d+)', o); real = re.findall(r'aim [a-z ]+: turned -?\d+, real (-?\d+),(-?\d+)', o)
if not c or len(real) < 2: print('FAIL', n, 'the stand-in game ran to its end'); sys.exit(1)
d = open(t + '/frame.ppm', 'rb').read(); W, H = map(int, d.split(None, 3)[1:3]); d = d[d.index(b'255\n') + 4:]; bg = d[(W - 1) * 3:W * 3]; x, y = map(int, real[-1])
q = [(i % W, i // W) for i in range(W * H) if d[i * 3:i * 3 + 3] != bg]; q = [p for p in q if not (20 <= p[0] < 60 and 300 <= p[1] < 330)]
box = (min(p[0] for p in q), min(p[1] for p in q), max(p[0] for p in q), max(p[1] for p in q)) if q else None
ok = (box is not None and abs(box[0] - x * W / int(c[1])) < 5 and abs(box[1] - y * H / int(c[2])) < 5 and len(q) > 60) if n == 'moving' else box is None
print('ok  ' if ok else 'FAIL', f'{n}: ' + ('an arrow at the real mouse' if n == 'moving' else 'no arrow'), box, (x, y)); sys.exit(not ok)
P
}
clicks() { # our UI hears of the click the game does not, and its answer becomes one press
    local U="$T/Data/Gui/Custom/Flash/SwlPad" n=0 H; rm -rf "$T/Data"; mkdir -p "$U"; : > "$T/ClientLog.txt"; rm -f "$T/told"; say() { printf '[2026-12-28 16:00:00Z #1] [ID:0] WARNING: Scaleform.SwlPad - %s\n' "$1" >> "$T/ClientLog.txt"; }; ck() { if eval "$2"; then echo "ok   clicks: $1"; else echo "FAIL clicks: $1"; bad=1; fi; }
    sed "s/^FreeCamera/FreeMouse=1\nIgnoreMouseButtons=1\nFreeCamera/" test/test.ini > "$T/swlpad.ini"; echo "0 0 0" > "$T/pad.txt"; FAKE_KEEP=1 FAKE_PAD=front FAKE_DO=aim FAKE_MS=5500 ./test/headless.sh > /dev/null & H=$!
    until grep -qE ' f="[0-9]+,[0-9]+,[01],1,0,0,[0-9]+,[0-9]+"' "$U/state.xml" 2>/dev/null || ! kill -0 $H 2>/dev/null; do sleep .02; done; cp "$U/state.xml" "$T/told" 2>/dev/null; sleep .4; say "act 1 Q"; sleep .3; say "act 2 MOUSE1"; sleep .3; say "act 3 PAGE3"; say "act 4 ALT+Q"; sleep 1.6; cp "$U/state.xml" "$T/told.later"; wait $H
    ck "the UI is told where and that it was one" 'grep -qE " f=\"[1-9][0-9]*,[1-9][0-9]*,[01],1,0,0,[1-9][0-9]*,[1-9][0-9]*\"" $T/told'; ck "one press of a key" '[ $(grep -c "^key 51" $T/out.txt) = 1 ]'; ck "and of a mouse button" '[ $(grep -c "^click" $T/out.txt) = 1 ]'; ck "turns the page" 'grep -q " j=\"2\"" $T/told.later'; ck "and rests" 'grep -q " f=\"\"" $T/told.later'
    [ $bad = 0 ] || { cat "$T/told" "$T/told.later"; grep -E "mouse|page" "$T/swlpad.log"; grep -vE "^frames" "$T/out.txt" | tail -12; }; rm -rf "$T/Data" "$T/ClientLog.txt" "$T/told" "$T/told.later"
}
clicks; go free 1 0; go stick 1 40 4000; go game 0 0; seen moving 3000 1; seen resting 5200 1; seen theirs 3000 0
rm -f "$T/pad.txt"; cp test/test.ini "$T/swlpad.ini"; [ $bad = 0 ] && echo "PASS mouse" || { echo "FAIL mouse"; exit 1; }
