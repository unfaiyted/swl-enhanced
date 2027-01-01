// The Escape key of the keyboard: the DLL closes what has the pad, and the UI what waits under it, the game's windows behind ours and the map beside the game. A question is never answered with yes.
export default async ({ st, conf, logs, press, run, check, saw, fire, entry, escape, shot }) => {
  const last = s => logs.filter(l => l.startsWith(s)).pop() || '', count = s => logs.filter(l => l.startsWith(s)).length; let k = 0; const bank = async () => { await fire('bankstate:' + ++k, 200); return last('BANK shown'); }, talk = async () => { await fire('state:' + ++k, 150); return last('STATE'); };
  const map = async () => { await fire('map:tell', 200); return last('MAPSTATE ') ? last('MAPSTATE ').split('|')[0].endsWith('true') : logs.filter(l => l.includes('MAPSTATE ')).pop().split('MAPSTATE ').pop().startsWith('true'); };
  check('escape: nothing open, the game\'s', !await escape()); await fire('tips'); await fire('map'); st.m = 2; await run(400); check('escape: a menu', await escape() && st.m === 0); await run(400); check('escape: and it stays closed', st.m === 0 && !await escape());
  await fire('bank', 900); check('bank is open', st.m === 16); await escape(); await run(500); check('escape: the bank, with the game\'s window', st.m === 0 && saw('BANKWINDOW gone'));
  // a question over the bank: no answer yes, and the bank under it goes too
  await run(900); const gone = count('BANKWINDOW gone'); await fire('bank', 900); await fire('ask:3:Sure?', 700); check('a question over the bank', st.m === 10 && count('BANKWINDOW gone') === gone); await escape(); await run(1200); await shot('400-escape-bank');
  check('escape: question and bank in one press', st.m === 0 && count('BANKWINDOW gone') === gone + 1); check('escape: the question is not answered with yes', !saw('ANSWER 3')); await fire('askgone', 300); check('escape: nothing comes back', st.m === 0);
  await fire('cursor', 300); await fire('use', 900); check('a talk', st.m === 10); await escape(); await run(700); check('escape: ends the talk, takes no mission', st.m === 0 && (await talk()).includes('talk=false') && !saw('ACCEPT')); await fire('aim', 300);
  // the map beside the game
  st.i = 5; st.u++; await run(700); check('the map with the pad', st.m === 18 && await map()); await escape(); await run(600); check('escape: the map, not only the pad', st.m === 0 && !await map() && !st.beside);
  st.u++; await run(700); await press('triangle'); await run(400); await shot('401-escape-large-map'); await escape(); await run(600); check('escape: the large map too', st.m === 0 && !await map());
  await fire('boxes:map', 400); check('the DLL knows of the map beside the game', st.beside === true && st.m === 0 && await map()); st.m = 2; await run(400); await escape(); await run(500); check('escape: bags and map in one press', st.m === 0 && !await map() && st.beside === false);
  await fire('boxes:map', 400); check('escape: only the map is open', await escape()); await run(500); check('escape: closes it', !await map() && st.beside === false); check('escape: the next one is the game\'s', !await escape());
  st.m = 2; await run(400); { const was = logs.length; st.k = [...st.k.slice(1), 98]; st.n++; st.m = 3; await run(400); check('closed with Options and another screen open at the next look: that one hears nothing of it', st.m === 3 && !logs.slice(was).some(l => /^(press|set|back|stage) /.test(l))); st.m = 0; await run(400); }
  const n = count('beside '); await run(900); check('said once, not again and again', count('beside ') === n); check('no action for the number of Escape', !saw('99 '));
};
