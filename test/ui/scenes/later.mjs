// The parts of the large windows come one window a frame after the start (ui/SwlPadLater.as). Nothing may be missing when one is opened before that.
export default async ({ st, logs, run, shot, check, fire, press, saw }) => {
  const read = () => { const l = logs.filter(x => x.startsWith('LATER ')).pop().split(' | '); return { left: +l[0].slice(6), w: Object.fromEntries(l.slice(1).map(x => { const [n, made, parts] = x.split(' ').map(Number); return [n, { made, parts }]; })) }; };
  const tell = async () => { await fire('later:tell', 30); return read(); }; const ALL = [1, 3, 6, 9, 12, 13, 14, 31, 34, 35];
  check('later: the start says how long it took', logs.some(l => /the interface was built in \d+ ms/.test(l)) && logs.some(l => /the parts of the windows took \d+ ms/.test(l)));
  await run(600); const full = await tell(); check('later: all are there after a moment', full.left === 0 && ALL.every(n => full.w[n].made && full.w[n].parts > 10));
  await fire('later:fresh', 0); const l = logs.findIndex(x => x.startsWith('LATER 10 ')); check('later: at the start none has parts', l >= 0 && logs[l].split(' | ').slice(1).every(x => / 0 0$/.test(x))); await run(400); const again = await tell();
  check('later: made one after the other, the same as before', again.left === 0 && ALL.every(n => again.w[n].parts === full.w[n].parts)); if (ALL.some(n => again.w[n].parts !== full.w[n].parts)) console.log('     ' + ALL.map(n => `${n}: ${full.w[n].parts} ${again.w[n].parts}`).join(', '));
  for (const n of [1, 3, 6, 9, 13, 14, 34, 35]) { st.m = n; const at = logs.length; await fire('later:fresh:' + n, 0); const now = logs.slice(at).find(x => x.startsWith('LATER ')); check(`later: ${n} opened in the first moment has its parts at once`, new RegExp(`\\| ${n} 1 (?!0\\b)\\d+`).test(now)); await run(500); await shot('95' + n + '-later'); const r = await tell(); check(`later: ${n}, and the others follow`, r.left === 0 && ALL.every(k => r.w[k].made && r.w[k].parts >= full.w[k].parts)); st.m = 0; await run(300); }
  st.m = 3; await fire('later:fresh:3', 0); await press('right', 'cross'); await run(400); check('later: a press at once arrives', st.m === 7); st.m = 0; await run(300);
};
