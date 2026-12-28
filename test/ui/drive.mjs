// Renders the real UI in an invisible browser and plays the DLL's part. usage: node drive.mjs <work dir> <ruffle dir> <bar.xml> <scene>
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path'; import { spawn } from 'node:child_process';
const [dir, ruffle, barFile, scene] = process.argv.slice(2); const sleep = ms => new Promise(r => setTimeout(r, ms));
const titles = new Map([...fs.readFileSync(barFile, 'utf8').matchAll(/<V k="([^"]*)" v="[^"]*" t="([^"]*)"/g)].map(m => [m[1], m[2]]));
const conf = new Map([...fs.readFileSync(barFile, 'utf8').matchAll(/<V k="([^"]*)" v="([^"]*)"/g)].map(m => [m[1], m[2]]));
const st = { t: 0, m: 0, c: 1, n: 5, u: 3, i: 7000002, k: Array(8).fill(0), ty: { v: 0 } }; const p10 = n => String(n).padStart(10, '0'); const logs = []; let fails = 0;
const types = { '.js': 'text/javascript', '.wasm': 'application/wasm', '.png': 'image/png', '.html': 'text/html', '.swf': 'application/x-shockwave-flash' };
// The DLL's side of Circle: each opening has a number, and while the screen says it has a step to go back from, Circle goes to the UI.
const opening = () => { if (st.m !== st.was) { st.was = st.m; st.deep = false; if (st.m) st.id = (st.id || 40) + 1; } return st.m && !st.light ? st.id : 0; };
// The page has its own clock: time passes only when run() says so, one frame of the UI after the other, and only once everything asked for is loaded. A busy computer makes a test slower, never different. Frames are only drawn for pictures (SHOW): drawing in software is most of the work.
const clock = `(()=>{let T=0,Q=[],P=0,id=0;const F=window.fetch.bind(window),C=new MessageChannel();let go;C.port1.onmessage=()=>go();const turn=()=>new Promise(r=>{go=r;C.port2.postMessage(0)});
performance.now=()=>T;window.requestAnimationFrame=f=>{Q.push([++id,f]);return id};window.cancelAnimationFrame=n=>{Q=Q.filter(q=>q[0]!==n)};
window.fetch=async(...a)=>{P++;try{const r=await F(...a);await r.clone().arrayBuffer();return r}finally{P--}};
window.SHOW=false;for(const G of [window.WebGL2RenderingContext,window.WebGLRenderingContext])if(G)for(const n of ['drawElements','drawArrays','drawElementsInstanced','drawArraysInstanced','clear','blitFramebuffer','clearBufferfv']){const f=G.prototype[n];if(f)G.prototype[n]=function(...a){if(window.SHOW)return f.apply(this,a)}}
window.step=async()=>{T+=1000/30+.01;const q=Q;Q=[];for(const [,f] of q)f(T);do{await turn();await turn()}while(P)}})();`;
const srv = http.createServer((q, r) => {
  const u = new URL(q.url, 'http://x').pathname; let body, type = 'text/xml';
  if (/maps\/[\w.]+$/.test(u) && fs.existsSync(path.join(dir, 'maps', path.basename(u)))) { body = fs.readFileSync(path.join(dir, 'maps', path.basename(u))); type = types[path.extname(u)] || type; }
  else if (u.endsWith('state.xml')) body = `<S t="${st.t}" m="${st.m}" c="${p10(st.c)}" n="${p10(st.n)}" u="${p10(st.u)}" i="${p10(st.i)}"${st.o ? ` o="${p10(st.o)}"` : ''}${st.h == null ? '' : ` h="${p10(st.h)}" w="${st.w || 0}"${st.y ? ` y="${p10(st.y)}"` : ''}`} p="${p10(st.p || 32)}" z="${st.z || '101010100'}" l="${st.l || 0}"${st.old ? '' : ` g="${String(opening()).padStart(5, '0')}"`} k="${st.k.map(x => String(x).padStart(2, '0')).join('')}"/>\n`;
  else if (u.endsWith('typed.xml')) body = `<T n="${st.y}" v="${st.ty.v}" c="${st.ty.c || 0}" s="${st.ty.s || 0}" a="${st.ty.a || ''}" b="${st.ty.b || ''}" l="${st.ty.l || ''}" o="${st.ty.o || '-'}" r="${st.ty.r || 0}"/>\n`;
  else if (u.endsWith('say.xml')) body = '<Say>\n' + st.say.map(([n, t]) => `<L n="${p10(n)}" t="${t}"/>`).join('\n') + '\n</Say>\n';
  else if (/chat(all)?\.xml$/.test(u)) body = '<Chat>\n' + (st.chat || []).slice(u.includes('all') ? 0 : -40).map(([n, w, c, f, t, h = '21:07']) => `<L n="${n}" w="${w}" c="${c}" f="${f}" t="${t}" h="${h}"/>`).join('\n') + '\n</Chat>\n';
  else if (u.endsWith('bar.xml')) body = '<Config>\n' + [...conf].map(([k, v]) => `<V k="${k}" v="${v}"${titles.has(k) ? ` t="${titles.get(k)}"` : ''}/>`).join('\n') + '\n</Config>\n';
  else if (u === '/') { type = 'text/html'; body = `<body style="margin:0;background:#4b4a3a url(bg.png)"><script>${clock}window.L=[];window.swllog=s=>{L.push(s)};window.RufflePlayer={config:{allowScriptAccess:true,wmode:'transparent',autoplay:'on',unmuteOverlay:'hidden',splashScreen:false,preferredRenderer:'webgl',logLevel:'warn'}}</script><script src="/r/ruffle.js"></script><script>const p=RufflePlayer.newest().createPlayer();p.style.cssText='width:1200px;height:750px;display:block';document.body.append(p);p.load({url:'t.swf',allowScriptAccess:true,wmode:'transparent',base:'/'});</script>`; }
  else { const f = u.startsWith('/r/') ? path.join(ruffle, path.basename(u)) : path.join(dir, path.basename(u)); if (!fs.existsSync(f)) { r.writeHead(404); return r.end(); } body = fs.readFileSync(f); type = types[path.extname(f)] || 'application/octet-stream'; }
  r.writeHead(200, { 'content-type': type, 'cache-control': 'no-store' }); r.end(body);
}).listen(0, '127.0.0.1'); await new Promise(r => srv.once('listening', r));
const prof = fs.mkdtempSync(path.join(dir, 'prof-')); const br = spawn('chromium', ['--headless=new', '--no-first-run', '--remote-debugging-port=0', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--window-size=1200,900', '--user-data-dir=' + prof, 'about:blank'], { stdio: ['ignore', 'ignore', 'pipe'] });
process.on('SIGTERM', () => { br.kill('SIGKILL'); setTimeout(() => { fs.rmSync(prof, { recursive: true, force: true }); process.exit(124); }, 500); }); // cut off by ui.sh: never leave a browser running
const ws1 = await new Promise((r, j) => { let s = ''; br.stderr.on('data', d => { s += d; const m = s.match(/ws:\/\/\S+/); if (m) r(m[0]); }); setTimeout(() => j(new Error('browser did not start: ' + s)), 15000); });
const list = await (await fetch(ws1.replace(/^ws/, 'http').replace(/\/devtools.*/, '/json'))).json(); const ws = new WebSocket(list.find(t => t.type === 'page').webSocketDebuggerUrl); await new Promise(r => ws.onopen = r);
let id = 0; const wait = new Map(); ws.onmessage = m => { const d = JSON.parse(m.data); if (d.method === 'Runtime.consoleAPICalled' && /error/.test(d.params.type)) console.log('console:', d.params.args.map(a => a.value).join(' ').slice(0, 300)); wait.get(d.id)?.(d.result); };
const cdp = (method, params = {}) => new Promise(r => { wait.set(++id, r); ws.send(JSON.stringify({ id, method, params })); });
const js = async e => (await cdp('Runtime.evaluate', { expression: e, returnByValue: true })).result.value;
const pump = async () => { for (const l of await js('L.splice(0)') || []) { logs.push(l); const m = l.match(/^set (\d+) ([^=]+)=(.+)$/); if (m) { conf.set(m[2], m[3]); st.c++; }
  const hid = l.match(/^hidden \d+ (\d)$/); if (hid && !st.deaf) st.w = +hid[1] ? (st.w & 1) | 2 : st.w & 1;
  if (st.hear && l.startsWith('CHAT ')) { st.chat.push([++st.h, 'General', 'System', '', l.slice(5)]); }
  if (/^enter \d+ now$/.test(l) && st.echo && logs.filter(x => x.startsWith('CHATINPUT')).pop() === 'CHATINPUT /padecho') await js(`p.swlfire('chat:8:')`); // the game runs our command
  const b = l.match(/^(deep|back) \d+ (\d+) (\d+)$/); if (b && +b[2] === opening() && +b[2]) { if (b[1] === 'deep') st.deep = b[3] === '1'; else st.answered = +b[3]; }
  if (/^front \d+ [0-3]$/.test(l)) st.deep = false;
  const a = l.match(/^screen \d+ (\d+)(\+?)$/); if (a && (!st.m || +a[1] === 18 || st.light)) { st.m = +a[1]; st.light = !!a[2]; if (st.with) { st.k = [...st.k.slice(1), B[st.with]]; st.n++; st.with = null; } } else if (/^press \d+ /.test(l)) st.m = st.light = 0; } }; // press and screen lines get the DLL's answers
const run = async ms => { for (let n = Math.max(9, Math.ceil(ms / 33.3)); n > 0; n--) { await cdp('Runtime.evaluate', { expression: 'step()', awaitPromise: true }); await pump(); } }; // time for the UI; never less than nine frames, as a press needs a few to get there and back
let wide = 1200, high = 750; const paint = async () => { await js('SHOW=true;p.swlpaint()'); await cdp('Runtime.evaluate', { expression: 'step().then(step)', awaitPromise: true }); await js('SHOW=false'); await pump(); }; const shot = async (n, clip = {}) => { await paint(); const r = await cdp('Page.captureScreenshot', { format: 'png', clip: { x: 0, y: 0, width: wide, height: high, ...clip, scale: 1 } }); fs.writeFileSync(path.join(dir, n + '.png'), Buffer.from(r.data, 'base64')); };
const B = { up: 0, down: 1, left: 2, right: 3, r3: 7, l1: 8, r1: 9, l2: 16, r2: 17, touch: 11, cross: 12, circle: 13, square: 14, triangle: 15, options: 4 };
const press = async (...bs) => { for (const b of bs) { opening(); if (st.m && (b === 'options' || (b === 'circle' && !st.deep))) { st.m = st.light = 0; await run(130); continue; } st.k = [...st.k.slice(1), B[b]]; st.n++; await run(130); } };
const double = async b => { st.k = [...st.k.slice(2), B[b], B[b]]; st.n += 2; await run(130); }; // two presses in one update
const point = async (type, x, y, extra = {}) => { await cdp('Input.dispatchMouseEvent', { type, x, y, button: type === 'mouseMoved' || type === 'mouseWheel' ? 'none' : 'left', buttons: type === 'mousePressed' || extra.held ? 1 : 0, clickCount: type.endsWith('ed') && type !== 'mouseMoved' ? 1 : 0, deltaX: 0, deltaY: extra.wheel || 0 }); await run(150); };
const check = (what, ok) => { console.log(ok ? 'ok  ' : 'FAIL', what); if (!ok) fails++; };
const fire = async (what, ms = 300) => { await js(`p.swlfire(${JSON.stringify(what)})`); await run(ms); }; // makes the stand-in game do something, see GameWindows.as
const reload = async () => { const links = () => logs.filter(l => l.includes('link is up')).length, n = links(); await cdp('Page.reload'); for (let i = 0; i < 100 && links() === n; i++) await run(100); await run(900); }; // as after /reloadui: the UI starts anew, the DLL's side stays
const mouse = async (x, y, what = 'move', d = 0) => { const at = { x, y, button: 'none', buttons: 0 }, e = (type, o = {}) => cdp('Input.dispatchMouseEvent', { ...at, type, ...o }), left = { button: 'left', buttons: 1, clickCount: 1 };
  if (what !== 'up') await e('mouseMoved', what === 'drag' ? { button: 'left', buttons: 1 } : {}); if (what === 'wheel') { await run(60); await e('mouseWheel', { deltaX: 0, deltaY: d }); } if (what === 'down' || what === 'click') { await run(80); await e('mousePressed', left); await run(80); } if (what === 'up' || what === 'click') await e('mouseReleased', { ...left, buttons: 0 }); await run(200); };
// The main menu and the settings by name, with real presses, so that scenes do not depend on where an entry stands. entry() needs the main menu open, setting() the settings.
const menus = async what => { await fire('hub:' + what, 60); return JSON.parse(logs.filter(l => l.startsWith('HUB ')).pop().slice(4)); };
const entry = async (name, go = true, tab) => { let h; for (let i = 0; i < 12; i++) { h = await menus('tell'); const t = h.pages.findIndex((p, n) => (tab == null || tab === n) && p.includes(name)); if (t < 0) break; if (t !== h.page) { await press('r1'); continue; } const to = h.pages[t].indexOf(name), dy = Math.floor(to / h.cols) - Math.floor(h.sel / h.cols), dx = to % h.cols - h.sel % h.cols; if (!dy && !dx) { if (go) await press('cross'); return true; } await press(...Array(Math.abs(dy)).fill(dy > 0 ? 'down' : 'up'), ...(dy ? [] : Array(Math.abs(dx)).fill(dx > 0 ? 'right' : 'left'))); }
  console.log('     no such entry in the main menu: ' + name); fails++; return false; };
const setting = async key => { let s; for (let i = 0; i < 24; i++) { s = await menus('settings'); const t = s.pages.findIndex(p => p.rows.some(r => r.key === key)); if (t < 0) break; if (t !== s.page) { await press('r1'); continue; } if (s.slots) { await press('r2'); continue; } const L = s.pages[t].rows, to = L.findIndex(r => r.key === key); if (to === s.row) return true; const n = L.slice(Math.min(to, s.row), Math.max(to, s.row)).filter(r => r.key).length; await press(...Array(Math.max(1, n)).fill(to > s.row ? 'down' : 'up')); }
  console.log('     no such setting in the menu: ' + key); fails++; return false; };
const choose = async start => { for (let i = 0; i < 6; i++) { const s = await menus('settings'), to = s.choices.findIndex(c => c.startsWith(start)); if (to < 0) break; if (to === s.row) { await press('cross'); return true; } const n = s.choices.slice(Math.min(to, s.row), Math.max(to, s.row)).filter(Boolean).length; await press(...Array(Math.max(1, n)).fill(to > s.row ? 'down' : 'up')); } // in the list of actions
  console.log('     no such action: ' + start); fails++; return false; };
const big = async (n, w = 1920, h = 1080) => { // a picture of the open menu on a larger screen
  const to = async (x, y) => { await cdp('Emulation.setDeviceMetricsOverride', { width: x, height: y, deviceScaleFactor: 1, mobile: false }); await js(`p.style.width='${x}px';p.style.height='${y}px'`); await fire(`hub:size:${x}:${y}`, 700); };
  await to(w, h); await paint(); const r = await cdp('Page.captureScreenshot', { format: 'png', clip: { x: 0, y: 0, width: w, height: h, scale: 1 } }); fs.writeFileSync(path.join(dir, n + '.png'), Buffer.from(r.data, 'base64')); await to(1200, 750); };
const size = async (w, h) => { wide = w; high = h; await cdp('Emulation.setDeviceMetricsOverride', { width: w, height: h, deviceScaleFactor: 1, mobile: false }); await js(`p.style.width='${w}px';p.style.height='${h}px'`); await fire(`frames:size:${w}:${h}`, 900); }; // another screen
const scenery = css => js(`document.body.style.background = ${JSON.stringify(css)}`);
const saw = s => logs.some(l => l.includes(s));
try {
  await cdp('Runtime.enable'); await cdp('Emulation.setDeviceMetricsOverride', { width: 1200, height: 750, deviceScaleFactor: 1, mobile: false });
  await cdp('Page.navigate', { url: `http://127.0.0.1:${srv.address().port}/` }); for (let i = 0; i < 400 && !saw('link is up'); i++) { await sleep(50); await run(100); }
  if (await js(`!!p.shadowRoot?.getElementById('panic')`)) { // Ruffle itself gave up: say why, and spare the rest
    await js(`[...p.shadowRoot.querySelectorAll('a,button')].find(x=>/Details/.test(x.innerText))?.click()`); await sleep(300); console.log('Ruffle stopped:', await js(`(p.shadowRoot.querySelector('textarea')?.value||p.shadowRoot.getElementById('panic').innerText).slice(0,2500)`)); console.log(logs.slice(-5).join('\n')); console.log(scene + ': UI FAILED'); throw new Error('Ruffle stopped'); }
  check('starts and links', saw('started') && saw('link is up')); await run(900); await shot('1-idle');
  check('hides the stock bar', saw('dv ability_bar_visibility=false') && saw('dv left_energy=false')); check('leaves other displays alone', !saw('dv main_menu') && !saw('dv player_info')); check('old item use not replayed', !saw('USED'));
  { const hid = () => { const v = logs.filter(l => l.startsWith('stockbar')).slice(-2); return v.length === 2 && v.every(l => l.endsWith('false')); }; // on a busy machine a sample can fall before our next frame
    for (let i = 0; i < 100 && !hid(); i++) await run(100); check('stock bar stays hidden when the client re-shows it', hid()); }
  await (await import('./scenes/' + scene + '.mjs')).default({ st, conf, logs, press, run, shot, check, saw, fire, double, reload, mouse, point, scenery, menus, entry, setting, choose, big, size, js });
} finally { ws.close(); br.kill(); srv.close(); await sleep(300); fs.rmSync(prof, { recursive: true, force: true }); }
fs.writeFileSync(path.join(dir, scene + '.log'), logs.join('\n')); console.log(scene + (fails ? `: ${fails} FAILED` : ': UI PASS')); process.exit(fails ? 1 : 0);
