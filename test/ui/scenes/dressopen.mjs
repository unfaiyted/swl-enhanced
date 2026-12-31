// What opening and closing the dressing room costs, step by step: milliseconds (of this computer, so only good for comparing), and what was done in the busiest step: things made and drawn, and questions to the game.
export default async ({ st, logs, run, fire, js, check, reload }) => {
  await js(`(()=>{const s=window.step;window.MS=[];window.step=async()=>{const t=realtime();await s();MS.push(realtime()-t)}})()`);
  const steps = async (ms) => { await js('MS.length=0'); await run(ms); return JSON.parse(await js('JSON.stringify(MS)')); }, mid = a => [...a].sort((x, y) => x - y)[a.length >> 1];
  const kinds = ['native.createEmptyMovieClip', 'native.createTextField', 'native.beginFill', 'native.lineTo', 'native.curveTo', 'native.removeMovieClip', 'asks.GetChildren', 'asks.NodeOwned', 'asks.NodeEquipped'];
  const cost = w => js(`p.swlcost(${JSON.stringify(w)})`), count = async ms => { await cost('start'); await run(ms); return JSON.parse(await cost('stop')); };
  const at = []; for (let i = 0; i < 5; i++) {
    if (i) { await reload(); await js(`(()=>{const s=window.step;window.MS=[];window.step=async()=>{const t=realtime();await s();MS.push(realtime()-t)}})()`); } await fire('wardrobe:some'); await run(1500); const quiet = mid(await steps(1000)); const some = async ms => { const all = await steps(ms); at.push(all.map(t => t - quiet)); };
    st.m = 29; await some(1500); await run(1500); st.m = 0; await some(1200); st.m = 29; await some(1500); st.m = 0; await run(900);
  }
  // A step of the same number in every round: the least of the five is what our work takes, the rest is this computer being busy with something else.
  const real = w => { const a = at.filter((x, i) => i % 3 === w), n = Math.min(...a.map(x => x.length)), o = []; for (let k = 0; k < n; k++) o.push(Math.min(...a.map(x => x[k]))); return o.map((t, k) => [t, k]).sort((x, y) => y[0] - x[0]).slice(0, 4); };
  const took = ['opened for the first time', 'closed', 'opened again'].map((w, i) => { const r = real(i); console.log(`     ${w}: longest step ${r[0][0]} ms; then`, r.map(e => `${e[0]} (step ${e[1]})`).join(', ')); return r[0][0]; }); if (process.env.MEASURE) check('no step of ours is a hitch', took.every(t => t <= 4)); // only on a computer that does nothing else
  await reload(); await fire('wardrobe:some'); await run(900); await cost('wrap:SwlPadWardrobe'); await cost('dress'); await cost('peak:' + kinds.join(','));
  const show = (w, n) => { const o = {}; for (const k of kinds) o[k.replace(/^\w+\./, '')] = n['peak:' + k] || 0; console.log(`     ${w}, most in one step:`, JSON.stringify(o)); return o; };
  await run(300); st.m = 29; const a = show('opened', await count(1500)); await run(2500); st.m = 0; const b = show('closed', await count(1200)); st.m = 29; const c = show('opened again', await count(1500)); st.m = 0; await run(900);
  // The work itself is the same on every computer, so this is what fails when somebody puts everything back into one step.
  for (const [w, o] of [['opened', a], ['closed', b], ['opened again', c]]) check(w + ': the work is spread over the steps', o.createEmptyMovieClip <= 80 && o.createTextField <= 45 && o.lineTo + o.curveTo <= 400 && o.GetChildren <= 14 && o.NodeOwned <= 90);
  await reload(); await fire('wardrobe:some'); await run(900); await js('MS=[];(()=>{const s=window.step;window.step=async()=>{await s();MS.push(1)}})()'); st.m = 29; for (let i = 0; i < 60; i++) { await fire('ui:screens.29.list.items.length', 30); if (+logs.filter(l => l.startsWith('UI ')).pop().slice(3) > 0) break; } const n = +await js('MS.length'); console.log(`     the list is there after ${n} frames`); check('the list comes soon', n > 5 && n < 150); st.m = 0; await run(900);
};
