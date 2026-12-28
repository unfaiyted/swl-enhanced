// Between two servers the character is gone while we are there already. Asking for its things then ends the client (seen live after character creation and after a scene, 2026-12-28).
export default async ({ st, logs, press, run, shot, check, fire }) => {
  const count = s => logs.filter(l => l.startsWith(s)).length, asked = () => count('CRASH ');
  await run(800); await fire('gone:0', 100); await fire('gone:1', 0); await run(2500); await shot('850-gone'); console.log('     asked:', [...new Set(logs.filter(l => l.startsWith('CRASH ')))].join(', '));
  check('gone: nothing asks for bags or slots of a character who has left', asked() === 0); check('gone: said once', count('the character is gone') === 1);
  st.m = 2; await run(600); st.m = 3; await run(600); st.m = 0; check('gone: nor does a window opened meanwhile', asked() === 0);
  await fire('gone:0', 0); await run(1500); check('gone: the next one gets bags of its own', count('a character is here') === 1); await shot('851-back');
  st.u++; await run(300); check('gone: and things work again', logs.some(l => l.startsWith('USED bag position')));
  st.m = 2; await run(700); await shot('852-bags'); st.m = 0; await run(300);
  await fire('gone:1', 0); await run(900); await fire('gone:0', 0); await run(900); check('gone: a second time as well', asked() === 0 && count('a character is here') === 2);
};
