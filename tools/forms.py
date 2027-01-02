#!/usr/bin/env python3
# What our own logs can say, taken from the sources: every text in them is a form a line may have, every word in them a word a line may hold. src/sieve.h lets nothing else of a log into a problem report (docs/report.md).
# usage: tools/forms.py > build/gen/forms.h, and tools/forms.py lists after a new line of a log, a change of OPEN or of src/phrases.h, for the same lists in install.ps1 and get.sh, which collect by themselves where our own program cannot run. test/formnames.py fails if they are old   Made anew by build.sh, so a new line of the log is known without anybody thinking of it.
import re, sys, os, glob
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
def texts(path):
    s = open(path, encoding='utf-8', errors='replace').read(); out = []; i = 0; run = None
    while i < len(s): # texts in quotes, as C joins them; without comments and letters in single quotes
        m = re.compile(r'\s+|//[^\n]*|/\*.*?\*/', re.S).match(s, i)
        if m: i = m.end(); continue
        m = re.compile(r'(?:u8|L)?"((?:[^"\\\n]|\\.)*)"', re.S).match(s, i)
        if m: run = (run or '') + m.group(1); i = m.end(); continue
        if run is not None: out.append(run); run = None
        m = re.compile(r"'(?:[^'\\\n]|\\.)+'|[A-Za-z0-9_]+").match(s, i); i = m.end() if m else i + 1
    if run is not None: out.append(run)
    return out
def plain(t): # the few escapes that a line can have; None: not a line of a log
    t = re.sub(r'(\\r|\\n|\\t)+$', '', t); t = re.sub(r'^(\\r|\\n)+', '', t); t = t.replace('\\"', '"').replace("\\'", "'"); u = t.replace('\\\\', '\1')
    return None if '\\' in u or not re.fullmatch(r'[\x20-\x7e\x01]*', u) else u.replace('\1', '\\')
# Behind these stands what a person can have written, or a name: a mark, a line of a settings file, the name of a channel. Of such a line only the part up to there goes into a report ("UI ": of the client's log). test/formnames.py fails if a line of a log has something filled in that is neither here nor known to be ours.
OPEN = ['notice: ', 'unknown: ', 'mark ', 'Perf: marked as ', 'NOTE: ', 'game ui: ', 'chat: tab ', 'config: ', 'config: ignoring ', 'config: unknown section ', 'config: unknown source ', 'config: unknown setting ', 'config: unknown key ', 'config: unknown button ', 'config: too many layers, skipping ', 'menu: %s.%s=', 'addon %s: %s=', 'addon %s: %s could not be set to ', 'addon %s: options.ini, cannot read ', 'stopped by an error: ',
    'the recording ', 'dev: ', 'dev, refused: ', 'dev, no picture: ', 'refused: ', 'the UI refuses: ', '[follow] start ', '[%s] not a usable command name: ', '[%s] no room for ', '[%s] chat command /', 'UI loot: ', 'UI sprint: the game says: ', 'UI map: no quest for a marker: ']
def opens(form): # where in it the open part begins, or None
    n = [len(o) for o in OPEN if form.startswith(o)]; return max(n) if n else None
NUMBER = '[-+0-9a-fx. ]{1,20}'; CONV = re.compile(r'%[-+ #0]*[\d*]*(?:\.[\d*]+)?(?:hh|h|ll|l|z|I64)?([a-zA-Z%])'); esc = lambda t: re.sub(r'([][\\.^$|?*+(){}])', r'\\\1', t)
def addons(): return sorted(os.path.basename(d) for d in glob.glob('addons/*') if os.path.isdir(d))
def begins(form): # how such a line begins, as a pattern that PowerShell and Python read alike: up to the first word that is filled in, 40 letters at most. None: nothing of ours stands before that
    out, at, seen = '', 0, 0
    for m in list(CONV.finditer(form)) + [None]:
        t = form[at:m.start() if m else len(form)][:40 - seen]; out += esc(t); seen += len(t)
        if not m or seen >= 40: break
        if m[1] == 's' and form[:m.start()].endswith('addon '): out += '(?:%s)' % '|'.join(addons()); at = m.end(); continue # somebody else's can be called like a person
        if m[1] == '%': out += '%'
        elif m[1] in 'dixXufgeEpc': out += NUMBER if m[1] != 'c' else '.'
        else: break
        at = m.end()
    return out if len(re.findall('[A-Za-z]', re.sub(re.escape(NUMBER), '', out))) >= 4 else None
