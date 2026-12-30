// Windows closed for a while are taken away, and work as ever when they are opened again.
export default async ({ st, logs, run, shot, check, js, press }) => {
  const count = async () => (await js(`p.swlcost('count')`)).split(',').reduce((a, x) => a + +x.split(' ')[1], 0), gone = () => logs.filter(l => /was closed for a while/.test(l)).map(l => +l.match(/window (\d+)/)[1]);
  const open = async (m, ms = 900) => { st.m = m; await run(ms); }, shut = async () => { st.m = 0; await run(400); }, ALL = [2, 4, 7, 8, 19, 22, 23, 25, 1, 34, 35];
  await run(2500); const first = await count(); await js(`p.swlcost('idle:4000:600000')`);
  await open(2); await run(6000); check('idle: an open window stays', gone().length === 0); await shot('900-bags'); await shut(); await run(2000); check('idle: nor does it go at once', gone().length === 0);
  const full = await count(); await run(4000); const after = await count(); console.log(`     elements: ${first} at the start, ${full} with the bags, ${after} afterwards`); check('idle: closed for a while, its parts are gone', gone().join() === '2' && after < first + 60 && full > first + 500);
  await open(2); await shot('901-bags-again'); check('idle: opened again, all is there', await count() > first + 500); await shut(); await run(6000);
  let most = first; for (let round = 0; round < 2; round++) { for (const m of ALL) { await open(m, 700); if (round) await shot('91' + ALL.indexOf(m) + '-again-' + m); await shut(); } most = Math.max(most, await count()); await run(12000); } const g = gone();
  check('idle: every window goes, and goes again after a second time', ALL.every(m => g.filter(x => x === m).length >= 2)); const end = await count(); console.log(`     elements: ${most} at most, ${end} at the end`); check('idle: nothing piles up', end < first + 150);
  await js(`p.swlcost('idle:600000:1500')`); const before = gone().length; for (const m of ALL.slice(0, 5)) { await open(m, 500); await shut(); } await run(8000); check('idle: with many built the oldest go sooner, four may stay', gone().length === before + 1);
  await js(`p.swlcost('idle:4000:600000')`); await open(1); await press('r1'); await run(400); await shot('902-settings'); await shut(); const had = gone().filter(x => x === 1).length; await run(60000); check('idle: the settings go too', gone().filter(x => x === 1).length > had); await open(1); await shot('903-settings-again'); // the same page
};
