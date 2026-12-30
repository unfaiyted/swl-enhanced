// Which tests a change can have touched, for test/all.sh --near. From the changed files, and for the UI from what each scene really entered (uses.txt, measured by test/ui.sh through parts.mjs).
// usage: node near.mjs pick <commit>   one line "ui <scene>" or "wine <test>" for each test; why goes to stderr
//        node near.mjs write           what the scenes have entered since (build/uses) goes into uses.txt
// uses.txt: "scenes <name:content of its file> ..."; "reads <file> <scenes>" for a file a scene looks into itself; "<class> <scenes> <functions>". <scenes> is a number in hexadecimal, a bit for each scene in the order of the first line.
// "+" before it: every scene enters the function when it starts, so that says nothing; the scenes given enter it only later or in a start of their own. What is not in the file was not measured.
import fs from 'node:fs'; import { execFileSync } from 'node:child_process'; import { parts, own, sources } from './parts.mjs';
const FILE = 'test/ui/uses.txt', DIR = 'build/uses/', SCENES = fs.readdirSync('test/ui/scenes').filter(f => f.endsWith('.mjs')).map(f => f.slice(0, -4)).sort(), file = s => `test/ui/scenes/${s}.mjs`, has = (o, k) => o.get(k) ?? o.set(k, new Set()).get(k);
const load = () => { // seen: scene > content of its file when it was measured; fn: "class.function" > scenes; first: functions of every start; reads: file > scenes
  const u = { seen: new Map(), fn: new Map(), first: new Set(), reads: new Map() }; let all = [];
  if (fs.existsSync(FILE)) for (const l of fs.readFileSync(FILE, 'utf8').split('\n')) { const w = l.split(' '), of = x => { const n = BigInt('0x' + x.replace('+', '')); return all.filter((s, i) => n >> BigInt(i) & 1n); };
    if (w[0] === 'scenes') { all = w.slice(1).map(x => x.split(':')[0]); for (const x of w.slice(1)) u.seen.set(...x.split(':')); } else if (w[0] === 'reads') for (const s of of(w[2])) has(u.reads, w[1]).add(s);
    else if (w.length > 2) for (const f of w.slice(2)) { const k = w[0] + '.' + f.replace('_', ' '); for (const s of of(w[1])) has(u.fn, k).add(s); has(u.fn, k); if (w[1][0] === '+') u.first.add(k); } }
  return u; };
const fresh = (u, add) => { // what was measured here since. add: beside what is known; otherwise instead of it
  const L = SCENES.filter(s => fs.existsSync(DIR + s + '.json')).map(s => JSON.parse(fs.readFileSync(DIR + s + '.json', 'utf8'))), core = L.find(m => m.scene === 'core'); if (core) { if (!add) u.first.clear(); for (const f of core.start) { u.first.add(f); has(u.fn, f); } }
  for (const m of L) { if (!add) for (const o of [u.fn, u.reads]) for (const s of o.values()) s.delete(m.scene); u.seen.set(m.scene, m.file); for (const f of [...m.enters, ...m.start.filter(f => !u.first.has(f))]) has(u.fn, f).add(m.scene); for (const f of m.reads) has(u.reads, f).add(m.scene); } return u; };
const RUN = process.argv[2];
if (RUN === 'write') {
  if (fs.existsSync(DIR + 'core.json') && JSON.parse(fs.readFileSync(DIR + 'core.json', 'utf8')).start.length < 100) { console.error('the marks do not work: ' + FILE + ' stays as it is'); process.exit(1); }
  const u = fresh(load(), false), all = SCENES.filter(s => u.seen.has(s)), hex = S => all.reduce((n, s, i) => S.has(s) ? n | 1n << BigInt(i) : n, 0n).toString(16), rows = new Map(), there = new Set(), marked = new Set(fs.existsSync('build/uitest/marks.json') ? JSON.parse(fs.readFileSync('build/uitest/marks.json', 'utf8')) : []);
  for (const f of sources()) { const p = parts(fs.readFileSync(f, 'utf8')); for (const x of p.list) if (x.fn) there.add(p.name + '.' + x.name); }
  for (const k of [...new Set([...u.fn.keys(), ...marked])].filter(k => there.has(k)).sort()) { const [c, f] = [k.slice(0, k.indexOf('.')), k.slice(k.indexOf('.') + 1)], id = c + ' ' + (u.first.has(k) ? '+' : '') + hex(u.fn.get(k) ?? new Set()); rows.set(id, [...(rows.get(id) || []), f.replace(' ', '_')]); }
  const text = ['scenes ' + all.map(s => s + ':' + u.seen.get(s)).join(' '), ...[...u.reads].filter(([f, S]) => S.size && fs.existsSync(f)).sort(([a], [b]) => a < b ? -1 : 1).map(([f, S]) => `reads ${f} ${hex(S)}`), ...[...rows].map(([k, f]) => k + ' ' + f.join(' '))].join('\n') + '\n';
  if (!fs.existsSync(FILE) || fs.readFileSync(FILE, 'utf8') !== text) { fs.writeFileSync(FILE, text); console.log(`${FILE} is new: commit it`); } fs.rmSync(DIR, { recursive: true, force: true }); process.exit(0); }
