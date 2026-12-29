// What came out of a present: said in the chat window, the bag window and on the loot list
export default async ({ st, run, fire, shot, check, logs }) => {
  const said = async () => { await fire('gains:said', 150); return logs.filter(l => l.startsWith('SAID ')).pop() || ''; }, rows = async () => { await fire('gains:tell', 150); return logs.filter(l => l.startsWith('GAINS ')).pop(); }, P = 'Carelessly Wrapped Present';
  await fire('hud'); await fire('chatwindow'); st.chat = [[1, 'General', 'ChatgroupVicinity', 'Ann', 'hello']]; st.h = 1; st.w = 0; await run(1200); await fire('gains:ready', 300); await fire(`gains:add:${P}:2:5`, 900); st.m = 2; await run(700);
  await fire('gains:open:all', 4300); let s = await said(), r = await rows(); check('opened: ' + s, s.includes(P + ': ') && /12 x Anima Shards/.test(s) && /Warm Scarf/.test(s) && /1,200 XP/.test(s)); check('opened: on the list too: ' + r, /1,200 XP@/.test(r) && /Warm Scarf/.test(r)); await shot('975-opened'); st.m = 0; await run(400); await shot('976-opened-chat'); st.m = 2; await run(500);
  await fire('gains:open:nothing', 4300); s = await said(); r = await rows(); check('opened: nothing is said, too: ' + s, /no items, money or experience/.test(s) && /Nothing from Carelessly/.test(r));
  await fire('gains:open:nothing', 700); await fire('gains:open:nothing', 4300); s = await said(); check('opened: two at once, one answer: ' + s, s.startsWith('SAID 2 x ' + P));
  const n = logs.filter(l => l.includes('opened: ')).length; await fire('gains:open:refused', 4300); await fire('gains:open:quick', 4300); check('opened: silent if refused, and for a potion on the hotbar', logs.filter(l => l.includes('opened: ')).length === n); st.m = 0; await run(300);
};
