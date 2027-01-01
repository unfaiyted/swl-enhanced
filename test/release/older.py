# The one line with an older version, with or without the program for updating (0.1.0-pre.6 was the first with it): the scripts always come from main, so they meet the zips of older versions, too. New, again, on to the new version, back, and out again, with both scripts.
# usage: older.py <zip of the older version> <its number> <zip of the new one> <a higher number> <build/release-test> <empty folder> [PowerShell]
import hashlib, os, shutil, subprocess, sys, time, zipfile
old, a, new, b, made, T = sys.argv[1:7]; made = os.path.abspath(made); T = os.path.abspath(T); shell = sys.argv[7:8]; here = os.path.dirname(os.path.abspath(__file__)); root = os.path.dirname(os.path.dirname(here)); at = T + '/at'; os.makedirs(at); bad = 0; out = ''; updates = any(n.endswith('swlpad_update.exe') for n in zipfile.ZipFile(old).namelist())
for f in 'get.sh', 'install.ps1': shutil.copy(os.path.join(root, f), at)
S = subprocess.Popen([sys.executable, '-I', here + '/server.py', at, T + '/log'])
while not os.path.exists(T + '/log') or not open(T + '/log').read().strip(): time.sleep(.1)
U = 'http://127.0.0.1:' + open(T + '/log').readline().strip()
def ok(name, good):
    global bad
    print('%s %s' % ('ok  ' if good else 'FAIL', name), flush=True)
    if not good: bad = 1; print(out[-1500:])
def state(): return {os.path.relpath(os.path.join(d, f), G): hashlib.sha256(open(os.path.join(d, f), 'rb').read()).hexdigest() for d, _, n in os.walk(G) for f in n} | {os.path.relpath(d, G): '' for d, _, _ in os.walk(G)}
def line(ps, words):
    global out
    c = shell + ['-NoProfile', '-Command', '& ([scriptblock]::Create((irm %s/install.ps1))) %s; exit $LASTEXITCODE' % (U, words)] if ps else ['bash', '-c', 'curl -fsSL %s/get.sh | bash -s -- %s' % (U, words)]
    r = subprocess.run(c, env=dict(os.environ, SWL_DIR=G, SWL_SOURCE=U), stdin=subprocess.DEVNULL, capture_output=True, text=True); out = r.stdout + r.stderr; return r.returncode
has = lambda: open(G + '/swlpad.version').read().strip() if os.path.exists(G + '/swlpad.version') else None; there = lambda: os.path.exists(G + '/swlpad/swlpad_update.exe'); mine = lambda: open(G + '/swlpad.ini').read().endswith('; mine\n')
try:
    for ps in ([True] if shell else []) + ([False] if os.name != 'nt' else []):
        n = 'install.ps1' if ps else 'get.sh'; pre, back, away = ('-Pre', '-Version ' + a, '-Remove') if ps else ('pre', 'version ' + a, 'remove'); shutil.rmtree(at + '/' + b, ignore_errors=True)
        if not os.path.exists(at + '/' + a): os.makedirs(at + '/' + a); z = shutil.copy(old, '%s/%s/swl-enhanced-%s.zip' % (at, a, a)); open('%s/%s/SHA256SUMS' % (at, a), 'w', newline='\n').write('%s  swl-enhanced-%s.zip\n' % (hashlib.sha256(open(z, 'rb').read()).hexdigest(), a))
        G = os.path.join(T, n, 'Secret World Legends'); shutil.copytree(made + '/game', G); [open('%s/%s_43.dll' % (G, n), 'w').write('stands in for Microsoft\'s') for n in ('d3dcompiler', 'd3dx11', 'd3dx9')]; before = state()
        ok(n + ': the older one, new', line(ps, pre) == 0 and has() == a and there() == updates and 'virus' not in out); open(G + '/swlpad.ini', 'a').write('; mine\n'); with_ = state(); ok('  again: nothing to do', line(ps, '') == 0 and 'Nothing to do' in out and state() == with_)
        ok('  out again', line(ps, away) == 0 and state() == before); ok('  by its number', line(ps, back) == 0 and has() == a); line(ps, pre); open(G + '/swlpad.ini', 'a').write('; mine\n')
        subprocess.run([sys.executable, '-I', here + '/again.py', new, b, at, 'new'], check=True); ok('  the short line brings the new one, with the program that updates, and keeps the settings', line(ps, '') == 0 and has() == b and there() and mine())
        os.makedirs(G + '/swlpad/updating/new'); open(G + '/swlpad/updating/plan', 'w').write('f1swlpad_core.dll\n'); ok('  back to the older one, over an update that was not finished', line(ps, back) == 0 and has() == a and mine() and not os.path.exists(G + '/swlpad/updating')); r = line(ps, away); now = state(); ok('  out again: nothing is left', r == 0 and now == before); [print('     ', 'exit', r, k, 'was' if k in before else 'new', 'is' if k in now else 'gone') for k in sorted(set(now) | set(before)) if now.get(k) != before.get(k)]
        line(ps, pre); ok('  the new one, and out again: nothing is left', has() == b and line(ps, away) == 0 and state() == before)
finally: S.kill()
print('FAILED' if bad else 'PASS the one line and an older version'); sys.exit(bad)