if (RUN !== 'pick') { console.error('usage: node near.mjs pick <commit> | write'); process.exit(1); }

const base = process.argv[3], git = (...a) => execFileSync('git', a, { encoding: 'utf8', maxBuffer: 1 << 28 }), old = f => { try { return execFileSync('git', ['show', base + ':' + f], { encoding: 'utf8', maxBuffer: 1 << 28, stdio: ['ignore', 'pipe', 'ignore'] }); } catch { return null; } }, now = f => fs.existsSync(f) ? fs.readFileSync(f, 'utf8') : null;
const u = fresh(load(), true), picks = new Map(), pick = (S, why) => { for (const s of S) if (SCENES.includes(s)) has(picks, s).add(why); }, every = why => pick(SCENES, why);
const changed = git('diff', '--no-renames', '--name-only', base, 'HEAD').split('\n').filter(f => f && !f.endsWith('.md') && f !== FILE);
// Every function and variable there is now, by class, to find out who mentions what was never measured.
const classes = new Map(); for (const f of sources()) { const p = parts(now(f)); classes.set(p.name, p); } const kin = (a, b) => { for (let c = a, n = 0; c && n < 9; c = classes.get(c)?.base, n++) if (c === b) return true; return false; };
const MOST = SCENES.length * 2 / 3, SHARED = 16, known = new Map(); // The scenes that do something of their own with a class: enter a function of it that neither every start nor most scenes enter. Nobody, or a class that so many others speak of: all scenes
const shared = c => { let n = 0; for (const [d, p] of classes) if (d !== c && p.list.some(x => new RegExp(`\\b${c}\\b`).test(x.text))) n++; return n >= SHARED; };
const users = c => { if (known.has(c)) return known.get(c); const S = new Set(); if (!shared(c)) for (const [k, v] of u.fn) if (k.startsWith(c + '.') && !u.first.has(k) && v.size <= MOST) for (const s of v) S.add(s); const a = S.size ? [...S] : SCENES; known.set(c, a); return a; };
const names = (c, x, d) => { // does x, a part of class d, mention the name of c.word? By itself only within its own family, else behind a dot; behind the name of another class it is another one
  if (kin(d, c.name) || kin(c.name, d)) return new RegExp(`\\b${c.word}\\b`).test(x.text); for (const m of x.text.matchAll(new RegExp(`(?:([\\w$]*)\\s*\\.\\s*|(["']))${c.word}\\b`, 'g'))) if (m[2] || !classes.has(m[1]) || kin(m[1], c.name)) return true; return false; };
const about = (c, x, done = new Set(), isNew) => { // the scenes for a part of class c that was never measured, or that nobody entered: those of all who mention it. isNew: what others mention had the same name before, so what is new about them lies in this class
  const id = c + '.' + x.name; if (done.has(id)) return []; done.add(id); const S = new Set(); let n = 0; for (const [d, p] of classes) for (const y of p.list) if (!(d === c && y.name === x.name) && names({ name: c, word: x.word }, y, d)) { n++; const far = isNew && !kin(d, c), been = far ? new Set(done) : done, a = y.fn ? of(d, y, been) : about(d, y, been), b = far ? users(c) : a; for (const s of b.length < a.length ? b : a) S.add(s); } return n ? [...S] : x.fn ? SCENES : users(c); };
const of = (c, x, done) => { const k = c + '.' + x.name; return u.first.has(k) || u.fn.get(k)?.size > MOST ? users(c) : u.fn.get(k)?.size ? [...u.fn.get(k)] : about(c, x, done); };
// In a function of the start: words that reach beyond the class. Layers, what hangs on the stage, signals and variables of the game, clocks.
const WIDE = /\b_?root\b|_global|_level|epth|\bConnect|\bDisconnect|onEnterFrame|setInterval|setTimeout|DistributedValue|\bscreens\b|addProperty|ASSetPropFlags|prototype/;
const steps = t => { const m = new Map(); for (const s of t.split(/[;{}]/)) { const k = s.trim(); if (k) m.set(k, (m.get(k) || 0) + 1); } return m; }, differ = (a, b) => { const A = steps(a), B = steps(b); return [...new Set([...A.keys(), ...B.keys()])].filter(k => A.get(k) !== B.get(k)); };
const source = f => { const short = f.split('/').pop(), a = old(f), b = now(f); if (a == null || b == null) return every(`${short} is ${a == null ? 'new' : 'gone'}`); let p, q; try { p = parts(a); q = parts(b); } catch (e) { return every(short + ': ' + e.message); } if (p.head !== q.head) return every(`${short}, the class itself`);
  const P = new Map(p.list.map(x => [x.name, x])), Q = new Map(q.list.map(x => [x.name, x])), c = q.name; for (const n of new Set([...P.keys(), ...Q.keys()])) { const x = P.get(n), y = Q.get(n); if (x?.text === y?.text) continue; const z = y || x, k = c + '.' + n, why = `${c}.${n.replace('var ', '')}`; if (!z.fn && !x?.set && !y?.set) continue; // a variable without a value is nothing yet
    if (x && y && u.first.has(k) && differ(x.text, y.text).some(s => WIDE.test(s))) every(why + ', part of every start and wider than its class'); else { const S = x && y && z.fn ? of(c, y) : about(c, z, new Set(), !x); pick(S.length ? S : SCENES, why); } } };
