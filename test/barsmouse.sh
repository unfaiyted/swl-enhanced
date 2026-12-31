#!/bin/bash
# The mouse beside our hotbars, Mode=1 (docs/styles.md): with the left button as the key of a slot that slot is used; with ViewButton the hand turns nothing, a click attacks nobody, and the right button held turns the camera as far as the hand moves. With a pointer of the game our UI hears once of a click that the game gets as ever (ClickTarget). Without it, or while the UI has not spoken, all is as the game has it.
cd "$(dirname "$0")/.."; T=build/test; bad=0
go() { # name, lines of [Style1], does the UI speak, right button
    sed 's/^\[Settings\]/[Settings]\nMode=1\nHotbarTrial=1/' test/test.ini > "$T/swlpad.ini"; printf '\n[Style1]\n%b\n' "$2" >> "$T/swlpad.ini"; echo "0 0 0" > "$T/pad.txt"; : > "$T/ClientLog.txt"; rm -rf "$T/swlpad.log" "$T/Data"; mkdir -p "$T/Data/Gui/Custom/Flash/SwlPad"; cp build/swlpad_core.dll build/faultrep.dll "$T/"
    env ${4:+FAKE_RIGHT=1} FAKE_HOLD=1 FAKE_PAD=front FAKE_DO=aim FAKE_MS=5000 ./test/headless.sh > /dev/null & local H=$! q=0; while kill -0 $H 2> /dev/null; do q=$((q+1)); [ $3 = 0 ] || printf '[2026-12-28 16:52:07Z #1] [ID:0] WARNING: Scaleform.SwlPad - front %s 0\n[2026-12-28 16:52:07Z #1] [ID:0] WARNING: Scaleform.SwlPad - chatfocus %s 0\n' $q $q >> "$T/ClientLog.txt"; sleep .15; done; wait $H
    python3 -I - "$T" "$1" <<'P' || bad=1
import re, sys
t, n = sys.argv[1:]; o = open(t + '/out.txt').read(); log = open(t + '/swlpad.log').read(); bad = 0
def ck(what, ok):
    global bad; print('ok  ' if ok else 'FAIL', f'{n}: {what}'); bad |= not ok
s = {m[1]: tuple(map(int, m.groups()[1:])) for m in re.finditer(r'aim ([a-z ]+): turned (-?\d+), real (-?\d+),(-?\d+), asked (-?\d+),(-?\d+)', o)}
if len(s) != 4: ck(f'the stand-in game ran to its end {s}', False); sys.exit(1)
a, b, c, d = (s[k] for k in ('before the hand', 'after the hand', 'with a pointer', 'moved with a pointer')); print('    ', a, b, c, d); early, late = o.split('aim with a pointer')
if n in ("off", "silent", "noclick", "classic"): ck('the hand turns the camera, and a click is a click', b[0] > 20 and 'click' in early and 'aim polled' in early)
else:
    ck('a click attacks nobody', 'click' not in early and (n == 'slot' or 'aim polled' not in early)) # (with a slot: the stand-in may ask for the button before it has taken the message)
    if n == 'slot': ck('the slot with the left button is used instead, once, and the hand goes on turning the camera', len(re.findall(r'(?m)^key 51', early)) == 1 and b[0] > 20)
    if n in ('free', 'old'): ck('the hand moves the pointer and not the camera', b[0] == 0 and b[1] - a[1] > 20)
    if n == 'right': ck('held, the right button turns the camera as far as the hand goes', 40 <= b[0] <= 66); ck('and the pointer is back where it was', abs(c[1] - a[1]) <= 6 and abs(c[2] - a[2]) <= 6); ck('the game hears nothing of the right button', 'right' not in early)
ck('with a pointer up a click is a click', 'click' in late)
state = open(t + '/Data/Gui/Custom/Flash/SwlPad/state.xml').read(); u, i = (int(re.search(rf' {k}="(\d+)"', state)[1]) for k in 'ui')
ck(f'and our UI hears of it once, or not at all if that is off or it has not spoken ({u}, {i})', (u, i) == ((0, 0) if n in ('silent', 'noclick') else (1, 12))); sys.exit(bad)
P
}
go off ViewButton=0 1; go classic ClassicMouse=1 1; go noclick ClickTarget=0 1; go silent ViewButton=1 0; go free ViewButton=1 1; go old FreeClicks=1 1; go right ViewButton=1 1 right; go slot KeyA1=MOUSE1 1; rm -rf "$T/Data"; cp test/test.ini "$T/swlpad.ini"; rm -f "$T/ClientLog.txt"; [ $bad = 0 ] && echo "PASS barsmouse" || exit 1
