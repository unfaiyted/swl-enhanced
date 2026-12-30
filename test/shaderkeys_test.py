#!/usr/bin/env python3
# tools/shaderkeys: files from strangers, good ones, damaged ones and ones that want something else, with an invented game of two small groups. The real keys.h is not touched.
import contextlib, importlib.machinery, importlib.util, io, os, random, struct, sys, tempfile
sys.dont_write_bytecode = True; here = os.path.dirname(os.path.realpath(__file__)); loader = importlib.machinery.SourceFileLoader("shaderkeys", here + "/../tools/shaderkeys"); T = importlib.util.module_from_spec(importlib.util.spec_from_loader("shaderkeys", loader)); loader.exec_module(T)
bad = n = 0
def ck(what, ok):
    global bad, n; n += 1
    if not ok: bad += 1; print("FAIL shaderkeys:", what)
def text(s): return struct.pack("<I", len(s)) + s.encode()
def options(o): return struct.pack("<H", len(o)) + b"".join(text(a) + bytes((p, w)) for a, p, w in o)
SHARED = [("DEBUGMODE", 1, 6), ("MSAA", 8, 1), ("MSAA_COUNT", 9, 16)]; OWN = [("SKIN", 0, 1), ("STAGE", 60, 4), ("USE_INSTANCING", 100, 1)]
def key(shared=0, *bits): return (shared | sum(1 << 32 + b for b in bits)).to_bytes(32, "little")
def cache(own, keys): # as the client has it: two objects, the second one with a pixel shader only
    s = struct.pack("<I", 0) + b"SHCA" + struct.pack("<I", 0x21) + options(SHARED) + struct.pack("<I", 2)
    for name in ("Model", "Water"):
        s += text(name)
        for st in T.STAGES: s += b"\0\0\0\0" if st != "PS" and (st != "VS" or name == "Water") else struct.pack("<I", 5) + options(own) + struct.pack("<I", len(keys)) + b"".join(k + struct.pack("<I", 3) + b"abc" for k in keys)
    return s
