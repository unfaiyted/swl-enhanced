#!/usr/bin/env python3
"""Can a name, or something a person has written, get into our logs and from there into a problem report? src/sieve.h knows our lines by their form, so whatever is filled in has to be looked at once, by somebody.
This goes through every line that our sources write to a log and names each piece of text filled in that is neither fixed words of ours, nor behind a place that tools/forms.py cuts off (OPEN), nor in the list below. A new one fails here until it is in one of the two. usage: test/formnames.py"""
import glob, os, re, sys
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')); sys.path.insert(0, 'tools'); sys.dont_write_bytecode = True
import forms
SAFE = {k for k in """
# the name of an addon: the folder it lies in, and of those only ours are let through in front of a line
src/addons.h: a->title ? a->title : ""
src/addons.h: addon
src/addons.h: c[0]
src/addons.h: h->name
src/addons.h: name
src/addons.h: s->name
src/addons.h: s.name
# a number of ours, or a call without a text
addons/perf/addon.cpp: tell
src/classic.h: g_where
src/launcher.cpp: WM_LBUTTONDOWN
src/launcher.cpp: WM_LBUTTONUP
src/launcher.cpp: WM_MOUSEMOVE
src/launcher.cpp: WM_MOUSEWHEEL
src/legacy.h: __VA_ARGS__
src/level.h: __VA_ARGS__
src/place.h: __VA_ARGS__
# the number of a version, a file or a page of ours
src/launcher.cpp: "swlpad in the launcher (built " __DATE__ " " __TIME__ ")"
src/launcher.cpp: mine
src/launcher.cpp: n.version
src/launcher.cpp: why
src/launcher.cpp: u in "would open %s"
src/launcher.cpp: u in "opened %s"
src/launcher.cpp: u in "%s could not be opened"
src/loader.cpp: c->build
src/loader.cpp: exe
# words of ours and numbers: how long the window took, and the kinds, numbers and ages of files
src/parting.h: w in "quit, %s, the client wai"
src/parting.h: o in "quit: the client waits f"
# a sentence of src/codes.h, words of src/parts.h
addons/perf/addon.cpp: f in ""
src/session.h: w in "code SWL-%d: %s"
src/core.cpp: *yes ? yes : "nothing"
src/core.cpp: *no ? no : "nothing"
# only names from the table KNOWN there
src/guests.h: *s.names ? s.names : "none that we know"
src/loader.cpp: wine()
src/update.cpp: L"Downloading version " + V + L" ..."
src/update.cpp: L"Installing version " + V + L" ..."
src/update.cpp: L"Version " + V + L" is installed. The launcher opens again ..."
# put together from our own words and numbers
src/classic.h: g_lines[g_written & (WAITING - 1)]
src/pressed.h: WHAT[k]
ui/SwlPadDeskAway.as: e.name
addons/looks/addon.cpp: b in "%s"
addons/looks/addon.cpp: c in "%s"
addons/perf/addon.cpp: b in ""
addons/scenes/addon.cpp: f in ""
addons/scenes/addon.cpp: g_rec.zone.c_str()
addons/perf/addon.cpp: b in "sunglow is off: %s"
addons/perf/addon.cpp: b in "logwait is off: %s"
addons/perf/addon.cpp: b in "loadsign is off: %s"
addons/perf/addon.cpp: b in "%s"
addons/perf/addon.cpp: b in "login state %d: %s"
addons/perf/addon.cpp: before
addons/perf/addon.cpp: l.c_str()
addons/perf/addon.cpp: p.c_str()
addons/perf/addon.cpp: r in ""
addons/perf/addon.cpp: s in "%s"
addons/perf/addon.cpp: w in "%s: from the next start "
addons/perf/addon.cpp: words("1% low", r.low1, " %", true).c_str()
addons/perf/addon.cpp: words("frames over 50 ms", r.spikes, " a minute", false).c_str()
addons/perf/addon.cpp: words("main thread", r.main, " %", false).c_str()
addons/perf/addon.cpp: words("render thread", r.render, " %", false).c_str()
addons/perf/hang.h: d in ""
addons/perf/loading.h: l.c_str()
addons/perf/t_disk.h: o in ""
addons/perf/t_lockwait.h: o in ""
addons/perf/t_ready.h: ::made::grouped(n, sizeof n, left)
addons/perf/t_ready.h: t in "  Still to make, of all "
addons/perf/t_ready.h: x.c_str()
addons/perf/t_starts.h: o in ""
src/addons.h: k in "addon %s: %s could not b"
src/addons.h: k in "addon %s: %s=%s"
src/chat.h: h.c_str()
src/core.cpp: m in "big %.*s"
src/core.cpp: s.c_str()
src/launcher.cpp: o.note
src/launcher.cpp: text
src/launcher.cpp: v in "version %s is pretended "
src/mouse.h: s in ""
src/mouse.h: s in "%s"
src/tell.h: l in ""
src/update.cpp: end
src/update.cpp: s.c_str()
src/update.cpp: t.c_str()
# one of our own words from a table
addons/follow/addon.cpp: y == follow::INPUT ? "you did something" : y == follow::GAME ? "the game ended it" : follow::WORDS[y]
addons/looks/addon.cpp: falls::WORDS[f.why]
addons/looks/addon.cpp: why
addons/perf/addon.cpp: t.name
addons/perf/addon.cpp: t.why
addons/perf/addon.cpp: what
addons/perf/addon.cpp: why
addons/stage/addon.cpp: why
addons/scenes/addon.cpp: kind(o.f.type)
addons/scenes/addon.cpp: kind(x.f.type)
src/classic.h: what
src/classic.h: with
src/core.cpp: busy
src/store.h: c.key
src/store.h: c.sec
src/store.h: name
src/store.h: plaintext::said(s)
src/store.h: said
src/core.cpp: menu.why
src/core.cpp: pad::kGame[pad::nameOf(b) - 1].id
src/core.cpp: typing::g_why
src/core.cpp: why
src/keep.h: what
src/launcher.cpp: c.what
src/launcher.cpp: t[a - 1]
src/launcher.cpp: odd
src/ahead.h: job.is == fetch::ALL ? "done" : fetch::said(job.why)
src/launcherextras.h: what
src/launcher.cpp: end.why
src/launcher.cpp: launch::Brain::name(end.lost)
src/launcher.cpp: launch::Brain::name(end.press)
src/launcher.cpp: launch::Brain::name(on)
src/launcher.cpp: stages[g_stage]
src/launcher.cpp: flash[g_flash]
src/launcher.cpp: n in "another launcher, nothin"
src/loader.cpp: dll
src/loader.cpp: fn in "import %s!%s %s"
src/loader.cpp: fn in "import %s!%s not found"
src/roll.h: T[g_result]
src/stagehand.h: s.why
src/sweep.h: r.why
src/typing.h: h.name
src/xpad.h: n in "using %s"
ui/SwlPadPrompt.as: b._name
# what an addon says: each of its calls is in this check, and of others nothing goes in
src/addons.h: b in "[%s] %s"
src/luaaddon.h: lua_tostring(L, -1)
""".split("\n") if k and k[0] != "#"}  # looked at, and why it cannot be a name or a word of the player
CALL = re.compile(r'(?<![\w])((?:\w+(?:\([^()]*\))?(?:->|\.|::))*(?:logf_|g_log|log|SAY|say))\s*\(')
def end(s, i):  # of the brackets that begin before i
    d, q = 1, ''
    while i < len(s) and d:
        c = s[i]
        if q: i += c == '\\'; q = '' if c == q else q
        elif c in '"\'': q = c
        elif c in '([{': d += 1
        elif c in ')]}': d -= 1
        i += 1
    return i - 1
