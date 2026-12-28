// Before the world: login, character list, dialogs, with the DLL's half played by st.l (0 world, 1 pointer, 2 marks).
export default async ({ st, logs, press, run, shot, check, saw, fire, double }) => {
  const last = s => logs.filter(l => l.startsWith(s)).pop() || '', count = s => logs.filter(l => l.startsWith(s)).length, front = () => (last('front ').match(/^front \d+ (\d)$/) || [])[1];
  check('login: the world says it is there', front() === '0');
  await fire('before:start'); await run(500); check('login: says that it sees nothing yet', front() === '4' && saw('login screens: sees nothing')); st.l = 1; await run(3500); check('login: and leaves the pointer alone', front() === '4'); st.l = 0;
  await fire('before:login'); await run(500); check('login: speaks up', front() === '1' && saw('login screens: sees login'));
  const n0 = st.n; await press('cross'); check('login: nothing happens unless the DLL agrees', !saw('PRESSED')); st.l = 2; await run(700); check('login: old presses are not replayed', st.n > n0 && !saw('PRESSED')); await shot('200-login');
  await press('cross'); check('login: starts on a harmless button', last('PRESSED') === 'PRESSED m_SettingsButton'); await run(500);
  await press('left', 'cross'); await run(100); check('login: quitting asks', last('PRESSED') === 'PRESSED m_SettingsButton'); await shot('201-quit-sure'); await run(350); await press('cross'); check('login: then quits', last('PRESSED') === 'PRESSED m_QuitButton');
  await fire('before:list'); await run(600); await shot('202-characters'); await press('up'); check('login: chooses a character', last('SELECT') === 'SELECT 0'); await press('up'); check('login: the first is the first', count('SELECT') === 1);
  await run(350); await double('down'); await run(400); await double('down'); check('login: holding down stops at the last', last('SELECT') === 'SELECT 3'); await shot('203-create'); await press('up'); await run(300);
  await press('cross'); check('login: enters with the character', last('PRESSED') === 'PRESSED m_NextButton with 2'); await run(600); await shot('204-wait'); await double('cross'); await press('cross'); check('login: more Cross does not cancel', !saw('CANCELLED')); await press('circle'); check('login: Circle does', saw('CANCELLED Cancel')); await run(500);
  await press('right', 'cross'); await run(100); check('login: buying a slot asks', !saw('CLICK')); await shot('205-slot-sure'); await press('circle'); await run(300); check('login: Circle: no', !saw('CLICK'));
  await press('right', 'left'); await run(100); await press('cross'); await run(600); check('login: delete opens the game\'s question', last('CLICK') === 'CLICK delete'); await shot('206-delete');
  for (const b of ['cross', 'right', 'cross', 'cross', 'square', 'triangle']) await press(b); await double('cross'); check('login: no button of ours deletes', !saw('DELETED') && !saw('KEPT')); await press('circle'); check('login: Circle keeps the character', saw('KEPT') && !saw('DELETED')); await run(600);
  await press('options'); check('login: Options opens the game\'s menu', saw('dv mainmenu_window=true')); await run(400); check('login: which is for the pointer', front() === '2'); st.l = 1; const p = count('PRESSED'); await press('cross'); check('login: and gets no presses of ours', count('PRESSED') === p);
  await fire('before:window:0'); await run(500); check('login: back to the marks', front() === '1'); await shot('207-pointer'); st.l = 2; await run(500);
  await fire('before:wait:Ok'); await run(700); await press('cross'); check('login: Cross closes a message', saw('CANCELLED Ok')); await run(500);
  await fire('ask:3:Really?'); await run(700); await shot('208-question'); await press('cross'); check('login: a question starts on no', last('ANSWER') === 'ANSWER 4' && count('ANSWER') === 1); await run(500); await fire('ask:3:Really?'); await run(700); await press('left', 'cross'); check('login: and can be answered yes', last('ANSWER') === 'ANSWER 3' && count('ANSWER') === 2); await run(400);
  await fire('before:create:1'); await run(500); check('login: creation is for the pointer', front() === '2'); st.l = 1; await run(300); await shot('209-creation'); await fire('before:create:0'); await run(400);
  await fire('before:gone'); check('login: says goodbye', front() === '0'); check('login: no names in the log', !logs.some(l => /Ann|Bob|Cid|Fox|Owl|Elk/.test(l)));
};
