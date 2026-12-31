#!/bin/bash
# The mouse as in The Secret World (docs/classic.md) with real buttons, against a stand-in for the client's modes of the mouse (test/fakeclassic.h): both held run, a short right click talks once, a drag does not, also when it ends over a window or is over within three frames; and the end of a button that the client has missed. Once more with it off: then all of that is as the game has it.
cd "$(dirname "$0")/.."; T=build/test; bad=0
go() { # name, ClassicMouse
    sed 's/^\[Settings\]/[Settings]\nMode=1\nHotbarTrial=1/' test/test.ini > "$T/swlpad.ini"; printf '\n[Style1]\nClassicMouse=%s\n' "$2" >> "$T/swlpad.ini"; echo "0 0 0" > "$T/pad.txt"; : > "$T/ClientLog.txt"; rm -rf "$T/swlpad.log" "$T/Data"; mkdir -p "$T/Data/Gui/Custom/Flash/SwlPad"; cp build/swlpad_core.dll build/faultrep.dll "$T/"
    env FAKE_EXE=fakeclassic.exe FAKE_PAD=front FAKE_DO=classic FAKE_MS=23500 ./test/headless.sh > /dev/null & local H=$! q=0; while kill -0 $H 2> /dev/null; do q=$((q+1)); printf '[2026-12-28 16:52:07Z #1] [ID:0] WARNING: Scaleform.SwlPad - front %s 0\n[2026-12-28 16:52:07Z #1] [ID:0] WARNING: Scaleform.SwlPad - chatfocus %s 0\n' $q $q >> "$T/ClientLog.txt"; sleep .15; done; wait $H
    python3 -I - "$T" "$1" <<'P' || bad=1
import re, sys
t, n = sys.argv[1:]; o = open(t + '/out.txt').read().replace('\r', ''); log = open(t + '/swlpad.log').read(); bad = 0
def ck(what, ok):
    global bad; print('ok  ' if ok else 'FAIL', f'{n}: {what}'); bad |= not ok
p = re.split(r'(?m)^== (.+), turned (-?\d+), you (-?\d+), apart (-?\d+)$', o); part = {p[i]: p[i + 4] for i in range(1, len(p) - 4, 5)}; turned = {p[i]: tuple(map(int, p[i + 6:i + 9])) for i in range(1, len(p) - 5, 5)} # camera, you, and how far apart both are at the end
if 'end' not in p: print(o[-1500:]); ck('the stand-in game ran to its end', False); sys.exit(1)
for k, v in turned.items(): print('    ', k, v, [x for x in part[k].split('\n') if x and not x.startswith(('pointer', 'hooks', 'click', 'right'))])
talks = lambda k: len(re.findall('(?m)^talk', part[k])); on = n == 'on'
ck('the client is known, and the log says so' if on else 'nothing is touched', ('classic: on' in log) == on and 'classic: not found' not in log)
b = part['both']; ck('both buttons run, and stop' if on else 'both buttons do not run', (b.count('runs, mode 2'), b.count('stands')) == ((1, 1) if on else (0, 0))); ck('they turn camera and character, and nobody is talked to' if on else 'the game turns only the camera by itself', turned['both'][0] >= 20 and turned['both'][1] == (turned['both'][0] if on else 0) and not talks('both'))
r = part['short right click']; ck('a short right click talks once, where the pointer is' if on else 'a right click talks to nobody', re.findall(r'talk (\d+),(\d+)', r) == ([('400', '200')] if on else []) if not on else (lambda f: len(f) == 1 and abs(int(f[0][0]) - 400) <= 2 and abs(int(f[0][1]) - 200) <= 2)(re.findall(r'talk (\d+),(\d+)', r)))
ck('and the target stays' if on else 'and the target stays, too', 'target gone' not in r)
for k in ('right drag', 'right jerk', 'long right click', 'left drag into the bag', 'right drag into the bag'): ck(f'{k}: no talk, no click in a window, and no step', not talks(k) and 'bag' not in part[k] and 'runs' not in part[k])
ck('a drag into the bag turns up to there, and is over', turned['left drag into the bag'][0] < -100 and turned['left drag into the bag'][1] == 0 and turned['right drag into the bag'][0] < -100)
ck('a left click talks, once', talks('left click') == 1 and part['left click'].count('target gone') == 1); ck('a right click on the bag is no click', 'bag' not in part['right click on the bag'] and not talks('right click on the bag'))
m = part['the end is missed']; ck('a button whose end the client missed: the pointer comes back by itself' if on else 'a button whose end the client missed is left to the client', ('later, mode 0' if on else 'later, mode 2') in m and not talks('the end is missed')); 
same = lambda k: abs(turned[k][2]) <= 1
ck('right button: you turn to where the camera looks, also standing' if on else 'right button: you do not turn', all(same(k) if on else turned[k][1] == 0 for k in ('right drag', 'right jerk'))); ck('and in the one that ends with a jerk' if on else 'nor with a jerk at the end', turned['right drag into the bag'][1] < -100 if on else turned['right drag into the bag'][1] == 0) # what the hand does in the very frame in which it lets go turns only the camera, as with the client's own aiming
ck('left button: only the camera', turned['left drag into the bag'][1] == 0); k = 'left, then right'; ck('left, then right: you turn to the camera, by what both have turned, and run' if on else 'left, then right: only the camera', turned[k][0] >= 50 and (same(k) if on else turned[k][1] == 0) and ('runs, mode 2' in part[k]) == on and not talks(k))
k = 'right let go first'; ck('the right one let go first: the camera goes on, you do not, and it is no click' if on else 'the right one let go first: the camera stops, as in the game', turned[k][:2] == ((60, 30) if on else (30, 0)) and part[k].count('the camera goes on') == on and not talks(k) and 'target gone' not in part[k])
k = 'a long run'; ran = re.findall(r'classic: ran with both buttons, you look to (-?\d+), the camera to (-?\d+), (\d+) apart; you turned (-?\d+), the camera (-?\d+)', log); print('    ', turned[k], ran); ck('a run steered with the mouse' if on else 'no run', turned[k][0] >= 80 and (same(k) if on else turned[k][1] == 0)); ck('and the log says whether it worked' if on else 'and nothing in the log', bool(ran) == on and all(int(x[2]) <= 3 for x in ran))
s = part['a step']; ck('a step runs, and the pointer and the bags stay' if on else 'a step aims and closes the bags', 'runs' in s and (('stepped, mode 0' in s and 'bags closed' not in s) if on else ('stepped, mode 5' in s and 'bags closed' in s))); sys.exit(bad)
P
}
go on 1; go off 0; rm -rf "$T/Data"; cp test/test.ini "$T/swlpad.ini"; rm -f "$T/ClientLog.txt"; [ $bad = 0 ] && echo "PASS classicmouse" || exit 1
