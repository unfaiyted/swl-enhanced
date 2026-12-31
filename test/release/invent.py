# Makes a folder that looks like the game's to our installers, without any file of the game: everything in it is invented here. usage: invent.py <new folder>
# It has the structure the "add from the game" steps read (fonts, icons, map signs, maps), with the odd cases they know: pictures in all kinds of shapes, helpers that cannot be seen,
# parts that cannot be copied, maps that are not downloaded, do not fit, or share a picture.
import sys, os, struct, zlib, random
R = sys.argv[1]; random.seed(7); noise = lambda n: bytes(random.randrange(256) for _ in range(n))
def put(name, d): p = os.path.join(R, name); os.makedirs(os.path.dirname(p), exist_ok=True); open(p, 'wb').write(d.encode() if isinstance(d, str) else d)
class Bits:
    def __init__(s): s.t = ''
    def u(s, *vn):
        for v, n in vn: s.t += format(v & (1 << n) - 1, '0%db' % n) if n else ''
        return s
    def out(s): t = s.t + '0' * (-len(s.t) % 8); return bytes(int(t[i:i + 8], 2) for i in range(0, len(t), 8))
def tag(c, *d): d = b''.join(d); return struct.pack('<H', c << 6 | len(d)) + d if len(d) < 63 and c != 36 else struct.pack('<HI', c << 6 | 63, len(d)) + d
w = lambda *v: struct.pack('<%dH' % len(v), *v); END = tag(1) + tag(0)
rect = lambda x, y: Bits().u((15, 5), (0, 15), (x, 15), (0, 15), (y, 15)).out()
matrix = lambda x=0, y=0, scale=False: Bits().u((scale, 1), *([(18, 5), (3 << 14, 18), (3 << 14, 18)] if scale else []), (0, 1), (12, 5), (x, 12), (y, 12)).out()
def swf(name, *t, packed=True): b = rect(4000, 3000) + w(30 << 8, 1) + b''.join(t) + END; put('Data/Gui/Default/Flash/%s.swf' % name, (b'CWS' if packed else b'FWS') + b'\x08' + struct.pack('<I', len(b) + 8) + (zlib.compress(b) if packed else b))
export = lambda **n: tag(56, w(len(n)), *(w(i) + k.encode() + b'\0' for k, i in n.items()))
picture = lambda i: tag(20, w(i), b'\5', w(4, 4), zlib.compress(noise(64)))
def shape(i, pics, v):
    size = 4 if v > 2 else 3; fills = lambda p: bytes([len(p) + 2]) + b'\0' + noise(size) + b'\x10' + matrix(5, 5, True) + b'\2\0' + noise(size) + b'\xff' + noise(size) + b''.join(b'\x41' + w(q) + matrix(3, -7, True) for q in p)
    line = b'\1' + w(20) + (noise(size) if v < 4 else b'\0\0' + noise(4)) if v < 4 else b'\2' + w(20) + b'\x20\0' + w(3) + noise(4) + w(30) + b'\x08\0' + b'\x41' + w(pics[0]) + matrix(1, 1)
    edges = lambda s: s.u((1, 1), (1, 1), (6, 4), (1, 1), (90, 8), (-50, 8), (1, 1), (1, 1), (6, 4), (0, 1), (1, 1), (70, 8), (1, 1), (0, 1), (5, 4), (9, 7), (-9, 7), (8, 7), (3, 7))
    s = edges(Bits().u((3, 4), (1, 4), (0, 1), (0b01111, 5), (8, 5), (100, 8), (50, 8), (1, 3), (2, 3), (1, 1))); s.u((0, 1), (0b10000, 5)); a = s.out()
    b = edges(Bits().u((3, 4), (1, 4), (0, 1), (0b00100, 5), (3, 3))).u((0, 6)).out()
    return tag({1: 2, 2: 22, 3: 32, 4: 83}[v], w(i), rect(500, 400), rect(480, 380) + b'\1' if v == 4 else b'', fills(pics), line, a, fills(pics[::-1]), line, b)
def place(i, depth=1, name=None, colour=None, new=False, code=False, gone=False):
    f = 2 | 4 | (32 if name is not None else 0) | (8 if colour else 0) | (128 if code else 0) | (1 if gone else 0)
    return tag(70 if new else 26, bytes([f]) + (b'\0' if new else b''), w(depth, i), matrix(40, 60), colour or b'', name.encode() + b'\0' if name is not None else b'', b'\0\0' + noise(6) if code else b'')
sprite = lambda i, *t: tag(39, w(i, 2), *t, tag(1), place(1, 9), END)
hidden = Bits().u((0, 1), (1, 1), (10, 4), (256, 10), (256, 10), (256, 10), (0, 10)).out(); tint = Bits().u((1, 1), (1, 1), (10, 4), *[(200, 10)] * 4, *[(20, 10)] * 4).out()

put('SecretWorldLegendsDX11.exe', 'not a program'); put('ClientLog.txt', 'a file of the game\n'); put('Data/Gui/Custom/Flash/Sources/readme.txt', 'also of the game\n')
put('Data/Gui/Default/Hotkeys.xml', '\ufeff<?xml version="1.0"?>\r\n<Root>\r\n  <HotKeyGroup label="Hotkeys_Targeting">\r\n    <HotKey id="Other" key1="F1" label="\u00fc"/>\r\n  </HotKeyGroup>\r\n  <HotKey id="Chat_Activate" key1="ENTER" label="x"/>\r\n</Root>\r\n')
swf('gfxfontlib', tag(75, w(5), noise(300)), tag(75, w(9), noise(90000)), tag(75, w(7), noise(50)), tag(73, w(9), noise(20)), export(_Other=7, _Headline=9, _StandardFont=5), packed=False)
kinds = [picture(1), picture(2)] + [shape(10 + v, [1, 2] if v < 4 else [2, 1], v) for v in (1, 2, 3, 4)] + [tag(37, w(20), noise(30))]
swf('WalletController', *kinds, sprite(30, place(11), place(12, 2, 'a', tint), place(13, 3, colour=hidden), place(14, 4, new=True, code=True), place(12, 5, gone=True)), sprite(31, place(30), place(20, 2)), sprite(32, place(14, 1, 'x')),
    export(T1=30, T2=31, T3=32, T10=11, T99=77, Tx=30), export(_T4=30))
