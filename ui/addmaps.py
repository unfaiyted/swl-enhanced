# Makes the pictures for our map window out of the maps in the local install, as small .swf files with the game's own JPEGs in them
# (nothing is stored in this project). Only reads the game's files. See docs/map.md for what the files look like.
# usage: addmaps.py <game folder> <output folder> [playfield ...]     without numbers: every map this computer has
import sys, os, struct, hashlib
G, OUT, ONLY = sys.argv[1], sys.argv[2], {int(a) for a in sys.argv[3:]}
INDEX, DATA = 1010012, 1010013 # resource types: list of a map's tiles, and its tiles. The top byte of the number is floor * 2 + (1 = satellite picture)
idx = open(os.path.join(G, "RDB/le.idx"), "rb").read(); n, = struct.unpack_from("<I", idx, 24); at = {}
assert idx[:4] == b"IBDR" and len(idx) > 28 + 36 * n, "unknown index of the game's resources"
for i in range(n):
    t, k = struct.unpack_from("<II", idx, 28 + 8 * i)
    if t in (INDEX, DATA): f, o, l = struct.unpack_from("<BxxxII", idx, 28 + 8 * n + 28 * i); at[t, k] = (f, o, l) # file 255: not downloaded yet
def read(t, k): f, o, l = at[t, k]; h = open(os.path.join(G, "RDB/%02d.rdbdata" % f), "rb"); h.seek(o); d = h.read(l); h.close(); return d
have = lambda k: all((t, k) in at and at[t, k][0] != 255 for t in (INDEX, DATA))
maps = {}
for t, k in at:
    if t == INDEX and have(k) and (not ONLY or k & 0xFFFFFF in ONLY): maps.setdefault(k & 0xFFFFFF, []).append(k >> 24)
# Other versions of a place (a story instance, say) have numbers next to it and the same picture; use that if theirs is missing.
also = {}
for t, k in at:
    if t != DATA or k >> 24 or k in maps or (ONLY and k not in ONLY): continue
    near = [m for m in maps if m // 10 == k // 10 and 0 in maps[m] and abs(at[DATA, m][2] - at[DATA, k][2]) < at[DATA, m][2] * .1]
    if near: also[k] = min(near)
sign = hashlib.sha1(repr((sorted((m, sorted(v)) for m, v in maps.items()), sorted(also.items()))).encode() + open(__file__, "rb").read()).hexdigest()
stamp = os.path.join(OUT, "stamp"); os.makedirs(OUT, exist_ok=True)
if os.path.exists(stamp) and open(stamp).read() == sign: print("maps: up to date"); sys.exit()
if not ONLY:
    for f in os.listdir(OUT): os.remove(os.path.join(OUT, f))

class Bits:
    def __init__(s): s.v = s.n = 0
    def u(s, v, n): s.v = s.v << n | (v & (1 << n) - 1); s.n += n; return s
    def out(s): p = -s.n % 8; return (s.v << p).to_bytes((s.n + p) // 8, "big")
def rect(a, b, c, d): r = Bits().u(17, 5); [r.u(v, 17) for v in (a, b, c, d)]; return r.out()
tag = lambda c, d: struct.pack("<HI", c << 6 | 63, len(d)) + d
def picture(tiles, size, border, crop=None): # tiles: [(x, y, JPEG)]; each is size pixels wide, plus a border that repeats its neighbours and is cut off
    wide, high = crop or (max(t[0] for t in tiles) + size, max(t[1] for t in tiles) + size); out = tag(9, b"\0\0\0"); fills = b""; s = Bits()
    for i, (x, y, jpg) in enumerate(tiles):
        out += tag(21, struct.pack("<H", i + 1) + jpg)
        m = Bits().u(1, 1).u(22, 5).u(20 << 16, 22).u(20 << 16, 22).u(0, 1).u(15, 5).u((x - border) * 20, 15).u((y - border) * 20, 15); fills += b"\x41" + struct.pack("<H", i + 1) + m.out()
    nf = len(tiles).bit_length(); ex, ey = (v * 20 for v in crop or (size, size))
    for i, (x, y, _) in enumerate(tiles):
        s.u(0b000101 if i == 0 else 0b000101, 6).u(16, 5).u(x * 20, 16).u(y * 20, 16).u(i + 1, nf) # move there, choose the fill on the right
        for v, d in ((0, ex), (1, ey), (0, -ex), (1, -ey)): s.u(0b11, 2).u(14, 4).u(0, 1).u(v, 1).u(d, 16)
    s.u(0, 6); shape = struct.pack("<H", 100) + rect(0, wide * 20, 0, high * 20) + bytes([len(tiles)]) + fills + b"\0" + bytes([nf << 4]) + s.out()
    out += tag(2, shape) + tag(26, b"\x06" + struct.pack("<HH", 1, 100) + b"\0") + tag(1, b"") + tag(0, b"")
    body = rect(0, wide * 20, 0, high * 20) + b"\0\x1e\x01\0" + out; return b"FWS\x08" + struct.pack("<I", len(body) + 8) + body

rows, total = [], 0
for m in sorted(maps):
    size = None; good = []
    for v in sorted(maps[m]):
        d = read(INDEX, m | v << 24); w = struct.unpack("<%dI" % (len(d) // 4), d)
        if d[:4] == b"MTIL" and w[1] == 2: levels, o = w[3], 4
        elif d[:4] == b"MTI1": levels, o = w[1], 2
        else: print("maps: %d has an unknown kind of list" % m); continue
        L = []
        for _ in range(levels): c, r = w[o], w[o + 1]; o += 4; L.append((c, r, [(w[o + 2 * j], w[o + 2 * j + 1]) for j in range(c * r)])); o += 2 * c * r
        if o != len(w) or levels < 3: print("maps: %d is not laid out as expected" % m); continue
        J = read(DATA, m | v << 24); jpg = lambda p: J[p[0]:p[0] + p[1]]
        # The finest level has 256 pixels per tile and 4 per metre; the one before is sharp enough for a window and a quarter of the size.
        c, r, T = L[-2]; whole = (L[-1][0] * 64, L[-1][1] * 64); size = size or whole
        if whole != size or any(jpg(p)[:2] != b"\xff\xd8" for p in T): print("maps: %d does not fit" % m); continue
        name = "%d_%d" % (m, v); files = {name: picture([(0, 0, jpg(L[0][2][0]))], 512, 0, [512 * a // max(size) for a in size])}
        for by in range(0, r, 2):
            for bx in range(0, c, 2): files["%s_%d_%d" % (name, bx // 2, by // 2)] = picture([(x % 2 * 256, y % 2 * 256, jpg(T[y * c + x])) for y in range(by, min(r, by + 2)) for x in range(bx, min(c, bx + 2))], 256, 4)
        for f, b in files.items(): open(os.path.join(OUT, f + ".swf"), "wb").write(b); total += len(b)
        good.append(v)
    if good: rows.append('<M i="%d" w="%d" h="%d" v="%s"/>' % (m, size[0], size[1], ",".join(map(str, good))))
rows += ['<M i="%d" as="%d"/>' % p for p in sorted(also.items())]
open(os.path.join(OUT, "maps.xml"), "w").write("<Maps>\n" + "\n".join(rows) + "\n</Maps>\n"); open(stamp, "w").write(sign)
print("maps: %d places, %d more that share a picture, %d MB" % (len(rows) - len(also), len(also), total >> 20))
