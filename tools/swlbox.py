#!/usr/bin/env -S python3 -I
"""Reads the small files the loader leaves about each start (swlpad/logs/0.box, launcher-0.box; src/session.h) and says in words what is in them. Also of pre.11 and older, which hold less.
usage: tools/swlbox.py <file.box> [...]        The names of the steps and codes come from src/steps.h and src/codes.h. In Python: read(bytes), timeline(box), make(...)."""
import os, re, struct, sys
ROOT = os.path.dirname(os.path.dirname(os.path.realpath(__file__)))
def text(name): return open(os.path.join(ROOT, 'src', name), encoding='utf-8').read()
STEPS = {int(n): (name, kind, words) for name, n, kind, words in re.findall(r'^    X\((\w+), (\d+), "([^"]*)", "([^"]*)"\)', text('steps.h'), re.M)}
OWN = {int(n): (name, s) for name, n, s in re.findall(r'^    X\((\w+), (\d+), "([^"]*)"\)', text('parts.h'), re.M)}  # of `fine` and `wrong`
CODES = {int(n): s for n, s in re.findall(r'^    X\((\d+), "([^"]*)"\)', text('codes.h'), re.M)}
NUMBER = {v[0]: k for k, v in STEPS.items()}; BEGINS, FAILED, FIRST, RING = 0x8000, 0x4000, 16, 48
OLD = struct.Struct('<8sIIQQIIIIIIIi32s24sIIIIII'); NEW = struct.Struct('<II20sIIIII16HQIII4xIII16xI'); STEP = struct.Struct('<IHHI'); LAST = 16; NOW = OLD.size + NEW.size + (FIRST + RING) * STEP.size; WHOLE = NOW + 4 + LAST * STEP.size + 4
OLDS = 'size pid started boot alive picture steps end code zone cores asked exe version windows loop leaving module offset free'.split(); NEWS = 'tick who run stood stoodAt stoodZone fine wrong'.split()
RUN = re.compile(r'\d{6}-\d{6}-\d\d'); ENDS = ['it was still running, or was ended from outside', 'closed', 'crashed', 'ended itself after an error']; PARTS = ['', 'tried', 'good', 'left out', 'let go by itself']
STAGES = ['', 'looking at the place of the window', 'looking for the Flash', 'reading the Flash', 'painting our panel', '', '', 'taking the mouse', 'in a thread or in code of ours', 'asking the launcher for clothes and figures']
assert (OLD.size, OLD.size + NEW.size, WHOLE) == (144, 280, 1248)

def name(s):  # as steps::name
    h = 5381
    for c in s.encode('latin-1', 'replace'): h = (h * 33 + (c + 32 if 65 <= c <= 90 else c)) & 0xFFFFFFFF
    return h
def names():  # of what the value can be: our addons and their switches. Others stay a number
    out = {}; d = os.path.join(ROOT, 'addons')
    for a in sorted(os.listdir(d)) if os.path.isdir(d) else []:
        out[name(a)] = a; p = os.path.join(d, a, 'options.ini')
        if os.path.isfile(p):
            for k in re.findall(r'^\s*\[?([A-Za-z][A-Za-z0-9]*)', open(p, encoding='utf-8', errors='replace').read(), re.M): out.setdefault(name(k), k)
    return out
def word(b): return ''.join(chr(c) for c in b.split(b'\0', 1)[0] if c in b'0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ.-_ ')

def read(data):  # None: not one of ours. The file is a stranger's: nothing in it is believed beyond its numbers
    if len(data) < 120 or data[:8] != b'SWLBOX1\0': return None
    whole = len(data) >= WHOLE and struct.unpack_from('<I', data, 8)[0] >= WHOLE; data = data[:WHOLE] + b'\0' * max(0, WHOLE - len(data))
    b = dict(zip(OLDS, OLD.unpack_from(data)[1:])); v = NEW.unpack_from(data, OLD.size); b.update(zip(NEWS, v)); b['found'] = [c for c in v[8:24] if c]; b['partTime'], b['partSize'], b['part'], b['bad'], b['stage'], b['what'], b['doing'], b['count'] = v[24:]
    for k in ('exe', 'version', 'run'): b[k] = word(b[k])
    b['run'] = b['run'] if RUN.fullmatch(b['run']) else ''; b['whole'] = whole; b['track'] = []; n = b['count'] if whole else 0
    at = lambda i: STEP.unpack_from(data, OLD.size + NEW.size + (i if i < FIRST else FIRST + (i - FIRST) % RING) * STEP.size)
    for i in list(range(min(n, FIRST))) + list(range(max(FIRST, n - RING), n)):
        ms, code, nr, value = at(i)
        if code and nr == i & 0xFFFF: b['track'].append((i, ms, code, value))
    m = struct.unpack_from('<I', data, NOW)[0] if whole else 0  # session::sure: what had reached the file before the rest of the box did
    for i in range(max(0, m - LAST), m):
        ms, code, nr, value = STEP.unpack_from(data, NOW + 4 + i % LAST * STEP.size); j = n + ((nr - n) & 0xFFFF)
        if code and j - n < 0x8000: b['track'].append((j, ms, code, value))
    b['track'].sort(key=lambda t: t[0])
    if whole and b['doing']: b['track'].append((b['track'][-1][0] + 1 if b['track'] else 0, b['alive'], b['doing'] & 0x3FFF | BEGINS, b['what']))  # what was at work when the program was gone
    return b

