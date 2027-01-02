// The buttons as PlayStation or Xbox draws them: by the controller or as chosen, at once while playing, in open windows and before the world. The shapes themselves are only in the pictures (SHOTS), the names are checked
export default async ({ st, conf, logs, press, run, shot, check, saw, fire, js, setting, reload }) => {
  const said = () => logs.filter(l => l.startsWith('buttons: ')), set = async (k, v, ms = 900) => { conf.set(k, String(v)); st.c++; await run(ms); };
  const texts = async () => { const from = logs.length; await js('p.swltexts()'); await run(60); const t = logs.slice(from).filter(l => l.startsWith('TEXTS /')).map(l => l.split('\t').pop()); for (let i = logs.length - 1; i >= from; i--) if (logs[i].startsWith('TEXTS')) logs.splice(i, 1); return t; }, has = async (...w) => { const t = await texts(); return w.every(x => t.includes(x)); };
  check('pictures: PlayStation without a word', !said().length && await has('L2', 'R2')); await shot('1000-shapes');
  // another controller is plugged in while playing
  st.pad = 2; await run(300); check('pictures: an Xbox controller, at once', said().length === 1 && said()[0] === 'buttons: Xbox' && await has('LT', 'RT') && !await has('L2')); await shot('1001-letters'); await run(1500); check('pictures: drawn once, not in every step', said().length === 1);
  st.pad = 1; await run(300); check('pictures: and back', said().length === 2 && await has('L2', 'R2') && !await has('LT')); await shot('1002-back');
  // the setting, in an open window
  st.m = 35; await run(600); check('pictures: names in the rows', await has('What L2 and R2 do: the hotbar')); st.pad = 2; await run(400); check('pictures: they change while the window is open', await has('What LT and RT do: the hotbar')); st.pad = 1; await run(400); const n0 = said().length;
  check('pictures: the setting is there', await setting('Settings.ButtonPictures') && await has('By the controller')); await shot('1003-setting');
  await press('left', 'left'); await run(600); check('pictures: Xbox chosen', conf.get('Settings.ButtonPictures') === '2' && await has('LB', 'RB')); await shot('1004-setting-xbox');
  st.pad = 2; await run(400); st.pad = 1; await run(400); check('pictures: chosen, so the controller does not matter', said().length === n0 + 1 && await has('LT'));
  await press('left'); await run(600); check('pictures: PlayStation chosen', conf.get('Settings.ButtonPictures') === '1' && await has('L1', 'R1')); st.pad = 2; await run(400); check('pictures: also with an Xbox controller', said().length === n0 + 2 && await has('L2'));
  await press('left'); await run(600); check('pictures: by the controller again', conf.get('Settings.ButtonPictures') === '0' && said().pop() === 'buttons: Xbox' && await has('LT')); st.m = 0; await run(400);
  // the windows with many buttons, in both ways, once made and then changed while they are open
  for (const [m, n] of [[3, 'menu'], [34, 'hotbar'], [2, 'bags'], [8, 'abilities'], [26, 'crafting'], [18, 'map']]) { st.pad = 2; st.m = m; await run(900); await shot(`1010-${n}-xbox`); const x = await texts(); st.pad = 1; await run(400); await shot(`1011-${n}-shapes`); const p = await texts(); check(`pictures: ${n}, no name of the other kind stays`, !p.some(t => /^(LB|RB|LT|RT)$/.test(t)) && !x.some(t => /^(L1|R1|L2|R2)$/.test(t))); st.m = 0; await run(400); }
  // our pictures in the game's own displays: the touchpad opens what was found, so the notice shows it
  st.pad = 2; await run(400); await set('Settings.ButtonHints', 1); await set('Settings.TabTarget', 1); await set('TabTarget.Touch', 'FOCUS'); await fire('lore:some'); await fire('lore:notice:20112', 700); await shot('1020-notice-xbox'); st.pad = 1; await run(700); await shot('1021-notice-shapes'); await fire('lore:noticeoff'); await run(3600); /* so long the touchpad still opens what was found */
  // the touchpad's way through the parts of the screen: a short press of View comes as that button
  st.pad = 2; st.m = 5; await run(500); const to = logs.length; await press('touch'); await run(400); check('pictures: View goes on to the next part', logs.slice(to).some(l => /^now \d+ \d+ \d+$/.test(l))); st.m = 0; await run(400);
  // after a reload, and before the world
  await reload(); check('pictures: after a reload as the controller is', said().pop() === 'buttons: Xbox' && await has('LT', 'RT'));
  await fire('before:start'); await run(500); st.l = 2; await fire('before:list'); await run(900); await shot('1030-characters-xbox'); st.pad = 1; await run(500); await shot('1031-characters-shapes'); st.pad = 2; await fire('before:create:1'); await run(900); await shot('1032-create-xbox'); st.l = 0;
  // an older DLL says nothing about it
  st.old = true; const n = said().length; await run(900); check('pictures: an older core changes nothing', said().length === n); st.old = false;
};