def said(): # of every line that the loader, the core, the launcher's part and the updater write to a log: how it begins. What addons of ours in C++ say has their name in front and is let through by that. One in Lua can print words of the player, such as a note, so of those only what the core says about them
    out = set(); call = re.compile(r'(?<!\w)(?:\w+(?:->|\.|::))*(?:logf_|g_log|log|SAY|say|sayLine)\s*\(((?:[^"();]|\((?:[^"()]|"(?:[^"\\]|\\.)*")*\))*)((?:(?:L|u8)?"(?:[^"\\]|\\.)*"[^";]{0,60})+)'); lit = re.compile(r'(?:L|u8)?"((?:[^"\\]|\\.)*)"')
    for f in sorted(glob.glob('src/*.h') + glob.glob('src/*.cpp')):
        for m in call.finditer(open(f, encoding='utf-8', errors='replace').read()):
            for t in re.findall(r'((?:(?:L|u8)?"(?:[^"\\]|\\.)*"\s*)+)', m[2]):
                u = plain(''.join(lit.findall(t))); b = u and begins(u)
                if b and u[0] not in ' ,(' and (' ' in u or ':' in u): out.add(b)
    topics = {m[0] for m in (re.match(r'[a-z][a-z ]{2,14}: ', b) for b in out) if m} # a line that is put together before it is written has the same topic in front as others
    for f in sorted(glob.glob('src/*.h') + glob.glob('src/*.cpp')):
        if os.path.basename(f) in ('phrases.h', 'gather.h', 'report.h', 'codes.h', 'steps.h'): continue
        for t in texts(f): u = plain(t); m = u and re.match(r'[a-z][a-z ]{2,14}: ', u); b = m and m[0] in topics and begins(u); b and out.add(b)
    each = sorted(os.path.basename(d) for d in glob.glob('addons/*') if os.path.isdir(d)); talk = [a for a in each if any(re.search(r'\b(?:log|say|SAY)\(', open(f, encoding='utf-8', errors='replace').read()) for f in glob.glob('addons/%s/*.cpp' % a) + glob.glob('addons/%s/*.h' % a))]
    out |= {r'\[(?:%s)\] ' % '|'.join(talk), r'\[(?:%s)\] (?:chat command /|no room for |not a usable )' % '|'.join(a for a in each if a not in talk)}
    o = sorted(out); return [b for b in o if not any(b != c and b.startswith(c) for c in o)]
def phrases(): # src/phrases.h
    s = open('src/phrases.h', encoding='utf-8').read(); return [[(a, b, c == 'true') for a, b, c in re.findall(r'\{"([^"]*)", "([^"]*)", (true|false)\}', re.search(r'Phrase %s\[\].*?\{0, 0' % n, s, re.S)[0])] for n in ('CLIENT', 'LAUNCHER')]
def interface(): # what the UI says about itself in the client's log: how such a line begins
    out = set()
    for f in sorted(glob.glob('ui/*.as')):
        for t in re.findall(r'\bsay\("([^"\\]*)"', open(f, encoding='utf-8').read()):
            if len(re.findall('[A-Za-z]', t)) >= 5 and ':' in t or t.startswith('started'): out.add(esc(t[:40]))
    o = sorted(out); return [b for b in o if not any(b != c and b.startswith(c) for c in o)]
def settings(): # the names of our settings and their sections, without a number at the end
    out = set()
    for f in sorted(glob.glob('addons/*/*.ini')) + ['src/swlpad.ini']:
        for k in re.findall(r'^\s*;?\s*\[?([A-Za-z][A-Za-z0-9]{1,30})(?=\]|\s*=)', open(f, encoding='utf-8', errors='replace').read(), re.M): out.add(re.sub(r'\d+$', '', k))
    return '|'.join(sorted(out))
