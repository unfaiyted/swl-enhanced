// Pictures and recordings that belong to a step of a quest: one button in the quest window and in the list on the screen, and back to the same quest afterwards.
export default async ({ st, conf, logs, press, run, shot, check, saw, fire }) => {
  const hint = async () => { await fire('hint', 60); return logs.filter(l => l.startsWith('HINT ')).pop().slice(5); }, count = s => logs.filter(l => l.startsWith(s)).length, last = s => logs.filter(l => l.startsWith(s)).pop() || ''; const show = async m => { st.m = m; await run(400); };
  const at = async () => { await fire('questat', 60); return last('QUESTAT').slice(8); };
  await run(600); await show(5); for (let i = 0; i < 8; i++) await press('up'); await press('down', 'cross'); await run(300); await show(0);
  await show(4); const first = await at(); check('starts at a quest: ' + first, first === '0 101'); check('an older one: the button names it: ' + await hint(), (await hint()).includes('Triangle: play the recording')); await shot('400-older');
  conf.set('Quests.TestEvent', '1 pictured'); st.c++; await run(1200); check('a picture for this step: ' + await hint(), (await hint()).includes('Triangle: look at the picture')); await shot('401-picture');
  await press('triangle'); check('opens it, and makes room', last('MEDIA 1') === 'MEDIA 1000624 5003' && st.m === 0); await run(300); await fire('world:media:page', 1200); check('the picture has its buttons', st.m === 28); await shot('402-open');
  st.m = st.light = 0; await run(1200); check('closed: back at the quest', saw('MEDIA closed') && st.m === 4 && await at() === '0 101');
  // from the page of completed quests
  await press('r1', 'r1'); await run(400); await press('down', 'down', 'cross'); await run(400); for (let i = 0; i < 5 && !(await hint()).includes('Triangle'); i++) { await press('down'); await run(100); } const done = await at(); await press('triangle'); check('completed: has one too: ' + done, last('MEDIA 1') === 'MEDIA 1000624 5009' && done.startsWith('2 ')); await fire('world:media:page', 1200); st.m = st.light = 0; await run(2000); check('completed: back at the same one: ' + await at(), st.m === 4 && await at() === done);
  // the game shows nothing after all: nothing comes back by itself
  await show(0); await show(4); await press('triangle'); await run(7000); check('no picture came: nothing opens by itself', st.m === 0);
  await show(4); await press('triangle'); await fire('world:media:page', 1200); await fire('prompt:fight:on'); st.m = st.light = 0; await run(1200); check('not in a fight', st.m === 0); await fire('prompt:fight:off');
  // the list on the screen
  await show(5); for (let i = 0; i < 8; i++) await press('up'); await run(200); await shot('403-list'); const m = count('MEDIA 1000624 5003'); for (let i = 0; i < 6 && !(await hint()).includes('look at the picture'); i++) await press('down'); check('list: names it: ' + await hint(), (await hint()).includes('look at the picture')); await press('triangle'); await run(300); check('list: opens it', count('MEDIA 1000624 5003') === m + 1 && st.m === 0); await fire('world:media:page', 1200); st.m = st.light = 0; await run(1200); check('list: afterwards you are back in the game', st.m === 0);
};
