// Where a quest wants you to look: the red circles on our map, small and large
export default async ({ st, conf, logs, run, check, press, fire, shot }) => {
  const now = async () => { await fire('map:areas', 200); const [a, info, k] = logs.filter(l => l.includes('AREAS ')).pop().split('AREAS ').pop().split('|'); return { a: Object.fromEntries(a.split(' ').filter(Boolean).map(x => { const [id, v, r, arrow] = x.split(','); return [id, { seen: v === 'true', r: +r, arrow: arrow === 'true' }]; })), info, k: +k }; };
  const round = (o, r) => o && o.seen && Math.abs(o.r - r) <= 1.5;
  await run(400); await fire('map'); await run(300); st.i = 5; st.u++; await run(900); await fire('map:add:z:Quest_Story:350:420::0:25', 200); await run(900); let s = await now(); console.log('     ', JSON.stringify(s));
  check('area: as wide as the game says, around a quest that is not tracked too', round(s.a.wd, 40) && round(s.a.wz, 25)); check('area: none where the game gives none', Object.keys(s.a).length === 2); await shot('970-small', { x: 0, y: 40, width: 480, height: 420 });
  st.z = '101010201'; await run(500); st.z = null; await run(300); let t = await now(); check('area: grows with the map', t.k > s.k && round(t.a.wz, 25));
  await press('r3'); await run(500); await press('triangle'); await run(1500); s = await now(); check('area: on the large map', round(s.a.wd, 40)); await shot('971-large');
  await press('circle'); await run(500); await fire('map:at:400:560'); await run(900); s = await now(); await shot('972-edge', { x: 0, y: 40, width: 480, height: 420 }); await fire('map:at:400:490'); await run(900); s = await now(); check('area: around you', round(s.a.wd, 40));
  { let i = 0; while (i++ < 8 && !/in the area/.test((await now()).info)) { await press(i % 2 ? 'up' : 'down'); await run(200); } } s = await now(); check(`area: it says that you are there: ${s.info}`, /you are in the area/.test(s.info)); await shot('973-inside', { x: 0, y: 40, width: 480, height: 420 });
  await fire('map:gone:z'); await run(900); s = await now(); check('area: goes with its marker', !s.a.wz && !!s.a.wd);
  conf.set('Map.Areas', '0'); st.c++; await run(900); s = await now(); check('area: can be switched off', !Object.values(s.a).some(x => x.seen)); conf.set('Map.Areas', '1'); st.c++; await run(900); s = await now(); check('area: and on again', round(s.a.wd, 40));
};
