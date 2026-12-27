#!/bin/bash
# Pointer mode in the real DLL: the game's pointer is blanked and ours is drawn exactly where the game thinks the mouse is.
cd "$(dirname "$0")/.."; T=build/test; sed "s/PointerMode=0/PointerMode=1\nOverlay=0/" test/test.ini > "$T/swlpad.ini"
FAKE_PAD=ptr FAKE_MS=4000 ./test/headless.sh > /dev/null; grep pointer "$T/out.txt" | tr -d '\r'
python3 -I - "$T" <<'P'
import sys, re
t = sys.argv[1]; o = open(t + '/out.txt').read(); m = re.search(r'pointer client (-?\d+),(-?\d+) real (\w+) counted (\d)', o); x, y = int(m[1]), int(m[2])
d = open(t + '/frame.ppm', 'rb').read(); d = d[d.index(b'255\n') + 4:]; white = [(i % 640, i // 640) for i in range(640 * 360) if min(d[i * 3:i * 3 + 3]) > 250]
bad = 0
def ck(n, ok):
    global bad; print('ok  ' if ok else 'FAIL', n); bad |= not ok
ck("the game's pointer is blanked but still counts as shown", m[3] == 'blank' and m[4] == '1'); ck(f'arrow drawn, {len(white)} white pixels', 50 < len(white) < 120)
ck('arrow tip is at the pointer', bool(white) and min(p[0] for p in white) - x == 1 and min(p[1] for p in white) - y == 2)
print('FAIL pointer' if bad else 'PASS pointer'); sys.exit(bad)
P
r=$?; cp test/test.ini "$T/swlpad.ini"; exit $r
