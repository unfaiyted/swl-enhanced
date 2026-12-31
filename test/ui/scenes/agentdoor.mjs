// The game opens its own agents' window: after a new contract, from its menu, with its key. Ours comes instead, on the active missions; R3 leads to theirs, which then stays.
export default async ({ st, conf, logs, press, run, shot, check, saw, fire }) => {
  const ui = async w => { await fire('ui:' + w, 60); return logs.filter(l => l.startsWith('UI ')).pop().slice(3); };
  const count = s => logs.filter(l => l.startsWith(s)).length, gone = () => count('AGENTWINDOW gone'); await fire('agents:some'); await fire('allshut'); await run(1500);
  // a contract out of the bags, accepted: then the game opens its window
  await fire('agents:follows:1'); st.m = 2; await run(400); await fire('prompt:agent', 1400); check('contract: its window comes over the bags', st.m === 21); await press('cross'); await run(2000);
  check('contract: accepted once, and nothing more is pressed', count('PROMPT agent 77') === 1 && !saw('COLLECT') && !saw('SEND')); check('contract: ours comes, the game\'s window goes', st.m === 19 && count('AGENTWINDOW there') === 1 && gone() === 1); check('contract: on the active missions', await ui('screens.19.tab') === '0' && await ui('screens.19.mode') === ''); await shot('1190-agentdoor-contract');
  await press('down'); check('contract: the controller works in it', await ui('screens.19.work.sel') === '1'); st.m = 0; await run(800); check('contract: closed, nothing comes back', st.m === 0 && gone() === 1); await fire('agents:follows:0');
  // left on another page before: again the active missions
  st.m = 19; await run(500); await press('r1'); st.m = 0; await run(400); await fire('aim'); await run(4500); const aims = count('AIM'); await fire('agents:door', 1500); check('door: ours comes, on the active missions', st.m === 19 && gone() === 2 && await ui('screens.19.tab') === '0'); st.m = 0; await run(600); check('door: aiming goes on', count('AIM') === aims + 1);
  // its key again while ours is up means close
  await fire('agents:door', 1500); check('key: opens ours', st.m === 19); await fire('agents:door', 1000); check('key: and closes it', st.m === 0 && gone() === 4); await run(1500); check('key: it stays closed', st.m === 0);
  // R3: theirs, and it stays. After it was closed, ours again
  st.m = 19; await run(500); await press('r3'); await run(200); await fire('agents:door', 2500); check('r3: the game\'s window stays', st.m === 0 && gone() === 4); await run(5000); check('r3: also after a while', st.m === 0 && gone() === 4); await fire('agents:hides', 1500); await fire('agents:door', 2500); check('r3: and after a scene that took it away', st.m === 0 && gone() === 4); await fire('allshut', 600); await fire('agents:door', 1500); check('r3: closed, and next time it is ours again', st.m === 19); st.m = 0; await run(600);
  // left to the game
  conf.set('Settings.OurAgents', '0'); st.c++; await run(1500); const n = gone(); await fire('agents:door', 2000); check('off: the game\'s window stays', st.m === 0 && gone() === n);
};