swf('MainMenuWindow', *kinds, sprite(30, place(13)), export(T1=30, T500=30, MailIcon=12))
swf('AgentSystem', *kinds, *(sprite(40 + i, place(11 + i % 4)) for i in range(9)), sprite(50, *(place(40 + i, i + 1, 'm_' + n) for i, n in enumerate(('Charisma', 'Dexterity', 'Intelligence', 'Power', 'Resilience')))),
    sprite(51, place(46), place(12, 2, 'shape')), sprite(52, place(50, 1, 'm_TraitCategories', tint), *(place(51, 1 + i, 'm_Stat%d' % i, new=i == 2) for i in (1, 2, 3))), sprite(53, place(48, 1, 'm_DurationIcon')), export(RosterIcon=52, MissionSlot=53, T7=40))
swf('MissionJournalWindow', *kinds, export(_Icon_Mission_Story=11, _Icon_Modifier_Hard=12, _Icon_XP=13, _Icon_Cash=14, _Icon_Nothing=11), packed=False)
swf('DialogueController', *kinds, export(_Icon_Modifier_Hard=11, _Icon_Modifier_Easy=13)); swf('TargetInfo', *kinds, export(MT_Boss=14))
swf('CharacterSheet2D', *kinds, sprite(30, place(12, 1, 'm_Watermark', tint)), sprite(31, *(place(30, i + 1, 'icon_chakra_%d' % i, new=i > 4, colour=tint if i == 3 else None) for i in range(1, 7)), place(30, 9, 'icon_firstweapon')), sprite(33, place(11), place(12, 2)),
    sprite(34, place(33, 1, 'm_NameBox')), export(Equipment=31, CharacterSheet2DContent=34, ItemBackground_Plain=11, ItemStroke_Chakra3=12, Item_Other=13))
swf('DressingRoom', *kinds, export(Slot_1=11, Slot_12=12)); swf('GroupSearch', *kinds, export(TankIconEnabled=11, TankIconDisabled=12, HealerIconEnabled=14)); swf('SkillHiveSimple', *kinds, export(BladesIcon=14, ReCastTimeIcon=11, OtherIcon=12)) # there is no ChallengeJournal: a file may be missing
for i, n in enumerate(('player', 'shop', 'marker', 'boss', 'npc', 'hotspot')):
    x, y, z, packed, down = 9 + i, 12, 4 - i % 2, i > 2, i % 3 == 0; px = noise(x * y * z) if not packed else b''.join(bytes([128 | x * 2 - 1]) + noise(z) + bytes([x * 2 - 1]) + noise(x * 2 * z) for _ in range(y // 4))
    put('Data/Gui/Default/gfx/WorldmapGUI/minimap_%s.tga' % n, bytes([3, 0, 10 if packed else 2]) + bytes(9) + w(x, y) + bytes([z * 8, 32 if down else 0]) + b'abc' + px)

files = [bytearray(), bytearray(b'other things')]; index = []
def add(t, k, d, f=0): index.append((t, k, f, len(files[f]) if f < 2 else 0, len(d))); f < 2 and files[f].extend(d)
def place_map(k, sizes, kind=b'MTIL', f=0, spoil=False, grow=0):
    J, head = b'', []
    for c, r in sizes:
        head += [c, r, 0, 0]
        for _ in range(c * r): j = b'\xff\xd8' + noise(60 + random.randrange(50) + grow) + b'\xff\xd9'; j = b'xx' + j[2:] if spoil else j; head += [len(J), len(j)]; J += j
    first = [struct.unpack('<I', kind)[0]] + ([2, 0, len(sizes)] if kind == b'MTIL' else [len(sizes)]); add(1010012, k, struct.pack('<%dI' % (len(first) + len(head)), *first, *head), f); add(1010013, k, J, f)
add(1000001, 5, b'something else'); place_map(3030, [(1, 1), (3, 2), (6, 4)]); place_map(3030 | 1 << 24, [(1, 1), (3, 2), (6, 4)], f=1); place_map(3030 | 2 << 24, [(1, 1), (2, 2), (4, 4)]); place_map(1100, [(1, 1), (2, 5), (4, 9)], b'MTI1')
place_map(1200, [(1, 1), (2, 2), (4, 4)], b'MTI9'); place_map(1300, [(1, 1), (2, 2)]); place_map(1400, [(1, 1), (1, 1), (2, 2)], spoil=True); place_map(1500, [(1, 1), (1, 1), (2, 2)], f=255)
add(1010013, 3033, b'x' * [e[4] for e in index if e[:2] == (1010013, 3030)][0], 255); add(1010013, 3035, b'short', 255)
put('RDB/le.idx', b'IBDR' + bytes(20) + struct.pack('<I', len(index)) + b''.join(struct.pack('<II', *e[:2]) for e in index) + b''.join(struct.pack('<BxxxII', *e[2:]) + bytes(16) for e in index) + b'end')
for i, f in enumerate(files): put('RDB/%02d.rdbdata' % i, bytes(f))