def say(code, value, known):
    w = STEPS.get(code & 0x3FFF); how = 'begins: ' if code & BEGINS else 'FAILED: ' if code & FAILED else ''
    if not w: return '%sstep %d of a newer version, %d' % (how, code & 0x3FFF, value)
    v = {'': '', 'hex': ' %x' % value, 'ms': ' %d ms' % value, 'name': ' ' + known.get(value, '(%x)' % value)}.get(w[1], ' %d' % value); return how + w[2] + v
def timeline(b):  # (ms since the start, words), in their order; what began and never came to an end is said at the end
    known = names(); out, last, open_ = [], -1, {}
    for i, ms, code, value in b['track']:
        if last >= 0 and i != last + 1: out.append((ms, '... %d steps are not kept' % (i - last - 1)))
        last = i; out.append((ms, say(code, value, known))); key = (code & 0x3FFF, value if STEPS.get(code & 0x3FFF, ('', ''))[1] == 'name' else 0)
        if code & BEGINS: open_[key] = (ms, value)
        else: open_.pop(key, None)
    for (code, _), (ms, value) in open_.items(): out.append((ms, 'NEVER FINISHED: ' + say(code, value, known)))
    return out
def show(b):
    o = ['%s, start %s, version %s' % ("the launcher" if b['who'] == 1 else b['exe'] or 'the game', b['run'] or '(has no number)', b['version'] or '(not written)'),
         '%s, code %x, last sign of life after %d ms, last picture after %d ms, zone %d%s' % (ENDS[b['end']] if b['end'] < len(ENDS) else 'end %d' % b['end'], b['code'], b['alive'], b['picture'], b['zone'], ', it was closing' if b['leaving'] else '')]
    if b['stood']: o.append('longest time without a picture: %d ms, after %d ms, zone %d' % (b['stood'], b['stoodAt'], b['stoodZone']))
    if 0 < b['part'] < len(PARTS): o.append('our part of the launcher: %s, %d bad starts in a row' % (PARTS[b['part']], b['bad']))
    if b['stage'] and b['end'] != 1: o.append('it ended inside our part: %s' % (STAGES[b['stage']] if b['stage'] < len(STAGES) else 'stage %d' % b['stage']))
    for w, bits in (('fine: ', b['fine'] & ~b['wrong']), ('fine, but not at first: ', b['fine'] & b['wrong']), ('NOT fine: ', b['wrong'] & ~b['fine'])):
        if bits: o.append(w + ', '.join(OWN.get(i, ('', 'part %d of a newer version' % i))[1] for i in range(32) if bits >> i & 1))
    o += ['SWL-%d: %s' % (c, CODES.get(c, 'a code of a newer version')) for c in b['found']]
    if not b['whole']: o.append('no steps: of 0.1.0-pre.11 or older')
    return o + ['%9.3f s  %s' % (ms / 1000, t) for ms, t in timeline(b)]
def make(run='270101-120000-07', who=0, exe='SecretWorldLegendsDX11.exe', version='0.1.0-pre.12', started=0, track=(), found=(), part=0, bad=0, stage=0, what=0, doing=0, count=None, sure=(), **more):  # a box for tests; track: (ms, name or number, flags, value); sure: the same with its number before it
    f = dict.fromkeys(OLDS + NEWS, 0); f.update(size=WHOLE, pid=4242, started=started, boot=max(0, started - 36000000000), loop=more.get('picture', 0), exe=exe.encode(), version=version.encode(), who=who, run=run.encode(), steps=2); f.update(more)
    slots = [b'\0' * STEP.size] * (FIRST + RING)
    for i, (ms, code, flags, value) in enumerate(track): slots[i if i < FIRST else FIRST + (i - FIRST) % RING] = STEP.pack(ms, (NUMBER[code] if isinstance(code, str) else code) | flags, i & 0xFFFF, value)
    return OLD.pack(b'SWLBOX1\0', *(f[k] for k in OLDS)) + NEW.pack(*(f[k] for k in NEWS), *(list(found) + [0] * 16)[:16], 0, 0, part, bad, stage, what, doing, len(track) if count is None else count) + b''.join(slots) + struct.pack('<I', len(sure)) + b''.join(STEP.pack(ms, NUMBER[c] | f, i, v) for i, ms, c, f, v in sure).ljust(LAST * STEP.size + 4, b'\0')
if __name__ == '__main__':
    if len(sys.argv) < 2: sys.exit(__doc__)
    for p in sys.argv[1:]:
        with open(p, 'rb') as f: b = read(f.read(8192))
        print('\n'.join(show(b)) if b else p + ': not one of our boxes')