HEAD = "swlpad shaders 1\r\n# one\r\n# two\r\n"
with tempfile.TemporaryDirectory() as d:
    def put(name, b):
        with open(d + "/" + name, "wb") as f: f.write(b if isinstance(b, bytes) else b.encode())
        return d + "/" + name
    T.KEYS = d + "/keys.h"; put("shader.cache.dx11", cache(OWN, [key(0, 0)])); put("shader.cache.dx11.local3", cache(OWN, [key(0, 0), key(0x100 | 4 << 9, 0), key(0, 61), key(2, 62)])); known = T.groups(open(d + "/shader.cache.dx11", "rb").read(), False); L = known["Model", "PS"][0]; put("keys.h", T.write({}))
    def run(*a):
        with contextlib.redirect_stdout(io.StringIO()) as o: r = T.main([d, *a])
        return r, o.getvalue(), T.listed(open(T.KEYS).read())
    def line(k, g="Model PS", l=None, rest="3120 71.3 play drawing new single"): return "%s %08X %s %s\r\n" % (g, L if l is None else l, k.hex().upper(), rest)
    ck("nothing to begin with", run()[2] == {})
    r, o, h = run("--own"); ck("this computer's own: without anti-aliasing, each once, no debug mode", r == 0 and set(h) == {("Model", "PS"), ("Model", "VS"), ("Water", "PS")} and h["Model", "PS"] == (L, sorted([key(0, 0), key(0, 61)], key=lambda k: k[::-1]))); was = open(T.KEYS).read(); ck("once more: the same file", run("--own")[1].count(" 0 new") == 1 and open(T.KEYS).read() == was)
    a = put("a.txt", HEAD + line(key(0, 0)) + line(key(0x100 | 2 << 9, 100, 63)) + line(key(0, 7 + 53), "Water PS")); b = put("b.txt", (HEAD + line(key(0, 100, 63)) + line(key(0, 62), rest="0 0.4 loading beside known many")).replace("\r\n", "\n"))
    r, o, _ = run("--look", a); ck("only looked", r == 0 and "3 keys, 2 new" in o and open(T.KEYS).read() == was); r, o, h = run(a, b); ck("two files: what both have is new once", r == 0 and "file 1: 3 keys, 2 new" in o and "file 2: 2 keys, 1 new" in o and set(h["Model", "PS"][1]) == {key(0, 0), key(0, 61), key(0, 100, 63), key(0, 62)} and len(h["Water", "PS"][1]) == 3); one = open(T.KEYS).read(); put("keys.h", was); run(b, a); ck("in another order: the same list", open(T.KEYS).read() == one); ck("its name is nowhere", d not in o and "a.txt" not in o)
    good = line(key(0, 63)); wrong = {"empty": "", "no head": good, "another version": HEAD.replace("1", "2", 1) + good, "cut off": HEAD + good[:-20], "without a last line end": HEAD + good.rstrip(), "a key too short": HEAD + good.replace("00 3120", " 3120"), "a key too long": HEAD + good.replace(" 3120", "00 3120"), "small letters": HEAD + line(key(0, 63)).replace("0080", "00a0"), "another word": HEAD + line(key(0, 63), rest="3120 71.3 play drawing new both"), "something behind it": HEAD + good.rstrip() + " x\r\n", "an empty line": HEAD + "\r\n" + good, "a remark further down": HEAD + good + "# x\r\n", "no such group": HEAD + line(key(0, 63), "Sky PS"), "no such stage here": HEAD + line(key(0, 63), "Water VS"), "a hull shader": HEAD + line(key(0, 63), "Model HS"), "other options": HEAD + line(key(0, 63), l=L ^ 1), "an option that does not exist": HEAD + line(key(0, 5)), "a shared one that does not exist": HEAD + line(key(1 << 31, 63)), "a debug mode": HEAD + line(key(4, 63)), "a name for C": HEAD + good.replace("Model", 'M"},{"x'), "a path": HEAD + good.replace("Model", "../Model"), "other digits": HEAD + good.replace("3120", "\u0663\u0661\u0662\u0660"), "a zero in it": HEAD + good.replace("play", "pl\0y"), "too many lines": HEAD + good * 5000, "too large": HEAD + "# " + "x" * (1 << 20), "a bad one at the end": HEAD + line(key(0, 63, 0)) + line(key(0, 5))}
    for w, t in wrong.items(): r, o, _ = run(put("w.txt", t)); ck(w + ": refused as a whole", r == 1 and "refused" in o and open(T.KEYS).read() == one)
    r, o, h = run(put("w.txt", wrong["other options"]), put("c.txt", HEAD + line(key(0, 63)))); ck("a bad file does not keep a good one out", r == 1 and "file 1 refused" in o and "file 2: 1 keys, 1 new" in o and key(0, 63) in h["Model", "PS"][1]); ck("not there", run(d + "/none.txt")[0] == 1)
    full, rnd = (HEAD + good * 3).encode(), random.Random(4); through = 0
    for i in range(3000):
        x = bytearray(full)
        for _ in range(1 + i % 3): x[rnd.randrange(len(x))] = rnd.randrange(256)
        try: got = T.missed(bytes(x), known); through += 1; ck("strange ones: only what exists", all((g, s) in known and not int.from_bytes(k, "little") & (~known[g, s][1] | T.SHARP | T.DEBUG) for g, s, k in got))
        except T.Bad: pass
    ck("3000 strange ones, and nothing but a refusal", through < 1500)
    put("shader.cache.dx11", cache(OWN[:2], [])); r, o, h = run(); ck("the options have changed with the game: taken out", h == {} and "taken out" in o)
# the same line as in test/ready_test.cpp, so that what the addon writes is what is read here
real = "ModelColorPass PS A8654CDB 0009121B242D363F48515A636C757E879099A2ABB4BDC6CFD8E1EAF3FC050E17 3120 71.3 play drawing new single\r\n"; every = (1 << 256) - 1; got = None
try: got = T.missed((HEAD + real.replace("A8654CDB 0009121B", "A8654CDB 00001200")).encode(), {("ModelColorPass", "PS"): (0xA8654CDB, every, [])})
except T.Bad as e: print(e)
ck("a line as the addon writes it", got and got[0][:2] == ("ModelColorPass", "PS")); r = T.listed(open(here + "/../addons/perf/keys.h").read()); ck("the list of the addon can be read, and is written the same way again", T.write(r_ := {g: v for g, v in r.items()}) == open(here + "/../addons/perf/keys.h").read())
print("FAIL shaderkeys: %d of %d" % (bad, n) if bad else "ok   shaderkeys: all right (%d checks)" % n); sys.exit(bad != 0)