def split(a, at=','):  # at the top level only
    out, d, q, was, i = [], 0, '', 0, 0
    while i < len(a):
        c = a[i]
        if q: i += c == '\\'; q = '' if c == q else q
        elif c in '"\'': q = c
        elif c in '([{': d += 1
        elif c in ')]}': d -= 1
        elif c == at and not d and a[i:i + 2] != '::' and a[i - 1:i + 1] != '::': out.append(a[was:i]); was = i + 1
        i += 1
    return [x.strip() for x in out + [a[was:]]]
LIT = re.compile(r'(?:L|u8)?(?:"(?:[^"\\]|\\.)*"\s*)+')
def fixed(e):  # words of ours, or a choice between some
    e = e.strip()
    while e.startswith('(') and end(e, 1) == len(e) - 1: e = e[1:-1].strip()
    if LIT.fullmatch(e): return True
    q = split(e, '?')
    if len(q) < 2: return False
    rest = e[len(q[0]) + e[len(q[0]):].index('?') + 1:]; d = 0; parts = split(rest, ':'); n = 0
    for k, p in enumerate(parts):  # the colon that belongs to this question mark
        n += len(split(p, '?')) - 1
        if n == k: return fixed(':'.join(parts[:k + 1])) and fixed(':'.join(parts[k + 1:]))
    return False
