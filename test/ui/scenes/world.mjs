// What the player meets in the world: the game's hints with buttons instead of keys, keypads, computers, pictures and films.
export default async ({ st, conf, logs, press, run, shot, check, saw, fire }) => {
  const last = s => logs.filter(l => l.startsWith(s)).pop() || '', set = async (k, v) => { conf.set(k, v); st.c++; await run(1600); }, hints = async () => { await fire('world:hints', 100); return last('HINTS'); }; let h;
  await fire('hud'); await fire('chatwindow'); st.h = 0; await run(300);
  // hints
  await fire('world:box:Talk:F', 400); h = await hints(); check('hint: Cross in place of F, the text only hidden', h.startsWith('HINTS false,F') && h.endsWith('pictures Cross:')); await shot('300-talk');
  await fire('world:box:Open:raw', 400); h = await hints(); check('hint: also when the key is still a variable', h.endsWith('pictures Cross:'));
  await fire('world:box:Climb:E', 400); h = await hints(); check('hint: another key in the game, another button', h.startsWith('HINTS false,E') && h.endsWith('pictures R2 D-pad right:') || h.endsWith('pictures R2 Circle:')); await shot('301-other-key');
  await fire('world:box:Use:G', 400); h = await hints(); check('hint: no button on that key, the game\'s text stays', h.startsWith('HINTS true,G') && saw('keys: no button for G'));
  await fire('world:box:Empty', 300); h = await hints(); check('hint: a box without a key', !h.includes('Cross'));
  await fire('world:box:Talk:F', 300); await set('Buttons.A', 'SPACE'); await set('Buttons.Y', 'F'); h = await hints(); check('hint: follows the player\'s buttons', h.endsWith('pictures Triangle:')); await set('Buttons.A', 'F'); await set('Buttons.Y', 'SPACE');
  st.w = 4; await run(400); h = await hints(); check('hint: the key again with the keyboard', h.startsWith('HINTS true,F') && h.endsWith('pictures ')); st.w = 0; await run(400);
  await fire('world:bar'); await fire('world:overlay', 900); h = await hints(); check('hint: ability bar and the line on top', h.includes('false,false,false false') && /R2 \S+.*\|.*Press R3: *to go on playing/.test(h)); await shot('302-bar');
  await set('Settings.ButtonHints', '0'); h = await hints(); check('hint: turned off, all as it was', h.startsWith('HINTS true,F true,true,true true') && h.endsWith('pictures ')); await set('Settings.ButtonHints', '1');
  await fire('world:overlay:odd', 900); h = await hints(); check('hint: an unusual line is left alone, with a line in the log', saw('MouseModeOverlayContinue is not as expected') && / true pictures/.test(h));
  // keypads
  const mine = () => st.m === 28, count = s => logs.filter(l => l.startsWith(s)).length;
  await fire('aim'); await fire('world:keypad:metal', 1200); check('keypad: the pad goes to it', mine() && saw('world: keypad window, aiming before')); await shot('310-keypad'); check('keypad: nothing pressed by itself', !saw('PAD '));
  await press('cross'); await run(300); await press('left', 'cross'); await run(300); await press('down', 'down', 'cross'); await run(300); check('keypad: moves over the keys and presses them', count('PAD down') === 3 && logs.filter(l => /^PAD \d/.test(l)).join() === 'PAD 5,PAD 4,PAD 0');
  await press('square'); await run(300); await press('right', 'right'); await shot('311-keypad-enter'); await press('cross'); await run(300); check('keypad: Square deletes, the enter key enters', last('PAD enter') === 'PAD enter 54'); await press('triangle'); await run(300); check('keypad: Triangle enters too', count('PAD enter') === 2);
  await press('up', 'up', 'up', 'up', 'up'); await run(100); await press('cross'); await run(300); check('keypad: up to the delete key', count('PAD delete') === 2);
  let aims = count('AIM'); st.m = 0; await run(700); check('keypad: Circle leaves, back to aiming', saw('PAD closed') && st.m === 0 && count('AIM') === aims + 1);
  await fire('world:keypad:staff', 1200); await press('down', 'cross'); await run(300); await press('square'); await run(300); await shot('312-staff'); check('keypad: one without a delete key', last('PAD d') === 'PAD delete' && /^PAD [67]$/.test(logs.filter(l => /^PAD \d/.test(l)).pop())); st.m = 0; await run(700);
  await fire('world:keypad:odd', 2600); check('keypad: an unusual one is left alone, with a line in the log', st.m === 0 && saw('(keypad) is not as expected'));
  await set('Settings.OurWorld', '0'); let asks = count('screen '); await fire('world:keypad:metal', 1500); check('keypad: turned off, the game has it', count('screen ') === asks && st.m === 0); await set('Settings.OurWorld', '1'); await run(500); check('keypad: turned on again', mine()); st.m = 0; await run(600);
  await fire('world:unload', 300); h = await hints(); check('unloaded: the game\'s texts are back', h.startsWith('HINTS true,F true,true,true true'));
};
