# Puts the game's own signs for its map in a compiled SWF, taken from the local install (nothing is stored in this project).
# usage: addmapicons.py <the game's Default/gfx/WorldmapGUI> <swf to patch>      each becomes a symbol "map_<name>", centred, one unit per pixel
# Numbers in a SWF must be unique: fonts have 60001 on, addicons.py 61000 to 64000, these 64001 on. A number used twice shows the other picture.
import sys, os, zlib, struct
WANT = """arrowself player playerdirection player_dragons player_illuminati player_templars shop missiongiver missiongiver_new missionitem missionitem_new questlocation questdirection resurrectionpoint
resurrectionpoint_red tracking marker marker_green tower facility boss boss_grey enemy_spawns npc_help radar_blip energy_cybernetic tombstone tombstonedirection entrance_zone entrance_dungeon entrance_agartha npc
control_dragons control_illuminati control_templars spawn_dragons spawn_illuminati spawn_templars hotspot vendor vendor_pvp bank tradepost hairsalon facial""".split()
def tga(p): # 32 or 24 bits, plain or run-length coded
    d = open(p, "rb").read(); kind, w, h, bpp, desc = d[2], *struct.unpack_from("<HHBB", d, 12); o = 18 + d[0]; z = bpp // 8; assert kind in (2, 10) and z in (3, 4), p
    if kind == 2: px = d[o:o + w * h * z]
    else:
        px = b""
        while len(px) < w * h * z:
            c = d[o]; o += 1
            if c & 128: px += d[o:o + z] * (c - 127); o += z
            else: px += d[o:o + (c + 1) * z]; o += (c + 1) * z
    rows = [px[y * w * z:(y + 1) * w * z] for y in range(h)]; rows = rows if desc & 32 else rows[::-1]; out = bytearray()
    for r in rows:
        for x in range(w): b, g, e = r[x * z:x * z + 3]; a = r[x * z + 3] if z == 4 else 255; out += bytes((a, e * a // 255, g * a // 255, b * a // 255))
    return w, h, bytes(out)
class Bits:
    def __init__(s): s.v = s.n = 0
    def u(s, v, n): s.v = s.v << n | (v & (1 << n) - 1); s.n += n; return s
    def out(s): p = -s.n % 8; return (s.v << p).to_bytes((s.n + p) // 8, "big")
tag = lambda c, d: struct.pack("<HI", c << 6 | 63, len(d)) + d
out, names, i = b"", [], 64001
for n in WANT:
    p = os.path.join(sys.argv[1], "minimap_%s.tga" % n)
    if not os.path.exists(p): print("map signs: no", n); continue
    w, h, px = tga(p); X, Y = w * 10, h * 10
    m = Bits().u(1, 1).u(22, 5).u(20 << 16, 22).u(20 << 16, 22).u(0, 1).u(15, 5).u(-X, 15).u(-Y, 15).out(); b = Bits().u(16, 5); [b.u(v, 16) for v in (-X, X, -Y, Y)]
    s = Bits().u(0b000101, 6).u(16, 5).u(-X, 16).u(-Y, 16).u(1, 1); [s.u(0b11, 2).u(14, 4).u(0, 1).u(v, 1).u(d, 16) for v, d in ((0, 2 * X), (1, 2 * Y), (0, -2 * X), (1, -2 * Y))]; s.u(0, 6)
    out += tag(36, struct.pack("<HBHH", i, 5, w, h) + zlib.compress(px, 9)) + tag(32, struct.pack("<H", i + 1) + b.out() + b"\x01\x41" + struct.pack("<H", i) + m + b"\0\x10" + s.out())
    out += tag(39, struct.pack("<HH", i + 2, 1) + tag(26, b"\x06" + struct.pack("<HH", 1, i + 1) + b"\0") + tag(1, b"") + tag(0, b"")); names.append((i + 2, n)); i += 3
out += tag(56, struct.pack("<H", len(names)) + b"".join(struct.pack("<H", k) + b"map_" + n.encode() + b"\0" for k, n in names))
d = open(sys.argv[2], "rb").read(); body = zlib.decompress(d[8:]) if d[:1] == b"C" else d[8:]; s = (5 + 4 * (body[0] >> 3) + 7) // 8 + 4; body = body[:s] + out + body[s:]
open(sys.argv[2], "wb").write(b"FWS" + d[3:4] + struct.pack("<I", len(body) + 8) + body); print("map signs:", len(names))
