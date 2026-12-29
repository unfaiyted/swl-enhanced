#!/bin/bash
# Pointer mode in the real DLL: the game's pointer is blanked and its picture is blended exactly where the game thinks the mouse is.
# ./test/pointer.sh [name...]   runs all cases, or only the named ones; frames stay in build/test/frame-<name>.png if ImageMagick is there
# Without the line that says a core was updated: every changed pixel counts here, and test/fresh.sh looks at that line
cd "$(dirname "$0")/.."; T=build/test; sed "s/PointerMode=0/PointerMode=1\nOverlay=0\nNotices=0/" test/test.ini > "$T/swlpad.ini"; bad=0; only=" $* "
go() { # name, then settings for the stand-in game
    local n=$1; shift; [ "$only" = "  " ] || [[ $only == *" $n "* ]] || return 0
    if [ $n = reload ]; then rm -f "$T/swlpad.log"; ( until grep -q "pointer: the" "$T/swlpad.log" 2>/dev/null; do sleep .1; done; sleep .5; cp build/swlpad_core.dll "$T/c.new"; mv "$T/c.new" "$T/swlpad_core.dll" ) & fi
    env FAKE_PAD=ptr FAKE_MS=3000 "$@" ./test/headless.sh > /dev/null; [ $n = reload ] && wait
    cp "$T/frame.ppm" "$T/frame-$n.ppm" 2>/dev/null && command -v magick > /dev/null && magick "$T/frame-$n.ppm" "$T/frame-$n.png"
    python3 -I - "$T" $n <<'P' || bad=1
import sys, re
t, n = sys.argv[1:]; o = open(t + '/out.txt').read(); log = open(t + '/swlpad.log').read(); bad = 0
def ck(what, ok):
    global bad; print('ok  ' if ok else 'FAIL', f'{n}: {what}'); bad |= not ok
m = re.search(r'pointer client (-?\d+),(-?\d+) real (\w+) counted (\d)', o)
if not m: ck('the stand-in game ran to its end', False); sys.exit(1)
d = open(t + '/frame.ppm', 'rb').read(); W, H = map(int, d.split(None, 3)[1:3]); d = d[d.index(b'255\n') + 4:]
at = lambda x, y: tuple(d[(y * W + x) * 3:(y * W + x) * 3 + 3]);
c = re.search(r'client area (\d+)x(\d+)', o); x, y = round(int(m[1]) * W / int(c[1])), round(int(m[2]) * H / int(c[2]))
bg = at(W - 1, 0); diff = [(i % W, i // W) for i in range(W * H) if d[i * 3:i * 3 + 3] != bytes(bg)]; diff = [p for p in diff if not (20 <= p[0] < 60 and 300 <= p[1] < 330)]
box = (min(p[0] for p in diff) - x, min(p[1] for p in diff) - y, max(p[0] for p in diff) - x, max(p[1] for p in diff) - y) if diff else None
if n in ('mouse', 'unplug'):
    ck('the game has its own pointer back, ours is gone', m[3] == 'visible' and not diff); sys.exit(bad)
ck("the game's pointer is blanked but still counts as shown", m[3] == 'blank' and m[4] == '1')
ck("the game's own pipeline survives", 'state kept 1' in o and all(at(i, j) == ((255, 128, 0) if n != 'srgb' else at(40, 310)) for i in range(25, 60) for j in range(300, 330)) and at(40, 310)[0] == 255 and at(22, 310) == (0, 0, 0))
ck('back buffer can still be resized', 'resize 00000000, 0 ref' in o)
if n == 'plain': ck(f'no shader: simple arrow {box}', 'cannot blend (80004005)' in log and box and box[:2] == (0, 0) and {at(*p) for p in diff} == {(5, 8, 13), (255, 255, 255)}); sys.exit(bad)
to = lambda v: v / 12.92 if v <= .04045 else ((v + .055) / 1.055) ** 2.4
fro = lambda v: v * 12.92 if v <= .0031308 else 1.055 * v ** (1 / 2.4) - .055
def blend(b, s, a): return tuple(round(255 * fro(to(q / 255) * (1 - a) + to(p / 255) * a)) if n == 'srgb' else round(q * (1 - a) + p * a) for q, p in zip(b, s))
def picture(want): # every pixel of the 32x32 cursor, hotspot 5,7, and nothing around it
    off = [(i, j) for j in range(-2, 34) for i in range(-2, 34) if max(abs(p - q) for p, q in zip(at(x - 5 + i, y - 7 + j), want(i, j) if 0 <= i < 32 and 0 <= j < 32 else bg)) > 2]
    ck(f'every pixel of the cursor right, hotspot applied{" (wrong: %d, first %s)" % (len(off), off[0]) if off else ""}', not off)
if n in ('argb', 'srgb', 'msaa', 'class'): picture(lambda i, j: blend(bg, (200, j * 8, 40), i * 8 / 255))
elif n == 'noalpha': picture(lambda i, j: (200, j * 8, 40) if i < 16 else bg)
elif n == 'mono': picture(lambda i, j: ((0, 0, 0) if j < 16 else (255,) * 3) if i < 16 else (255,) * 3 if j >= 16 else blend(bg, (0, 0, 0), 200 / 255) if j == 15 else bg)
else: # an arrow: the tip at the pointer, white inside, and soft edges
    soft = len({at(*p) for p in diff}); white = sum(min(at(*p)) > 225 for p in diff)
    ck(f'arrow {box}, {white} white, {soft} shades', bool(box) and -2 <= box[0] <= 1 and -2 <= box[1] <= 1 and 10 < box[2] < 60 and box[3] > box[2] and white > 40 and soft > 12)
if n in ('bad', 'big'): ck('unreadable cursor: our own arrow', 'our arrow' in log)
if n == 'reload': ck('core was swapped and shows the same cursor', 'RELOADED' in log and log.count("pointer: the game's cursor") == 2)
sys.exit(bad)
P
}
go argb FAKE_CUR=argb
go srgb FAKE_CUR=argb FAKE_FMT=srgb
go msaa FAKE_CUR=argb FAKE_FMT=msaa
go mono FAKE_CUR=mono
go noalpha FAKE_CUR=noalpha
go bad FAKE_CUR=bad                          # a handle that cannot be read
go big FAKE_CUR=bad FAKE_SIZE=1800x1125
go arrow FAKE_SIZE=1800x1125                 # the system's arrow, scaled up
go plain FAKE_DO=noshader                    # the device refuses our shader
# who shows the pointer
go class FAKE_CUR=argb FAKE_DO=class         # Windows sets the window's own cursor behind our back
go jump FAKE_DO=jump FAKE_MS=4000            # a pointer that is put elsewhere is not a hand on the mouse
go mouse FAKE_DO=mouse FAKE_MS=4000
go focus FAKE_DO=focus FAKE_MS=4500
go unplug FAKE_PAD=unplug FAKE_MS=4200
go reload FAKE_DO=once FAKE_MS=6000
cp test/test.ini "$T/swlpad.ini"; [ $bad = 0 ] && echo "PASS pointer" || { echo "FAIL pointer"; exit 1; }
