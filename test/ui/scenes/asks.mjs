// What our UI asks of the game while nothing happens, counted for each step: a list of quests that is asked for all the time costs the client more than everything we draw.
export default async ({ st, conf, logs, run, check, js, fire, reload, addons }) => {
  const cost = w => js(`p.swlcost(${JSON.stringify(w)})`); await addons(); conf.set('Addons.follow', '1'); conf.set('Moved.SubtitlesY', '-80'); st.c++; await fire('moved:list'); await run(3000); await cost('game');
  const look = async (what, ms = 10000) => { await cost('start'); const t = +await cost('tick'); await run(ms); const n = JSON.parse(await cost('stop')), steps = +await cost('tick') - t, o = {}; for (const [k, v] of Object.entries(n)) o[k.replace('asks.', '')] = v / steps; console.log(`     ${what}, ${steps} steps: ` + Object.entries(o).sort((a, b) => b[1] - a[1]).map(([k, v]) => `${k} ${v.toFixed(3)}`).join(', ')); return { ...o, of: k => o[k] || 0 }; };
  const idle = await look('playing, nothing happens');
  check('asks: hardly ever for all quests', idle.of('GetAllActiveQuests') < .01); check('asks: seldom for one', idle.of('GetQuest') < .05); check('asks: the name of the zone is known', idle.of('LDBGetText') < .01);
  check('asks: one step, one look for the character', idle.of('GetClientCharacter') < 2.8);
  check('asks: names are looked at twice a second', idle.of('substr') < 14);
  check('asks: the state is only taken apart when it is new', idle.of('parseInt') < 1.5);
  // what the game announces shows as soon as before, what it does not after a few seconds
  const rows = () => cost('rows'), told = k => (logs.filter(l => l.startsWith('data ') && l.includes(' ' + k + '=')).pop() || '').split('=')[1], until = async (what, f, most) => { let ms = 0; while (!await f() && ms < 20000) { await run(50); ms += 50; } console.log(`     ${what}: after ${ms} ms`); check('asks: ' + what, ms <= most); };
  await cost('quest:new:106'); await cost('quest:say:SignalQuestChanged'); await until('a new quest is there at once', async () => /Polaris/.test(await rows()), 750);
  await run(6000); await cost('quest:say:SignalQuestChanged'); await run(1500); await cost('quest:new:108'); await until('also if the game speaks before its list is right', async () => /Errand number 8/.test(await rows()), 750);
  await run(6000); await cost('quest:gone:108'); await until('one that goes without a word is gone soon', async () => !/Errand number 8/.test(await rows()), 9000);
  await cost('quest:track:102'); await until('another one tracked', async () => told('quest') === 'Something Wicked', 750);
  await run(6000); await cost('quest:goal:3'); await until('a goal that moves without a word', async () => /3 \/ 4/.test(await rows()), 12000);
  await run(6000); await cost('quest:ends:90000'); await until('a time limit that is put off without a word', async () => /1d 1h/.test(await cost('facts')), 9000);
  await cost('quest:track:999'); await run(400); check('asks: no name for a quest that is not there', told('quest') === ''); await cost('quest:track:101'); await until('and the next one again', async () => told('quest') === 'The Kingsmouth Code', 750);
  { const z = told('zone'); await cost('quest:zone:3040'); await until('another zone', async () => told('zoneid') === '3040' && told('zone') !== z, 750); }
  // all without a word from the game: another character, a window over the list, and the UI loaded again
  await run(6000); await fire('gone:1', 0); await run(700); await cost('quest:new:109'); await fire('gone:0', 0); await until('the next character has a list of its own', async () => /Errand number 9/.test(await rows()), 750);
  await run(6000); st.m = 2; await run(600); await cost('quest:gone:109'); st.m = 0; await until('right when the window over it goes', async () => !/Errand number 9/.test(await rows()), 750);
  { const n = logs.length; await reload(); await until('there at once after the UI is loaded again', async () => (await rows()).length > 20 && logs.slice(n).some(l => l.startsWith('data ') && / quest=./.test(l)), 1000); await cost('game'); await fire('moved:list'); await run(4000); }
  st.m = 2; await run(1500); { const under = await look('a window over the quest list'); check('asks: nothing for a list that is hidden', !(under.of('GetAllActiveQuests') > 0)); } st.m = 0; await run(1500);
  const last = await look('after all that'); { st.t = 1; st.n++; st.k.shift(); st.k.push(0); st.c++; await run(400); const old = await cost('state'); check('asks: a held trigger is there', old.startsWith('1 ')); st.t = 0; st.unnumbered = true; await run(400); check('asks: a DLL without numbers', (await cost('state')).startsWith('0 ')); st.unnumbered = false; await run(200); }
  check('asks: quiet again', last.of('GetAllActiveQuests') < .01);
};
