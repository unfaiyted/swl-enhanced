// Which window of the game is open, as told to the DLL for tools/dev: found by a variable, a controller that holds it, or its clip. Never told without that tool.
export default async ({ st, conf, logs, run, check, fire }) => {
  const told = () => logs.filter(l => /^data \d+ window=/.test(l)).map(l => l.split('window=')[1]).pop();
  await fire('allshut:near'); await run(1500); check('window: not told without the tool', told() === undefined);
  conf.set('Addons.stage', '1'); conf.set('Addon.stage.Commands', '1'); st.c++; await run(2500); check('window: none: ' + told(), told() === 'none');
  await fire('talking:1'); await run(1500); check('window: a conversation: ' + told(), told() === 'dialoguecontroller'); await fire('talking:0'); await run(1500); check('window: nobody talks, though somebody with a mission is near: ' + told(), told() === 'none');
  await fire('loot:3'); const bag = []; for (let i = 0; i < 8; i++) { await run(200); bag.push(told()); } check('window: a bag of loot: ' + bag, bag.includes('lootcontroller'));
  await fire('group:door', 50); await run(300); await fire('group:door', 700); const first = logs.filter(l => /window=/.test(l)).some(l => /groupFinder_window/.test(l)); check('window: by its variable', first); st.m = 0; await run(1500); check('window: gone again: ' + told(), told() === 'none');
  await fire('prompt:agent:nobody', 1500); check('window: by its clip: ' + told(), told() === 'agentunlock'); await fire('prompt:gone', 1500); check('window: gone: ' + told(), told() === 'none');
  await fire('prompt:reward:1', 1500); check('window: by who holds it: ' + told(), told() === 'missionrewardcontroller'); await fire('prompt:gone', 100);
};
