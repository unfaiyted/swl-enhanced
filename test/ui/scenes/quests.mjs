// One scenario for drive.mjs. t: st (DLL state), conf (settings), logs, press(...buttons), run(ms), shot(name), check(what, ok), saw(text)
export default async ({ st, conf, logs, press, run, shot, check, saw }) => {
  const count = s => logs.filter(l => l.startsWith(s)).length; const show = async m => { st.m = m; await run(350); };
  // the list on the HUD, focused and not
  await run(600); await shot('20-tracker'); await show(5); await press('down', 'down', 'down', 'down'); await shot('21-tracker-focus'); await press('cross'); await run(200); check('tracker: cross tracks', saw('dv ActiveQuestID=102')); await shot('22-tracked');
  await press('triangle'); await run(300); await shot('23-quests'); check('tracker: triangle opens the quest without acting on it', !saw('MAP') && !saw('PAUSE'));
  // pausing asks first
  await press('triangle'); await shot('24-actions'); await press('up', 'up', 'cross'); check('quests: pause asks first', !saw('PAUSE')); await shot('24-sure'); await press('up', 'down', 'cross'); check('quests: moving away forgets the question', !saw('PAUSE')); await run(300); await press('cross'); check('quests: pause', count('PAUSE 102') === 1);
  await press('r1'); await run(200); await shot('25-paused'); check('completed quests are not loaded before their page', !saw('COMPLETED'));
  // completed, by region
  await press('r1'); await run(200); await shot('30-regions'); await press('down', 'down', 'cross'); await run(200); await press('down', 'down', 'down', 'down'); await shot('31-region'); await run(2500); check('completed: loaded once', count('COMPLETED') === 1); await press('up', 'up', 'up', 'up', 'up', 'up', 'cross', 'down'); await shot('32-cooldown'); st.m = 0; await run(300);
  // the tracked quest: text, attached media, rewards, sharing, sorting, map
  await show(5); for (let i = 0; i < 8; i++) await press('up'); await press('down', 'down', 'cross'); await run(200); await show(0); await show(4); await press('down', 'up', 'down', 'cross'); await run(200); await shot('33-main'); await press('right', 'right'); await shot('34-scrolled'); await run(2200); await shot('34-still-scrolled');
  await press('triangle'); await shot('35-actions'); await press('down', 'cross'); await run(900); await shot('36-look'); check('quests: reward tooltip', saw('TIP 3')); await press('right'); await run(700); check('quests: tooltip follows', saw('TIPCLOSE') && saw('TIP 4')); await press('cross');
  await press('triangle', 'down', 'down', 'down', 'down', 'cross'); await run(200); check('quests: share', count('SHARE 101') === 1); await press('triangle', 'up', 'cross'); await run(700); check('quests: sorting is saved', conf.get('Quests.Sort') === '1'); await press('cross', 'cross', 'cross'); await run(600); check('quests: sorting goes round', conf.get('Quests.Sort') === '0'); await press('triangle');
  await press('triangle', 'down', 'down', 'cross'); await run(300); check('quests: media', saw('MEDIA 1000624 5001')); st.m = 0; await run(300); await show(4); await press('square'); check('quests: map', count('MAP') === 1); await show(0);
  st.m = 6; await run(300); await shot('26-travel'); await press('cross'); check('teleport: the hub is on top', saw('TELEPORT 31')); st.m = 0; await run(200); st.m = 6; await run(200); for (let i = 0; i < 4; i++) await press('down'); await press('cross'); check('teleport: locked place refused', logs.filter(l => l.startsWith('TELEPORT')).length === 1); st.m = 0; await run(200);
};
