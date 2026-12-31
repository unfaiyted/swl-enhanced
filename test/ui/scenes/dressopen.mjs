// What opening and closing the dressing room costs, step by step: milliseconds (of this computer, so only good for comparing), and what was done in the busiest step: things made and drawn, and questions to the game.
export default async ({ st, logs, run, fire, js, check, reload }) => {
  await js(`(()=>{const s=window.step;window.MS=[];window.step=async()=>{const t=realtime();await s();MS.push(realtime()-t)}})()`);
  const steps = async (ms) => { await js('MS.length=0'); await run(ms); return JSON.parse(await js('JSON.stringify(MS)')); }, top = a => Math.max(...a), mid = a => [...a].sort((x, y) => x - y)[a.length >> 1];
  const kinds = ['native.createEmptyMovieClip', 'native.createTextField', 'native.beginFill', 'native.lineTo', 'native.curveTo', 'native.removeMovieClip', 'asks.GetChildren', 'asks.NodeOwned', 'asks.NodeEquipped'];
  const cost = w => js(`p.swlcost(${JSON.stringify(w)})`), count = async ms => { await cost('start'); await run(ms); return JSON.parse(await cost('stop')); };
  const open = [], shut = [], again = []; for (let i = 0; i < 3; i++) {
    if (i) { await reload(); await js(`(()=>{const s=window.step;window.MS=[];window.step=async()=>{const t=realtime();await s();MS.push(realtime()-t)}})()`); } await fire('wardrobe:some'); await run(1500); const quiet = mid(await steps(1000));
    st.m = 29; open.push(top(await steps(1500)) - quiet); await run(1500); st.m = 0; shut.push(top(await steps(1200)) - quiet); st.m = 29; again.push(top(await steps(1500)) - quiet); st.m = 0; await run(900);
  }
  const best = a => Math.min(...a); console.log(`     longest step, ms: opened for the first time ${open}, closed ${shut}, opened again ${again}`);
  await reload(); await fire('wardrobe:some'); await run(900); await cost('wrap:SwlPadWardrobe'); await cost('dress'); await cost('peak:' + kinds.join(','));
  const show = (w, n) => { const o = {}; for (const k of kinds) o[k.replace(/^\w+\./, '')] = n['peak:' + k] || 0; console.log(`     ${w}, most in one step:`, JSON.stringify(o)); return o; };
  await run(300); st.m = 29; const a = show('opened', await count(1500)); await run(2500); st.m = 0; const b = show('closed', await count(1200)); st.m = 29; const c = show('opened again', await count(1500)); st.m = 0; await run(900);
};
