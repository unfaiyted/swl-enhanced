// Second half of the quest scenario: news on the HUD, mission reports, very long and empty lists. One scenario for drive.mjs.
export default async ({ st, conf, logs, press, run, shot, check, saw }) => {
  const count = s => logs.filter(l => l.startsWith(s)).length; let events = 0; const event = async (what, ms = 1500) => { conf.set('Quests.TestEvent', ++events + ' ' + what); st.c++; await run(ms); }; const show = async m => { st.m = m; await run(350); };
  // news on the HUD
  await run(9000 - 0); await event('progress', 700); await shot('40-progress'); await event('new', 700); await shot('41-new'); await event('tier', 700); await event('finish', 700); await shot('42-finished'); await event('done', 700); await shot('43-done'); await run(9000); await shot('44-calm');
  // reports
  conf.set('Quests.HandIn', '0'); st.c++; await run(400); // the way over the quest window; from the list itself: turnin.mjs
  await show(5); for (let i = 0; i < 9; i++) await press('up'); await shot('45-report-row'); await show(0); await show(5); await press('cross'); await run(300); await shot('46-reports'); check('reports: opened, nothing accepted yet', saw('REPORTS OPENED') && !saw('ACCEPT'));
  await press('square'); await run(700); await shot('47-report-items'); check('reports: item tooltip', saw('TIP 6')); await press('cross'); check('reports: leaving the items accepts nothing', !saw('ACCEPT')); await press('cross'); await run(500); check('reports: one press, one report', count('ACCEPT') === 1 && saw('ACCEPT 701 undefined')); await shot('48-next-report');
  await event('full', 300); await press('cross', 'cross'); await run(300); check('reports: full bags are said', count('ACCEPT 702') === 2); await shot('49-full'); await press('triangle'); check('reports: Triangle does not', !logs.some(l => /^press \d+ CTRL\+R$/.test(l))); await press('r3'); check('reports: the game\'s own window', logs.some(l => /^press \d+ CTRL\+R$/.test(l))); check('reports: the game\'s tracker is told', saw('REPORTS CLOSED')); await show(0);
  // very many, and none at all
  await event('many'); await shot('50-many'); await show(5); for (let i = 0; i < 22; i++) await press('down'); await shot('51-many-focus'); await show(0); await show(4); await shot('52-many-window'); await show(0);
  await event('none', 1500); await run(3500); await shot('53-none'); await show(5); await shot('54-none-focus'); await press('cross', 'square', 'triangle'); await show(0); await show(4); await shot('55-none-window'); await press('cross', 'square', 'right', 'triangle', 'cross', 'triangle', 'r1', 'triangle', 'cross', 'triangle', 'r1', 'cross', 'triangle', 'triangle', 'r1', 'cross', 'square', 'triangle'); await shot('56-none-reports'); await show(0);
};
