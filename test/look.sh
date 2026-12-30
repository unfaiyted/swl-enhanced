#!/bin/bash
# The right stick turns the camera (src/look.h, src/mouse.h) of a stand-in that takes its turn once a frame as the client does: at 30, 60 and 118 frames a second and with uneven ones, with EvenCamera and without.
# Also when it asks without turning for a while, when another program sits over its question, when the thread of the controller hangs, and with a frame of 700 ms.
# As fast as before, even in every frame, no whip round after a frame of 200 ms, at rest when the stick is let go; and a client without that place keeps the old way.
cd "$(dirname "$0")/.."; T=build/test; bad=0; cp build/swlpad_core.dll "$T/"
go() { # name, EvenCamera, frames a second, FreeMouse, what happens: asks, hook, hang, long
    sed "s/^FreeCamera/EvenCamera=$2\nFreeMouse=$4\nFreeCamera/" test/test.ini > "$T/swlpad.ini"; echo "0 0 100" > "$T/pad.txt"; rm -f "$T/look.csv" "$T/swlpad.log"
    env FAKE_PAD=front FAKE_DO=turn FAKE_LOOK=${5:-no} FAKE_LONG=$([ "$5" = long ] && echo 700 || echo 200) FAKE_FPS=$3 FAKE_MS=9500 ./test/headless.sh > /dev/null & local H=$!
    until [ "$(wc -l 2>/dev/null < "$T/look.csv" || echo 0)" -gt 10 ] || ! kill -0 $H 2>/dev/null; do sleep .05; done; sleep 4.5; [ "$5" = hang ] && echo "0 0 100 0 700" > "$T/pad.txt"; sleep 2.5; echo "0 0 0" > "$T/pad.txt"; wait $H
    python3 -I - "$T" "$1" "$(($2 && $4))" "$3" "$4" "${5:-no}" <<'P' || bad=1
import sys
t, name, even, fps, ours, event = sys.argv[1:]; even = even == '1'; log = open(t + '/swlpad.log').read(); bad = 0
def ck(what, ok):
    global bad; print('ok  ' if ok else 'FAIL', f'{name}: {what}'); bad |= not ok
try: Q = [tuple(map(int, l.split(','))) for l in open(t + '/look.csv') if l.count(',') in (2, 3) and l.endswith('\n')]
except OSError: Q = []
R = [q for q in Q if len(q) == 3]
if len(R) < 100: ck(f'the stand-in game ran to its end, {len(R)} frames', False); sys.exit(1)
x = 32700 / 32767; n = (x - .15) / .85; V = 1100 * n ** 1.8 / 1e6 # steps a microsecond
t0 = R[0][0]; last = max(i for i, r in enumerate(R) if r[2]); L = [r for r in R if r[0] > t0 + 1000000 and r[0] < R[last][0] - 300000]
hitch = max(L, key=lambda r: r[1]); k = L.index(hitch); S = L[:k] + L[k + 2:]; S = [r for r in S if r[1] < 48000]
if event in ('asks', 'hook', 'hang'): S = [r for r in S if not 3900000 < r[0] - t0 < 6000000]
err = [abs(d - V * dt) for _, dt, d in S]; rms = (sum(e * e for e in err) / len(err)) ** .5; share = sum(d for _, _, d in S) / sum(V * dt for _, dt, _ in S); near = sum(e < 1.7 for e in err) / len(err)
odd = (sum((d / (V * dt) - 1) ** 2 for _, dt, d in S) / len(S)) ** .5
print(f'     {len(S)} frames, {1e6 * len(S) / sum(r[1] for r in S):.0f} a second: off by {rms:.2f} steps, {odd:.0%} of the turn, as a rule; {near:.1%} within rounding; {share:.1%} of the asked for; the long frame {hitch[1] / 1000:.0f} ms, {hitch[2]} steps')
ck('as fast as the stick asks for', abs(share - 1) < (.02 if ours == '1' else .06)) # through the real pointer, Windows and the X server have a say as well
if even: ck('every frame turns by its own length', near > .97); ck('a long frame does not whip the camera round', 0 < hitch[2] < V * 62000)
else: ck('the old way: the whole of a long frame', hitch[2] > V * 150000)
W = [r for r in R if 3900000 < r[0] - t0 < 6000000]; most = max(abs(r[2]) for r in W); still = run = 0 # around what happens
for _, dt, d in W: run = 0 if d else run + dt; still = max(still, run)
if event != 'no': print(f'     {event}: at most {most} steps in a frame, none for {still / 1000:.0f} ms')
if event == 'asks':
    A = [q[3] for q in Q if len(q) == 4]; after = next(q[2] for i, q in enumerate(Q) if len(q) == 3 and i and len(Q[i - 1]) == 4); print(f'     asked {len(A)} times without turning, offered up to {max(A)} steps; the first turn afterwards {after}')
    ck('a turn that is not taken does not pile up', len(A) > 40 and 0 < max(A) < V * 62000 and 0 < after < V * 62000)
if event == 'hook':
    H = [r for r in W if 4500000 < r[0] - t0 < 5400000]; part = sum(r[2] for r in H) / sum(V * r[1] for r in H)
    ck('another program over the question: the old way takes over' if even else 'another program over the question changes nothing', abs(part - 1) < .1 and (200000 < still < 400000 if even else still < 100000)); ck('no jump at either change', most < V * 62000)
if event == 'hang': ck('the thread of the controller hangs: the camera stands still after 50 ms', 600000 < still < 690000); ck('and goes on without a jump', next(r[2] for r in W[max(i for i, r in enumerate(W) if not r[2]) + 1:]) < V * 20000)
if event == 'long': ck('nor does the frame after it', L[k + 1][2] < V * 62000)
ck('at rest when the stick is let go', len(R) - last > 20)
said = 'look: 600 frames' in log
if fps == '118' and event != 'hang': ck('the log says how even it is' if ours == '1' else 'nothing is counted where the turn is not ours', said == (ours == '1'))
if said: ck('and which way', ('held still, even turning' in log) == even)
for l in log.splitlines():
    if 'look: 600 frames' in l: print('     ' + l); break
sys.exit(bad)
P
}
for f in 118 60 30 uneven; do go "even $f" 1 $f 1; go "before $f" 0 $f 1; done; go "free mouse off" 1 118 0
for e in asks hook; do go "even, $e" 1 118 1 $e; go "before, $e" 0 118 1 $e; done; go "even, hang" 1 118 1 hang; go "even, long" 1 60 1 long
rm -f "$T/pad.txt" "$T/look.csv"; cp test/test.ini "$T/swlpad.ini"; [ $bad = 0 ] && echo "PASS look" || { echo "FAIL look"; exit 1; }
