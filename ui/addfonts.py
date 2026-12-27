# Embeds the game's own UI fonts in a compiled SWF, taken from the local install (nothing is stored in this project).
# usage: addfonts.py <game .swf holding _Headline/_StandardFont> <swf to patch>
import sys, zlib, struct
def load(p):
    d = open(p, 'rb').read(); return d[3], (zlib.decompress(d[8:]) if d[:1] == b'C' else d[8:])
def start(b): return (5 + 4 * (b[0] >> 3) + 7) // 8 + 4
def tags(b):
    o = start(b)
    while o < len(b):
        h, = struct.unpack_from('<H', b, o); o += 2; c, l = h >> 6, h & 63
        if l == 63: l, = struct.unpack_from('<I', b, o); o += 4
        yield c, b[o:o + l]; o += l
        if c == 0: return
tag = lambda c, d: struct.pack('<HI', c << 6 | 63, len(d)) + d
_, src = load(sys.argv[1]); names = {}
for c, d in tags(src):
    if c == 56:
        o = 2
        for _ in range(struct.unpack_from('<H', d)[0]):
            i, = struct.unpack_from('<H', d, o); e = d.index(b'\0', o + 2); names[i] = d[o + 2:e]; o = e + 1
want = {i: n for i, n in names.items() if n in (b'_StandardFont', b'_Headline')}; assert len(want) == 2, names
out = b''; new = {i: 60001 + k for k, i in enumerate(want)}
for c, d in tags(src):
    if c in (75, 73) and struct.unpack_from('<H', d)[0] in new: out += tag(c, struct.pack('<H', new[struct.unpack_from('<H', d)[0]]) + d[2:])
for i, n in want.items(): out += tag(56, struct.pack('<HH', 1, new[i]) + n + b'\0')
ver, b = load(sys.argv[2]); s = start(b); body = b[:s] + out + b[s:]
open(sys.argv[2], 'wb').write(b'CWS' + bytes([ver]) + struct.pack('<I', len(body) + 8) + zlib.compress(body, 9))
