// Renders the real UI in an invisible browser and plays the DLL's part. usage: node drive.mjs <work dir> <ruffle dir> <bar.xml>
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path'; import { spawn } from 'node:child_process';
const [dir, ruffle, barFile] = process.argv.slice(2); const sleep = ms => new Promise(r => setTimeout(r, ms));
const conf = new Map([...fs.readFileSync(barFile, 'utf8').matchAll(/<V k="([^"]*)" v="([^"]*)"/g)].map(m => [m[1], m[2]]));
const st = { t: 0, m: 0, c: 1, n: 5, u: 3, i: 7000002, k: Array(8).fill(0) }; const p10 = n => String(n).padStart(10, '0'); const logs = []; let fails = 0;
const types = { '.js': 'text/javascript', '.wasm': 'application/wasm', '.png': 'image/png', '.html': 'text/html', '.swf': 'application/x-shockwave-flash' };
const srv = http.createServer((q, r) => {
  const u = new URL(q.url, 'http://x').pathname; let body, type = 'text/xml';
  if (u.endsWith('state.xml')) body = `<S t="${st.t}" m="${st.m}" c="${p10(st.c)}" n="${p10(st.n)}" u="${p10(st.u)}" i="${p10(st.i)}" k="${st.k.map(x => String(x).padStart(2, '0')).join('')}"/>\n`;
  else if (u.endsWith('bar.xml')) body = '<Config>\n' + [...conf].map(([k, v]) => `<V k="${k}" v="${v}"/>`).join('\n') + '\n</Config>\n';
  else if (u === '/') { type = 'text/html'; body = `<body style="margin:0;background:#4b4a3a url(bg.png)"><script>window.L=[];window.swllog=s=>{L.push(s)};window.RufflePlayer={config:{allowScriptAccess:true,wmode:'transparent',autoplay:'on',unmuteOverlay:'hidden',splashScreen:false,preferredRenderer:'webgl',logLevel:'warn'}}</script><script src="/r/ruffle.js"></script><script>const p=RufflePlayer.newest().createPlayer();p.style.cssText='width:1200px;height:750px;display:block';document.body.append(p);p.load({url:'t.swf',allowScriptAccess:true,wmode:'transparent',base:'/'});</script>`; }
  else { const f = u.startsWith('/r/') ? path.join(ruffle, path.basename(u)) : path.join(dir, path.basename(u)); if (!fs.existsSync(f)) { r.writeHead(404); return r.end(); } body = fs.readFileSync(f); type = types[path.extname(f)] || 'application/octet-stream'; }
  r.writeHead(200, { 'content-type': type, 'cache-control': 'no-store' }); r.end(body);
}).listen(0, '127.0.0.1'); await new Promise(r => srv.once('listening', r));
const prof = fs.mkdtempSync(path.join(dir, 'prof-')); const br = spawn('chromium', ['--headless=new', '--no-first-run', '--remote-debugging-port=0', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--window-size=1200,900', '--user-data-dir=' + prof, 'about:blank'], { stdio: ['ignore', 'ignore', 'pipe'] });
const ws1 = await new Promise((r, j) => { let s = ''; br.stderr.on('data', d => { s += d; const m = s.match(/ws:\/\/\S+/); if (m) r(m[0]); }); setTimeout(() => j(new Error('browser did not start: ' + s)), 15000); });
const list = await (await fetch(ws1.replace(/^ws/, 'http').replace(/\/devtools.*/, '/json'))).json(); const ws = new WebSocket(list.find(t => t.type === 'page').webSocketDebuggerUrl); await new Promise(r => ws.onopen = r);
let id = 0; const wait = new Map(); ws.onmessage = m => { const d = JSON.parse(m.data); if (d.method === 'Runtime.consoleAPICalled' && /error/.test(d.params.type)) console.log('console:', d.params.args.map(a => a.value).join(' ').slice(0, 300)); wait.get(d.id)?.(d.result); };
const cdp = (method, params = {}) => new Promise(r => { wait.set(++id, r); ws.send(JSON.stringify({ id, method, params })); });
const js = async e => (await cdp('Runtime.evaluate', { expression: e, returnByValue: true })).result.value;
const pump = async () => { for (const l of await js('L.splice(0)') || []) { logs.push(l); const m = l.match(/^set (\d+) ([^=]+)=(.+)$/); if (m) { conf.set(m[2], m[3]); st.c++; } } };
const run = async ms => { const end = Date.now() + ms; while (Date.now() < end) { await sleep(40); await pump(); } };
const shot = async n => { const r = await cdp('Page.captureScreenshot', { format: 'png', clip: { x: 0, y: 0, width: 1200, height: 750, scale: 1 } }); fs.writeFileSync(path.join(dir, n + '.png'), Buffer.from(r.data, 'base64')); };
const B = { up: 0, down: 1, left: 2, right: 3, l1: 8, r1: 9, cross: 12, circle: 13, square: 14, triangle: 15 };
const press = async (...bs) => { for (const b of bs) { st.k = [...st.k.slice(1), B[b]]; st.n++; await run(130); } };
const check = (what, ok) => { console.log(ok ? 'ok  ' : 'FAIL', what); if (!ok) fails++; };
const saw = s => logs.some(l => l.includes(s));
try {
  await cdp('Runtime.enable'); await cdp('Emulation.setDeviceMetricsOverride', { width: 1200, height: 750, deviceScaleFactor: 1, mobile: false });
  await cdp('Page.navigate', { url: `http://127.0.0.1:${srv.address().port}/` }); for (let i = 0; i < 100 && !saw('link is up'); i++) await run(100);
  check('starts and links', saw('started') && saw('link is up')); await run(900); await shot('1-idle');
  check('hides the stock bar', saw('dv ability_bar_visibility=false') && saw('dv left_energy=false')); check('leaves other displays alone', !saw('dv main_menu') && !saw('dv player_info')); check('old item use not replayed', !saw('USED'));
  { const v = logs.filter(l => l.startsWith('stockbar')).slice(-2); check('stock bar stays hidden when the client re-shows it', v.length === 2 && v.every(l => l.endsWith('false'))); }
  st.t = 2; await run(700); await shot('2-r2'); st.t = 1; await run(700); await shot('3-l2'); st.t = 0;
  st.u++; await run(300); check('item press uses the item once', logs.filter(l => l === 'USED bag position 2').length === 1);
  st.i = 7000003; st.u++; await run(300); check('non-shortcut item is refused', saw('item 7000003 is not in the bag') && !saw('position 3'));
  st.m = 1; await run(400); await shot('4-editor');
  for (let i = 0; i < 4; i++) await press('right'); for (let i = 0; i < 3; i++) await press('right'); await shot('5-moved');
  const before = new Map(conf); await press('cross', 'left', 'cross'); await run(700); const diff = [...conf].filter(([k, v]) => before.get(k) !== v); console.log('     swap:', JSON.stringify(diff)); check('move swaps two slots', diff.length === 2 && before.get(diff[0][0]) === diff[1][1] && before.get(diff[1][0]) === diff[0][1]);
  await press('square'); await shot('6-picker'); const b2 = new Map(conf); await press('up', 'down'); for (let i = 0; i < 60 && ![...conf].some(([, v]) => v.startsWith('ITEM')) && i < 1; i++) { await press('left', 'left', 'left', 'left', 'down'); } await press('cross'); await run(700);
  console.log('     assigned:', JSON.stringify([...conf].filter(([k, v]) => b2.get(k) !== v))); check('bag item assigned', [...conf].some(([k, v]) => /^Hold/.test(k) && /^ITEM\d+$/.test(v))); await shot('7-item');
  await press('r1'); await shot('8-buttons'); await press('r1', 'down', 'right', 'right'); await shot('9-look'); await run(700); check('size changed', conf.get('Bar.Scale') === '110');
  await press('square'); await run(700); check('square restores default', conf.get('Bar.Scale') === '100');
  await press('r1', 'down', 'cross'); await shot('10-hud'); await run(700); check('hud toggle', conf.get('HUD.WeaponEnergy') === '1' && saw('dv left_energy=true'));
  await press('r1'); await shot('19-questset'); await press('r1', 'right'); await shot('11-sticks'); st.m = 0; await run(700); check('saved on close', conf.get('Settings.LookSpeedX') === '1150'); await shot('12-closed');
  st.m = 2; await run(500); await shot('13-bags'); await press('right', 'cross'); check('bag: use', logs.filter(l => l === 'USED bag position 1').length === 1);
  await press('triangle', 'down', 'right', 'cross'); check('bag: move', saw('MOVE 1 to 12')); for (let i = 0; i < 8; i++) await press('down'); await shot('14-bags-end');
  await press('r1', 'r1'); await shot('15-gear'); await press('square'); check('bag: weapon refused for hotbar', !saw('ITEM7000003')); await press('l1'); await press('right', 'right', 'square', 'right', 'right'); await shot('16-place'); await press('cross'); await run(500);
  check('bag: placed on hotbar', [...conf].filter(([, v]) => /^ITEM/.test(v)).length === 2); st.m = 0; await run(300);
  st.m = 3; await run(400); await shot('17-hub'); await press('right', 'right', 'cross'); await run(200); check('hub: opens abilities by hotkey', logs.some(l => /^press \d+ N$/.test(l))); st.m = 0; await run(200);
  st.m = 3; await run(300); { const used = () => logs.filter(l => l.startsWith('USED')).length, was = used(); await press('left', 'left', 'cross'); await run(200); check('hub: opening bags uses nothing', used() === was); await press('cross'); check('hub: switches to bags', used() === was + 1); } st.m = 0; await run(300); await shot('18-end');
  await run(600); await shot('20-tracker'); st.m = 5; await run(300); await press('down', 'down', 'down'); await shot('21-tracker-focus'); await press('square'); await run(200); check('tracker: square tracks', saw('dv ActiveQuestID=102')); await shot('22-tracked');
  await press('cross'); await run(300); await shot('23-quests'); check('tracker: cross opens the quest without acting on it', !saw('MAP') && !saw('PAUSE')); await press('triangle'); check('quests: pause asks first', !saw('PAUSE')); await shot('24-sure'); await press('triangle'); check('quests: pause', saw('PAUSE 102'));
  await press('r1'); await shot('25-paused'); await press('r1', 'down', 'square'); check('quests: map', logs.filter(l => l.startsWith('MAP')).length === 1); st.m = 0; await run(300);
  st.m = 5; await run(300); await press('up', 'up', 'up', 'up', 'up', 'up'); st.m = 0; await run(200); st.m = 5; await run(300); await press('cross'); check('tracker: sends the report', logs.some(l => /^press \d+ CTRL\+R$/.test(l))); st.m = 0; await run(300);
  st.m = 6; await run(300); await shot('26-travel'); await press('cross'); check('teleport: the hub is on top', saw('TELEPORT 31')); st.m = 0; await run(200); st.m = 6; await run(200); for (let i = 0; i < 4; i++) await press('down'); await press('cross'); check('teleport: locked place refused', logs.filter(l => l.startsWith('TELEPORT')).length === 1); st.m = 0; await run(200);
} finally { ws.close(); br.kill(); srv.close(); await sleep(300); fs.rmSync(prof, { recursive: true, force: true }); }
fs.writeFileSync(path.join(dir, 'log.txt'), logs.join('\n')); console.log(fails ? `${fails} FAILED` : 'UI PASS'); process.exit(fails ? 1 : 0);
