// The character screen, against test/ui/stubs/GearStub.as (switched on by Test.Gear)
import fs from 'node:fs';
export default async ({ st, conf, logs, press, run, shot, check, saw, fire, double }) => {
  const hint = async () => { await fire('hint', 60); return logs.filter(l => l.startsWith('HINT ')).pop().slice(5); }; const YES = v => new RegExp('^Cross: ' + v + ' +Square: no +Circle: back$');
  const msg = async () => { await fire('said', 60); return logs.filter(l => l.startsWith('SAID ')).pop().slice(5); };
  const count = s => logs.filter(l => l.startsWith(s)).length, last = s => logs.filter(l => l.startsWith(s)).pop(), openTips = () => count('TIP ') - count('TIPCLOSE');
  { // the ways between the places: every one leads somewhere, back again, and to every other
    const src = fs.readFileSync(new URL('../../../ui/SwlPadGearFigure.as', import.meta.url), 'utf8'), next = JSON.parse(src.match(/NEXT:Array = (\[\[.*?\]\])/)[1]);
    const reach = from => { const all = new Set([from]); for (const a of all) next[a].forEach(b => all.add(b)); return all.size; };
    check('gear: no place is a dead end', next.length === 16 && next.every((n, i) => n.length === 4 && n.every(b => b !== i && b >= 0 && b < 16) && reach(i) === 16)); }
  conf.set('Test.Gear', '1'); st.c++; await run(700); check('gear: stand-ins ready', saw('GEARSTUB ready'));
  st.m = 7; await run(900); await shot('30-gear'); check('gear: tooltip of the worn head talisman', last('TIP ') === 'TIP Crown of Energy'); check('gear: reports real values', saw('gear: 31 fits 31')); check('gear: finds the rank as the game does', saw('gear: rank 522, title 513')); check('gear: values refreshed', saw('SKILLS refreshed'));
  // down the middle, over the upgrade button to the first weapon
  await press('down', 'down', 'down'); await run(500); await shot('30b-gear-waist'); await press('down'); await run(200); await shot('30c-gear-upgrade'); await press('down'); await run(500); check('gear: down the figure to the weapon', last('TIP ').startsWith('TIP Fiery Shotgun'));
  await press('cross'); await run(600); await shot('31-gear-choose'); check('gear: best item first, compared', last('TIP ').startsWith('TIP Hammer of Woe + WORN Fiery Shotgun')); check('gear: one tooltip at a time', openTips() === 1);
  await double('cross'); await run(700); check('gear: weapon goes to the chosen slot, once', count('ADD ') === 1 && saw('ADD 2:3 to 1:31')); check('gear: equipped is green', (await msg()) === 'good Equipped.'); await shot('32-gear-equipped');
  await press('square', 'right', 'cross'); await run(500); await press('cross'); await run(600); check('gear: second weapon slot', saw('ADD 2:3 to 1:32'));
  // now in the bag list of the second slot: find the unbound pistol (last), the refusing rifle and the asking axe
  await press('up', 'cross'); await run(200); await shot('33-gear-bind'); check('gear: unbound item asks first', count('ADD ') === 2); await press('down', 'up'); await press('cross'); check('gear: moving away cancels the question', count('ADD ') === 2); await run(500); await press('cross'); await run(600); check('gear: second press equips it', count('ADD ') === 3 && saw('ADD 2:4 to 1:32'));
  await press('square'); await press('triangle'); await run(600); check('gear: take off by using the worn item', saw('USEWORN 32')); await shot('34-gear-empty');
  // the menu of a place
  await press('left', 'square'); await run(200); await shot('34b-gear-menu'); await press('down', 'down', 'down', 'cross'); check('gear: hides the weapon', saw('HIDE1 true')); await press('square', 'up', 'cross'); check('gear: values with this weapon', saw('ACTIVE 31')); check('gear: the menu took nothing off', count('USEWORN') === 1);
  await press('up', 'up', 'up'); await run(500); await press('triangle'); await run(600); check('gear: gadget is moved, never fired', saw('ADD 1:33 to 2:') && !saw('GADGET FIRED')); await press('triangle'); check('gear: empty slot takes nothing off', count('ADD ') === 4);
  await press('up', 'up', 'cross'); await run(200); await shot('35-gear-head'); await press('left', 'cross'); await run(300); await press('cross'); await run(600); check('gear: talisman equips by use', saw('USE 9')); await shot('36-gear-finger'); await press('left');
  await press('down', 'down', 'cross'); await run(500); for (let i = 0; i < 16; i++) await press('down'); await run(500); await shot('37-gear-scroll'); await press('left');
  // title
  await press('up', 'up', 'up', 'up', 'cross'); await run(200); await shot('37b-gear-titles'); await press('up', 'cross'); await run(400); check('gear: chooses among the titles you have', saw('TITLE 522') || saw('TITLE 511') || saw('TITLE 521') || saw('TITLE 0')); check('gear: offers no title you lack', !saw('TITLE 512') && !saw('TITLE 523')); await shot('37c-gear-title');
  await press('r1'); await run(500); await shot('38-stats'); check('gear: no tooltip on other pages', openTips() === 0); for (let i = 0; i < 6; i++) await press('down'); await shot('39-stats-desc'); await press('up', 'up', 'up', 'up', 'up', 'up', 'up'); await shot('40-stats-end');
  await press('r1'); await run(300); await shot('41-sets'); await press('down', 'square'); await run(200); await shot('41b-sets-more'); await fire('back', 200); check('gear: circle closes the menu of a set', last('BACK') === 'BACK true' && st.m === 7); await run(400); await press('square'); await run(300); await double('cross'); check('gear: overwriting asks first, a double press is no answer', count('SAVE') === 0); await shot('42-sets-ask'); check('gear: the question names its buttons', YES('overwrite').test(await hint())); await fire('back', 200); check('gear: one step back says no', last('BACK') === 'BACK true' && count('SAVE') === 0); await run(400); await press('square', 'cross'); await run(500); await press('square'); await run(500); check('gear: Square is no', count('SAVE') === 0); await press('square', 'cross'); await run(500); await press('cross'); await run(200); check('gear: overwrites the whole set', saw('SAVE Solo undefined'));
  await press('down', 'cross'); await run(300); check('gear: saves as a new set', saw('SAVE Set 1 undefined')); await shot('43-sets-saved'); await press('up', 'up', 'cross'); await run(300); check('gear: equips a set', saw('USESET')); await shot('44-sets-error'); check('gear: never deletes', !saw('DELETE'));
  await press('r1'); await press('down', 'left'); await run(700); check('gear: tooltip is back', openTips() === 1); st.m = 0; await run(300); check('gear: closing closes the tooltip', openTips() === 0);
  // the way to the other windows; the finger is chosen, and the first of them is left of it
  st.m = 7; await run(400); await press('square'); const quiet = logs.length; await press('up', 'cross'); await run(400); check('gear: upgrade opens our crafting screen', !logs.slice(quiet).some(l => /^press \d+ NONE$/.test(l))); await run(900); await shot('30d-gear-craft');
  st.m = 0; conf.set('Settings.OurCraft', '0'); st.c++; await run(900);
  st.m = 7; await run(400); await press('square'); await press('up', 'cross'); await run(400); check('gear: upgrade opens the game\'s window and lets go', saw('dv ItemUpgradeWindow=true') && logs.some(l => /^press \d+ NONE$/.test(l))); await run(2200); check('gear: the item goes into that window', saw('UPGRADE 1:14'));
  st.m = 7; await run(400); await press('left', 'cross'); await run(300); check('gear: dressing room', saw('dv dressingRoom_window=true'));
  st.m = 7; await run(400); await press('down', 'cross'); await run(300); await shot('47-gear-mounts'); st.m = 0; await run(300); st.m = 7; await run(400); await press('down', 'down', 'cross'); await run(400); await shot('48-gear-abilities'); st.m = 0; await run(300);
  st.m = 7; await run(400); await press('right'); await run(200); await press('up', 'up', 'left'); await run(300); // from the abilities to the first weapon, up to the waist, and left
  // items that are refused, or make the game ask
  st.m = 7; await run(400); const pick = async name => { for (let i = 0; i < 8; i++) { await run(550); if (last('TIP ').startsWith('TIP ' + name)) return true; await press('down'); } return false; };
  await press('down', 'down', 'down'); await run(300); if (!/^TIP (Fiery|Hammer)/.test(last('TIP ') || '')) { await run(500); }
  await press('cross'); check('gear: finds the refused item', await pick('Refused Rifle')); await press('cross'); await run(2600); await shot('45-refused');
  check('gear: finds the asking item', await pick('Asking Axe')); await press('cross'); await run(300); check('gear: makes way for the game\'s question', logs.some(l => /^press \d+ NONE$/.test(l)) && openTips() === 0); await shot('46-asked'); st.m = 0; await run(300);
};