KEPT = ['#.log', '#.box', '#.crash.txt', 'launcher-#.log', 'launcher-#.box', 'update-#.log', 'update.log', 'starting', 'modules.xml', 'modules.bxml', 'charprefs.xml', 'charprefs.bxml', 'plan', 'main.lua', 'directx'] # names that are put together where texts() does not see it
def files(): # the names of all files that are ours in our folders, in small letters, from the sources: # stands for a number, ~ for one in hex. A report names these and no others, as a player can lay a file of his own there (test/report.py). Behind each may stand one of ENDS
    out = set(KEPT) | {os.path.basename(f).lower() for f in glob.glob('addons/*/*.ini')} | {os.path.basename(f).lower()[:-3] + '.swf' for f in glob.glob('ui/SwlPad*.as') if re.search(r'static function main\(', open(f, encoding='utf-8').read())}
    for f in sorted(glob.glob('src/*.h') + glob.glob('src/*.cpp') + glob.glob('addons/*/*.h') + glob.glob('addons/*/*.cpp') + glob.glob('ui/*.as')):
        if os.path.basename(f) in ('guests.h', 'gameparts.h', 'report.h', 'sieve.h'): continue
        for t in texts(f):
            for m in re.findall(r'[\w%.-]+\.(?:log|txt|csv|bin|ini|dll|exe|xml|swf|lua|version)(?![\w.])', t):
                n = re.sub(r'^%s', '', m).lower(); n = re.sub(r'%l?[dui]', '#', re.sub(r'%l?x', '~', n))
                for a in addons() + ['launcher'] if '%s' in n else ['']:
                    k = n.replace('%s', a)
                    if re.search(r'[a-z#]', k.split('.')[0]) and '%' not in k and not k.startswith('.'): out.add(k)
    return sorted(out)
ENDS = ['.new', '.old', '.bak', '.bak.new', '.damaged', '.older']
def filesPattern(): return '(?:%s)(?:%s)?' % ('|'.join(re.escape(n).replace(r'\#', '#').replace(r'\~', '~').replace(r'\-', '-').replace('#', '[0-9]{1,10}').replace('~', '[0-9a-f]{1,16}') for n in files()), '|'.join(re.escape(e) for e in ENDS))
def openPlaces(): return ['.{0,80}?'.join(esc(p) for p in t.split('%s')) for t in sorted(OPEN, key=lambda o: (-len(o), o))]
MADE = '# made by tools/forms.py lists'
def ps1(): # Lines of the block in install.ps1
    q = lambda t: "'" + t.replace("'", "''") + "'"; net, patcher = phrases(); wrap = lambda l: [x for i, t in enumerate(l) for x in ['    ' + q(t) + (',' if i < len(l) - 1 else '')]]; one = lambda l: ['    @(%s, %s, $%s)%s' % (q(a), q(b), 'true' if c else 'false', ',' if i < len(l) - 1 else '') for i, (a, b, c) in enumerate(l)]
    return ['$open = @( ' + MADE] + wrap([t for t in openPlaces() if not t.startswith('UI ')]) + [')', '$openUi = @('] + wrap([t[3:] for t in openPlaces() if t.startswith('UI ')]) + [')', '$say = @('] + wrap(said()) + [')', '$sayUi = @('] + wrap(interface()) + [')', '$net = @('] + one(net) + [')', '$patcher = @('] + one(patcher) + [')', '$addons = %s' % q('|'.join(addons())), '$files = %s' % q(filesPattern()), '$settings = %s # until here' % q(settings())]
def sh(): # and of the one in get.sh, which is Python
    net, patcher = phrases(); q = lambda t: repr(t); return ['OPEN = [ ' + MADE] + ['  %s,' % q(t) for t in openPlaces()] + [']', 'SAY = ['] + ['  %s,' % q(t) for t in said()] + [']', 'SAYUI = ['] + ['  %s,' % q(t) for t in interface()] + [']', 'NET = ['] + ['  %r,' % (t,) for t in net] + [']', 'PATCHER = ['] + ['  %r,' % (t,) for t in patcher] + [']', 'SETTINGS = %r' % settings()] + ['FILES = %r' % filesPattern(), 'ADDONS = %r # until here' % '|'.join(addons())]
