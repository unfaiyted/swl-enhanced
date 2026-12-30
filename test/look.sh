#!/bin/bash
# The right stick turns the camera (src/look.h, src/mouse.h) of a stand-in that takes its turn once a frame as the client does: at 30, 60 and 118 frames a second and with uneven ones, with EvenCamera and without.
# As fast as before, even in every frame, no whip round after a frame of 200 ms, at rest when the stick is let go; and a client without that place keeps the old way.
cd "$(dirname "$0")/.."; T=build/test; bad=0; cp build/swlpad_core.dll "$T/"
go() { # name, EvenCamera, frames a second, FreeMouse, more for the stand-in
    sed "s/^FreeCamera/EvenCamera=$2\nFreeMouse=$4\nFreeCamera/" test/test.ini > "$T/swlpad.ini"; echo "0 0 100" > "$T/pad.txt"; rm -f "$T/look.csv" "$T/swlpad.log"
    env FAKE_PAD=front FAKE_DO=${5:-turn} FAKE_FPS=$3 FAKE_MS=9500 ./test/headless.sh > /dev/null & local H=$!
    until [ "$(wc -l 2>/dev/null < "$T/look.csv" || echo 0)" -gt 10 ] || ! kill -0 $H 2>/dev/null; do sleep .05; done; sleep 7; echo "0 0 0" > "$T/pad.txt"; wait $H
    python3 -I - "$T" "$1" "$(($2 && $4))" "$3" "$4" <<'P' || bad=1
import sys
t, name, even, fps, ours = sys.argv[1:]; even = even == '1'; log = open(t + '/swlpad.log').read(); bad = 0
def ck(what, ok):
    global bad; print('ok  ' if ok else 'FAIL', f'{name}: {what}'); bad |= not ok
try: R = [tuple(map(int, l.split(','))) for l in open(t + '/look.csv') if l.count(',') == 2]
except OSError: R = []
if len(R) < 100: ck(f'the stand-in game ran to its end, {len(R)} frames', False); sys.exit(1)
x = 32700 / 32767; n = (x - .15) / .85; V = 1100 * n ** 1.8 / 1e6 # steps a microsecond
t0 = R[0][0]; last = max(i for i, r in enumerate(R) if r[2]); L = [r for r in R if r[0] > t0 + 1000000 and r[0] < R[last][0] - 300000]
hitch = max(L, key=lambda r: r[1]); k = L.index(hitch); S = L[:k] + L[k + 2:]; S = [r for r in S if r[1] < 48000]
err = [abs(d - V * dt) for _, dt, d in S]; rms = (sum(e * e for e in err) / len(err)) ** .5; share = sum(d for _, _, d in S) / sum(V * dt for _, dt, _ in S); near = sum(e < 1.7 for e in err) / len(err)
odd = (sum((d / (V * dt) - 1) ** 2 for _, dt, d in S) / len(S)) ** .5
print(f'     {len(S)} frames, {1e6 * len(S) / sum(r[1] for r in S):.0f} a second: off by {rms:.2f} steps, {odd:.0%} of the turn, as a rule; {near:.1%} within rounding; {share:.1%} of the asked for; the long frame {hitch[1] / 1000:.0f} ms, {hitch[2]} steps')
ck('as fast as the stick asks for', abs(share - 1) < (.02 if ours == '1' else .06)) # through the real pointer, Windows and the X server have a say as well
if even: ck('every frame turns by its own length', near > .97); ck('a long frame does not whip the camera round', 0 < hitch[2] < V * 62000)
else: ck('the old way: the whole of a long frame', hitch[2] > V * 150000)
ck('at rest when the stick is let go', len(R) - last > 20)
said = 'look: 600 frames' in log
if fps == '118': ck('the log says how even it is' if ours == '1' else 'nothing is counted where the turn is not ours', said == (ours == '1'))
if said: ck('and which way', ('held still, even turning' in log) == even)
for l in log.splitlines():
    if 'look: 600 frames' in l: print('     ' + l); break
sys.exit(bad)
P
}
for f in 118 60 30 uneven; do go "even $f" 1 $f 1; go "before $f" 0 $f 1; done; go "free mouse off" 1 118 0; 
rm -f "$T/pad.txt" "$T/look.csv"; cp test/test.ini "$T/swlpad.ini"; [ $bad = 0 ] && echo "PASS look" || { echo "FAIL look"; exit 1; }
