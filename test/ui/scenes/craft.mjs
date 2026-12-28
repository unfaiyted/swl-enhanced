// Crafting: moving things onto the bench and back, upgrading, fusing, taking glyphs out, questions before anything is used up, and every way things could get lost.
export default async ({ st, conf, logs, press, run, shot, check, saw, fire, double, entry, setting }) => {
  const hint = async () => { await fire('hint', 60); return logs.filter(l => l.startsWith('HINT ')).pop().slice(5); }; const YES = v => new RegExp('^Cross: ' + v + ' +Square: no +Circle: back$');
  const last = s => logs.filter(l => l.startsWith(s)).pop() || '', count = s => logs.filter(l => l.startsWith(s)).length;
  const state = async (what = 'state', ms = 200) => { const c = count('BENCH'); await fire('craftstate:' + what, ms); while (count('BENCH') === c) await run(50); return last('BENCH'); };
  const open = async (how = '') => { await fire('craft:' + how); st.m = 26; await run(900); }, close = async () => { st.m = 0; await run(1800); };
  const put = async p => { await state('pick:' + p, 60); await press('cross'); await run(550); };
  await fire('craft'); st.m = 3; await run(300); await entry('Crafting'); await run(900); await shot('260-craft-open');
  check('craft: the menu opens it and the game\'s window stays hidden', (await state()).endsWith('window false')); check('craft: the game\'s bags are closed again', last('dv inventory_visible') === 'dv inventory_visible=false');
  await press('cross'); await run(600); check('craft: what you wear can be put on', last('MOVE') === 'MOVE 1:31 to 9:0'); await shot('261-craft-item'); check('craft: nothing goes in by itself', count('MOVE') === 1);
  await press('triangle'); await shot('262-craft-nothing'); check('craft: needs something to use up', count('WORK') === 0);
  await put(12); await put(3); await state('pick:1'); await press('square'); await shot('263-craft-menu'); await fire('back'); await press('square'); await press('down', 'cross'); await run(600); await shot('264-craft-fed'); check('craft: only one of a stack', last('MOVE') === 'MOVE 2:1 to 9:5 x1');
  { const b = await state(); check('craft: three places filled', /3=Talisman Distillatex2, 4=/.test(b)); }
  await press('left', 'left', 'left', 'left', 'left', 'left'); await shot('265-craft-bench'); await press('up', 'down', 'cross'); await run(600); check('craft: Cross on the bench takes it back', /^MOVE 9:3 to 2:/.test(last('MOVE'))); 
  await state('pick:1'); await double('triangle'); await run(600); await press('triangle'); check('craft: a double press uses nothing up, and Triangle is no answer', count('WORK') === 0); await shot('266-craft-ask'); check('craft: the question names its buttons', YES('upgrade').test(await hint())); await press('down'); check('craft: another button says no', count('WORK') === 0);
  await press('triangle'); await run(450); await press('cross'); await run(200); await shot('267-craft-working'); await run(700); await shot('268-craft-done'); check('craft: upgraded once', count('WORK') === 1 && last('WORK') === 'WORK feed 9'); check('craft: ready for the next one', /^BENCH \[0=Blade/.test(await state()));
  await close(); { const b = await state(); check('craft: closing puts it back on', last('MOVE') === 'MOVE 9:0 to 1:31' && b.startsWith('BENCH []') && b.includes('worn Blade') && b.endsWith('none')); check('craft: and closes the game\'s window last', saw('CRAFTWINDOW gone, 0 swept')); }
  // glyph and signet
  await open(); await press('cross'); await run(550); await press('l1'); await run(300); await shot('277-craft-apart'); await press('left', 'down', 'cross'); await run(450); await shot('278-craft-apart-ask'); await fire('back'); check('craft: circle is no', last('BACK') === 'BACK true' && !saw('WORK recoverglyph') && st.m === 26); await press('cross'); await run(450); await press('cross'); await run(900); await shot('279-craft-apart-done'); check('craft: glyph taken out for its price', last('WORK') === 'WORK recoverglyph 9 20'); await close();
  // from the bags and from other screens
  await fire('craft'); st.m = 2; await run(400); await press('right', 'right', 'right', 'right', 'square'); await run(200); await shot('280-bag-menu'); await press('down', 'cross'); await run(1500); check('bags: Upgrade opens crafting with the item on the bench', last('MOVE') === 'MOVE 2:4 to 9:0'); await shot('281-craft-from-bag');
  await state('start:1:14'); await run(1500); check('craft: another item takes its place', last('MOVE') === 'MOVE 1:14 to 9:0'); await close(); check('craft: a talisman goes back on', saw('USEITEM 9:0') && (await state()).startsWith('BENCH []'));
};
