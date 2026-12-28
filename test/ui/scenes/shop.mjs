// Vendors: opening with the game, buying, selling, buying back, a question on top, and every way out.
export default async ({ st, conf, logs, press, run, shot, check, saw, fire, double }) => {
  const count = s => logs.filter(l => l.startsWith(s)).length; let k = 0; const state = async () => { await fire('state:' + ++k, 150); return logs.filter(l => l.startsWith('STATE')).pop() || ''; };
  check('the game\'s icons are in the SWF', process.env.NOICONS || saw('game icons true'));
  await fire('tips'); await fire('shop', 700); check('shop: asks for the pad', logs.some(l => /^screen \d+ 9$/.test(l)) && st.m === 9); check('shop: the game\'s window is hidden, not closed', (await state()).includes('shop=false')); await shot('60-shop');
  check('shop: tooltip from the vendor item', saw('TIP acg 8000000 rank 0')); await press('cross'); check('shop: cheap thing is bought at once, by its shop position', count('BUY 3') === 1);
  await press('down'); check('shop: tooltip closes when moving', count('TIPCLOSE') >= 1); await press('cross'); check('shop: special currency asks first', count('BUY') === 1); await shot('61-shop-sure'); await run(300); await press('cross'); check('shop: second press buys', count('BUY 4') === 1);
  await press('cross', 'square', 'cross'); check('shop: square takes the question back', count('BUY 4') === 1); await press('square');
  await press('down', 'cross'); await shot('62-shop-poor'); await run(300); await press('cross'); check('shop: too expensive is refused', count('BUY 5') === 0);
  await press('down', 'down', 'down', 'cross'); check('shop: not for sale is refused', count('BUY 8') === 0); await press('triangle'); await shot('63-shop-filter'); await press('triangle');
  await press('r1'); await run(400); await shot('64-sell'); await press('cross'); check('shop: sells from the bag', count('SELL 2:0') === 1); await run(400); await press('down'); await double('cross'); check('shop: rare thing asks first, a double press is not an answer', count('SELL') === 1); await shot('65-sell-rare'); await run(300); await press('cross'); check('shop: second press sells it', count('SELL 2:3') === 1);
  await press('r1'); await run(400); await shot('66-buyback'); await press('cross'); check('shop: buys back', saw('UNDO 0'));
  await fire('ask:3:Really spend all of this?', 500); check('shop: a question comes up on top', st.m === 10 && (await state()).includes('ask=true')); await shot('67-shop-ask'); check('shop: is not closed by the question', !saw('CLOSESHOP')); await press('left', 'cross'); await run(300); check('shop: the question is answered yes', saw('ANSWER 3') && !saw('CLOSESHOP')); await shot('68-shop-again');
  { const heard = n => logs.filter(l => l === `SOUND sound_fxpackage_GUI_${n}.xml`).length; check('sounds: choosing, buying and being refused can be heard', heard('click_tiny') > 5 && heard('item_slot') === 5 && heard('item_slot_fail') === 3);
    conf.set('Settings.Sounds', '0'); st.c++; await run(1500); const was = heard('click_tiny'); await press('down', 'up'); check('sounds: can be turned off', heard('click_tiny') === was); conf.set('Settings.Sounds', '1'); st.c++; await run(1500); }
  st.m = 0; await run(500); check('shop: circle ends the game\'s shop', count('CLOSESHOP') === 1 && (await state()).includes('shop=none')); check('shop: no tooltip left open', count('TIP ') === count('TIPCLOSE'));
  await fire('shop', 600); check('shop: opens again', st.m === 9); await fire('walkaway', 500); check('shop: walking away closes ours too', st.m === 0 && (await state()).includes('shop=none')); await shot('69-shop-gone');
  await fire('shop', 600); await fire('ask:3:Sure?', 500); st.m = 0; await run(500); check('shop: circle during a question ends both', saw('ANSWER -1') && (await state()).includes('shop=none ') && (await state()).includes('ask=none'));
  await fire('sellonly', 600); await press('r1'); await shot('70-sellonly'); st.m = 0; await run(400);
  conf.set('Settings.OurShop', '0'); st.c++; await run(1500); await fire('shop', 600); check('shop: turned off, the game\'s window stays', st.m === 0 && (await state()).includes('shop=true')); await fire('walkaway');
};
