// Messages from the faction handler: in the quest list, by the touchpad while the notice is there, and the envelope in the HUD layout
export default async ({ st, conf, logs, press, run, shot, check, saw, fire }) => {
  const count = s => logs.filter(l => l.startsWith(s)).length; await run(500); await fire('hud'); await fire('chatwindow');
  st.m = 5; await run(400); await press('cross'); check('no message, nothing to read', !saw('MESSAGE')); st.m = 0; await run(400);
  await fire('post:come:8001', 1600); await shot('950-post-waiting'); st.m = 5; await run(400); await shot('951-post-list'); await press('cross'); await run(500); check('the list: the message is first, Cross reads it', count('MESSAGE 8006') === 1 && saw('message: opens 8001')); check('and the list lets go of the pad', st.m === 0); st.m = 0; await run(300);
  await fire('post:come:8002', 1600); st.m = 5; await run(400); await shot('952-post-two'); await press('down', 'cross'); await run(400); check('two of them: each its own', count('MESSAGE 8006') + count('MESSAGE 8007') === 2); st.m = 0; await run(300);
  conf.set('Settings.TabTarget', '1'); conf.set('TabTarget.Touch', 'FOCUS'); st.c++; await run(600); const n = count('MESSAGE');
  await fire('post:notice:8001', 700); await shot('953-post-notice', { x: 380, y: 90, width: 460, height: 170 }); st.m = 5; await run(600); check('the notice: the touchpad opens it, once, and takes it away', count('NOTICE clicked') === 1 && count('MESSAGE') === n + 1 && st.m === 0); st.m = 0; await run(400);
  await fire('post:gone:8001'); await fire('post:gone:8002', 1600); st.m = 5; await run(400); await press('cross'); check('read: gone from the list', count('MESSAGE') === n + 1); st.m = 0; await run(400);
  const where = async () => { await fire('post:where', 80); return logs.filter(l => l.startsWith('ENVELOPE')).pop().slice(9).split(',').map(Number); }; await fire('post:envelope'); st.m = 13; await run(500); await press('l1'); await run(300); await shot('954-post-move');
  const from = await where(); await press('left', 'left', 'up'); const to = await where(); check('the envelope can be moved', to[0] === from[0] - 16 && to[1] === from[1] - 8); await press(...Array(12).fill('right')); check('and by less than its hidden list would need', (await where())[0] > from[0] + 60); st.m = 0; await run(300);
};
