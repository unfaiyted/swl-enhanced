#!/usr/bin/env python3
# What our own logs can say, taken from the sources: every text in them is a form a line may have, every word in them a word a line may hold. src/sieve.h lets nothing else of a log into a problem report (docs/report.md).
# usage: tools/forms.py > build/gen/forms.h, and tools/forms.py ps1 after a change of OPEN, for the same list in install.ps1   Made anew by build.sh, so a new line of the log is known without anybody thinking of it.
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
    'the recording ', 'dev: ', 'dev, refused: ', 'dev, no picture: ', 'refused: ', 'the UI refuses: ', '[follow] start ', '[%s] not a usable command name: ', '[%s] no room for ', '[%s] chat command /', 'UI loot: ', 'UI map: no quest for a marker: ']
def opens(form): # where in it the open part begins, or None
    n = [len(o) for o in OPEN if form.startswith(o)]; return max(n) if n else None
def ps1(): # the same places for install.ps1, which has no sieve: behind them only a number stays. Lines of its block there
    o = []
    for t in sorted(OPEN, key=lambda o: (-len(o), o)):
        if not t.startswith('UI '): o.append("    '" + '.{0,80}?'.join(re.sub(r'([][\\.^$|?*+(){}])', r'\\\1', p) for p in t.split('%s')).replace("'", "''") + "'")
    return ['$open = @( # made by tools/forms.py ps1'] + [x + ',' for x in o[:-1]] + [o[-1]] + [') # until here']
def block(write=False): # is the one in install.ps1 the newest? write: put it there
    f = 'install.ps1'; s = open(f, encoding='utf-8').read(); m = re.search(r"^\$open = @\( # made by tools/forms\.py ps1\n.*?^\) # until here$", s, re.M | re.S); new = '\n'.join(ps1())
    if write and m and m[0] != new: open(f, 'w', encoding='utf-8').write(s[:m.start()] + new + s[m.end():])
    return bool(m) and m[0] == new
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
    words = {w for w in words if 1 < len(w) <= 24} | {'a', 'i', 'x', 'y', 'z', 's', 'r', 'l', 'nanx', 'xnan', 'nanxnan'}
    q = lambda t: '"' + t.replace('\\', '\\\\').replace('"', '\\"').replace('??', '?""?') + '"'
    print('// made by tools/forms.py, not kept in the repository\n#pragma once\nnamespace sieve {\nstatic const char* const kForms[] = {'); print(',\n'.join(q(t) for t in sorted(forms))); print('};\nstatic const char* const kOpen[] = { // the longest first\n' + ',\n'.join(q(o) for o in sorted(OPEN, key=lambda o: (-len(o), o)))); print('};\nstatic const char* const kAddons[] = {' + ','.join(q(os.path.basename(d)) for d in sorted(glob.glob('addons/*')) if os.path.isdir(d)) + '};\nstatic const char* const kWords[] = {')
    print(',\n'.join(','.join(q(w) for w in l) for l in [sorted(words)[i:i + 12] for i in range(0, len(words), 12)])); print('};\n}')
if __name__ == '__main__': block(True) if sys.argv[1:] == ['ps1'] else main()
