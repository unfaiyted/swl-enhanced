// Many signs of the game's map at once, as many as in the fullest places and far beyond: what each step of our UI takes, and that the work of new ones is spread over frames.
export default async ({ st, logs, run, check, js, shot, fire }) => {
  const once = async what => { const t = await js(`(()=>{const t=realtime();p.swlfire('map:${what}');return realtime()-t})()`); return t; }, least = async (what, n) => { let b = 1e9; for (let i = 0; i < 4; i++) b = Math.min(b, await once(`time:${what}:${n}`)); return b / n; };
  const count = async () => { await fire('map:signs', 0); return +logs.filter(l => l.includes('SIGNS ')).pop().split('|').pop(); }; st.marks = () => '<marks v="1" p="1" ok="0"/>'; st.i = 5; st.u++; await run(1500); const none = await count(); let v = 0;
  for (const n of [60, 250]) {
    const steps = {}; for (const kind of ['new', 'moved']) { const best = []; let parse = 1e9; for (let round = 0; round < 6; round++) { // the least of six rounds for each step: other work on this computer does not count
        if (kind === 'new') { await once(`load:0:${++v}`); await once('parse'); await once('take'); await once('time:read:1'); } await once(`load:${n}:${++v}`); parse = Math.min(parse, await once('parse')); for (let i = 0; i < 60; i++) best[i] = Math.min(best[i] ?? 1e9, await once(i ? 'time:always:1' : 'take')); }
      steps[kind] = { parse, longest: Math.max(...best), steps: best.slice(0, 30).join(" "), sum: best.reduce((a, b) => a + b, 0) }; check(`${n} signs, ${kind}: all there after some frames`, await count() === none + n); check(`${n} signs, ${kind}: no step much longer than the others: ${steps[kind].longest} ms`, steps[kind].longest <= (n > 100 ? 16 : 8)); }
    const each = {}; for (const w of ['draw', 'read', 'add', 'near', 'always']) each[w] = +(await least(w, 20)).toFixed(2); console.log(`     ${n} signs, ms: ${JSON.stringify(steps)}; again and again ${JSON.stringify(each)}`);
  }
  await run(500); await shot('ml1'); await once(`load:250:${++v}`); await once('parse'); await fire('map:place:1100', 0); await run(1500); await fire('map:place:3030', 0); await run(300); check('another place and back: none of the old ones', await count() <= none);
  await once(`load:250:${++v}`); await once('parse'); await once('take'); for (let i = 0; i < 60; i++) await once('time:always:1'); await fire('map:grown', 0); const most = +logs.filter(l => l.includes('GROWN ')).pop().split('GROWN ').pop(); check(`new signs come a few in a step, at most ${most}`, most > 0 && most <= 12 && await count() === none + 250);
};
