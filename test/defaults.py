#!/usr/bin/env python3
# What docs/perf-addon.md says about what is on for somebody new, the column "Default" of its table of switches, against addons/perf/options.ini, the only place of a default.
# usage: test/defaults.py [--write]   --write: puts the column right
import os, re, sys
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
read = lambda p: open(p, encoding="utf-8").read()
new, windows, part = {}, {}, ""
for l in read("addons/perf/options.ini").splitlines():
    if l.startswith("["): part = l
    elif part == "[Windows]" and "=" in l and l[0] != ";": k, v = l.split("=", 1); windows[k] = v
    elif part == "[Options]" and re.match(r"\w+=.*\|b\|", l): new[l.split("=")[0]] = l.split("|")[2]
key = dict(re.findall(r'^\s*\{"(\w+)", "(\w+)"', read("addons/perf/tweaks.h"), re.M)); word = {"0": "off", "1": "on"}
def default(name):
    k = key.get(name, name)
    if k not in new: return None
    return word[new[k]] + (", off on Windows" if windows.get(k, new[k]) == "0" != new[k] else "")
doc = "docs/perf-addon.md"; lines = read(doc).split("\n"); at = lines.index("| Switch | What it does | Default | What it is worth |") if "| Switch | What it does | Default | What it is worth |" in lines else -1
bad, seen = [], set()
if at < 0: bad.append("the table of switches is gone")
for i in range(at + 2, len(lines) if at >= 0 else 0):
    if not lines[i].startswith("|"):
        if lines[i] == "" : continue
        break
    c = lines[i][2:-2].split(" | "); names = re.findall(r"`(\w+)`", c[0].split(" (")[0]); all_ = {default(n) for n in names}; seen |= {key.get(n, n) for n in names}
    if len(c) != 4 or None in all_: bad.append(c[0][:40] + ": " + ("not in options.ini" if len(c) == 4 else f"{len(c)} columns instead of 4")); continue
    want = "; ".join(sorted(all_)) # several in one row are all alike, or want rows of their own
    if c[2] != want: bad.append(f"{names[0]}: {c[2]!r} instead of {want!r}"); c[2] = want; lines[i] = "| " + " | ".join(c) + " |"
    if re.search(r"\b(off|on) by default|off for somebody new|until (it is |it has )?(been )?measured\b|until it has run in the game", lines[i], re.I): bad.append(names[0] + ": says it in its words, too")
bad += [k + ": no row" for k in new if k not in seen and k in key.values()]
if "--write" in sys.argv: open(doc, "w", encoding="utf-8").write("\n".join(lines))
# the displays of the addons at their usual places, all switched on: none over another. As high as each can get, from its source
HIGH = {"status": (230, 8 + 20 + 18 + 34), "watch": (230, 44), "perf": (330, 12 + 4 * 18), "notes": (230, 10 + 11 * 18)}; boxes = []
for a, (w, h) in HIGH.items():
    o = read(f"addons/{a}/options.ini"); x, y = (int(re.search(rf"^{k}=[^|]*\|n\|(\d+)", o, re.M).group(1)) for k in "XY"); src = read(f"addons/{a}/" + ("main.lua" if a == "notes" else "addon.cpp"))
    if not re.search(rf'"Y", "?{y}"?[,)]', src): bad.append(f"{a}: its source has another Y than {y}")
    for l in re.findall(r"^Y=(\d+)", read(f"addons/{a}/addon.ini"), re.M): bad += [f"{a}: its addon.ini has another Y than {y}"] if int(l) != y else []
    for b, x1, y1, x2, y2 in boxes:
        if x < x2 and x1 < x + w and y < y2 and y1 < y + h: bad.append(f"the displays of {b} and {a} lie over each other")
    boxes.append((a, x, y, x + w, y + h))
print("addons as they come, and the docs: " + ("; ".join(bad) if bad else f"{len(seen)} switches as in options.ini, no display over another")); sys.exit(bool(bad))
