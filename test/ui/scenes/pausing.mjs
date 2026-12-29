// "Accepting this mission will pause ...": one mission or several to choose from, accepted, cancelled, and over a conversation.
export default async ({ st, conf, logs, press, run, shot, check, saw, fire, double }) => {
  const count = s => logs.filter(l => l.startsWith(s)).length, last = s => logs.filter(l => l.startsWith(s)).pop() || ''; const mine = () => st.m === 21 && !!st.light; const calm = async () => { await fire('prompt:gone', 100); await fire('aim'); st.m = 0; await run(400); };
  await fire('hud'); await fire('chatwindow'); await run(300);
  // a new mission that pauses another one
  const paused = () => logs.filter(l => l.startsWith('PROMPT pause')); await fire('prompt:pause:1', 900); check('pause: comes up with the pad, nothing answered yet', mine() && !paused().length); await shot('168-pause'); await press('cross'); await run(400); check('pause: Cross accepts, once', paused().join() === 'PROMPT pause yes 40' && st.m === 0);
  await fire('prompt:pause:1', 900); st.m = 0; await run(400); check('pause: Circle cancels', paused().length === 2 && paused()[1] === 'PROMPT pause no 40' && st.m === 0);
  await fire('prompt:pause:3', 900); await press('up', 'up'); await shot('169-pause-three'); await press('cross'); await run(800); check('pause: of several, Cross picks the one to pause', paused().length === 2 && st.m === 21); await press('cross'); await run(400); check('pause: and Cross again accepts', paused().length === 3 && /yes 4[012]$/.test(paused()[2]) && paused()[2] !== 'PROMPT pause yes 40'); console.log('     ', paused()[2]);
  st.m = 10; await run(400); await fire('prompt:pause:1', 1200); check('pause: also over a conversation', st.m === 21); await press('left'); await press('cross'); await run(400); check('pause: left goes to Cancel', paused()[3] === 'PROMPT pause no 40'); await calm();
};
