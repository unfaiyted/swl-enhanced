// Crafting, the third part: warnings before things are used up, and fusing.
export default async ({ st, conf, logs, press, run, shot, check, saw, fire, double }) => {
  const last = s => logs.filter(l => l.startsWith(s)).pop() || '', count = s => logs.filter(l => l.startsWith(s)).length;
  const state = async (what = 'state', ms = 200) => { const c = count('BENCH'); await fire('craftstate:' + what, ms); while (count('BENCH') === c) await run(50); return last('BENCH'); };
  const open = async (how = '') => { await fire('craft:' + how); st.m = 26; await run(900); }, close = async () => { st.m = 0; await run(1800); };
  const put = async p => { await state('pick:' + p, 60); await press('cross'); await run(550); };
  // warnings: glyph, high quality, saved set, wrong kind
  await open(); await press('cross'); await run(550); for (const p of [4, 5, 7, 12]) await put(p); await run(300); await shot('269-craft-full'); await press('triangle'); await run(450); await shot('270-craft-warnings'); await state('warn'); check('craft and shop: a part of a saved build is known as one, also when the game says it has not loaded them: ' + last('WARN '), /in a saved build.* \/ true$/.test(last('WARN ')));
  { await state('take:3'); const m = count('MOVE'); await press('cross'); await run(300); check('craft: a Cross meant for a question that is gone does nothing', count('MOVE') === m); } check('craft: something vanished meanwhile, so nothing is done', count('WORK') === 0); await shot('271-craft-changed');
  await state('poor'); await press('triangle'); await run(450); await shot('272-craft-poor'); await press('triangle'); check('craft: not without the money', count('WORK') === 0); await state('rich');
  await press('r1'); await run(2500); { const b = await state(); check('craft: another kind of work clears the bench but for the item', /^BENCH \[0=[^,]*\]/.test(b)); }
  // fusing
  await press('left', 'cross'); await run(900); await put(5); await shot('273-craft-fuse'); await put(8); await shot('274-craft-fuse-ready'); await press('triangle'); await run(450); await shot('275-craft-fuse-ask'); await press('cross'); await run(900); await shot('276-craft-fused'); check('craft: fused', last('WORK') === 'WORK fuse 9' && /^BENCH \[0=Hammer of Woex1\]/.test(await state()));
  await press('left', 'up', 'cross'); await run(700); await put(4); await put(3); await press('l1'); await run(700); check('craft: L1 goes back', last('MOVE').startsWith('MOVE 9:1 to 2:')); await close(); check('craft: all is back', (await state()).startsWith('BENCH []'));
  // the UI is reloaded or taken away: last, as nothing of ours runs after it
  await open(); await press('cross'); await run(550); await put(4); { const n = count('CRAFTWINDOW gone'); await state('stop'); await run(500); check('craft: a reload brings everything back', count('CRAFTWINDOW gone') === n + 1 && saw('SWEPT 0 worn') && (await state()).startsWith('BENCH []')); }
};
