// Several pictures of one mission in the game's media window: those the journal names, and those seen before. Mission 101 of the stand-in names 5001, and 5003 from the third step on.
export default async ({ st, conf, logs, press, run, shot, check, saw, fire }) => {
  const last = s => logs.filter(l => l.startsWith(s)).pop() || '', count = s => logs.filter(l => l.startsWith(s)).length, shows = async () => { await fire('world:shows', 100); return last('SHOWS').slice(6); }, close = async () => { st.m = st.light = 0; await run(700); };
  await run(600); conf.set('Quests.TestEvent', '1 pictured'); st.c++; await run(1200);
  await fire('world:picture:5003', 1200); let s = await shows(); check('two of a mission: ' + s, st.m === 28 && !!st.light && st.pages && s.includes('| Picture 2 of 2 |') && s.includes('Left / Right: other pictures')); await shot('410-two');
  await press('left'); s = await shows(); check('D-pad left: the one before: ' + s, s.startsWith('rdb:1000624:5001 ') && s.includes('Picture 1 of 2')); await shot('411-before');
  await press('r1'); check('R1: on', (await shows()).includes('5003')); await press('l1'); check('L1: back', (await shows()).includes('5001')); await press('left'); check('before the first comes the last', (await shows()).includes('5003')); await press('right');
  await close(); check('closed with the number it was opened with', last('PICTURE closed') === 'PICTURE closed 5003');
  // found in the world: they belong to the mission the player follows
  await fire('value:ActiveQuestID:102', 200);
  await fire('world:picture:7001:A note', 1200); s = await shows(); check('the first one in the world: no buttons for more: ' + s, !st.pages && !s.includes('other pictures') && !s.includes('Picture')); await shot('412-one'); const n = count('IMAGE'); await press('left', 'right', 'l1', 'r1'); check('and nothing to turn', count('IMAGE') === n); await close();
  await fire('world:picture:7002', 1200); s = await shows(); check('the second one: both: ' + s, s.includes('7002 - |') && s.includes('Picture 2 of 2')); await press('l1'); s = await shows(); check('with the words beside the first: ' + s, s.includes('7001 A note')); await shot('413-words'); await press('r1'); check('which go away again', (await shows()).includes('7002 - |')); await close();
  await fire('world:picture:7001:A note', 1200); check('the same again is not a third', (await shows()).includes('Picture 1 of 2')); await close();
  // a fight
  await fire('world:picture:7002', 1200); await fire('prompt:fight:on', 400); check('a fight: L1 and R1 are the game\'s again', st.m === 28 && !st.pages); const m = count('IMAGE'); await press('l1'); check('so L1 turns nothing', count('IMAGE') === m); await press('left'); check('the D-pad still does', count('IMAGE') === m + 1); await fire('prompt:fight:off', 400); check('and both after it', st.pages); await close();
  // no mission followed
  await fire('value:ActiveQuestID:0', 200); await fire('world:picture:7003', 1200); check('without a mission each one is alone', !(await shows()).includes('Picture')); await close();
};
