// One scenario for drive.mjs. t: st (DLL state), conf (settings), logs, press(...buttons), run(ms), shot(name), check(what, ok), saw(text)
export default async ({ st, conf, logs, press, run, shot, check, saw }) => {
  st.t = 2; await run(700); await shot('2-r2'); st.t = 1; await run(700); await shot('3-l2'); st.t = 0;
  st.u++; await run(300); check('item press uses the item once', logs.filter(l => l === 'USED bag position 2').length === 1);
  st.i = 7000003; st.u++; await run(300); check('non-shortcut item is refused', saw('item 7000003 is not in the bag') && !saw('position 3'));
  st.m = 1; await run(400); await shot('4-editor');
  for (let i = 0; i < 4; i++) await press('right'); for (let i = 0; i < 3; i++) await press('right'); await shot('5-moved');
  const before = new Map(conf); await press('cross', 'left', 'cross'); await run(700); const diff = [...conf].filter(([k, v]) => before.get(k) !== v); console.log('     swap:', JSON.stringify(diff)); check('move swaps two slots', diff.length === 2 && before.get(diff[0][0]) === diff[1][1] && before.get(diff[1][0]) === diff[0][1]);
  await press('square'); await shot('6-picker'); const b2 = new Map(conf); await press('up', 'down'); for (let i = 0; i < 60 && ![...conf].some(([, v]) => v.startsWith('ITEM')) && i < 1; i++) { await press('left', 'left', 'left', 'left', 'down'); } await press('cross'); await run(700);
  console.log('     assigned:', JSON.stringify([...conf].filter(([k, v]) => b2.get(k) !== v))); check('bag item assigned', [...conf].some(([k, v]) => /^Hold/.test(k) && /^ITEM\d+$/.test(v))); await shot('7-item');
  await press('r1'); await shot('8-buttons'); await press('r1', 'down', 'right', 'right'); await shot('9-look'); await run(700); check('size changed', conf.get('Bar.Scale') === '110');
  await press('square'); await run(700); check('square restores default', conf.get('Bar.Scale') === '100');
  await press('r1', 'down', 'down', 'cross'); await shot('10-hud'); await run(700); check('hud toggle', conf.get('HUD.WeaponEnergy') === '1' && saw('dv left_energy=true'));
  await press('r1'); await shot('19-questset'); await press('r1', 'r1', 'r1', 'r1', 'r1', 'r1', 'right'); await shot('11-sticks'); st.m = 0; await run(700); check('saved on close', conf.get('Settings.LookSpeedX') === '1150'); await shot('12-closed');
  st.m = 2; await run(500); await shot('13-bags'); await press('right', 'cross'); check('bag: use', logs.filter(l => l === 'USED bag position 1').length === 1);
  await press('triangle', 'down', 'right', 'cross'); check('bag: move', saw('MOVE 1 to 12')); for (let i = 0; i < 8; i++) await press('down'); await shot('14-bags-end');
  await press('r1', 'r1'); await shot('15-gear'); await press('square'); check('bag: weapon refused for hotbar', !saw('ITEM7000003')); await press('l1'); await press('right', 'right', 'square', 'cross', 'right', 'right'); await shot('16-place'); await press('cross'); await run(500);
  check('bag: placed on hotbar', [...conf].filter(([, v]) => /^ITEM/.test(v)).length === 2); st.m = 0; await run(300);
  st.t = 1; await run(500); st.p = 53; await run(170); await shot('16b-pressed'); await run(700); st.t = 0; await run(300); await shot('16c-after');
  st.m = 3; await run(400); await shot('17-hub'); await press('down', 'right', 'cross'); await run(200); await run(300); check('hub: opens the map window', st.m === 18); await shot('17b-map'); st.m = 0; await run(200);
  st.m = 3; await run(300); { const used = () => logs.filter(l => l.startsWith('USED')).length, was = used(); await press('up', 'left', 'cross'); await run(200); check('hub: opening bags uses nothing', used() === was); await press('cross'); check('hub: switches to bags', used() === was + 1); } st.m = 0; await run(300); await shot('18-end');
};
