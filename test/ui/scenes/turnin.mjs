// Mission reports handed in from the quest list on the HUD, without the quest window
export default async ({ st, conf, logs, press, run, shot, check, saw }) => {
  const count = s => logs.filter(l => l.startsWith(s)).length; let events = 50; const event = async (what, ms = 700) => { conf.set('Quests.TestEvent', ++events + ' ' + what); st.c++; await run(ms); };
  await run(900); await shot('980-turnin-calm'); st.m = 5; await run(400); for (let i = 0; i < 9; i++) await press('up'); await shot('981-turnin'); check('turn in: selecting sends nothing', !saw('ACCEPT'));
  await press('cross'); await run(100); await press('cross'); await run(100); check('turn in: one press, one report, and a quick second press does nothing', count('ACCEPT') === 1 && saw('ACCEPT 701 undefined') && st.m === 5); check('turn in: the server is told first', logs.findIndex(l => l.startsWith('REPORTS OPENED')) < logs.findIndex(l => l.startsWith('ACCEPT')) && saw('REPORTS OPENED')); check('turn in: not said to be over yet', !saw('REPORTS CLOSED'));
  await run(900); await shot('982-turnin-next'); await event('full', 300); await press('cross'); await run(300); check('turn in: the next one, and full bags are said', count('ACCEPT 702') === 1 && st.m === 5); await shot('983-turnin-full');
  await event('full', 300); await run(500); await press('triangle'); await run(300); check('turn in: Triangle reads it first', st.m === 4 && count('ACCEPT') === 2); await shot('984-turnin-read'); st.m = 0; await run(300);
};
