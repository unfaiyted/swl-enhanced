// Which texts of the game name a key or a click, and what ui/SwlPadGuide.as and ui/SwlPadHow.as make of them. Reads the language data of your own copy of the game, never the running game, and writes nothing into its folder.
// usage: node tools/hints.mjs <game folder> [en|fr|de] [left|all] [Keys.<command>=<key> | <Section>.<Key>=<value> ...]   left: only the texts where a key or a click remains (default), all: every one, before and after. The last ones stand for keys the player has changed in the game, and for other values than those of src/swlpad.ini
// What it prints are texts of the game: do not put them into the repository.
import fs from 'node:fs'; import path from 'node:path'; import { fileURLToPath } from 'node:url';
const here = path.join(path.dirname(fileURLToPath(import.meta.url)), '..'), [game, lang = 'en', what = 'left', ...more] = process.argv.slice(2), LISTS = { en: 211832, fr: 222391, de: 222464 };
if (!game || !LISTS[lang]) { console.log('usage: node tools/hints.mjs <game folder> [en|fr|de] [left|all] [Keys.<command>=<key> ...]'); process.exit(1); }

// ---- the texts, as test/findtexts.h reads them ----
const idx = fs.readFileSync(path.join(game, 'RDB/le.idx')), count = idx.readUInt32LE(24), at = new Map(); let list;
for (let i = 0; i < count; i++) { const type = idx.readUInt32LE(28 + 8 * i), id = idx.readUInt32LE(32 + 8 * i), row = 28 + 8 * count + 28 * i; if (type === 1030002) at.set(id, row); else if (type === 1030001 && id === LISTS[lang]) list = row; }
if (!list) { console.log('this language is not in the game folder'); process.exit(1); }
const record = row => { const f = fs.openSync(path.join(game, 'RDB', String(idx[row]).padStart(2, '0') + '.rdbdata')), b = Buffer.alloc(idx.readUInt32LE(row + 8)); fs.readSync(f, b, 0, b.length, idx.readUInt32LE(row + 4)); fs.closeSync(f); return b; };
const KINDS = { 55700: 'tip', 50302: 'quest', 50304: 'quest', 50201: 'item', 50202: 'item', 50211: 'item', 50212: 'item', 55912: 'agent', 55916: 'agent' }, texts = [];
{ const l = record(list); let p = 16; for (let i = 0; i < 4; i++) p += 5 + l.readUInt32LE(p); const n = l.readUInt32LE(p); p += 4;
  for (let i = 0; i < n; i++, p += 8) { const row = at.get(l.readUInt32LE(p + 4)); if (row === undefined) continue; const b = record(row); if (b.toString('latin1', 12, 16) !== 'TDC2') continue; const kind = KINDS[b.readUInt32LE(16)], from = 48, e = from + b.readUInt32LE(24), c = b.readUInt32LE(28); if (!kind) continue;
    for (let j = 0; j < c; j++) { const o = b.readUInt32LE(e + 16 * j + 8), s = b.readUInt32LE(e + 16 * j + 12); texts.push({ kind, cat: b.readUInt32LE(16), id: b.readUInt32LE(e + 16 * j), text: b.toString('utf8', from + o, from + o + s).replace(/\0+$/, '') }); } } }

