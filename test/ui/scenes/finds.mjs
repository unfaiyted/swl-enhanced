// Perf's switch "Notices": an achievement or lore is shown as the game does, without the whole list being read for it. Without the switch nothing of the game's is touched
export default async ({ st, conf, logs, run, check, fire }) => {
  const last = s => logs.filter(l => l.startsWith(s)).pop() || '', count = s => logs.filter(l => l.startsWith(s)).length; await fire('chatwindow'); await fire('lore:some'); await fire('finds:on', 600);
  const gain = async ids => { await fire('finds:gain:' + ids.join(':'), 200); return +last('GAINED').split(' ')[1]; };
  check('finds: off, nothing is replaced', (await fire('finds:ours'), last('OURS')) === 'OURS false false false'); const before = await gain([31002, 20112]), first = last('NOTICE'); await fire('finds:next', 200); const lore = last('NOTICE');
  conf.set('Addons.perf', '1'); conf.set('Addon.perf.Notices', '1'); st.c++; await run(900); check('finds: on', count('finds: the notices look') === 1);
  await fire('finds:gone', 900); await fire('finds:ours', 50); check('finds: taken away by our other UI, it comes again', last('OURS').startsWith('OURS true'));
  await fire('finds:all', 200); const [, yes, no, bad] = last('SAME').split(' '); check(`finds: the same answer and picture for all (${yes} shown, ${no} not)`, +yes > 700 && +no >= 3 && !bad);
  await fire('finds:next', 100); const after = await gain([31002, 20112]); await fire('ui:tick'); check('finds: the first notice is the same', last('NOTICE') === first); await fire('finds:next', 200); check('finds: and the second', last('NOTICE') === lore && lore.startsWith('NOTICE true')); console.log(`     two finds at once: ${before} entries read before, ${after} now`); check('finds: nothing is read for them', before > 1000 && after === 0);
  const n = count('NOTICE'); await fire('finds:next', 100); await gain([31090, 39001, 30503]); check('finds: hidden ones and those of others stay silent', count('NOTICE') === n); await gain([7201]);
  await fire('finds:window', 100); check('finds: the window of the game gets everything', +last('WINDOW').split(' ')[1] > 600 && +last('WINDOW').split(' ')[2] > 5);
  await fire('finds:gain:31001:31002', 100); await fire('finds:ours', 50); check('finds: one waits in the queue', last('OURS') === 'OURS true true true'); conf.set('Addon.perf.Notices', '0'); st.c++; await run(900); await fire('finds:ours', 50); check('finds: off again, everything is the game\'s, also what waits', last('OURS') === 'OURS false false false'); await fire('finds:next', 200); check('finds: and it is shown', last('NOTICE').startsWith('NOTICE true 31002'));
};
