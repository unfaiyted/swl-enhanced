// The four pages of the cross hotbar, leaving the game, and the game's hints for new players
export default async ({ st, conf, logs, press, run, shot, check, saw, fire, menus, entry, setting }) => {
  const last = s => logs.filter(l => l.startsWith(s)).pop() || '', count = s => logs.filter(l => l.startsWith(s)).length, close = async () => { st.m = 0; await run(400); }, main = async () => { await close(); st.m = 3; await run(400); };
  // ---- pages ----
  const holds = () => [...conf].filter(([k]) => /^Hold/.test(k)), at = v => holds().filter(([, x]) => x === v).map(([k]) => k);
  await run(1200); await shot('800-page-1'); st.j = 1; await run(600); await shot('801-page-2'); st.t = 2; await run(500); await shot('802-page-2-held'); st.t = 0; st.j = 0; await run(400);
  st.m = 1; await run(400); await press('r1'); await run(200); const first = holds().filter(([k]) => /^Hold(LT|RT)\./.test(k)).map(x => x.join('=')).join(' ');
  await press('cross'); const key = (await menus('settings')).slots; check('arrange: the slots are open', key === true); await press('r2'); await run(300); await shot('803-carried-to-2'); await press('cross'); await run(700);
  const two = holds().filter(([k, v]) => /^Hold(LT|RT)2\./.test(k) && v !== 'NONE'); check('arrange: a slot carried to page 2', two.length === 1); check('arrange: and gone from page 1', two.length === 1 && at(two[0][1]).length === 1); await shot('804-put-on-2');
  await press('cross', 'l2', 'cross'); await run(700); check('arrange: and back', holds().filter(([k]) => /^Hold(LT|RT)\./.test(k)).map(x => x.join('=')).join(' ') === first && !holds().some(([k, v]) => /[234]\./.test(k) && v !== 'NONE'));
  await press('l2'); await run(200); await shot('805-page-4-empty'); await close(); await run(300); await shot('806-page-1-again');
  st.m = 2; await run(500); await press('right', 'right', 'square', 'cross'); await run(200); await press('r2', 'r2'); await shot('807-bags-page-3'); await press('cross'); await run(700); check('bags: an item on page 3', holds().some(([k, v]) => /^Hold(LT|RT)3\./.test(k) && /^ITEM/.test(v))); await close();
  st.j = 2; await run(600); await shot('808-page-3'); st.j = 0; await run(400);
  st.m = 1; await run(400); await setting('Settings.BarPages'); await press('cross'); await run(700); check('pages: can be switched off', conf.get('Settings.BarPages') === '0'); await shot('809-off'); await press('cross'); await run(700); await close();
  // ---- an ability that is placed on the ground ----
  st.a = 1; await run(500); await shot('830-place'); st.t = 2; await run(500); await shot('831-place-r2'); st.t = 0; st.m = 2; await run(500); await shot('832-place-bags'); st.m = 0; await run(400); st.a = 0; await run(400); await shot('833-placed');
  // ---- leaving ----
  await main(); await entry('Character select', false); await shot('810-select'); await press('cross'); await run(200); check('select: asks first', !saw('QUIT')); await shot('811-asks'); await press('circle'); await run(200); check('select: Circle only ends the question', st.m === 3 && !saw('QUIT'));
  await press('cross'); await run(600); await press('left'); await press('right'); await press('cross'); await run(100); check('select: moving on ends it too', !saw('QUIT')); await press('circle'); await entry('Character select', false); await press('cross'); await run(600); await press('cross'); await run(900); check('select: the second press leaves', count('QUIT') === 1);
  check('countdown: takes a few buttons', st.m === 21 && !!st.light); await shot('812-countdown'); await run(300); await press('circle'); await run(500); check('countdown: Circle stays', last('PROMPT') === 'PROMPT stays' && st.m === 0);
  await fire('prompt:leave', 900); await run(400); await press('cross'); await run(300); check('countdown: Cross does not wait for the end', last('PROMPT') === 'PROMPT exit now'); await fire('prompt:leave', 900); await run(400); await press('right', 'cross'); await run(300); check('countdown: Cancel', last('PROMPT') === 'PROMPT stays');
  await main(); await entry('Exit game', false); await press('cross'); await run(600); await shot('813-exit-asks'); check('exit: asks first', !logs.some(l => /^quit /.test(l))); await press('cross'); await run(300); check('exit: told to the DLL once', logs.filter(l => /^quit \d+ now$/.test(l)).length === 1 && count('QUIT') === 1); await main(); check('leaving is not "the last one used"', !(await menus('tell')).help.includes('again')); await close();
  // ---- hints for new players ----
  const tip = async s => { await fire('prompt:tip:' + s, 700); await fire('prompt:tipstate', 60); return last('TIP '); }; let t;
  t = await tip('Press [I] to open your inventory. Right-click on items or drag them into slots to equip them. Equip your weapon now.'); check('tip: bags', t.startsWith('TIP false,false') && t.includes('D-pad right:') && !t.includes('[I]')); await shot('820-tip-bags');
  t = await tip('Press [X] to toggle sprint on and off. Sprinting can only be used outside of combat.'); check('tip: sprint', t.includes('Square: starts')); await shot('821-tip-sprint');
  t = await tip('Press keys 1 to 6 or left-click the icons on the hotbar at the bottom of the screen to use abilties.'); check('tip: abilities', t.includes('Hold L2 or R2')); await shot('822-tip-abilities');
  t = await tip('Your faction handler sent you a letter. Press [M] for the map.'); check('tip: one we do not know, its key all the same', t.startsWith('TIP false') && !t.includes('[M]') && t.includes('faction handler')); await shot('823-tip-other');
  t = await tip('There are four states that abilities can inflict on a target.'); check('tip: without keys the game\'s words stay', t.startsWith('TIP true,false')); await shot('824-tip-plain');
  t = await tip('Remember to spend your Ability Points. Open the Ability Window with the [N] key to buy new abilities.'); check('tip: the way through the main menu', /Options: Abilities|Create/.test(t)); await shot('825-tip-menu');
  st.h = 1; st.w = 4; await run(700); await fire('prompt:tipstate', 60); check('tip: the game\'s own with the keyboard', last('TIP ').startsWith('TIP true,true')); st.w = 0; await run(700);
};
