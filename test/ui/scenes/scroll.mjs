// The right stick scrolls long texts
export default async ({ st, logs, press, run, shot, check, fire, entry }) => {
  const at = async () => { await fire('scroll?', 60); return logs.filter(l => l.startsWith('SCROLL ')).pop().split(' ').slice(1).map(Number); }, stick = v => { st.z = '101010' + String(Math.round(v * 10) + 10).padStart(2, '0') + '0'; }, count = s => logs.filter(l => l.startsWith(s)).length;
  const push = async (v, ms) => { stick(v); await run(ms); stick(0); await run(150); }; stick(0); await fire('chatwindow'); let a, b;
  // lore
  await fire('lore:some'); st.m = 20; await run(1500); await press('down', 'cross', 'down', 'cross', 'down'); await run(400); a = await at(); check('lore: long enough to scroll ' + a, a[1] > 1);
  await push(-1, 900); b = await at(); check('lore: down ' + b, b[0] > a[0]); await shot('880-lore-scrolled'); await push(-1, 2500); b = await at(); check('lore: to the very end', b[0] === b[1]); await push(1, 3000); b = await at(); check('lore: and back up', b[0] === 1);
  await push(-.3, 90); b = await at(); check('lore: a short push is one line ' + b, b[0] === 2); await press('down', 'up'); await run(300);
  // held from before
  st.m = 0; await run(300); stick(-1); await run(200); st.m = 20; await run(900); b = await at(); check('held since before the window came: nothing moves ' + b, b[0] === 1); stick(0); st.m = 0; await run(300);
  // quests
  st.m = 4; await run(500); for (let i = 0; i < 6; i++) { a = await at(); if (a[1] > 1) break; await press('down'); await run(250); } await push(-1, 700); b = await at(); check('quests: down ' + a + ' to ' + b, a[1] > 1 && b[0] > a[0]); await shot('881-quest-scrolled'); await press('triangle'); st.m = 0; await run(300);
  // the chat's history
  st.chat = []; for (let i = 1; i <= 60; i++) st.chat.push([i, 'General', 'ChatgroupVicinity', 'Ann', `line ${i} and a few more words that make it wrap around at the edge`]); st.h = 60; st.w = 0; st.hear = true; await run(900); st.m = 15; await run(600); a = await at(); await push(1, 500); b = await at(); check('chat: back in the history ' + a + ' to ' + b, b[0] > a[0]); st.m = 0; await run(300);
  // an ability with more to say than there is room: dots first, then all of it
  await fire('skills'); st.m = 8; await run(2000); /* the list comes late, and we ask for it once a second */ await fire('skills:long:1'); await press('right'); await run(700); a = await at(); await shot('882-ability-cut'); await push(-1, 500); b = await at(); check('abilities: all of the text ' + a + ' to ' + b, b[2] > a[2] && b[0] > 1); await shot('883-ability-scrolled'); check('abilities: the tooltip makes room', count('TIP ') === count('TIPCLOSE')); await press('left'); await run(300); b = await at(); check('abilities: the next one starts at its top', b[0] === 1); st.m = 0; await run(300);
};
