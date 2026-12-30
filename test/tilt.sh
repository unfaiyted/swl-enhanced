#!/bin/bash
# Only the player tilts the camera (src/tilt.h, src/level.h), in a stand-in with the client's bytes at the places in question: something unknown moves the tilt, the game levels itself, comes out of deep water, the pointer leaps without the stick.
# With KeepTilt the view stays through all of it and the log says who it was; without, all of it is seen. The stick tilts it in both, and the vanity camera has its own view.
cd "$(dirname "$0")/.."; T=build/test; bad=0; cp build/swlpad_core.dll "$T/"
go() { # name, KeepTilt
    sed "s/^FreeCamera/KeepTilt=$2\nFreeCamera/" test/test.ini > "$T/swlpad.ini"; echo "0 0 0 0 0 0" > "$T/pad.txt"; rm -f "$T/tilt.csv" "$T/look.csv" "$T/swlpad.log"
    env FAKE_PAD=front FAKE_DO=turn FAKE_LOOK=no FAKE_TILT=1 FAKE_FPS=60 FAKE_MS=11000 ./test/headless.sh > /dev/null & local H=$!
    last() { tail -n 1 "$T/tilt.csv" 2>/dev/null | cut -d, -f1; }; until [ "$(last || echo 0)" -gt 7000 ] 2>/dev/null || ! kill -0 $H 2>/dev/null; do sleep .05; done; echo "0 0 0 0 0 22" > "$T/pad.txt"; sleep 1; echo "0 0 0 0 0 0" > "$T/pad.txt"; wait $H
    python3 -I - "$T" "$1" "$2" <<'P' || bad=1
import sys
t, name, keep = sys.argv[1:]; keep = keep == '1'; log = open(t + '/swlpad.log').read(); bad = 0
def ck(what, ok):
    global bad; print('ok  ' if ok else 'FAIL', f'{name}: {what}'); bad |= not ok
R = [tuple(map(int, l.split(',')))[:2] for l in open(t + '/tilt.csv') if l.endswith('\n')]
S = [int(l.split(',')[2]) for l in open(t + '/tilt.csv') if l.endswith('\n')]; ck('a turn by nothing does not tilt it', S and S[-1] == 0)
if len(R) < 300 or R[-1][0] < 10000: ck(f'the stand-in game ran to its end, {len(R)} frames', False); sys.exit(1)
def at(ms): return next(v for n, v in R if n >= ms)
def most(a, b): V = [v for n, v in R if a <= n < b]; return max(V) - min(V)
for what, a, b in (('something unknown', 2700, 3500), ('the levelling', 3900, 4700), ('deep water', 5400, 5800), ('a leap of the pointer', 6400, 6900)):
    m = most(a, b); print(f'     {what}: {m / 1000:.2f} degrees'); ck(what + (' is not seen' if keep else ' is seen'), m == 0 if keep else m > 900)
d = abs(at(8450) - at(6950)); print(f'     the stick: {d / 1000:.2f} degrees'); ck('the stick tilts it', 200 < d < 3000); ck('the vanity camera has its own view', abs(at(8700) - 5000) < 5)
for w in ('a place we do not know: 1.15 degrees down', "the game's levelling, 004D5A50", 'the game after deep water, 004D68ED', 'by up to 20 steps in a frame', 'though it was never more than 0.22 out'): ck(('the log names it: ' if keep else 'nothing in the log: ') + w, (w in log) == keep)
for l in log.splitlines():
    if 'look: the' in l or 'look: only' in l or 'may tilt' in l: print('     ' + l)
sys.exit(bad)
P
}
# Another program sits over the question for the pointer ("hook"), or the client asks and does not turn ("asks"), from 5 to 6.5 s: the stick goes on tilting the view and nothing does when it is let go; what the stick did last is not done again.
odd() { # FAKE_LOOK
    sed "s/^FreeCamera/KeepTilt=1\nFreeCamera/" test/test.ini > "$T/swlpad.ini"; echo "0 0 0 0 0 0" > "$T/pad.txt"; rm -f "$T/tilt.csv" "$T/look.csv" "$T/swlpad.log"
    env FAKE_PAD=front FAKE_DO=turn FAKE_LOOK=$1 FAKE_TILT=1 FAKE_FPS=60 FAKE_MS=8000 ./test/headless.sh > /dev/null & local H=$!
    ms() { tail -n 1 "$T/look.csv" 2>/dev/null | cut -d, -f1; }; local t0; until t0=$(ms); [ "${t0:-0}" -gt 0 ] 2>/dev/null || ! kill -0 $H 2>/dev/null; do sleep .05; done
    until [ $(($(ms || echo 0) - t0)) -gt 3500000 ] 2>/dev/null || ! kill -0 $H 2>/dev/null; do sleep .05; done; echo "0 0 0 0 0 40" > "$T/pad.txt"; sleep 1.2; echo "0 0 0 0 0 0" > "$T/pad.txt"; wait $H
    python3 -I - "$T" "$1" <<'P' || bad=1
import sys
t, name = sys.argv[1:]; bad = 0
def ck(what, ok):
    global bad; print('ok  ' if ok else 'FAIL', f'{name}: {what}'); bad |= not ok
R = [tuple(map(int, l.split(','))) for l in open(t + '/tilt.csv') if l.endswith('\n')]
if len(R) < 200 or R[-1][0] < 7000: ck(f'the stand-in game ran to its end, {len(R)} frames', False); sys.exit(1)
def most(a, b): V = [r[1] for r in R if a <= r[0] < b]; return max(V) - min(V) if V else -1
if name == 'hook': m = most(5100, 5500); print(f'     the stick: {m / 1000:.2f} degrees'); ck('the stick still tilts it', m > 200); m = most(6050, 6450); print(f'     let go: {m / 1000:.2f} degrees'); ck('and nothing does when it is let go', m == 0)
print(f'     moved by a turn of nothing: {R[-1][2]} times'); ck('a turn by nothing does not tilt it', R[-1][2] == 0)
sys.exit(bad)
P
}
go keep 1; go off 0; odd hook; odd asks
rm -f "$T/pad.txt" "$T/look.csv" "$T/tilt.csv"; cp test/test.ini "$T/swlpad.ini"; [ $bad = 0 ] && echo "PASS tilt" || { echo "FAIL tilt"; exit 1; }
