# Embeds the game's own currency and mission icons in a compiled SWF, taken from the local install (nothing is stored in this project).
# usage: addicons.py <game's Flash folder> <swf to patch>
# Each icon is copied with everything it is made of, under new numbers and as a still picture: first frame, no code, no sound. Its name gets "Swl_" in front.
# What cannot be found or copied is left out; the UI then writes words.
import sys, os, re, zlib, struct
WANT = [('WalletController', r'T\d+'), ('MainMenuWindow', r'T\d+|MailIcon'), ('AgentSystem', r'T\d+'), ('MissionJournalWindow', r'_Icon_(Mission|Modifier)_\w+|_Icon_(XP|Cash|Member)'),
        ('DialogueController', r'_Icon_Modifier_\w+'), ('ChallengeJournal', r'_Icon_Mission_\w+'), ('TargetInfo', r'MT_\w+'), ('Achievement', r'NewNotification|checkmark|RewardIcon|FilthFilter'),
        ('CharacterSheet2D', r'Item(Background|Stroke)_(Plain|Chakra\d|Aegis2)|Sheet_\w+'), ('DressingRoom', r'Slot_\d+'), ('SkillHiveSimple', r'(Blades|Hammers|Fists|Blood|Chaos|Elementals|Shotguns|Pistols|AssaultRifles|CastTime|ReCastTime)Icon'), ('InspectionController', r'Logo(Templar|Illuminati|Dragon)|Cloth_\w+'), ('GroupSearch', r'(?!)')] # the first file that has a name wins
INSIDE = {'CharacterSheet2D': dict([('Sheet_Hint%d' % i, ('Equipment', 'icon_chakra_%d' % i, 'm_Watermark')) for i in range(1, 8)], Sheet_HintW=('Equipment', 'icon_firstweapon', 'm_Watermark'), Sheet_Ground=('Equipment', 1), Sheet_Level=('CharacterSheet2DContent', 'm_NameBox', 1)),
    'InspectionController': {'Cloth_' + n: ('InspectionWindow', 'm_ClothingIcon' + n) for n in ('Headgear1', 'Headgear2', 'Hats', 'Neck', 'Chest', 'Back', 'Leg', 'Hands', 'Feet', 'Multislot')}} # parts without a name of their own: where they sit in one that has a name, by name or by order
PARTS = [('AgentSystem', 'Icon_Trait_%d' % (118 + i), 'RosterIcon', 'm_TraitCategories', 'm_' + n) for i, n in enumerate(('Charisma', 'Dexterity', 'Intelligence', 'Power', 'Resilience', 'Supernatural'))] \
    + [('AgentSystem', 'Icon_Stat_%d' % i, 'RosterIcon', 'm_Stat%d' % i, '') for i in (1, 2, 3)] + [('AgentSystem', 'Icon_Clock', 'MissionSlot', 'm_DurationIcon')] \
    + [('GroupSearch', 'Icon_Role_%s%s' % (r, e), g + 'Icon' + w) for r, g in (('Tank', 'Tank'), ('Damage', 'DPS'), ('Healer', 'Healer')) for e, w in (('', 'Enabled'), ('_Off', 'Disabled'))] # icons without a name of their own: file, our name, and the way to them by the names inside; '' is a part without one
SHAPES = {2: 1, 22: 2, 32: 3, 83: 4}; PICTURES = (6, 20, 21, 35, 36, 90); u16 = lambda b, o=0: struct.unpack_from('<H', b, o)[0]
def load(p):
    d = open(p, 'rb').read(); return d[3], (zlib.decompress(d[8:]) if d[:1] == b'C' else d[8:])
def tags(b, o):
    while o < len(b):
        h = u16(b, o); o += 2; c, l = h >> 6, h & 63
        if l == 63: l, = struct.unpack_from('<I', b, o); o += 4
        yield c, b[o:o + l]; o += l
        if c == 0: return
start = lambda b: (5 + 4 * (b[0] >> 3) + 7) // 8 + 4
tag = lambda c, d: struct.pack('<HI', c << 6 | 63, len(d)) + d
class Bits: # at byte o of b
    def __init__(s, b, o): s.b, s.p = b, o * 8
    def u(s, n):
        v = 0
        for _ in range(n): v = v << 1 | s.b[s.p >> 3] >> (7 - (s.p & 7)) & 1; s.p += 1
        return v
    def s(s, n): v = s.u(n); return v - (1 << n) if n and v >> (n - 1) else v
    def end(s): s.p = (s.p + 7) // 8 * 8; return s.p // 8
