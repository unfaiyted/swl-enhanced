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
  await fire('world:unload', 300); h = await hints(); check('unloaded: the game\'s texts are back', h.startsWith('HINTS true,F true,true,true true'));
};
