# Compares two folders with a finished UI, one made by the .py files and one by addgame.cs. usage: same.py <folder> <folder>
# zlib and .NET pack the same bytes differently (so do two versions of zlib), therefore packed parts are compared unpacked: the map signs in the .swf, and the .swf itself where it is packed. Everything else has to be the same byte for byte.
# maps/stamp is left out: it names the program that made the maps.
import sys, os, zlib, struct
def plain(p):
    d = open(p, 'rb').read()
    if d[1:3] != b'WS': return d
    b = zlib.decompress(d[8:]) if d[:1] == b'C' else d[8:]; assert struct.unpack_from('<I', d, 4)[0] == 8 + len(b), p + ': wrong length in the header'
    o = (5 + 4 * (b[0] >> 3) + 7) // 8 + 4; out = [d[3:4], b[:o]]
    while o < len(b):
        h, = struct.unpack_from('<H', b, o); o += 2; c, l = h >> 6, h & 63
        if l == 63: l, = struct.unpack_from('<I', b, o); o += 4
        x = b[o:o + l]; o += l; assert len(x) == l, p + ': cut off'
        out.append(struct.pack('<H', c) + (x[:7] + zlib.decompress(x[7:]) if c == 36 and x[2] == 5 and struct.unpack_from('<H', x)[0] >= 64001 else x))
    return out
def files(r): return sorted(os.path.relpath(os.path.join(d, f), r) for d, _, n in os.walk(r) for f in n if f != 'stamp')
a, b = sys.argv[1:]; x, y = files(a), files(b); bad = sorted(set(x) ^ set(y)) + [f for f in x if f in y and plain(os.path.join(a, f)) != plain(os.path.join(b, f))]
print('same content: %d files' % len(x) if not bad else 'DIFFERENT: ' + ', '.join(bad[:10])); sys.exit(bool(bad))
