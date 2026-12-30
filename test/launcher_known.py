#!/usr/bin/env python3
"""Holds src/launcherknown.h against the installed launcher: the file is only read, never started. usage: launcher_known.py <ClientPatcher.exe>"""
import os, re, struct, sys
if len(sys.argv) < 2 or not os.path.exists(sys.argv[1]): print("PASS launcher_known (left out: the game is not installed here)"); sys.exit(0)
h = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../src/launcherknown.h")).read()
stamp, size, movie, gui, getvar, cursor, layered = [int(x, 16) for x in re.search(r"launcherKnown = \{(.*?), \{", h, re.S).group(1).split(",")]
b = open(sys.argv[1], "rb").read(); pe = struct.unpack_from("<I", b, 0x3C)[0]; secs = struct.unpack_from("<H", b, pe + 6)[0]; opt = pe + 24; first = opt + struct.unpack_from("<H", b, pe + 20)[0]; bad = 0
S = [struct.unpack_from("<IIII", b, first + 40 * i + 8) for i in range(secs)]
def off(rva):
    for vs, va, rs, ro in S:
        if va <= rva < va + rs: return ro + rva - va
def ck(name, ok, more=""):
    global bad; print(("ok   " if ok else "FAIL ") + name + ("" if ok else " " + more)); bad += not ok
got = struct.unpack_from("<I", b, pe + 8)[0]; ck("the version", got == stamp, hex(got)); got = struct.unpack_from("<I", b, opt + 56)[0]; ck("its size", got == size, hex(got)); base = struct.unpack_from("<I", b, opt + 28)[0]
codes = re.findall(r'\{(0x[0-9A-F]+), "([0-9a-f?]+)", "([^"]+)"\}', h); ck("all pieces of code are in the list", len(codes) == 6)
for at, want, what in codes:
    o = off(int(at, 16)); have = b[o:o + len(want) // 2].hex(); ck(what, all(w == "?" or w == g for w, g in zip(want, have)), have)
slots = {}; d = off(struct.unpack_from("<I", b, opt + 96 + 8)[0]); text = lambda o: b[o:b.index(0, o)].decode("latin1")
while struct.unpack_from("<I", b, d + 12)[0]:
    names, _, _, dll, at = struct.unpack_from("<5I", b, d); o = off(names)
    if text(off(dll)).lower() == "user32.dll":
        i = 0
        while (n := struct.unpack_from("<I", b, o + 4 * i)[0]):
            if not n >> 31: slots[text(off(n) + 2)] = at + 4 * i
            i += 1
    d += 20
ck("GetCursorPos", slots.get("GetCursorPos") == cursor); ck("UpdateLayeredWindow", slots.get("UpdateLayeredWindow") == layered)
def says(at, addr): return struct.pack("<I", base + addr) in b[off(at):off(at) + 0x60]
ck("the pointer's place is asked there", says(0x063AF0, cursor)); ck("the picture is handed over there", says(0x06376B, layered)); text_ = b[off(0x1000):off(0x1000) + S[0][2]]; ck("the Flash and the window are used by the code", text_.count(struct.pack("<I", base + movie)) > 2 and text_.count(struct.pack("<I", base + gui)) > 2)
ck("the readings' code is what the program itself calls", any(text_[i] == 0xE8 and i + 5 + struct.unpack_from("<i", text_, i + 1)[0] + 0x1000 == getvar for i in range(len(text_) - 5)))
print("FAIL launcher_known" if bad else "PASS launcher_known"); sys.exit(1 if bad else 0)
