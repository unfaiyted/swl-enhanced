// Takes a source of the UI (ActionScript 2) apart: its class, its functions, its variables, each with its words but without comments and spacing.
// usage: node parts.mjs mark <work dir> [class ...]   writes a copy of all sources to <work dir>/src with a mark in every function, and the names of the marks to marks.json. Only for the tests: ui/build.sh compiles the sources themselves.
// A class may have 32 KB of code; for one that is too large with the marks, name it, and its shortest functions get none; name it again for fewer still. near.mjs then goes by the names in the sources
import fs from 'node:fs'; import path from 'node:path'; import crypto from 'node:crypto';
export const own = f => crypto.createHash('sha1').update(fs.readFileSync(f)).digest('hex').slice(0, 8); // a file by its content
export const blank = s => s.replace(/"(?:\\.|[^"\\\n])*"|'(?:\\.|[^'\\\n])*'|\/\/[^\n]*|\/\*[\s\S]*?\*\//g, m => m[0] === '/' ? m.replace(/[^\n]/g, ' ') : m); // without comments, everything else stays where it was
const hidden = s => s.replace(/"(?:\\.|[^"\\\n])*"|'(?:\\.|[^'\\\n])*'/g, m => m[0] + ' '.repeat(m.length - 2) + m[0]); // without the words in quotation marks
const tidy = s => s.replace(/"(?:\\.|[^"\\\n])*"|'(?:\\.|[^'\\\n])*'|\s+/g, m => /\s/.test(m[0]) ? ' ' : m).trim();
export const parts = text => {
  const s = blank(text), h = hidden(s), at = h.match(/\bclass\s+([\w.]+)([^{]*)\{/); if (!at) throw new Error('no class'); const out = { name: at[1].split('.').pop(), base: at[2].match(/extends\s+([\w.]+)/)?.[1].split('.').pop(), head: tidy(at[0]), list: [] };
  const close = i => { for (let d = 0; i < h.length; i++) { if (h[i] === '{') d++; else if (h[i] === '}' && !--d) return i; } throw new Error('a bracket is open in ' + out.name); };
  let i = at.index + at[0].length; const end = close(i - 1);
  while (i < end) { const from = i; let d = 0; const f = h.slice(i, end).match(/^\s*((?:static|private|public|override)\s+)*function\s+((?:get|set)\s+)?(\w+)/);
    if (f) { const open = h.indexOf('{', i); i = close(open) + 1; out.list.push({ name: (f[2] ? f[2].trim() + ' ' : '') + f[3], word: f[3], fn: true, open: open + 1, text: tidy(s.slice(from, i)) }); continue; }
    for (; i < end; i++) { if ('{[('.includes(h[i])) d++; else if ('}])'.includes(h[i])) d--; else if (h[i] === ';' && !d) break; } i++;
    const t = s.slice(from, Math.min(i, end)), v = hidden(t).match(/^\s*(?:(?:static|private|public)\s+)*var\s+(\w+)/); if (v) out.list.push({ name: 'var ' + v[1], word: v[1], set: /^[^=]*=/.test(hidden(t)), text: tidy(t) }); else if (/[^\s;]/.test(t)) throw new Error('not understood in ' + out.name + ': ' + t.trim().slice(0, 80)); }
  return out; };
export const files = d => fs.readdirSync(d, { withFileTypes: true }).flatMap(e => e.isDirectory() ? files(d + '/' + e.name) : e.name.endsWith('.as') ? [d + '/' + e.name] : []);
export const sources = () => [...fs.readdirSync('ui').filter(f => /^SwlPad.*\.as$/.test(f)).map(f => 'ui/' + f), ...files('test/ui')];
if (process.argv[2] === 'mark') { const [dir, ...less] = process.argv.slice(3), names = [];
  for (const f of sources()) { let s = fs.readFileSync(f, 'utf8'); const p = parts(s), add = []; const least = less.filter(c => c === p.name).length * 120; for (const x of p.list) if (x.fn && x.text.length > least) { add.push([x.open, `E_.f${names.length}=true;`]); names.push(p.name + '.' + x.name); }
    for (const [i, t] of add.reverse()) s = s.slice(0, i) + t + s.slice(i); const to = path.join(dir, 'src', f.replace(/^ui\/|^test\/ui\//, '')); fs.mkdirSync(path.dirname(to), { recursive: true }); fs.writeFileSync(to, s); }
  fs.writeFileSync(path.join(dir, 'src/E_.as'), 'class E_ {\n' + names.map((n, i) => `static var f${i}:Boolean;`).join('\n') + '\n}\n');
  fs.writeFileSync(path.join(dir, 'marks.json'), JSON.stringify(names)); }