def block(write=False): # are the lists in install.ps1 and get.sh the newest? write: put them there
    ok = True
    for f, rx, new in (('install.ps1', r"^\$open = @\( # made by tools/forms\.py [^\n]*\n.*? # until here$", ps1()), ('get.sh', r"^OPEN = \[ # made by tools/forms\.py [^\n]*\n.*? # until here$", sh())):
        s = open(f, encoding='utf-8', newline='').read(); m = re.search(rx, s, re.M | re.S); new = '\n'.join(new); ok = ok and bool(m) and m[0] == new
        if write and m and m[0] != new: open(f, 'w', encoding='utf-8', newline='').write(s[:m.start()] + new + s[m.end():])
    return ok
def main():
    code = sorted(glob.glob('src/*.h') + glob.glob('src/*.cpp')); addons = sorted(glob.glob('addons/*/*.h') + glob.glob('addons/*/*.cpp')); forms, words = set(), set()
    for f in code + addons:
        for t in texts(f):
            u = plain(t)
            if u is None: continue
            rest = re.sub(r'%[-+ #0]*[\d*]*(?:\.[\d*]+)?(?:hh|h|ll|l|z|I64)?[a-zA-Z%]', ' ', u)
            for w in re.findall(r'[A-Za-z]+', rest): words.add(w.lower())
            if len(re.findall(r'[A-Za-z]', rest)) >= 4 and (' ' in u.strip() or ':' in u) and len(u) <= 400: forms.add(u)
    for f in sorted(glob.glob('ui/*.as')): # what the UI says about itself in the client's log: only how such a line begins
        for t in re.findall(r'\bsay\("([^"\\]*)"', open(f, encoding='utf-8').read()):
            if len(re.findall('[A-Za-z]', t)) >= 5 and ':' in t or t.startswith('started'): forms.add('UI ' + t); words.update(w.lower() for w in re.findall('[A-Za-z]+', t))
    forms.add('big %.*s')
    words.update(w.lower() for t in re.findall(r'"([^"\\]*)"', open('ui/SwlPadBig.as', encoding='utf-8').read()) for w in re.findall('[A-Za-z]+', t)) # its lines go into swlpad.log as "big %.*s"
    for f in sorted(glob.glob('addons/*/*.ini')) + ['src/swlpad.ini']: # the names of switches and settings, and the sections
        for k in re.findall(r'^\s*\[?([A-Za-z][A-Za-z0-9]*)', open(f, encoding='utf-8', errors='replace').read(), re.M): words.add(re.sub(r'\d+$', '', k).lower())
    words.update({'root', 'patcher', 'm'} | {w.lower() for w in re.findall(r'"[mi]_([A-Za-z]+)', open('src/launch.h', encoding='utf-8').read())}) # buttons of Funcom's launcher, as it calls them
    words = {w for w in words if 1 < len(w) <= 24} | {'a', 'i', 'm', 'x', 'y', 'z', 's', 'r', 'l', 'nanx', 'xnan', 'nanxnan'}
    q = lambda t: '"' + t.replace('\\', '\\\\').replace('"', '\\"').replace('??', '?""?') + '"'
    print('// made by tools/forms.py, not kept in the repository\n#pragma once\nnamespace sieve {\nstatic const char* const kForms[] = {'); print(',\n'.join(q(t) for t in sorted(forms))); print('};\nstatic const char* const kOpen[] = { // the longest first\n' + ',\n'.join(q(o) for o in sorted(OPEN, key=lambda o: (-len(o), o)))); print('};\nstatic const char* const kAddons[] = {' + ','.join(q(os.path.basename(d)) for d in sorted(glob.glob('addons/*')) if os.path.isdir(d)) + '};\nstatic const char* const kFiles[] = {' + ','.join(q(f) for f in files()) + '};\nstatic const char* const kEnds[] = {"",' + ','.join(q(e) for e in ENDS) + '};\nstatic const char* const kWords[] = {')
    print(',\n'.join(','.join(q(w) for w in l) for l in [sorted(words)[i:i + 12] for i in range(0, len(words), 12)])); print('};\n}')
if __name__ == '__main__': block(True) if sys.argv[1:] == ['lists'] else main()
