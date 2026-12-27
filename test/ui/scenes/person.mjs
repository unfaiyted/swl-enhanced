// The game's own menu for a player, used with the controller.
export default async ({ st, conf, logs, press, run, shot, check, saw, fire, double }) => {
  const last = s => logs.filter(l => l.startsWith(s)).pop() || '', count = s => logs.filter(l => l.startsWith(s)).length;
  await fire('hud'); await fire('chatwindow'); await fire('person', 700); check('person: asks for the pad', logs.some(l => /^screen \d+ 17$/.test(l)) && st.m === 17); await run(300); await shot('150-person');
  await press('down', 'down', 'cross'); await run(300); check('person: does what a click does', last('CHOSE') === 'CHOSE Inspect' && st.m === 0 && !saw('RETICULE'));
  await fire('person', 800); await press('down', 'down', 'down', 'cross'); await run(300); check('person: past the line between groups', last('CHOSE') === 'CHOSE InviteToGroup');
  await fire('person', 800); await press('up'); await double('cross'); check('person: a double press removes nobody', count('CHOSE') === 2); await run(600); await shot('151-person-sure'); await press('cross'); await run(300); check('person: a second press does', last('CHOSE') === 'CHOSE RemoveFromGroup');
  await fire('person', 800); const n = count('PERSON closed'); st.m = 0; await run(400); check('person: Circle closes it', count('PERSON closed') === n + 1 && count('CHOSE') === 3);
  st.h = 1; st.w = 0; st.hear = true; st.chat = [[1, 'General', 'Say', 'Ann', 'hi']]; for (let i = 0; i < 80 && !saw('force_off=true'); i++) await run(100); await fire('person', 800); await press('cross'); await run(300); check('person: a message starts in our typing bar', / \/tell Ann $/.test(last('type ')) && count('CHOSE') === 3 && !saw('CHATINPUT /tell'));
  await fire('person:wait'); await fire('team'); st.i = 7; for (let i = 0; i < 2; i++) { st.u++; await run(300); } st.i = 5; st.u++; await run(900); check('person: Square on a target opens the same menu', st.m > 0 && saw('PERSON')); await shot('152-person-target'); await press('down', 'cross'); await run(300); check('person: and it works', last('CHOSE') === 'CHOSE Trade');
  conf.set('Settings.OurPrompts', '0'); st.c++; await run(1200); await fire('person', 800); check('person: can be turned off', st.m === 0);
};
