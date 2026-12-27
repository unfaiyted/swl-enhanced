// The character screen, against test/ui/stubs/GearStub.as (switched on by Test.Gear)
export default async ({ st, conf, logs, press, run, shot, check, saw , double }) => {
  const count = s => logs.filter(l => l.startsWith(s)).length, last = s => logs.filter(l => l.startsWith(s)).pop(), openTips = () => count('TIP ') - count('TIPCLOSE');
  conf.set('Test.Gear', '1'); st.c++; await run(700); check('gear: stand-ins ready', saw('GEARSTUB ready'));
  st.m = 7; await run(900); await shot('30-gear'); check('gear: tooltip of the worn weapon', last('TIP ') === 'TIP Fiery Shotgun of Relentless Destruction Mk III'); check('gear: reports real values', saw('gear: 31 fits 31'));
  await press('cross'); await run(600); await shot('31-gear-choose'); check('gear: best item first, compared', last('TIP ').startsWith('TIP Hammer of Woe + WORN Fiery Shotgun')); check('gear: one tooltip at a time', openTips() === 1);
  await double('cross'); await run(700); check('gear: weapon goes to the chosen slot, once', count('ADD ') === 1 && saw('ADD 2:3 to 1:31')); await shot('32-gear-equipped');
  await press('square', 'down', 'cross'); await run(500); await press('cross'); await run(600); check('gear: second weapon slot', saw('ADD 2:3 to 1:32'));
  // now in the bag list of the second slot: find the unbound pistol (last), the refusing rifle and the asking axe
  await press('up', 'cross'); await run(200); await shot('33-gear-bind'); check('gear: unbound item asks first', count('ADD ') === 2); await press('down', 'up'); await press('cross'); check('gear: moving away cancels the question', count('ADD ') === 2); await press('cross'); await run(600); check('gear: second press equips it', count('ADD ') === 3 && saw('ADD 2:4 to 1:32'));
  await press('square'); await press('triangle'); await run(600); check('gear: take off by using the worn item', saw('USEWORN 32')); await shot('34-gear-empty');
  await press('down'); await run(500); await press('triangle'); await run(600); check('gear: gadget is moved, never fired', saw('ADD 1:33 to 2:') && !saw('GADGET FIRED')); await press('triangle'); check('gear: empty slot takes nothing off', count('ADD ') === 4);
  await press('down', 'cross'); await run(200); await shot('35-gear-head'); await press('down', 'right'); await run(300); await press('cross'); await run(600); check('gear: talisman equips by use', saw('USE 9')); await shot('36-gear-major'); await press('left');
  await press('down', 'down', 'down', 'down', 'cross'); await run(500); for (let i = 0; i < 12; i++) await press('down'); await run(500); await shot('37-gear-scroll'); await press('left');
  await press('r1'); await run(500); await shot('38-stats'); check('gear: no tooltip on other pages', openTips() === 0); check('gear: stats refreshed', saw('SKILLS refreshed')); for (let i = 0; i < 6; i++) await press('down'); await shot('39-stats-desc'); await press('up', 'up', 'up', 'up', 'up', 'up', 'up'); await shot('40-stats-end');
  await press('r1'); await run(300); await shot('41-sets'); await press('down', 'square'); await run(200); check('gear: overwriting asks first', count('SAVE') === 0); await shot('42-sets-ask'); await press('square'); check('gear: overwrites the whole set', saw('SAVE Solo undefined'));
  await press('down', 'cross'); await run(300); check('gear: saves as a new set', saw('SAVE Set 1 undefined')); await shot('43-sets-saved'); await press('up', 'up', 'cross'); await run(300); check('gear: equips a set', saw('USESET')); await shot('44-sets-error'); check('gear: never deletes', !saw('DELETE'));
  await press('r1', 'up'); await run(700); check('gear: tooltip is back', openTips() === 1); st.m = 0; await run(300); check('gear: closing closes the tooltip', openTips() === 0);
  // items that are refused, or make the game ask
  st.m = 7; await run(400); const pick = async name => { for (let i = 0; i < 8; i++) { await run(550); if (last('TIP ').startsWith('TIP ' + name)) return true; await press('down'); } return false; };
  for (let i = 0; i < 12 && !(last('TIP ') || '').startsWith('TIP Fiery') && !(last('TIP ') || '').startsWith('TIP Hammer'); i++) { await press('up'); await run(450); }
  await press('cross'); check('gear: finds the refused item', await pick('Refused Rifle')); await press('cross'); await run(2600); await shot('45-refused');
  check('gear: finds the asking item', await pick('Asking Axe')); await press('cross'); await run(300); check('gear: makes way for the game\'s question', logs.some(l => /^press \d+ NONE$/.test(l)) && openTips() === 0); await shot('46-asked'); st.m = 0; await run(300);
};
