# The same package under another number, for trying updates. usage: again.py <swl-enhanced-x.zip> <version> <folder of the server> [word]     The word is put at the end of the core, so that one can see which is installed. The part that PowerShell compiles differs in each, as between real versions
import hashlib, os, re, sys, zipfile
src, v, at = sys.argv[1:4]; word = (sys.argv[4] if len(sys.argv) > 4 else '').encode(); N = 'swl-enhanced-' + v; out = os.path.join(at, v); os.makedirs(out); z = zipfile.ZipFile(src); old = z.namelist()[0].split('/')[0]; f = {n[len(old) + 1:]: z.read(n) for n in z.namelist() if not n.endswith('/')}
f['VERSION'] = f['mod/swlpad.version'] = (v + '\n').encode(); f['mod/swlpad_core.dll'] += word; f['tools/addgame.cs'] += ('// %s\n' % v).encode(); f['SHA256SUMS'] = ''.join('%s  %s\n' % (hashlib.sha256(d).hexdigest(), n) for n, d in sorted(f.items()) if n != 'SHA256SUMS').encode()
with zipfile.ZipFile(os.path.join(out, N + '.zip'), 'w', zipfile.ZIP_DEFLATED) as o:
    for n, d in sorted(f.items()): o.writestr(N + '/' + n, d)
open(os.path.join(out, 'SHA256SUMS'), 'w', newline='\n').write('%s  %s.zip\n' % (hashlib.sha256(open(os.path.join(out, N + '.zip'), 'rb').read()).hexdigest(), N))
