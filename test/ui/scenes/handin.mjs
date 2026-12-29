// Finished quests are handed in by themselves, and the list says what you got
export default async ({ st, conf, logs, press, run, shot, check, saw, fire }) => {
  const count = s => logs.filter(l => l.startsWith(s)).length; let events = 70; const event = async (what, ms = 300) => { conf.set('Quests.TestEvent', ++events + ' ' + what); st.c++; await run(ms); }, until = async (f, ms) => { for (let t = 0; t < ms && !f(); t += 300) await run(300); };
  conf.set('Quests.HandIn', '2'); st.c++; await run(1500); check('hand in: nothing in the first seconds', !saw('ACCEPT')); await until(() => count('ACCEPT') >= 1, 12000); await run(500); await shot('990-handed-in');
  await until(() => count('ACCEPT') >= 2, 8000); await run(900); await shot('991-both'); check('hand in: each one once, with no button and no window', count('ACCEPT 701') === 1 && count('ACCEPT 702') === 1 && count('press ') === 0 && st.m === 0); await run(5500); check('hand in: and no more', count('ACCEPT') === 2); check('hand in: the game\'s tracker is told', saw('REPORTS CLOSED')); check('hand in: without the call that ends aiming', !saw('REPORTS OPENED'));
  await event('done'); await until(() => count('ACCEPT 703') >= 1, 9000); check('hand in: a quest that is finished now goes at once', count('ACCEPT 703') === 1); await run(600); await shot('992-finished-now');
  await event('full'); await event('again'); await until(() => count('ACCEPT 704') >= 1, 9000); await run(6500); check('hand in: full bags are tried once', count('ACCEPT 704') === 1); await shot('993-full');
  await event('room'); await fire('gains:add:Space:1:1'); await until(() => count('ACCEPT 704') >= 2, 9000); check('hand in: and again once the bags have changed', count('ACCEPT 704') === 2); await run(600);
};