CONV = re.compile(r'%(?:%|[-+ #0]*(\*|\d+)?(?:\.(\*|\d+))?(?:hh|h|ll|l|z|I64)?([a-zA-Z]))')
def lines():  # (file, form, what is filled in as text). A form that is not fixed: the form itself is what is filled in
    for f in sorted(glob.glob('src/*.h') + glob.glob('src/*.cpp') + glob.glob('addons/*/*.h') + glob.glob('addons/*/*.cpp')):
        s = open(f, encoding='utf-8', errors='replace').read()
        s = re.sub(r'"(?:[^"\\\n]|\\.)*"|//[^\n]*|/\*.*?\*/', lambda m: m[0] if m[0][0] == '"' else ' ', s, flags=re.S)
        for m in CALL.finditer(s):
            a = split(s[m.end():end(s, m.end())])
            while a and re.fullmatch(r'(?:g_)?host|H|h|s->host|me\(L\)->host', a[0]): a = a[1:]
            if not a or not a[0] or re.match(r'(?:const |char\b|void\b|int\b|UINT\b|HWND\b|DWORD\b|bool\b)', a[0]) or '"' not in s[m.end():end(s, m.end())] and len(a) < 2 and not re.search(r'c_str|\b[a-z]\b|^\w+$', a[0]): continue
            for t in ([a[0]] if LIT.fullmatch(a[0]) else [x for x in LIT.findall(a[0])] if fixed(a[0]) else [None]):
                if t is None: yield f, '', re.sub(r'\s+', ' ', a[0]); continue
                form = ''.join(re.findall(r'"((?:[^"\\]|\\.)*)"', t)); k = 1; cut = forms.opens(form)
                for c in CONV.finditer(form):
                    if not c[3]: continue
                    k += (c[1] == '*') + (c[2] == '*'); arg = a[k] if k < len(a) else '?'; k += 1
                    if c[3] in 'sS' and not (cut is not None and c.start() >= cut) and not fixed(arg): yield f, form, re.sub(r'\s+', ' ', arg)
def ui():  # what the interface says about itself: names come from a few places only
    for f in sorted(glob.glob('ui/*.as')):
        s = open(f, encoding='utf-8').read()
        for m in re.finditer(r'\b(SwlPad(?:Bar|Small|Desk|Login)\.say|say)\(', s):
            a = s[m.end():end(s, m.end())]
            if not re.match(r'"[a-z ]+:', a) or forms.opens('UI ' + a[1:]) is not None: continue
            for w in re.findall(r'GetName\(\)|\b[\w.]*(?:[nN]ame|[tT]itle|[tT]ext|who|person|player|author)\b(?!\s*\()', re.sub(r'"[^"]*"', '""', a)): yield f, a[:60], w
def scripts():  # an addon in Lua: only fixed words
    for f in sorted(glob.glob('addons/*/*.lua')):
        for m in re.finditer(r'\bswl\.(log|notice)\((?!\s*"[^"]*"\s*\))[^\n]*', open(f, encoding='utf-8').read()): yield f, m[1], m[0][:80]
if __name__ == '__main__':
    bad = 0; seen = set()
    for f, form, e in list(lines()) + list(ui()) + list(scripts()):
        key = '%s: %s' % (f, e) + (' in "%s"' % form[:24] if re.fullmatch(r'\w{1,2}', e) else ''); seen.add(key)  # a short name says nothing by itself
        if key not in SAFE: bad += 1; print('%s   (%s)' % (key, form[:110]))
    for k in sorted(SAFE - seen): bad += 1; print('no longer there, take it out of the list: ' + k)
    if not forms.block(): bad += 1; print('the lists in install.ps1 or get.sh are old: tools/forms.py lists')
    print('FAIL %d' % bad if bad else 'PASS %d pieces of text in our logs, none of them a name' % len(seen)); sys.exit(bad != 0)
