#!/bin/bash
# While aiming with a controller, the real mouse is neither moved, nor held, nor heard, and the right stick turns the camera all the same. Nor do its buttons do anything. FreeMouse=0 and IgnoreMouseButtons=0 leave everything to the game.
cd "$(dirname "$0")/.."; T=build/test; bad=0
go() { # name, FreeMouse and IgnoreMouseButtons, right stick, button
    sed "s/^FreeCamera/FreeMouse=$2\nIgnoreMouseButtons=$2\nFreeCamera/" test/test.ini > "$T/swlpad.ini"; echo "0 0 $3" > "$T/pad.txt"; rm -f build/test/swlpad.log; FAKE_PAD=front FAKE_DO=aim FAKE_MS=5000 ./test/headless.sh > /dev/null & local H=$!
    if [ -n "$4" ]; then until grep -q "game focus: 1" "$T/swlpad.log" 2> /dev/null || ! kill -0 $H 2> /dev/null; do sleep .05; done; sleep .4; echo "$4 0 $3" > "$T/pad.new"; mv "$T/pad.new" "$T/pad.txt"; fi; wait $H # what is held when the controller comes does nothing until it is let go of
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
real() { # name, FreeMouse, ShowMouse, pad, then more for the stand-in: what the X server itself shows while the game hides its pointer
    local n=$1 w; sed "s/^FreeCamera/FreeMouse=$2\nShowMouse=$3\nOverlay=0\nFreeCamera/" test/test.ini > "$T/swlpad.ini"; echo "0 0 0" > "$T/pad.txt"; cp build/swlpad_core.dll "$T/"; rm -f "$T/swlpad.log"; w=$4; shift 4; env FAKE_LOOK=1 FAKE_PAD=$w FAKE_DO=leave FAKE_MS=11600 "$@" ./test/headless.sh > /dev/null & local H=$!
    if [ $n = swap ]; then until grep -q "game focus: 1" "$T/swlpad.log" 2>/dev/null || ! kill -0 $H 2>/dev/null; do sleep .05; done; sleep 6.9; for w in $T/core_fails.dll build/swlpad_core.dll; do cp $w "$T/c.new"; mv "$T/c.new" "$T/swlpad_core.dll"; sleep 1; done; fi; wait $H
    python3 -I - "$T" $n <<'P' || bad=1
import re, sys
t, n = sys.argv[1:]; o = open(t + '/out.txt').read(); log = open(t + '/swlpad.log').read(); bad = 0
def ck(what, ok):
    global bad; print('ok  ' if ok else 'FAIL', f'{n}: {what}'); bad |= not ok
m = {k: int(a) for a, k in re.findall(r'mark (\d+) ([a-z ]+?) -?\d+,', o)}; x = [(int(a), int(p)) for a, _, p in (l.split() for l in open(t + '/xcursor.txt') if re.match(r'\d+ \d+x', l))]
if len(m) != 8 or not x: ck(f'the stand-in game ran to its end {m} {x}', False); sys.exit(1)
def seen(a, b): # the parts of that time in which there was a pointer
    s = sum((min(b, x[i + 1][0] if i + 1 < len(x) else b) - max(a, x[i][0])) for i in range(len(x)) if x[i][1] and max(a, x[i][0]) < min(b, x[i + 1][0] if i + 1 < len(x) else b)); return s / (b - a)
ck('the client is told its own count', re.findall(r'pointer (?:hidden|shown) after (\d+)', o) == ['1'] * 4 and 'pointer client' in o and 'counted 1' in o)
if n in ('hidden', 'theirs', 'unplugged'): # as the game has it
    ck('no pointer while it aims', seen(m['moved' if n == 'unplugged' else 'aims'] + (1500 if n == 'unplugged' else 0), m['long away']) == 0); ck('and one when the game shows it', seen(m['long away'] + 200, m['shown']) == 1); sys.exit(bad)
ck('a real pointer while the mouse moves', seen(m['aims'] + 100, m['moved']) > .9 and seen(m['moved'], m['moved'] + 1800) == 1); ck('gone at rest', seen(m['moved'] + 2300, m['rests']) == 0); ck('back with the first movement', seen(m['rests'] + 120, m['again']) == 1)
if n == 'swap': # 1: nothing of ours is in the game. 2: the next core knows that the mouse has left
    s = log.index('could not start'); at = [a for a, p in x if m['away'] < a < m['long away'] and not p]; ck(f'a core that goes leaves the pointer as the client wants it, and the next one shows it again {x}', len(at) == 1 and seen(m['long away'] - 400, m['long away']) == 1)
else: ck('on another screen it stays', seen(m['again'], m['long away']) == 1); ck('hidden once more, still there', seen(m['shown'] + 100, m['end']) == 1)
sys.exit(bad)
P
}
stay() { # pointer mode: ours is drawn, the real one blank. With the mouse on another screen the real one is shown there, though the controller goes on
    sed "s/PointerMode=0/PointerMode=1\nShowMouse=$2\nOverlay=0/" test/test.ini > "$T/swlpad.ini"; echo "0 0 0" > "$T/pad.txt"; rm -f "$T/swlpad.log"; FAKE_LOOK=1 FAKE_PAD=front FAKE_DO=stay FAKE_MS=6500 ./test/headless.sh > /dev/null & local H=$!; until grep -q "pointer mode: on" "$T/swlpad.log" 2>/dev/null || ! kill -0 $H 2>/dev/null; do sleep .05; done
    sleep .8; echo "40 0 0" > "$T/pad.txt"; sleep .1; echo "0 0 0" > "$T/pad.txt"; until [ $(($(date +%s%N) / 1000000)) -gt $(($(date -r "$T/swlpad.log" +%s%N) / 1000000 + 3500)) ]; do sleep .1; done; echo "40 0 0" > "$T/pad.txt"; sleep .1; echo "0 0 0" > "$T/pad.txt"; wait $H
    python3 -I - "$T" $1 <<'P' || bad=1
import re, sys
t, n = sys.argv[1:]; o = open(t + '/out.txt').read(); x = [(int(a), int(p)) for a, _, p in (l.split() for l in open(t + '/xcursor.txt') if re.match(r'\d+ \d+x', l))]; m = re.search(r'mark (\d+) away', o)
if not m: print('FAIL', n, 'the stand-in game ran to its end'); sys.exit(1)
m = int(m[1]); before = [p for a, p in x if a < m - 100]; ok = 0 in before and any(a > m and not p for a, p in x) if n == 'pointer' else 0 in before and x[-1][1] > 0 and not [a for a, p in x if a > m and not p]
print('ok  ' if ok else 'FAIL', f'{n}: ' + ('blank while the controller moves ours' if n == 'pointer' else 'the real one stays on the other screen'), x, m); sys.exit(not ok)
P
}
clicks() { # our UI hears of the click the game does not, and its answer becomes one press
    local U="$T/Data/Gui/Custom/Flash/SwlPad" n=0 H; rm -rf "$T/Data"; mkdir -p "$U"; : > "$T/ClientLog.txt"; rm -f "$T/told"; say() { printf '[2026-12-28 16:00:00Z #1] [ID:0] WARNING: Scaleform.SwlPad - %s\n' "$1" >> "$T/ClientLog.txt"; }; ck() { if eval "$2"; then echo "ok   clicks: $1"; else echo "FAIL clicks: $1"; bad=1; fi; }
    press() { echo "0100 0 0" > "$T/p.new"; mv "$T/p.new" "$T/pad.txt"; sleep .1; echo "0 0 0" > "$T/p.new"; mv "$T/p.new" "$T/pad.txt"; sleep .05; } # an act needs a press
    sed "s/^FreeCamera/FreeMouse=1\nIgnoreMouseButtons=1\nFreeCamera/" test/test.ini > "$T/swlpad.ini"; echo "0 0 0" > "$T/pad.txt"; FAKE_KEEP=1 FAKE_PAD=front FAKE_DO=aim FAKE_MS=5500 ./test/headless.sh > /dev/null & H=$!
    until grep -qE ' f="[0-9]+,[0-9]+,[01],1,0,0,[0-9]+,[0-9]+"' "$U/state.xml" 2>/dev/null || ! kill -0 $H 2>/dev/null; do sleep .02; done; cp "$U/state.xml" "$T/told" 2>/dev/null; sleep .2; press; say "act 1 Q"; sleep .2; press; say "act 2 MOUSE1"; sleep .2; press; say "act 3 PAGE3"; say "act 4 ALT+Q"; sleep 1.6; cp "$U/state.xml" "$T/told.later"; wait $H
    ck "the UI is told where and that it was one" 'grep -qE " f=\"[1-9][0-9]*,[1-9][0-9]*,[01],1,0,0,[1-9][0-9]*,[1-9][0-9]*\"" $T/told'; ck "one press of a key" '[ $(grep -c "^key 51" $T/out.txt) = 1 ]'; ck "and of a mouse button" '[ $(grep -c "^click" $T/out.txt) = 1 ]'; ck "turns the page" 'grep -q " j=\"2\"" $T/told.later'; ck "and rests" 'grep -q " f=\"\"" $T/told.later'
    [ $bad = 0 ] || { cat "$T/told" "$T/told.later"; grep -E "mouse|page" "$T/swlpad.log"; grep -vE "^frames" "$T/out.txt" | tail -12; }; rm -rf "$T/Data" "$T/ClientLog.txt" "$T/told" "$T/told.later"
}
clicks; go free 1 0; go stick 1 40 4000; go game 0 0; FAKE_NOSHOW=1 seen moving 3000 1; seen resting 5200 1; seen theirs 3000 0; real cursor 1 1 front; real hidden 1 0 front; real theirs 0 1 front; real unplugged 1 1 unplug; real swap 1 1 front; stay elsewhere 1; stay pointer 0
rm -f "$T/pad.txt"; cp test/test.ini "$T/swlpad.ini"; [ $bad = 0 ] && echo "PASS mouse" || { echo "FAIL mouse"; exit 1; }