def matrix(b, o):
    r = Bits(b, o)
    for _ in range(2):
        if r.u(1): r.u(2 * r.u(5)) # scale, then rotation
    r.u(2 * r.u(5)); return r.end()
def rect(b, o): r = Bits(b, o); r.u(4 * r.u(5)); return r.end()
def unseen(b, o): # a colour change that leaves nothing visible; the game keeps such helpers in its icons, and they would spoil the size
    r = Bits(b, o); add, mul = r.u(1), r.u(1); n = r.u(4); m = [r.s(n) for _ in range(4)] if mul else [0, 0, 0, 256]; a = [r.s(n) for _ in range(4)] if add else [0] * 4; return m[3] + a[3] <= 0
def one(b, o, v, found):
    t = b[o]; o += 1; size = 4 if v > 2 else 3
    if t == 0: return o + size
    if t in (0x10, 0x12, 0x13): o = matrix(b, o); return o + 1 + (b[o] & 15) * (size + 1) + (2 if t == 0x13 else 0)
    if 0x40 <= t <= 0x43: found.append(o); return matrix(b, o + 2)
    raise ValueError('fill %d' % t)
def fills(b, o, v, found):
    n = b[o]; o += 1
    if n == 255 and v > 1: n = u16(b, o); o += 2
    for _ in range(n): o = one(b, o, v, found)
    return o
def lines(b, o, v, found):
    n = b[o]; o += 1
    if n == 255: n = u16(b, o); o += 2
    for _ in range(n):
        o += 2
        if v < 4: o += 4 if v > 2 else 3; continue
        f = b[o]; o += 2
        if f >> 4 & 3 == 2: o += 2
        if f & 8: o = one(b, o, v, found) # a line with a fill of its own
        else: o += 4
    return o
def pictures(b, v): # where in a shape the numbers of pictures stand
    o = rect(b, 2); found = []
    if v == 4: o = rect(b, o) + 1
    o = lines(b, fills(b, o, v, found), v, found); r = Bits(b, o); f, l = r.u(4), r.u(4)
    while True:
        if r.u(1): # an edge
            if r.u(1):
                n = r.u(4) + 2
                if r.u(1): r.u(2 * n)
                else: r.u(1); r.u(n)
            else: n = r.u(4) + 2; r.u(4 * n)
            continue
        k = r.u(5)
        if not k: return found
        if k & 1: n = r.u(5); r.u(2 * n)
        if k & 2: r.u(f)
        if k & 4: r.u(f)
        if k & 8: r.u(l)
        if k & 16: r = Bits(b, lines(b, fills(b, r.end(), v, found), v, found)); f, l = r.u(4), r.u(4)
