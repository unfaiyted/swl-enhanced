# The program that updates (src/update.cpp, built so that it can ask only this computer) against a server that stands in for GitHub, from the launcher's click to the launcher opened again, and above all what happens when it goes wrong: after each of that everything must be as before.
# With OLD=<zip of an older version> only one thing: that version is installed, the update to the new one is ended after each step, and each time a stand-in for the game is started with the old and new files mixed.
# usage: update.py <swl-enhanced-x.zip> <build/release-test, as linux.sh left it> <folder with update_standin.exe and fakeprogram.exe> <empty folder> [wine]       on Linux started by update.sh
import hashlib, os, shutil, subprocess, sys, time, zipfile
zipf, made, tools, T = map(os.path.abspath, sys.argv[1:5]); wine = sys.argv[5:6]; here = os.path.dirname(os.path.abspath(__file__)); at = T + '/at'; os.makedirs(at); G = os.path.join(T, 'Secret World [Legends] \u00fc'); bad = turn = 0; OLD = os.environ.get('OLD'); old = b'' if OLD else b'old'
sys.stdout.reconfigure(errors='replace')
def ok(name, good, more=''):
    global bad
    print('%s %s' % ('ok  ' if good else 'FAIL', name), flush=True)
    if not good: bad += 1; print('     ', more, '\n      ' + '\n      '.join(l for l in log().split('\n') if l and l[0] != ' '), flush=True)
