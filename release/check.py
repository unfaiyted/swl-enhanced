# Refuses a package with anything in it that does not belong there, above all files of the game or of Microsoft. usage: check.py <unpacked package>
# The rule is a list of what may be there, not of what may not: a new kind of file has to be added here on purpose.
import sys, os, re, zlib, struct
MAY = r'''README\.txt|CHANGELOG\.md|VERSION|SHA256SUMS|install\.(sh|ps1)|remove\.ps1|WINDOWS-(install|remove|report)\.cmd|licences/(swlpad|lua|mingw-w64-runtime)\.txt
tools/(install|keys|where|addgame|directx)\.sh|tools/(addfonts|addicons|addmapicons|addmaps)\.py|tools/addgame\.cs
mod/(faultrep|swlpad_core|swlpad_launcher)\.dll|mod/swlpad_update\.exe|mod/swlpad\.(ini|version)|mod/ui/SwlPad/(SwlPadBar|SwlPadLogin|SwlPadSmall|SwlPadDesk|SwlPadMove)\.swf|mod/ui/SwlPad/(Modules|CharPrefs)\.xml|mod/addons/\w+/(addon\.dll|swlpad_shaders\.exe|\w+\.lua|(addon|options|cards)\.ini)'''.replace('\n', '|')
KINDS = {0: 'end', 1: 'frame', 9: 'background colour', 12: 'code', 39: 'empty clip that carries a class', 56: 'name of a class', 59: 'code of a class'}
bad = []
def swf(name, d):
    b = zlib.decompress(d[8:]) if d[:1] == b'C' else d[8:]; o = (5 + 4 * (b[0] >> 3) + 7) // 8 + 4; classes = 0
    while o < len(b):
        h, = struct.unpack_from('<H', b, o); o += 2; c, l = h >> 6, h & 63
        if l == 63: l, = struct.unpack_from('<I', b, o); o += 4
        x = b[o:o + l]; o += l
        if c not in KINDS: bad.append('%s: a part of kind %d, which our compiler never makes (font, picture, shape, sound ...)' % (name, c))
        if c == 39 and x[2:] != b'\1\0\0\0': bad.append('%s: a clip that is not empty' % name)
        if c == 56:
            for n in re.findall(rb'..([^\0]+)\0', x[2:], re.S):
                classes += 1
                if not re.fullmatch(rb'__Packages\.SwlPad\w+', n): bad.append('%s: the foreign class or clip %r' % (name, n))
    print('  %s: %d classes of ours, no fonts, pictures, shapes or sounds' % (name, classes))
def dll(name, d):
    if struct.unpack_from('<H', d, struct.unpack_from('<I', d, 60)[0] + 4)[0] != 0x14C: bad.append(name + ': not a 32-bit program')
    if 'SWL Enhanced'.encode('utf-16le') not in d: bad.append(name + ': does not say what it is (src/version.rc)')
    if name == 'mod/swlpad_update.exe' and d.count(b'\0Funcom\0') == 1: d = d.replace(b'\0Funcom\0', b'\0\0') # one word of ours: the folder of the player's settings, whose names a problem report must not have in it (src/report.h). A file of theirs says it in its description as well, in wide letters
    for word in (b'Microsoft Corporation', b'Funcom'):
        if word in d or word.decode().encode('utf-16le') in d: bad.append('%s: says %s' % (name, word.decode()))
root, names = sys.argv[1], []
for at, _, files in os.walk(root):
    for f in files:
        p = os.path.join(at, f); n = os.path.relpath(p, root).replace(os.sep, '/'); names.append(n); d = open(p, 'rb').read()
        if not re.fullmatch(MAY, n): bad.append(n + ': is not on the list')
        if re.search(r'(^|/)(addons/(stage|scenes|dev)/|tools/(stage|dev|shoot|ask\.sh)$|tours/|tools/looks/)', n): bad.append(n + ': a tool for developers')
        if b'only to look at, names may be in it' in d: bad.append(n + ': a picture of tools/dev, not made for others')
        if os.path.islink(p): bad.append(n + ': a link')
        if n.endswith('.swf'): swf(n, d)
        if n.endswith(('.dll', '.exe')): dll(n, d)
        if n.endswith('.cmd') and re.search(rb'(?<!\r)\n', d): bad.append(n + ': its lines must end as on Windows, or it runs wrong there')
        if n.endswith(('.cmd', '.ps1', '.cs')) and re.search(rb'[^\0-\x7f]', d): bad.append(n + ': only plain letters, Windows PowerShell 5.1 reads others wrong')
        if re.search(rb'-(ExecutionPolicy|ep|ex|exec)\s+\W?(Bypass|Unrestricted)|Set-ExecutionPolicy|PSExecutionPolicyPreference|Unblock-File', d.replace(b'\0', b''), re.I): bad.append(n + ': goes around the rule of Windows for scripts')
        if n.endswith('.cmd') and not re.search(rb'echo (irm \S+/install\.ps1 \^\| iex|\^& \(\[scriptblock\]::Create\(\(irm \S+/install\.ps1\)\)\) -\w+)\r\n', d): bad.append(n + ': does not show the line to paste')
        for h in {m for m in re.findall(rb'(?:/home/|/Users/|C:\\Users\\)[\w.-]+', d) if m != b'/home/runner'}: bad.append('%s: the folder of a person (%s)' % (n, h.decode()))
for n in ('install.sh', 'install.ps1', 'WINDOWS-install.cmd', 'WINDOWS-remove.cmd', 'WINDOWS-report.cmd', 'mod/faultrep.dll', 'mod/swlpad_core.dll', 'mod/swlpad_launcher.dll', 'mod/swlpad_update.exe', 'mod/ui/SwlPad/SwlPadBar.swf', 'mod/ui/SwlPad/SwlPadLogin.swf', 'mod/ui/SwlPad/SwlPadSmall.swf', 'mod/ui/SwlPad/SwlPadDesk.swf', 'mod/ui/SwlPad/SwlPadMove.swf', 'mod/swlpad.version', 'licences/lua.txt', 'licences/swlpad.txt'):
    if n not in names: bad.append(n + ' is missing')
version = open(os.path.join(root, 'VERSION')).read().strip()
if open(os.path.join(root, 'mod/swlpad.version')).read().strip() != version: bad.append('mod/swlpad.version is another version than VERSION')
for n in ('swlpad_core', 'swlpad_launcher'):
    if version.encode() not in open(os.path.join(root, 'mod/%s.dll' % n), 'rb').read(): bad.append(n + '.dll does not know its version')
print('  %d files' % len(names)); print('\n'.join('BAD ' + b for b in bad)); sys.exit(bool(bad))
