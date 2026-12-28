#!/bin/bash
# While aiming with a controller, the real mouse is neither moved, nor held, nor heard, and the right stick turns the camera all the same. MouseCamera=1 leaves everything to the game.
cd "$(dirname "$0")/.."; T=build/test; bad=0
go() { # name, MouseCamera, right stick
    sed "s/^FreeCamera/MouseCamera=$2\nFreeCamera/" test/test.ini > "$T/swlpad.ini"; echo "0 0 $3" > "$T/pad.txt"; FAKE_PAD=front FAKE_DO=aim FAKE_MS=5000 ./test/headless.sh > /dev/null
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
    ck('the stick turns the camera' if n == 'stick' else 'the camera does not move', (a[0] > 50 and b[0] > a[0] + 50) if n == 'stick' else b[0] == 0); ck('said in the log', 'yours is free' in log and 'real movements kept' in log)
ck('with a pointer up the mouse is the real one again', c[1:3] == c[3:] and d[1:3] == d[3:] and (n == 'stick' or d[1] > c[1]) and 'aim heard 1' in o)
sys.exit(bad)
P
}
go free 0 0; go stick 0 40; go game 1 0
rm -f "$T/pad.txt"; cp test/test.ini "$T/swlpad.ini"; [ $bad = 0 ] && echo "PASS mouse" || { echo "FAIL mouse"; exit 1; }
