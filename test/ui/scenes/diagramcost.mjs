// How much "Your buttons" makes in one step of the interface: it is built piece by piece. In the client no step of ours took more than 9 ms with it (2027-01-02, 1280 x 800). Counted, so the same on every computer: calls of ours, and things made and drawn. The milliseconds are only printed.
import fs from 'node:fs';
export default async ({ st, run, check, js, press, fire, conf, logs }) => {
  const names = fs.readdirSync('ui').filter(f => /^SwlPad\w*\.as$/.test(f)).map(f => f.slice(0, -3)).join(','), cost = w => js(`p.swlcost(${JSON.stringify(w)})`), NEW = ['native.createEmptyMovieClip', 'native.createTextField'], DRAW = ['native.lineTo', 'native.curveTo', 'native.beginFill'];
  const most = {}; await js(`if(!window.STEP0){window.STEP0=step;window.TOOK=[];window.step=async()=>{const t=realtime();await STEP0();TOOK.push(realtime()-t)}}`); const look = async (what, go, ms = 1500) => {
    await cost('start'); await js('TOOK.length=0'); await go(); await run(ms); const took = await js('TOOK.slice()'), n = JSON.parse(await cost('stop')), sum = L => L.reduce((a, k) => a + (n[k] || 0), 0), peak = L => L.reduce((a, k) => a + (n['peak:' + k] || 0), 0), top = { made: peak(NEW), drawn: peak(DRAW) };
    most[what] = top; console.log(`     ${what}: at most ${top.made} things made and ${top.drawn} lines and areas in one step, ${sum(NEW)} and ${sum(DRAW)} in all; longest step ${Math.max(...took)} ms here, usual ${took.slice().sort((a, b) => a - b)[took.length >> 1]}`); return top; };
  await run(3000); await cost('wrap:' + names); await cost('peak:' + [...NEW, ...DRAW].join(',')); const open = async () => { st.m = 37; }, shut = async () => { st.m = 0; await run(300); };
  await look('opening', open); await look('L2 held for the first time', async () => { st.t = 1; }); await look('let go', async () => { st.t = 0; }); await look('R1, a new page', () => press('r1', 'r1', 'r1')); await look('a button marked', () => press('down')); await look('back on a page', () => press('l1')); await shut(); await look('opened again', open); await shut();
  // while it is still being made everything can be pressed: a new size of text makes every word of it anew, a new picture all of it
  const tell = async () => { await fire('diagram:tell', 60); return JSON.parse(logs.filter(l => l.startsWith('DIAGRAM ')).pop().slice(8)); }, building = async () => { await fire('diagram:building', 1); return logs.filter(l => l.startsWith('BUILDING ')).pop() === 'BUILDING 1'; };
  await fire('diagram:slow:1', 60);
  for (const [what, go, ok] of [['down', () => press('down'), d => d.mark !== 'A'], ['R1', () => press('r1'), d => d.view !== 0], ['L2 held', async () => { st.t = 1; await run(1); }, d => d.view === 1]]) {
    conf.set('Settings.ButtonPictures', conf.get('Settings.ButtonPictures') === '2' ? '1' : '2'); st.c++; await run(300); st.m = 37; let was = false; for (let i = 0; i < 9 && !was; i++) was = await building(); await go(); const then = await building(), d = await tell(); st.t = 0; await run(1); check(`diagram cost: ${what} while it is being made is taken: ${was} ${then} ${d.view} ${d.mark}`, was && then && ok(d)); await shut();
  }
  await fire('diagram:slow:3', 60);
  const LIMIT = { made: 80, drawn: 900 }; for (const [what, t] of Object.entries(most)) check(`diagram cost: ${what}: ${t.made} made, ${t.drawn} drawn in one step`, t.made <= LIMIT.made && t.drawn <= LIMIT.drawn);
};
