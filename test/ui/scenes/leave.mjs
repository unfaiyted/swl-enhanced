// "Character select" and "Exit game": our question is the only one, the game's window gets the same answer. It still asks in a fight, in an activity, when it opens by itself or late, and when the player has gone on to something else.
export default async ({ st, logs, press, run, shot, check, saw, fire, entry }) => {
  const last = s => logs.filter(l => l.startsWith(s)).pop() || '', count = s => logs.filter(l => l.startsWith(s)).length, close = async () => { st.m = 0; await run(400); }, main = async () => { await close(); st.m = 3; await run(400); };
  const exits = () => count('PROMPT exit now'), stays = () => count('PROMPT stays'), mine = () => st.m === 21 && !!st.light, plate = async () => { await fire('ui:screens.21.plate._visible', 60); return last('UI '); };
  const yes = async name => { await main(); await entry(name, false); await press('cross'); await run(600); await press('cross'); };
  // to the characters
  await main(); await entry('Character select', false); await press('cross'); await run(600); await shot('814-leave-asks'); check('leave: the first press only asks', !saw('QUIT') && !saw('PROMPT')); await close(); await run(1000); check('leave: closing the menu is a no', !saw('QUIT') && !saw('PROMPT'));
  await yes('Character select'); await run(900); check('leave: the second press leaves, and the game\'s window is answered', count('QUIT') === 1 && exits() === 1 && saw('answered with your yes')); check('leave: it never took the buttons', !saw('popup: leave window') && st.m === 0);
  // a window that nobody of ours asked for
  await fire('prompt:leave', 1200); check('leave: the answer was good once, another window asks', exits() === 1 && mine()); check('leave: no line below it', !(await plate()).includes('true')); await shot('815-leave-game'); await run(300); await press('circle'); await run(500); check('leave: Circle stays', stays() === 1 && st.m === 0);
  // out of the game: here the window comes a moment later, by way of the DLL
  await yes('Exit game'); check('exit: told to the DLL once', logs.filter(l => /^quit \d+ now$/.test(l)).length === 1); await run(700); check('exit: nothing happens before the window is there', exits() === 1); await fire('prompt:leave', 500); check('exit: then it is answered', exits() === 2 && st.m === 0);
  await yes('Exit game'); await run(3400); await fire('prompt:leave', 1200); check('exit: a window that comes too late asks', exits() === 2 && mine() && saw('no window came')); await run(300); await press('circle'); await run(500); check('exit: Circle stays', stays() === 2);
  await yes('Exit game'); await run(200); st.m = 2; await run(400); await fire('prompt:leave', 600); await close(); await run(1200); check('exit: whoever opens the bags meanwhile is asked', exits() === 2 && saw('another screen was opened')); await fire('prompt:gone', 300); await close();
  // one that is up already belongs to somebody else's wish
  await fire('prompt:leave', 1200); st.light = 0; st.m = 3; await run(500); await entry('Exit game', false); await press('cross'); await run(600); await press('cross'); await run(1200); await fire('ui:screens.21.now.kind', 60); check('leave: a window that was there before is not answered', exits() === 2 && last('UI ') === 'UI leave'); await fire('prompt:gone', 300); await close();
  // a fight
  await fire('prompt:fight:on', 50); await main(); await entry('Character select', false); await press('cross'); await run(600); await shot('816-leave-fight-asks'); await press('cross'); await run(1300); check('fight: the game\'s countdown stays', count('QUIT') === 2 && exits() === 2 && mine()); await shot('817-leave-fight'); await run(300); await press('circle'); await run(500); check('fight: and Circle ends it', stays() === 3 && st.m === 0);
  await yes('Character select'); await run(1300); await run(400); await press('cross'); await run(400); check('fight: Cross does not wait for its end', exits() === 3); await fire('prompt:fight:off', 50);
  await yes('Exit game'); await fire('prompt:fight:on', 300); await fire('prompt:leave', 1200); check('fight: one that begins in between counts too', exits() === 3 && mine()); await run(300); await press('circle'); await run(500); await fire('prompt:fight:off', 50);
  // an activity of the group finder
  await fire('group:init', 200); await fire('group:active', 300); await yes('Character select'); await run(1300); check('activity: the countdown stays', exits() === 3 && mine()); await run(300); await press('circle'); await run(500); check('activity: Circle ends it', last('PROMPT') === 'PROMPT stays');
};
