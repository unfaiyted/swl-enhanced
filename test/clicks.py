# clicks.py <folder> : the hand and the UI of clicks.sh. The hand writes pad.txt. The UI reads state.xml once a frame, as Flash does, and answers in ClientLog.txt a frame or two later, as SwlPadFeel does.
# OLD=1: it reports every press, as before 2026-12-30 ("feelmenu"); that is how the loss was measured. FRAME: ms of a frame, uneven by a half. Then counts: presses the core gave to the menu, pulses of the motor, and how long after the press.
import os, random, re, sys, threading, time
T = sys.argv[1]; U = T + "/Data/Gui/Custom/Flash/SwlPad/state.xml"; OLD = os.environ.get("OLD"); FRAME = float(os.environ.get("FRAME", "16.7")); random.seed(4)
UP, DOWN, CROSS = 1, 2, 0x1000; stop = False; seq = 100; bad = 0
def say(s):
    global seq; seq += 1
    with open(T + "/ClientLog.txt", "a") as f: f.write("[2026-12-30 16:52:07Z #1] [ID:0] WARNING: Scaleform.SwlPad - " + s.replace("#", str(seq), 1) + "\n")
def pad(b):
    with open(T + "/p.new", "w") as f: f.write("%x 0 0" % b)
    os.replace(T + "/p.new", T + "/pad.txt")
def state(k):
    try: m = re.search(r' %s="(\d+)"' % k, open(U).read()); return int(m[1]) if m else None
    except OSError: return None
wall = False # the UI says "nothing there" for whatever goes on in the held direction
def ui():
    seen = None; n = 0
    while not stop:
        time.sleep(FRAME * random.uniform(.5, 1.5) / 1000); k = state("n")
        if k is None: continue
        if seen is not None and k > seen:
            time.sleep(FRAME / 1000)
            if OLD:
                for _ in range(min(8, k - seen)): n += 1; say("data # feelmenu=%d 1" % n)
            elif wall: say("felt # 3 %d" % (seen + 1))
        seen = k
def lines(f):
    try: return [l.split() for l in open(T + "/" + f)]
    except OSError: return []
def pulses(rows): # each time the motors begin after silence, or become stronger than they were
    out = []; was = 0
    for t, l, h in rows:
        v = max(int(l), int(h))
        if v > was: out.append(int(t))
        was = v
    return out
def part(name, hand, least):
    global bad; time.sleep(.5); a = state("n"); r = len(lines("rumble.txt")); p = len(lines("presses.txt")); hand(); pad(0); time.sleep(.6)
    n = state("n") - a; g = pulses(lines("rumble.txt")[r:]); w = []; was = 0
    for t, b in lines("presses.txt")[p:]:
        if int(b, 16) & ~was: w.append(int(t)) # letting go is no press
        was = int(b, 16)
    late = sorted(min((x - t for x in g if x >= t), default=9999) for t in w); ok = least(n, len(g)); bad |= not ok
    print("%s %-34s %3d presses for the menu, %3d clicks felt; from the press to the motor %d ms in the middle, %d at most" % ("ok  " if ok else "FAIL", name, n, len(g), late[len(late) // 2] if late else -1, late[-1] if late else -1))
def taps(b, n, down, up):
    def go():
        for _ in range(n): pad(b); time.sleep(down / 1000); pad(0); time.sleep(up / 1000)
    return go
def hold(b, s): return lambda: (pad(b), time.sleep(s))
def both(): # two fingers: the second button before the first is let go
    for _ in range(10): pad(DOWN); time.sleep(.04); pad(DOWN | CROSS); time.sleep(.04); pad(CROSS); time.sleep(.03); pad(0); time.sleep(.09)
threading.Thread(target=ui, daemon=True).start(); every = lambda n, g: n == g and n > 0
part("slow taps", taps(DOWN, 12, 70, 230), every)
part("quick taps", taps(DOWN, 25, 45, 45), every)
part("up and down in turn", lambda: [taps(b, 1, 40, 35)() for b in (UP, DOWN) * 10], every)
part("two buttons one after the other", both, every)
part("held for 2.5 s", hold(DOWN, 2.5), every)
if not OLD:
    wall = True; part("held against an end", hold(DOWN, 1.5), lambda n, g: n > 10 and 1 <= g <= 3)
    part("pressed again at the end", taps(DOWN, 3, 60, 150), lambda n, g: n == 3 and g == 0); wall = False
stop = True; time.sleep(.1); print("RESULT", "bad" if bad else "good"); sys.exit(bad)
