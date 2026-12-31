"""tools/report with zips from strangers: damaged ones, bombs, names that lead elsewhere, characters that steer a terminal. usage: reporttool.py <a good report>"""
import io, os, random, subprocess, sys, tempfile, zipfile
tool = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'tools/report'); bad = 0; good = open(sys.argv[1], 'rb').read()
def ck(what, ok):
    global bad; print(('ok   ' if ok else 'FAIL ') + what); bad |= not ok
with tempfile.TemporaryDirectory() as d:
    def run(data):
        p = os.path.join(d, 'x.zip'); open(p, 'wb').write(data); r = subprocess.run([sys.executable, '-I', tool, p], capture_output=True, timeout=60, cwd=d); return r.returncode, r.stdout.decode('ascii', 'replace'), r.stderr.decode()
    def made(files):
        b = io.BytesIO()
        with zipfile.ZipFile(b, 'w', zipfile.ZIP_DEFLATED) as z: [z.writestr(n, t) for n, t in files]
        return b.getvalue()
    r = run(good); ck('a good one', r[0] == 0 and 'HOW IT ended' in r[1] and not r[2]); random.seed(4); fell = 0
    for k in range(60):
        b = bytearray(good); [b.__setitem__(random.randrange(len(b)), random.randrange(256)) for _ in range(20)]; b = b[:random.randrange(len(b))] if k % 3 == 0 else b; r = run(bytes(b)); fell += bool(r[2]) or r[0] not in (0, 1)
    ck('sixty damaged ones: said, never fallen over', fell == 0)
    r = run(made([('report.txt', 'made: \x1b]0;owned\x07\x1b[2J now\nversion: \u202e1\n'), ('../../out.txt', 'x'), ('/etc/out.txt', 'x'), ('logs/../../o.log', 'x'), ('run.exe', 'MZ')])); ck('nothing steers the terminal', '\x1b' not in r[1] and '\x07' not in r[1] and r[0] == 0 and not r[2])
    ck('other names are listed and not read', 'NOT OF A REPORT OF OURS' in r[1] and 'run.exe' in r[1]); ck('nothing is written', os.listdir(d) == ['x.zip'])
    r = run(made([('report.txt', 'made: now'), ('logs/0.log', b'\0' * (200 << 20))])); ck('a bomb is refused', r[0] == 1 and 'larger' in r[1]); r = run(made([('logs/%d.log' % i, 'x') for i in range(500)])); ck('too many files are refused', r[0] == 1)
    ck('no zip at all, and an empty one', run(b'hello')[0] == 1 and run(made([]))[0] == 1)
print('FAIL' if bad else 'PASS tools/report'); sys.exit(bad)
