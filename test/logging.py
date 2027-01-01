#!/usr/bin/env -S python3 -I
"""The tables behind our logs agree with each other: steps, codes and docs/problems.md; tools/swlbox.py reads what src/steps.h writes, also damaged and old files; the made-up report is whole. usage: test/logging.py [a track written by sieve_test]"""
import os, random, re, sys
ROOT = os.path.dirname(os.path.dirname(os.path.realpath(__file__))); sys.path[:0] = [os.path.join(ROOT, 'tools'), os.path.join(ROOT, 'test')]; import swlbox as B, example
bad = n = 0
def ck(what, ok):
    global bad, n; n += 1
    if not ok: bad += 1; print('FAIL ' + what)
src = lambda f: open(os.path.join(ROOT, f), encoding='utf-8').read(); table = lambda f: re.search(r'#define SWL_\w+\(X\) \\\n(.*?)(?<!\\)\n', src(f), re.S)[1].count('X(')
ck('every step is read', len(B.STEPS) == table('src/steps.h')); ck('every code is read', len(B.CODES) == table('src/codes.h')); ck('the numbers of the steps fit', all(0 < k < 0x4000 for k in B.STEPS))
rows = dict((int(a), b.strip()) for a, b in re.findall(r'^\| SWL-(\d+) \| ([^|]+) \|', src('docs/problems.md'), re.M)); ck('docs/problems.md has each code with its sentence: %s' % sorted(k for k in set(rows) | set(B.CODES) if rows.get(k) != B.CODES.get(k)), rows == B.CODES)
z = example.files(); b = B.read(z['boxes/0.box']); t = [w for _, w in B.timeline(b)]
ck('the first and the last steps', b['count'] == 73 and len(b['track']) == 64 and [i for i, *_ in b['track']][15:17] == [15, 25] and '... 9 steps are not kept' in t); ck('what never finished', t[-1].startswith('NEVER FINISHED') and sum(w.startswith('NEVER') for w in t) == 1); ck('the name of an addon', 'begins: addon perf' in t)
old = B.read(z['boxes/2.box']); ck('of an older version', old and not old['whole'] and not old['track'] and old['alive'] == 900000); ck('the launcher', B.read(z['boxes/launcher-0.box'])['who'] == 1); ck('120 bytes, the first kind', B.read(z['boxes/2.box'][:120])['end'] == 1)
x = B.read(B.make(track=[(0, 'LOADED', 0, 0)], sure=[(0, 0, 'LOADED', 0, 0), (1, 5, 'CORE', B.BEGINS, 0), (3, 9, 'CORE', 0, 0), (4, 9, 'KNOWN', B.BEGINS, 0)])); ck('what only came by session::sure', [w for _, w in B.timeline(x)][2] == '... 1 steps are not kept' and [i for i, *_ in x['track']] == [0, 1, 3, 4] and B.timeline(x)[-1][1].startswith('NEVER'))
r = random.Random(3)
for i in range(3000):
    d = bytearray(z['boxes/0.box']); [d.__setitem__(r.randrange(8, len(d)), r.randrange(256)) for _ in range(r.randrange(1, 60))]; x = B.read(bytes(d[:r.choice([len(d), len(d), r.randrange(120, len(d))])])); x and all(l.isascii() and l.isprintable() for l in B.show(x)) or ck('a damaged one', False)
ck('not ours', B.read(b'x' * 2000) is None and B.read(b'') is None)
ck('the example is the same each time', example.files() == z); ck('only what belongs into one', all(re.fullmatch(r'(report|timeline|client)\.txt|(logs|crash|perf|settings|boxes)/[\w-]+\.(log|txt|csv|box)', k) for k in z))
for p in sys.argv[1:]:  # written by steps.h itself
    x = B.read(B.make(track=())[:276] + open(p, 'rb').read() + b'\0' * 200); ck('a track of steps.h', x['count'] == 100 and [i for i, *_ in x['track']] == list(range(16)) + list(range(52, 100)) and all(ms == 10 * i and c == 5 and v == 1000 + i for i, ms, c, v in x['track']))
print('FAIL %d of %d' % (bad, n) if bad else 'PASS %d checks of steps, codes and the made-up report' % n); sys.exit(bad != 0)
