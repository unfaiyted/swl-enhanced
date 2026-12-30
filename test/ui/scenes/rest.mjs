// A cutscene while the client keeps our interface (keepscene of Perf): hidden it does and says nothing, afterwards it looks at everything anew. With something open it is made anew.
export default async ({ st, logs, press, run, shot, check, fire, saw }) => {
  const count = s => logs.filter(l => l.startsWith(s)).length, all = s => logs.filter(l => l.includes(s)).length, started = () => all('started, potion icon'), fronts = () => logs.filter(l => /^front \d+ \d$/.test(l)).map(l => l.slice(-1)).join('');
  const use = async n => { const u = logs.filter(l => l.startsWith('USED')).length; st.i = 7000002; st.u++; await run(400); return logs.filter(l => l.startsWith('USED')).length - u; };
  const quiet = from => logs.slice(from).filter(l => !/^(stockbar|dv guimode|sig )/.test(l));
  await run(6000); const n = started(), f = fronts(); await shot('990-before'); check('rest: things work', await use() === 1); const links = all('controller link is up');
  await fire('scene:begin', 200); check('rest: the DLL is told that we are gone', fronts() === f + '3' && all('the interface rests') === 1); const from = logs.length;
  st.u += 2; st.m = 2; st.n += 3; await run(700); st.m = 0; await fire('shop'); await fire('walkaway'); await fire('ask:4:Shall we?'); await fire('use'); await fire('chat:1:settings'); await fire('teleport:away'); await fire('scene:begin'); await fire('gone:1'); await run(3000); await fire('gone:0'); await run(500);
  console.log('     said meanwhile:', quiet(from).slice(0, 12)); check('rest: nothing is said, asked, opened, used or heard meanwhile', !quiet(from).some(l => /^(front|screen|set|press|deep|back|now|USED|SOUND|CRASH|REFRESH|data|act|command|hidden|beside|look|chat)/.test(l)));
  st.m = 0; await run(300); const back = logs.length; await fire('scene:end', 1200); await shot('991-after'); check('rest: back, not made anew', all('the interface is back') === 1 && started() === n && fronts() === f + '30'); check('rest: the link is new, so nothing of before is made up for', all('controller link is up') === links + 1 && count('CRASH ') === 0);
  check('rest: the things of the character are read anew, and the place counts as a new one', count('a character is here') === 1 && count('arrived somewhere else') === 1); check('rest: things work again, once each', await use() === 1);
  check('rest: what the game said meanwhile opens nothing afterwards', !logs.slice(back).some(l => /^(screen|command|SOUND)/.test(l)));
  { const c = all('chat: command 1'); await fire('chat:1:settings', 500); check('rest: a command typed in the scene does not swallow the next', all('chat: command 1') === c + 1); st.m = 0; await run(500); }
  st.m = 2; await run(700); await shot('992-bags'); await press('right'); check('rest: windows open', st.m === 2);
  await fire('scene:begin', 300); check('rest: with a window open it is let go of', all('made anew after it') === 1 && all('the interface rests') === 1); st.m = 0; const mid = logs.length; st.u++; await run(1500); check('rest: and nothing happens meanwhile', !quiet(mid).some(l => /^(front|screen|set|press|USED|SOUND|CRASH)/.test(l)));
  await fire('scene:end', 1500); check('rest: and made anew at the end', started() === n + 1); check('rest: that works too', await use() === 1); await shot('993-anew');
  await run(6000); for (let i = 0; i < 3; i++) { await fire('scene:begin', 60); await fire('scene:end', 400); } check('rest: three scenes in a row', all('the interface is back') === 4 && started() === n + 1 && await use() === 1);
  await fire('teleport', 400); check('rest: a teleport afterwards is one', count('arrived somewhere else') === 5); check('rest: nothing asks for what is not there', count('CRASH ') === 0);
};