// ---- our code itself: without its types ActionScript 2 is JavaScript ----
const js = (name, out) => `const ${name} = (() => {` + fs.readFileSync(path.join(here, 'ui', name + '.as'), 'utf8').replace(/^[\s\S]*?\nclass \w+ \{/, '').replace(/\}\s*$/, '').replace(/static (var|function)/g, '$1').replace(/:(String|Number|Boolean|Array|Object|Void|Function)\b/g, '') + `return { ${out} }; })();`;
const values = Object.fromEntries(more.map(m => m.split('='))); let sec = ''; for (const l of fs.readFileSync(path.join(here, 'src/swlpad.ini'), 'utf8').split(/\r?\n/)) { const s = l.match(/^\[(\w+)\]/), v = l.match(/^(\w+)=([^;]*)/); if (s) sec = s[1]; else if (v) values[sec + '.' + v[1]] ??= v[2].trim(); }
const PAD = { A: 'Cross', B: 'Circle', Y: 'Triangle', X: 'Square', LB: 'L1', RB: 'R1', L3: 'L3', R3: 'R3', DpadUp: 'D-pad up', DpadRight: 'D-pad right', DpadDown: 'D-pad down', DpadLeft: 'D-pad left', Start: 'Options', Touch: 'Touchpad' };
const own = p => values['Settings.TabTarget'] === '1' ? values['TabTarget.' + p] : undefined, seek = (sections, key) => { for (const [s, before] of sections) for (const p in PAD) if (((s === 'Buttons' ? own(p) : undefined) ?? values[s + '.' + p] ?? '').toUpperCase() === key) return before + PAD[p] + ':'; return ''; };
const outside = { SwlPadCfg: { values, nums: {}, page: 0, num: k => Number(values[k] || 0) }, SwlPadHint: { xbox: false, LETTERS: {}, word: n => n, words: s => s.replace(/[{}]/g, '') }, SwlPadBar: { inst: { keys: { on_: () => true } } },
  SwlPadKeys: { button: k => seek([['Buttons', ''], ['HoldLT', 'L2 '], ['HoldRT', 'R2 ']], k), layer: k => seek([['HoldStart', 'Options + '], ['HoldBack', '{Create} + '], ['HoldTouch', 'Touchpad + ']], k) } };
const Guide = new Function(...Object.keys(outside), js('SwlPadHow', 'keys, clicks, changed, quoted') + js('SwlPadGuide', 'words, quest, said, get one() { return one; }, get who() { return who; }') + 'return SwlPadGuide;')(...Object.values(outside));

// ---- which of them name something, and what is left ----
const ONE = String.raw`(?:(?:SHIFT|Shift|CTRL|Ctrl|ALT|Alt|Maj|Strg|Umschalt) ?\+ ?)?(?:[A-Z]|i|F\d\d?|SHIFT|[Ss]hift|CTRL|[Cc]trl|ALT|[Aa]lt|ENTER|[Ee]nter|ESC|[Ee]sc|TAB|[Tt]ab|[Ss]pace(?: ?bar)?)`;
const KEY = new RegExp([['\\[', '\\]'], ['\\(', '\\)'], ["(?<!\\p{L})'", "'(?!\\p{L})"], ['"', '"'], ['\u201C', '\u201D'], ['\u201E', '\u201C'], ['\u00AB ?', ' ?\u00BB']].map(p => p.join(ONE)).join('|') + String.raw`|\b(?:[Pp]ress|PRESS|[Pp]ressing) (?:[A-Z]\b|ENTER|SPACE|[Ss]hift|TAB|ESC|ALT|CTRL)|\b(?:touche|[Aa]ppuyez sur|mit|Sie) (?:[A-Z]|ENTER|ENTR\u00C9E|SHIFT|Shift|Tab|Maj|Alt)(?![\p{L}\p{N}'\u2019-])|by default\)`, 'u'), SAYS = /press|key|tap |gui \(|by default|dr\u00FCck|taste|appuy|touche|with \(/i, CLICK = /\b(?:right|left|double)?[- ]?click(?:ing)?\b|cliqu(?:ez|er|ant)|klicken/i;
const names = (kind, s) => (KEY.test(s) && (kind === 'tip' || SAYS.test(s)) ? 1 : 0) | (CLICK.test(s) ? 2 : 0), sums = {};
for (const t of texts) { const was = names(t.kind, t.text); if (!was) continue; const now = t.kind === 'tip' ? Guide.words(t.text) || t.text : Guide.quest(t.text, false), left = names(t.kind, now), s = sums[t.kind] ||= { all: 0, done: 0, part: 0, same: 0 }; s.all++; s[now === t.text ? 'same' : left ? 'part' : 'done']++;
  if (what === 'all' || left) console.log(`${t.kind} ${t.cat}/${t.id}${t.kind === 'tip' && Guide.one ? ' opens ' + Guide.one + (Guide.who ? ' "' + Guide.who + '"' : '') : ''}\n  - ${t.text.replace(/\s+/g, ' ')}\n  + ${now === t.text ? '(the same)' : now.replace(/\s+/g, ' ')}`); }
console.log('kind    with a key or a click, done, in part, unchanged'); for (const k in sums) console.log(k.padEnd(8), sums[k].all, sums[k].done, sums[k].part, sums[k].same);