const bar = read => { const d = fs.mkdtempSync('build/near-'); try { fs.mkdirSync(d + '/src'); for (const f of ['mapper.h', 'settings.h', 'swlpad.ini']) fs.writeFileSync(`${d}/src/${f}`, read('src/' + f)); fs.writeFileSync(d + '/x.cpp', '#include "src/mapper.h"\n#include "src/settings.h"\nint main(){static char t[32768],x[32768];fread(t,1,32767,stdin);pad::exportConfig(t,x,sizeof x);fputs(x,stdout);}');
  execFileSync('g++', ['-w', '-o', d + '/x', d + '/x.cpp'], { stdio: 'ignore' }); return execFileSync(d + '/x', { input: read('src/swlpad.ini') }).toString(); } catch { return null; } finally { fs.rmSync(d, { recursive: true, force: true }); } };
const drive = now('test/ui/drive.mjs'), imports = (f, t = now(f) || '') => [...t.matchAll(/from '\.\.?\/([\w.]+\.mjs)'/g)].map(m => m[1]);
let ui = false; for (const f of changed) {
  const n = f.split('/').pop(), readers = u.reads.get(f) || []; if (/^(ui|test\/ui)\//.test(f)) ui = true;
  if (/^test\/ui\/scenes\/\w+\.mjs$/.test(f)) { const go = new Set([n]); for (let more = true; more;) { more = false; for (const s of SCENES) if (!go.has(s + '.mjs') && imports(file(s)).some(i => go.has(i))) { go.add(s + '.mjs'); more = true; } } pick([...go].map(s => s.slice(0, -4)), n); }
  else if (/^(ui\/SwlPad\w+|test\/ui\/.*)\.as$/.test(f)) { source(f); pick(readers, n + ' is read'); }
  else if (/^test\/ui\/(near|parts|reads)\.mjs$/.test(f)) {} // only choose or write down, see also the marks: core shows whether they work
  else if (/^test\/ui\/\w+\.mjs$/.test(f) && now(f) && !imports('test/ui/drive.mjs', drive).includes(n) && n !== 'drive.mjs') pick(SCENES.filter(s => imports(file(s)).includes(n)), n);
  else if (/^(ui|test\/ui)\//.test(f) || f === 'test/ui.sh') every(f);
  else if (/^addons\//.test(f) && /\.ini$/.test(f)) pick([...u.reads].filter(([r]) => r.startsWith('addons/')).flatMap(([, S]) => [...S]), f);
  else pick(readers, n + ' is read'); }
if (changed.some(f => /^src\/(mapper\.h|settings\.h|swlpad\.ini)$/.test(f))) { const a = bar(old), b = bar(now); if (a == null || a !== b) every('the settings the DLL hands over'); }
const missing = SCENES.filter(s => !u.seen.has(s)), stale = SCENES.filter(s => u.seen.has(s) && u.seen.get(s) !== own(file(s))); if (ui) { pick(missing, 'never measured'); pick(stale, 'measured before its file changed'); }
const keys = c => new Map(execFileSync('test/deps.sh', c ? [c] : [], { encoding: 'utf8' }).split('\n').filter(l => l.startsWith('wine ')).map(l => l.split(' ').slice(1))), W = keys(), Wold = keys(base), wine = [...W].filter(([t, k]) => Wold.get(t) !== k).map(([t]) => t);
const say = s => console.error(s.length > 230 ? s.slice(0, 227) + '...' : s); say(`changed since ${git('log', '-1', '--format=%h', base).trim()}: ${changed.length} files besides texts`);
const why = new Map(); for (const [s, W] of picks) for (const w of W) has(why, w).add(s); const some = S => S.size === SCENES.length ? 'all scenes' : [...S].sort().join(' ');
const same = new Map(); for (const [w, S] of why) has(same, some(S)).add(w); const rows = [...same].sort((a, b) => b[0].startsWith('all ') - a[0].startsWith('all ')); for (const [s, W] of rows.slice(0, 8)) say(`  ${s}: ${[...W].slice(0, 6).join(', ')}${W.size > 6 ? ` and ${W.size - 6} more` : ''}`); if (rows.length > 8) say(`  and ${rows.length - 8} more reasons`);
if (wine.length) say(`  of the DLL: ${wine.join(' ')}`); if (missing.length || stale.length) say(`${FILE} is old: ${missing.length} scenes never measured, ${stale.length} changed since. A full test/all.sh writes it anew`);
for (const s of ['core', 'native']) pick([s], 'always'); for (const t of ['headless', 'reload', 'addons']) if (!wine.includes(t)) wine.push(t);
say(`picked: ${picks.size} of ${SCENES.length} scenes, ${wine.length} of ${W.size} tests of the DLL (core native headless reload addons always)`);
for (const s of [...picks.keys()].sort()) console.log('ui ' + s); for (const t of wine) console.log('wine ' + t);
