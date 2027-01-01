// Writing in the chat with the pad's keyboard, and the lines addons print.
export default async ({ st, conf, logs, run, check, saw, press, fire, shot }) => {
  const last = s => logs.filter(l => l.startsWith(s)).pop(), count = s => logs.filter(l => l.startsWith(s)).length; const key = async n => { st.k = [...st.k.slice(1), n]; st.n++; await run(130); };
  const open = async () => { st.m = 14; await run(400); }, L2 = 16, R2 = 17, L3 = 6;
  await run(400); await fire('chatwindow'); await fire('team'); await open(); await shot('110-write'); await key(R2); check('write: an empty line is not sent', !saw('CHATINPUT') && st.m === 14);
  await key(L2); await press('down', 'right', 'right', 'cross'); await press('left', 'left', 'up', 'cross', 'triangle'); await press('down', 'cross', 'cross', 'square'); await shot('111-write-text'); await key(R2); await run(300);
  check('write: shift, letters, space, delete, send', last('CHATINPUT') === 'CHATINPUT /say Dq a'); check('write: one Enter, and closed', count('press ') === 1 && / NONE$/.test(last('press ')) && count('enter ') === 1 && st.m === 0);
  await open(); await key(L3); await press('r1'); await key(R2); await run(700); check('write: ready-made line to the group', last('CHATINPUT') === 'CHATINPUT /group Hello!');
  await open(); await press('r1'); await key(L3); await shot('112-write-cabal'); await key(R2); await run(700); check('write: a channel the game does not name is skipped', last('CHATINPUT') === 'CHATINPUT /cabal Thank you!');
  await open(); await press('l1', 'l1', 'l1', 'cross'); await press('circle'); st.m = 0; await run(300); await open(); await key(R2); await run(700); check('write: an unfinished line stays', count('CHATINPUT') === 4);
  await open(); await press('cross'); await key(L3); await key(L3); await shot('113-write-phrase'); await key(R2); await run(700); check('write: a ready-made line goes behind the text, the next one takes its place', / \S+ One moment, please\.$/.test(last('CHATINPUT')) && !/Ready!|Thank/.test(last('CHATINPUT')));
  // the third page: umlauts, accents, and the large ones with Shift; a third press goes back to the letters
  { const n = count('CHATINPUT'), of = async k => { await fire('ui:screens.14.' + k, 60); return +last('UI ').slice(3); }, key2 = async (r, c) => { while (await of('row') !== r) await press('down'); while ((r === 4 ? Math.floor(await of('col') / 2) * 2 : await of('col')) !== c) await press('right'); await press('cross'); };
    await open(); await key2(4, 2); await shot('114-write-signs'); await key2(4, 2); await shot('115-write-accents'); await key2(0, 0); await key2(0, 3); await key(L2); await shot('116-write-accents-large'); await key2(1, 0); await key(L2); await key2(1, 4); await key(R2); await run(700);
    check('write: umlauts, sharp s, accents, large and small: ' + last('CHATINPUT'), count('CHATINPUT') === n + 1 && last('CHATINPUT').endsWith('\u00e4\u00df\u00c7\u0152')); await open(); await key2(4, 2); await key2(1, 0); await key(R2); await run(700); check('write: and back to the letters: ' + last('CHATINPUT'), last('CHATINPUT').endsWith('q')); }
  st.say = [[41, 'old one']]; st.o = 41; await run(500); check('print: nothing from before', !saw('CHAT old'));
  st.say.push([42, 'Salt &amp; vinegar'], [43, 'second']); st.o = 43; await run(600); await run(400); check('print: each new line once', count('CHAT Salt & vinegar') === 1 && count('CHAT second') === 1 && !saw('CHAT old'));
};