p = lambda n: os.path.join(G, *n.split('/')); read = lambda n: open(p(n), 'rb').read() if os.path.exists(p(n)) else None
def write(n, d): os.makedirs(os.path.dirname(p(n)), exist_ok=True); open(p(n), 'wb').write(d)
log = lambda: (read('swlpad/update.log') or b'').decode('utf-8', 'replace').replace('\r', '')
OURS = 'swlpad/update.log', 'swlpad/swlpad_update.old', 'said.txt'
def state(): return {os.path.relpath(os.path.join(d, f), G).replace(os.sep, '/'): hashlib.sha256(open(os.path.join(d, f), 'rb').read()).hexdigest() for d, _, n in os.walk(G) for f in n if os.path.relpath(os.path.join(d, f), G).replace(os.sep, '/') not in OURS and not f.startswith('update-')}
def differ(a, b): return ', '.join(sorted(k for k in set(a) | set(b) if a.get(k) != b.get(k))[:8])
def publish(v, word): shutil.rmtree(os.path.join(at, v), ignore_errors=True); subprocess.run([sys.executable, '-I', here + '/again.py', zipf, v, at, word], check=True)
server = subprocess.Popen([sys.executable, '-I', here + '/server.py', at, T + '/log'])
while not os.path.exists(T + '/log') or not open(T + '/log').read().strip(): time.sleep(.1)
PORT = open(T + '/log').readline().strip()
def start(exe, **env): return subprocess.Popen(wine + [exe if exe[1:2] == ':' else p(exe)], cwd=G, env=dict(os.environ, FAKE_NEWS=env.pop('port', PORT), **env), stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
def alone(exe='swlpad/swlpad_update.exe', **env): # the program by itself, as if its button was clicked
    if os.path.exists(p('swlpad/update.log')): os.remove(p('swlpad/update.log'))
    return start(exe, FAKE_GO='1', **env).wait(60)
def launcher(**env): # started by the stand-in for the launcher
    for n in 'said.txt', 'swlpad/update.log':
        if os.path.exists(p(n)): os.remove(p(n))
    x = start('ClientPatcher.exe', **env); t = time.time()
    while time.time() - t < 90 and 'end\n' not in log(): time.sleep(.1)
    x.wait(30); time.sleep(.5); return (read('said.txt') or b'').decode().split()
def fresh(): # version 0.0.1 with settings of the player's, and the program that can only ask here. Each time in a new folder: something of the last one may still run
    global G, turn
    shutil.rmtree(os.path.dirname(G), ignore_errors=True) if turn else None; turn += 1; G = os.path.join(T, str(turn), 'Secret World [Legends] \u00fc'); shutil.copytree(made + '/game', G); z = zipfile.ZipFile(OLD or zipf); top = z.namelist()[0].split('/')[0] + '/mod/'
    for n in z.namelist():
        m = n[len(top):]
        if not n.startswith(top) or n.endswith('/'): continue
        if m.startswith('ui/SwlPad/'): write('Data/Gui/Custom/Flash/SwlPad/' + m[10:], (b'' if OLD else b'old ') + z.read(n))
        elif m.startswith('addons/'):
            if not m.endswith('.exe'): write('swlpad/' + m, z.read(n) + (b'\n; mine\n' if m.endswith('addon.ini') else old))
        elif m not in ('swlpad_update.exe', 'swlpad.version'): write(m, z.read(n) + (b'\n; mine\n' if m == 'swlpad.ini' else old))
    write('swlpad.version', b'0.0.1\n'); write('Data/Gui/Custom/Flash/SwlPad/maps/stamp', b'old'); write('Data/Gui/Custom/Flash/SwlPad/maps/gone.swf', b'old'); program(); shutil.copy(tools + '/fakeprogram.exe', p('ClientPatcher.exe')); shutil.copy(tools + '/fakeprogram.exe', p('ClientPatcher2.exe')); shutil.copy(tools + '/fakeprogram.exe', p('SecretWorldLegendsDX11.exe'))
def program(): shutil.copy(tools + '/update_standin.exe', p('swlpad/swlpad_update.exe'))
def installed(v, word):
    z = zipfile.ZipFile('%s/%s/swl-enhanced-%s.zip' % (at, v, v)); g = lambda n: z.read('swl-enhanced-%s/mod/%s' % (v, n)); s = subprocess.run([sys.executable, '-I', here + '/same.py', made + '/ui', p('Data/Gui/Custom/Flash/SwlPad')], capture_output=True, text=True)
    r = [n for n in ('swlpad_core.dll', 'swlpad_launcher.dll', 'faultrep.dll', 'swlpad.version', 'addons/perf/addon.dll') if g(n) != read(('swlpad/' if '/' in n else '') + n)]
    if g('swlpad_update.exe') != read('swlpad/swlpad_update.exe'): r.append('the program itself')
    if not read('swlpad_core.dll').endswith(word.encode()): r.append('the word')
    if not read('swlpad.ini').endswith(b'; mine\n') or not read('swlpad/addons/perf/addon.ini').endswith(b'; mine\n'): r.append('settings')
    if open(made + '/Hotkeys.xml', 'rb').read() != read('Data/Gui/Custom/Hotkeys.xml'): r.append('keys')
    if os.path.exists(p('swlpad/updating')): r.append('something is left over')
    return ', '.join(r + ([s.stdout] if s.returncode else []))
def unchanged(name, says, run=alone, **env):
    fresh(); a = state(); r = run(**env); b = state(); ok(name, a == b and says in log(), '%s | %s | wants: %s' % (differ(a, b), r, says)); return r

def game(): # the stand-in for the game, with what lies in the folder now
    for n in 'swlpad.log', 'out.txt':
        if os.path.exists(p(n)): os.remove(p(n))
    shutil.copy(tools + '/fakegame.exe', p('SecretWorldLegendsDX11.exe'))
    if wine: [shutil.copy(tools + '/' + d, p(d)) for d in ('d3d11.dll', 'dxgi.dll')]
    try: code = subprocess.run(wine + [p('SecretWorldLegendsDX11.exe')], cwd=G, env=dict(os.environ, FAKE_MS='4000', WINEDLLOVERRIDES='d3d11,dxgi=n;mscoree,mshtml='), stdout=open(p('out.txt'), 'wb'), stderr=subprocess.DEVNULL, timeout=60).returncode
    except subprocess.TimeoutExpired: code = 'did not end'
    return code, (read('swlpad.log') or b'').decode('utf-8', 'replace').replace('\r', ''), (read('out.txt') or b'').decode('utf-8', 'replace')
def mixed():
    publish('0.0.2', 'two'); kinds = {}; k = 0
    while k < 200:
        fresh(); alone(FAKE_STOP_AT=str(k)); done = 'end\n' in log(); code, l, o = game(); frames = [x for x in o.split('\n') if x.startswith('frames ')]
        good = code == 0 and frames and 'core: started' in l and 'reported a crash' not in l; refused = sorted({x.split(' ', 1)[1] for x in l.split('\n') if 'another version' in x or 'cannot load' in x or 'refused' in x})
        ok('%s: the game runs to its end with our core (%s)' % ('all of the new one' if done else 'ended after step %d' % k, (', '.join(refused) or 'every addon is taken') + '; ' + str(frames[:1])), good, [code, l[-1500:]]); k += 1
        if done: break
    ok('that were all steps', done and k > 20)

try:
    if OLD: mixed(); raise SystemExit
    unchanged('nothing is published: says so', 'There is no finished version yet'); publish('0.0.1', 'one'); unchanged('the newest is there already', 'You have the newest version, 0.0.1.'); publish('0.0.3-pre.1', 'test'); unchanged('a test version is not offered to who did not ask', 'You have the newest version'); publish('0.0.2', 'two')
    fresh(); said = launcher(); w = installed('0.0.2', 'two'); ok('from the launcher: installed as the other installers do it, settings kept', not w, w); ok('the launcher closed by itself and was opened again, once', said == ['ready', 'closed', 'opened'] and 'the launcher is open again' in log(), said)
    asked = [l for l in open(T + '/log').read().split('\n')[1:-1] if not l.startswith('/ | ')]; # '/' is nothing of ours: other programs on a computer look at every port that opens
    ok('nothing is sent about anybody', len(asked) >= 3 and all(l.split(' | ')[1:] in (['swl-enhanced', ''], ['swl-enhanced']) for l in asked[-5:]), asked[-5:])
    fresh(); said = launcher(FAKE_OPEN='gone', FAKE_LAUNCHER='slow'); w = installed('0.0.2', 'two'); ok('the launcher does not stay open: says that the update worked, and does not try again', not w and said == ['ready', 'closed', 'opened'] and 'Updated to version 0.0.2.' in log() and 'from Steam as always' in log(), [w, said])
    fresh(); write('swlpad.ini', b'[Settings]\nTestVersions=1\n; mine\n'); alone(); w = installed('0.0.3-pre.1', 'test'); ok('with TestVersions=1 the test version; started by itself, it opens no launcher', not w and not os.path.exists(p('said.txt')), w)
    unchanged('no network', 'GitHub could not be reached', port='9')
    r = unchanged('no network, from the launcher: it stays open', 'GitHub could not be reached', launcher, port='9'); ok('  and is not told to close', r == ['unready'], r); ok('  the line is offered', 'the line is offered' in log())
    for word, name, says in ('busy', 'GitHub answers no more', 'Try again in an hour'), ('cut', 'the download breaks off', 'broke off'), ('elsewhere', 'sent on to a stranger', 'an address it does not know'), ('ill', 'GitHub is ill', 'its answer: 503'): open(at + '/' + word, 'w').close(); unchanged(name, says); os.remove(at + '/' + word)
    sums = at + '/0.0.2/SHA256SUMS'; keep = open(sums).read(); open(sums, 'w').write('0' * 64 + keep[64:]); unchanged('a wrong checksum', 'its checksum is wrong'); open(sums, 'w').write('nothing'); unchanged('no checksum', 'its checksum is wrong'); open(sums, 'w').write(keep + '0' * 64 + keep[64:]); unchanged('two checksums for one file', 'its checksum is wrong'); open(sums, 'w').write('0' * 64 + '  other.zip\r\n' + keep.strip() + '\r\n'); fresh(); alone(); w = installed('0.0.2', 'two'); ok('the right checksum among others', not w, w)
    f = at + '/0.0.2/swl-enhanced-0.0.2.zip'; good = open(f, 'rb').read()
    for name in 'swl-enhanced-0.0.2/../../../out.txt', '/out.txt', 'swl-enhanced-0.0.2/mod/ui/SwlPad/a:b':
        with zipfile.ZipFile(f, 'a') as z: z.writestr(name, 'x')
        open(sums, 'w').write(hashlib.sha256(open(f, 'rb').read()).hexdigest() + keep[64:]); unchanged('a name that leads out of the folder: ' + name, 'refused'); open(f, 'wb').write(good)
    open(sums, 'w').write(keep); fresh(); a = state(); os.remove(p('faultrep.dll')); write('faultrep.dll', b'another mod'); a = state(); alone(); ok('a loader of another mod', state() == a and 'of another mod' in log())
    unchanged('the game is started meanwhile', 'The game is running', launcher, FAKE_LAUNCHER='game'); time.sleep(4); unchanged('a file is in use', 'swlpad_core.dll. Close everything', launcher, FAKE_LAUNCHER='holds'); time.sleep(5)
    room, n = 1000, 0
    while True: # the disk is full after so many bytes
        fresh(); a = state(); alone(FAKE_ROOM=str(room)); b = state()
        if 'is installed' in log(): break
        n += 1; room = room * 3 // 2
        if a != b or 'is the disk full?' not in log(): ok('the disk is full after %d bytes' % room, False, differ(a, b)); break
    ok('the disk is full, at %d different moments' % n, n > 5)
    fresh(); a = state(); d = p('swlpad/addons/perf'); keepm = os.stat(d).st_mode
    if wine: os.chmod(d, 0o555); alone(); os.chmod(d, keepm); b = state(); ok('one folder cannot be written, noticed only while changing: all is put back', a == b and 'everything is as it was' in log() and 'could not be written' in log(), differ(a, b))
    fresh(); os.remove(p('swlpad/addons/perf/addon.dll')); a = state(); alone(); full = state(); k = 0; torn = []; notback = []
    while k < 200: # ended in the middle, after each single step
        fresh(); os.remove(p('swlpad/addons/perf/addon.dll')); code = alone(FAKE_STOP_AT=str(k))
        if 'end\n' in log(): break
        b = state(); m = [x for x in a if b.get(x) not in (a[x], full.get(x)) and '/maps/' not in x]; torn += ['%d: %s' % (k, x) for x in m]; program(); alone(port='9'); c = state(); k += 1
        if a != c or 'What you had is back' not in log(): notback.append('%d: %s' % (k - 1, differ(a, c)))
    ok('stopped after each of %d steps: no file is missing or half written' % k, k > 20 and not torn, torn[:5]); ok('  and the next start puts everything back first, also without a network', not notback, notback[:5])
    fresh(); alone(FAKE_STOP_AT='12'); program(); said = launcher(); w = installed('0.0.2', 'two'); ok('  or does it to the end', not w and said == ['ready', 'closed', 'opened'], [w, said])
    def torn(k): fresh(); a = state(); alone(FAKE_STOP_AT=str(k)); program(); return open(p('swlpad/updating/plan'), newline='').read(), a # ended after step k: its notes, and what was there before
    for name, spoil in ('cut off', lambda s: s[:len(s) // 2]), ('full of zeros', lambda s: chr(0) * len(s)), ('empty', lambda s: ''):
        s, a = torn(12); write('swlpad/updating/plan', spoil(s).encode()); alone(port='9'); ok('its notes are %s, and there is no network: says that it is still not finished' % name, 'is still not finished' in log() and 'Nothing was changed' not in log() and os.path.exists(p('swlpad/updating/plan')))
        program(); alone(); w = installed('0.0.2', 'two'); ok('  then all is installed anew', not w and 'cannot be put back whole' in log(), w)
    s, a = torn(12); i, name = next((i, x[2:]) for i, x in enumerate(x for x in s.split('\n') if x[:1] == 'f') if x[1] == '1'); os.remove(p('swlpad/updating/old/%d' % i)); os.remove(p(name)); alone(); w = installed('0.0.2', 'two'); ok('a file and its copy are both gone: all is installed anew, and it does not fail for ever', not w and 'cannot be put back whole' in log(), [name, w])
    if wine: # a file that cannot be put back just now
        s, a = torn(20); f = next(x[2:] for x in s.split('\n') if x.startswith('f1Data/Gui/Custom/Flash/SwlPad/')); d = os.path.dirname(p(f)); os.chmod(d, 0o555); alone(); os.chmod(d, 0o755); ok('something cannot be put back just now: says so, and not that nothing was changed', 'Not everything could be put back' in log() and 'Nothing was changed' not in log() and os.path.exists(p('swlpad/updating/plan'))); program(); alone(port='9'); ok('  the next start does it', state() == a and 'What you had is back' in log(), differ(state(), a))
    fresh(); up = p('swlpad/SWLPAD_UPDATE.EXE'); alone('Z:' + up.replace('/', '\\') if wine else up); w = installed('0.0.2', 'two'); ok('started with other capitals it still replaces itself', not w, w)
    fresh(); open(at + '/sleep', 'w').write('4'); x = start('swlpad/swlpad_update.exe', FAKE_GO='1'); t = time.time()
    while 'Asking GitHub' not in log() and time.time() - t < 30: time.sleep(.1)
    y = start('swlpad/swlpad_update.exe', FAKE_GO='1').wait(30); os.remove(at + '/sleep'); x.wait(60); w = installed('0.0.2', 'two'); ok('two at once: the second ends at once, the first does its work', y == 5 and not w, [y, w])
    fresh(); link = os.path.join(os.path.dirname(G), 'link'); subprocess.run(['cmd', '/c', 'mklink', '/J', link, G], check=True, stdout=subprocess.DEVNULL) if os.name == 'nt' else os.symlink(G, link)
    x = start(('Z:' + link.replace('/', '\\') if wine else link) + '\\ClientPatcher.exe', FAKE_SECOND='1', FAKE_OPEN='stays'); t = time.time()
    while not os.path.exists(p('said.txt')) and time.time() - t < 30: time.sleep(.1)
    alone(); x.wait(30); w = installed('0.0.2', 'two'); ok('a launcher opened by another name of the folder counts as well', not w and 'Please close the launcher' in log(), w); os.rmdir(link) if os.name == 'nt' else os.remove(link)
    def itself(name, says, code, same=True, loader=False, how='auto', **env): # "Update automatically"
        if env.pop('keep', 0): program() # never the real one, which would ask GitHub
        else: fresh()
        if not loader: write('faultrep.dll', zipfile.ZipFile(zipf).read(next(n for n in zipfile.ZipFile(zipf).namelist() if n.endswith('/mod/faultrep.dll'))))
        a = state(); said = launcher(FAKE_LAUNCHER=how, **env); b = state(); w = '' if same else installed('0.0.2', 'two'); ok('by itself: ' + name, (a == b if same else not w) and says in log() and said == code and 'the line is offered' not in log(), [differ(a, b) if same else w, said, says])
    itself('installed while the launcher stays open', 'Updated to version 0.0.2.', ['ready', 'code0'], same=False); itself('there is nothing newer any more', 'You have the newest version', ['code9'], keep=1)
    itself('a new loader: left to the button', 'installs it.', ['code8'], loader=True); itself('the launcher is closed first', 'closed before the update was ready', ['ready'], how='auto-quits'); itself('the game is started first', 'The game is running', ['ready', 'game', 'code6'], how='auto-game'); time.sleep(4)
    itself('no network', 'GitHub could not be reached', ['code6'], port='9'); open(sums, 'w').write('0' * 64 + keep[64:]); itself('a wrong checksum', 'its checksum is wrong', ['code7']); open(sums, 'w').write(keep)
    s, a = torn(12); itself('an update that was stopped half way is left alone', 'That needs a click', ['code6'], keep=1, loader=True)
except SystemExit: pass
finally: server.kill()
print('PASS the program that updates' if not bad else 'FAILED: %d' % bad); sys.exit(bool(bad))
