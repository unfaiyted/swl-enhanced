#!/usr/bin/env -S python3 -I
"""Does every line that tools/diagnose looks for still exist? Each pattern given to says() must fit a text of the sources as they are now, by itself. Fails also if a rule looks for words in any other way, if what was said to come has come, and if a line that was changed in a copy is not noticed.
usage: test/diagnoserules.py [another worktree]      with one: the rules of here against the sources of there, as before a merge; nothing is written there"""
import ast, glob, importlib.machinery, importlib.util, os, re, shutil, sys, tempfile
sys.dont_write_bytecode = True; ROOT = os.path.dirname(os.path.dirname(os.path.realpath(__file__))); sys.path[:0] = [os.path.join(ROOT, 'tools')]; TREE = os.path.realpath(sys.argv[1]) if len(sys.argv) > 1 else ROOT
import forms
l = importlib.machinery.SourceFileLoader('diagnose', os.path.join(ROOT, 'tools/diagnose')); D = importlib.util.module_from_spec(importlib.util.spec_from_loader('diagnose', l)); l.exec_module(D)
REPORT = ('gather.h', 'report.h', 'session.h', 'run.h'); NOLOG = tuple(n for n in REPORT if n != 'session.h') + ('parts.h', 'codes.h', 'steps.h', 'phrases.h', 'sieve.h'); CONV = re.compile(r'%[-+ #0]*[\d*]*(?:\.[\d*]+)?(?:hh|h|ll|l|z|I64)?([a-zA-Z%])')
def filled(t): # as such a line can look: with small numbers, with a word, and with nothing for the word
    return {CONV.sub(lambda m: '%' if m[1] == '%' else word if m[1] in 'sS' else 'x' if m[1] == 'c' else n, t) for n in ('7', '1') for word in ('word', '')}
def said(tree): # {where: all texts, a line each}
    c = lambda *g: [f for x in g for f in sorted(glob.glob(os.path.join(tree, x)))]; quoted = lambda fs: [u for f in fs for t in forms.texts(f) for u in t.replace('\\"', '"').replace("\\'", "'").replace('\\r', '').split('\\n') if u.strip()]
    log = quoted([f for f in c('src/*.h', 'src/*.cpp', 'addons/*/*.h', 'addons/*/*.cpp', 'ui/SwlPadBig.as') if os.path.basename(f) not in NOLOG]); rep = quoted(c(*('src/' + n for n in REPORT))); raw = [re.sub(r'\$\((?:[^()]|\([^()]*\))*\)|\$\{?\w+\}?', '7', x) for f in c('install.ps1', 'get.sh') for x in open(f, encoding='utf-8').read().split('\n')]
    raw = [w for x in raw for w in [x] + re.findall(r'["\'`]([^"\']*)["\']', x)]; s = open(os.path.join(tree, 'src/phrases.h'), encoding='utf-8').read() if os.path.exists(os.path.join(tree, 'src/phrases.h')) else ''; phr = [a + (' 7' if n == 'true' else '') for a, n in re.findall(r'\{"[^"]*", "([^"]*)", (true|false)\}', s)]
    ui = quoted(c('ui/*.as'))
    return {'ui': '\n'.join(ui), 'log': '\n'.join(x for t in log for x in filled(t)), 'report': '\n'.join([x for t in rep for x in filled(t)] + raw), 'phrases': '\n'.join(phr)}
def lost(tree): # [(what is wrong, pattern)]
    t = said(tree); out = []
    for p, where, until, soon in D.SAYS:
        fits = bool(re.search(p, t[where], re.M))
        if until: 0 if not fits else out.append(('marked as only up to %s, but the sources say it' % until, p))
        elif soon: fits and out.append(('it is there now, take away soon=%r' % soon, p))
        elif not fits: out.append(('no text of the sources fits any more', p))
    return out
def loose(): # a rule that looks for words without says()
    src = open(os.path.join(ROOT, 'tools/diagnose'), encoding='utf-8').read(); first = src[:src.index('# ---------- the rules')].count('\n') + 1; last = src[:src.index('\ndef judged(')].count('\n') + 1; out = []; words = lambda n: isinstance(n, ast.JoinedStr) or isinstance(n, ast.BinOp) and isinstance(n.op, (ast.Add, ast.Mod)) and (words(n.left) or words(n.right)) or isinstance(n, ast.Constant) and isinstance(n.value, str) and len(n.value) > 3
    for n in ast.walk(ast.parse(src)):
        if not first <= getattr(n, 'lineno', 0) <= last: continue
        if isinstance(n, ast.Call) and isinstance(n.func, ast.Attribute) and n.func.attr in ('search', 'match', 'fullmatch', 'findall', 'find', 'log', 'startswith', 'endswith', 'compile') and n.args and words(n.args[0]): out.append(n.lineno)
        if isinstance(n, ast.Compare) and isinstance(n.ops[0], (ast.In, ast.NotIn, ast.Eq)) and words(n.left): out.append(n.lineno)
    return sorted(set(out))
bad = lost(TREE); [print('FAIL %s: %s' % x) for x in bad]
if TREE == ROOT:
    for n in loose(): bad.append(n); print('FAIL tools/diagnose, line %d: words of a line are looked for without says()' % n)
    with tempfile.TemporaryDirectory() as d: # one line changed in a copy, in each kind of source: is it noticed, and only that?
        for f in glob.glob(ROOT + '/src/*.h') + glob.glob(ROOT + '/src/*.cpp') + glob.glob(ROOT + '/addons/*/*.h') + glob.glob(ROOT + '/addons/*/*.cpp') + [ROOT + '/' + x for x in ('ui/SwlPadBig.as', 'install.ps1', 'get.sh')]: q = os.path.join(d, os.path.relpath(f, ROOT)); os.makedirs(os.path.dirname(q), exist_ok=True); shutil.copyfile(f, q)
        for was, now, where in (('classic: pressed at', 'classic: a press at', 'src/classic.h'), ('another launcher, nothing is done', 'not this launcher, nothing is done', 'src/launcher.cpp'), ('ended by itself', 'went by itself', 'src/gather.h'), ('asks for the server', 'looks for the server', 'src/phrases.h')):
            q = os.path.join(d, where); s = open(q, encoding='utf-8').read(); open(q, 'w', encoding='utf-8').write(s.replace(was, now)); new = [x for x in lost(d) if x not in bad]; open(q, 'w', encoding='utf-8').write(s)
            if was not in s or not new: bad.append(was); print('FAIL "%s" changed in a copy of %s: not noticed' % (was, where))
soon = [x for x in D.SAYS if x[3]]; print('FAIL %d' % len(bad) if bad else 'PASS %d kinds of lines that tools/diagnose looks for are in the sources%s' % (len(D.SAYS) - len(soon), '; %d more are still to come from %s' % (len(soon), ', '.join(sorted({x[3] for x in soon}))) if soon else '')); sys.exit(bool(bad))
