"""A problem report or an install.ps1 -Logs zip, read for tools/report and tools/diagnose: the old forms and the new one under the same names (docs/report.md).
The zip comes from strangers. It is read in memory, with limits; nothing is unpacked, run or opened, only files with names of ours are looked at, and every line loses its control characters here, once, before anything else sees it."""
import os, re, sys, zipfile
ROOT = os.path.dirname(os.path.dirname(os.path.realpath(__file__))); sys.path[:0] = [os.path.join(ROOT, 'tools')]; import swlbox as B
MOST_FILES, MOST_ONE, MOST_ALL, MOST_ZIP, MOST_LINE, MOST_LINES = 96, 8 << 20, 32 << 20, 24 << 20, 400, 200000
NAME = re.compile(r'(?:[A-Za-z0-9._-]{1,80}/)?((?:logs|crash|perf|settings)/[A-Za-z0-9_-]{1,40}\.(?:log|txt|csv|ini)|boxes/(?:launcher-)?\d\.box|(?:report|timeline|launcher|files|client(?:-\d)?)\.txt)')
OLD = [(r'swlpad-report\.txt', 'report.txt'), (r'swlpad\.log', 'logs/0.log'), (r'before-(\d)\.log', r'logs/\1.log'), (r'crash-(\d)\.txt', r'crash/\1.txt'), (r'end-(\d)\.box', r'boxes/\1.box'), (r'launcher-end-(\d)\.box', r'boxes/launcher-\1.box'), (r'swlpad_launcher\.log', 'logs/launcher-0.log'), (r'launcher-before-(\d)\.log', r'logs/launcher-\1.log'), (r'update\.log', 'logs/update.log'),
       (r'game-ui-0\.txt', 'client.txt'), (r'game-ui-(\d)\.txt', r'client-\1.txt'), (r'game-errors\.txt', 'client-errors.txt'), (r'launcher-funcom\.txt', 'launcher.txt'), (r'settings\.txt', 'settings/swlpad.ini'), (r'files\.txt', 'files.txt'), (r'(screen|windows-errors|not-there)\.txt', r'\1.txt')]  # -Logs until 0.1.0-pre.11, without a folder

def plain(s, most=MOST_LINE):  # no control characters: a line could otherwise steer the terminal
    s = ''.join(c if ' ' <= c <= '~' else ' ' if c == '\t' else '?' for c in s); return s if len(s) <= most else s[:most] + ' ...'
def phrases():  # src/phrases.h: what stands for somebody else's line
    s = open(os.path.join(ROOT, 'src/phrases.h'), encoding='utf-8').read(); out = {}
    for name, body in re.findall(r'static const Phrase (\w+)\[\] = \{[^\n]*\n(.*?)\{0, 0, false\}', s, re.S): out[name] = [(a, b, c == 'true') for a, b, c in re.findall(r'\{"([^"]*)", "([^"]*)", (true|false)\}', body)]
    return out
PHRASES = phrases()
def phrase(line, kind):  # an old zip has the lines as they were
    m = re.match(r'\[\d{4}-\d\d-\d\d (\d\d:\d\d:\d\d)(Z?)[^\]]{0,20}\] \[ID:\d+\] ', line)
    if not m: return ''
    t = line[m.end():]; u = re.match(r'(?:ERROR|IMPORTANT|WARNING|FATAL|INFO): [\w.]{1,40} - ' if kind == 'CLIENT' else r'\[\w{1,30}\] (?:: )?', t)
    if not u: return ''
    for has, says, number in PHRASES[kind]:
        if t[u.end():].startswith(has): n = re.match(r'\d{1,9}', t[u.end() + len(has):]); return '%s%s %s: %s%s' % (m[1], m[2], 'net' if kind == 'CLIENT' else 'launcher', says, ' ' + (n[0] if n else 'not known') if number else '')
    return ''

class Report:
    def __init__(self, files, boxes, odd, kind): self.files, self.boxes, self.odd, self.kind = files, boxes, odd, kind
    def lines(self, name): return self.files.get(name, [])
    def text(self, name): return '\n'.join(self.lines(name))
def load(path):  # raises ValueError and whatever zipfile raises for a damaged one
    if os.path.getsize(path) > MOST_ZIP: raise ValueError('the zip is larger than any report of ours')
    files, boxes, odd, total = {}, {}, [], 0
    with zipfile.ZipFile(path) as z:
        if len(z.infolist()) > MOST_FILES: raise ValueError('more files than any report of ours has')
        names = [i.filename for i in z.infolist()]; old = any(re.fullmatch(r'(?:[A-Za-z0-9._-]{1,80}/)?(?:swlpad-report|files|not-there)\.txt', n) for n in names) and not any(re.fullmatch(r'(?:[A-Za-z0-9._-]{1,80}/)?report\.txt', n) for n in names)
        for i in z.infolist():
            if i.is_dir(): continue
            n = None
            if old:
                last = i.filename.rsplit('/', 1); base = last[-1] if len(last) == 1 or re.fullmatch(r'[A-Za-z0-9._-]{1,80}', last[0]) else ''
                for a, b in OLD:
                    if re.fullmatch(a, base): n = re.sub('^' + a + '$', b, base); break
            else: m = NAME.fullmatch(i.filename); n = m and m[1]
            if not n or n in files or n in boxes or i.flag_bits & 1 or i.compress_type not in (zipfile.ZIP_STORED, zipfile.ZIP_DEFLATED): odd.append(plain(i.filename, 80)); continue
            with z.open(i) as f: data = f.read(min(MOST_ONE, MOST_ALL - total) + 1)  # what is really there counts, not what the zip says about it
            total += len(data)
            if len(data) > MOST_ONE or total > MOST_ALL: raise ValueError('it grows larger than any report of ours')
            if n.endswith('.box'):
                b = B.read(data)
                if b: boxes[n[6:-4]] = b
                else: odd.append(n + ' (damaged)')
                continue
            l = data.decode('utf-8-sig', 'replace').splitlines()
            if n.startswith('perf/') and len(l) > 20000: l = l[:10000] + l[-10000:]  # a table of Perf can have hundreds of thousands of rows
            if len(l) > MOST_LINES: raise ValueError('it has more lines than any report of ours')
            files[n] = [plain(x, 4000 if n.startswith('crash/') else MOST_LINE) for x in l]  # the way through a stack is long
    if old:
        net = [p for p in (phrase(x, 'CLIENT') for x in files.get('client.txt', []) + (files.get('client-errors.txt', []) if not any(phrase(x, 'CLIENT') for x in files.get('client.txt', [])) else [])) if p]
        files['client.txt'] = [x for x in files.get('client.txt', []) if not phrase(x, 'CLIENT')] + net; files['launcher.txt'] = [p for p in (phrase(x, 'LAUNCHER') for x in files.get('launcher.txt', [])) if p]
    return Report(files, boxes, odd, 'an old -Logs zip' if old else 'a report')