class Copy:
    def __init__(s, b, first):
        s.defs, s.names, s.new, s.out, s.next = {}, {}, {}, [], first
        for c, d in tags(b, start(b)):
            if c in SHAPES or c in PICTURES or c in (39, 46, 84, 11, 33, 37, 7, 34): s.defs[u16(d)] = c, d
            elif c == 56:
                o = 2
                for _ in range(u16(d)): e = d.index(b'\0', o + 2); s.names[d[o + 2:e].decode('latin1')] = u16(d, o); o = e + 1
    def inside(s, i, where): # the number of what stands at that place
        o, n = 4, 0
        for c, x in tags(s.defs[i][1], o):
            if c == 1: break
            if c not in (26, 70) or not x[0] & 2: continue
            f = x[0]; o = 5 if c == 26 else 6
            if f & 4: o = matrix(x, o)
            if f & 8: r = Bits(x, o); k = r.u(1) + r.u(1); b = r.u(4); r.u(4 * k * b); o = r.end()
            if f & 16: o += 2
            if n == where or (f & 32 and x[o:x.index(b'\0', o)].decode('latin1') == where): return u16(x, 3 if c == 26 else 4)
            n += 1
        raise KeyError(where)
    def nested(s, way): # the number of a part, found by the names it goes by
        i = s.names[way[0]]
        for want in way[1:]:
            for c, x in tags(s.defs[i][1], 4):
                if c not in (26, 70) or not x[0] & 2 or (c == 70 and x[1] & 8): continue
                a = 3 if c == 26 else 4; o = matrix(x, a + 2) if x[0] & 4 else a + 2
                if x[0] & 8: r = Bits(x, o); k = r.u(1) + r.u(1); r.u(4 * k * r.u(4)); o = r.end()
                if x[0] & 16: o += 2
                if (x[o:x.index(b'\0', o)].decode('latin1') if x[0] & 32 else '') == want and s.defs[u16(x, a)][0] == 39: i = u16(x, a); break
            else: raise ValueError('no part ' + want)
        return i
    def lighter(s, i): # the same part in a light grey, for dark marks that lie under a number in the game
        v = [40, 40, 40, 700, 170, 185, 205, 0]; bits = '11' + '1011' + ''.join(format(x & 2047, '011b') for x in v); bits += '0' * (-len(bits) % 8) # adds and multiplies, 11 bits each
        d = tag(26, bytes([10, 1, 0]) + struct.pack('<H', i) + int(bits, 2).to_bytes(len(bits) // 8, 'big')) + tag(1, b'') + tag(0, b''); n = s.next; s.next += 1; s.out.append(tag(39, struct.pack('<HH', n, 1) + d)); return n
    def take(s, i):
        if i in s.new: return s.new[i]
        c, d = s.defs[i]
        if c in SHAPES:
            d = bytearray(d)
            for o in pictures(d, SHAPES[c]):
                if u16(d, o) != 65535: struct.pack_into('<H', d, o, s.take(u16(d, o)))
        elif c == 39: d = b'\0\0\1\0' + s.still(d)
        elif c not in PICTURES: raise ValueError('kind %d' % c)
        n = s.new[i] = s.next; s.next += 1; s.out.append(tag(c, struct.pack('<H', n) + bytes(d[2:]))); return n
    def still(s, d):
        out = b''
        for c, x in tags(d, 4):
            if c == 1: break
            if c not in (26, 70): continue
            f = x[0]; o = 3 if c == 26 else 4
            if not f & 2 or f & 1 or (c == 70 and x[1] & 8): continue
            m = matrix(x, o + 2) if f & 4 else o + 2
            if f & 8 and unseen(x, m): continue
            x = bytearray(x); struct.pack_into('<H', x, o, s.take(u16(x, o))); x[0] &= 127; out += tag(c, bytes(x)) # 128: code of its own, which would stand last
        return out + tag(1, b'') + tag(0, b'')
def main(folder, swf):
    first, out, have, bad = 61000, b'', {}, []
    for name, wanted in WANT:
        try: src = Copy(load(os.path.join(folder, name + '.swf'))[1], first)
        except Exception as e: bad.append('%s.swf: %s' % (name, e)); continue
        for n, (at, *way) in INSIDE.get(name, {}).items():
            try:
                i = src.names[at]
                for w in way: i = src.inside(i, w)
                src.names[n] = i
            except Exception as e: bad.append('%s: %s %s' % (n, type(e).__name__, e))
        for n in sorted(src.names):
            if n in have or not re.fullmatch(wanted, n): continue
            keep = len(src.out), src.next, dict(src.new)
            try: have[n] = src.take(src.names[n])
            except Exception as e: src.next, src.new = keep[1:]; del src.out[keep[0]:]; bad.append('%s: %s %s' % (n, type(e).__name__, e))
        for file, n, *way in PARTS:
            if file != name: continue
            keep = len(src.out), src.next, dict(src.new)
            try: i = src.take(src.nested(way)); have[n] = src.lighter(i) if '_Stat_' in n else i
            except Exception as e: src.next, src.new = keep[1:]; del src.out[keep[0]:]; bad.append('%s: %s %s' % (n, type(e).__name__, e))
        out += b''.join(src.out); first = src.next
    for n, i in have.items(): out += tag(56, struct.pack('<HH', 1, i) + b'Swl_' + n.lstrip('_').encode('latin1') + b'\0')
    if first > 64000: raise ValueError('too many parts') # addmapicons.py goes on from there
    ver, b = load(swf); s = start(b); body = b[:s] + out + b[s:]
    open(swf, 'wb').write(b'FWS' + bytes([ver]) + struct.pack('<I', len(body) + 8) + body)
    print('%d icons of the game, %d parts, %d kB' % (len(have), first - 61000, len(out) // 1024) + ''.join('\n  left out ' + x for x in bad)); return sorted(have)
if __name__ == '__main__': main(*sys.argv[1:3])
