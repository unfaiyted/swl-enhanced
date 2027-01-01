// "Top menu" and "Compass" with the controller (docs/hud.md): the game's menu line hides while you play and comes with our main menu and with the pointer, the compass has a switch of its own, and a file from before keeps what it meant.
export default async ({ st, conf, logs, press, run, shot, check, fire, size, setting }) => {
  const last = s => logs.filter(l => l.startsWith(s)).pop() || '', top = async () => { await fire('top:tell', 60); return last('TOP ').slice(4).split(' ').slice(0, 2).join(' '); }, menu = async v => { st.m = v; await run(700); };
  const set = async o => { for (const k in o) o[k] == null ? conf.delete(k) : conf.set(k, o[k]); st.c++; await run(1500); }, sets = n => logs.slice(n).filter(l => l.startsWith('set ')).map(l => l.replace(/^set \d+ /, '')).sort().join();
  const at = (n, what) => { const l = logs.slice(n).filter(x => x.startsWith('TOPAT ' + what + ' ')).pop(); return l ? +l.split(' ')[3] : NaN; }, turns = n => logs.slice(n).filter(x => x.startsWith('TOPAT bar ')).length, pointer = v => fire('mode:pointer:' + v, 900);
  await size(1280, 800); await fire('mode:pointer:0', 60); await fire('top:start', 300); await fire('near'); let n = logs.length;
  check('topmenu: both are there as they come', await top() === '1 1' && !logs.some(l => l.startsWith('dv main_menu')));

  // only in menus
  await set({ 'HUD.TopMenu': '0', 'HUD.Compass': '1' }); await fire('top:watch', 60); check('topmenu: away while you play, the compass stays', await top() === '0 1'); await shot('T10-play');
  n = logs.length; await menu(3); check('topmenu: there with the main menu', await top() === '1 1'); await shot('T11-menu'); await menu(1); check('topmenu: and with its pages, without a turn between', await top() === '1 1' && turns(n) === 1); await menu(0); check('topmenu: away again with one turn: ' + turns(n), await top() === '0 1' && turns(n) === 2);
  n = logs.length; await pointer(1); check(`topmenu: there with the pointer of the controller (${at(n, 'bar') - at(n, 'aims')} ms)`, await top() === '1 1' && at(n, 'bar') - at(n, 'aims') <= 320); await shot('T12-pointer');
  n = logs.length; await pointer(0); check(`topmenu: and it goes a moment after the pointer (${at(n, 'bar') - at(n, 'aims')} ms)`, await top() === '0 1' && at(n, 'bar') - at(n, 'aims') >= 250 && at(n, 'bar') - at(n, 'aims') <= 450);
  n = logs.length; await fire('top:gap:100', 900); check('topmenu: a short gap in the aiming is no reason: ' + turns(n), !turns(n));
  st.h = st.h ?? 0; st.w = 4; await run(300); n = logs.length; await pointer(1); check(`topmenu: with the mouse in the hand sooner (${at(n, 'bar') - at(n, 'aims')} ms)`, await top() === '1 1' && at(n, 'bar') - at(n, 'aims') <= 220); await pointer(0); st.w = 0; await run(300);
  await pointer(1); await fire('top:list:1', 60); await pointer(0); check('topmenu: it stays while its own list is open', await top() === '1 1'); await fire('top:list:0', 900); check('topmenu: and goes with it', await top() === '0 1');

  // not in a talk: in our window, and with the game's own
  n = logs.length; st.with = 'cross'; await fire('use', 1500); check('topmenu: not in a talk', st.m === 10 && await top() === '0 1' && !turns(n)); await shot('T13-talk'); await menu(0); await fire('aim', 900); check('topmenu: nor when it ends', await top() === '0 1' && !turns(n));
  await set({ 'Settings.OurTalk': '0' }); n = logs.length; await fire('talking:1', 60); await pointer(1); check('topmenu: nor in the game\'s own window for it', await top() === '0 1' && !turns(n)); await fire('talking:0', 900); check('topmenu: after it the pointer counts', await top() === '1 1'); await pointer(0); await set({ 'Settings.OurTalk': '1' });

  // the client loads them anew (after a scene), and things are moved
  n = logs.length; await fire('top:again', 300); check('topmenu: loaded anew it is away at once, the compass stays', await top() === '0 1'); await fire('mode:edit:1', 300); check('topmenu: there while things are moved', await top() === '1 1'); await fire('mode:edit:0', 900); check('topmenu: and away after it', await top() === '0 1');

  // never, and the compass alone
  await set({ 'HUD.TopMenu': '2' }); await menu(3); check('topmenu: never is never, also with the main menu', await top() === '0 1'); await menu(0); await pointer(1); check('topmenu: nor with the pointer', await top() === '0 1'); await pointer(0); await fire('mode:edit:1', 300); check('topmenu: but to move the minimap', await top() === '1 1'); await fire('mode:edit:0', 600);
  await set({ 'HUD.TopMenu': '1', 'HUD.Compass': '0' }); check('topmenu: the compass alone', await top() === '1 0'); await shot('T14-compass'); await fire('top:again', 300); check('topmenu: also when it is loaded anew', await top() === '1 0'); await set({ 'HUD.Compass': '1' }); check('topmenu: and both again', await top() === '1 1');

  // a file from before: one setting for both, and the client's variable switched off by us
  await fire('mode:set:main_menu:false', 60); n = logs.length; await set({ 'HUD.TopMenu': '0', 'HUD.Compass': null }); check('topmenu: off before: only in menus now, the compass stays away', await top() === '0 0' && logs.slice(n).includes('dv main_menu=true')); await shot('T15-carried');
  await menu(3); check('topmenu: the menu line comes, the compass does not', await top() === '1 0'); await menu(0); check('topmenu: and nothing was written for it: ' + sets(n), !sets(n));
  await menu(1); await setting('HUD.TopMenu'); n = logs.length; await shot('T16-settings'); await press('right'); await run(900); check('topmenu: changed in the settings, the file says both: ' + sets(n), sets(n) === 'HUD.Compass=0,HUD.TopMenu=1'); await setting('HUD.Compass'); n = logs.length; await press('cross'); await run(900); check('topmenu: the compass comes back with its own switch: ' + sets(n), sets(n) === 'HUD.Compass=1' && await top() === '1 1'); await menu(0);
  await set({ 'HUD.TopMenu': '0', 'HUD.Compass': null }); await menu(1); await setting('HUD.Compass'); n = logs.length; await press('cross'); await run(900); await menu(0); check('topmenu: or the compass first: ' + sets(n), sets(n) === 'HUD.Compass=1' && await top() === '0 1');

  // the sizes for a small screen
  const own = String(1 << 17); await set({ 'Settings.SmallScreen': '1', 'Settings.SmallOwn': null, 'HUD.TopMenu': null, 'HUD.Compass': null }); check('topmenu: nothing set and a small screen: only in menus', await top() === '0 1'); await shot('T17-small');
  await set({ 'HUD.TopMenu': '1' }); check('topmenu: on before, by the player: it stays on a small screen', await top() === '1 1'); await menu(1); await setting('HUD.Compass'); n = logs.length; await press('cross'); await run(900); check('topmenu: and is still the player\'s when the file is a new one: ' + sets(n), sets(n) === `HUD.Compass=0,Settings.SmallOwn=${own}`); await menu(0); check('topmenu: so nothing changes', await top() === '1 0');
  await set({ 'HUD.TopMenu': '0', 'HUD.Compass': null, 'Settings.SmallOwn': null }); check('topmenu: off before, with a small screen', await top() === '0 0'); await set({ 'HUD.TopMenu': '1', 'HUD.Compass': '1' }); check('topmenu: the usual value in a new file is the one for the screen', await top() === '0 1');
  await menu(1); await setting('HUD.TopMenu'); n = logs.length; await press('right'); await run(900); check('topmenu: always, chosen on the small screen: ' + sets(n), sets(n) === `HUD.TopMenu=1,Settings.SmallOwn=${own}`); await menu(0); check('topmenu: it counts', await top() === '1 1');
  await size(1920, 1080); await set({ 'Settings.SmallOwn': '0' }); check('topmenu: on a larger screen it is always there', await top() === '1 1'); await size(1280, 800); await run(1500); check('topmenu: and hides on the small one', await top() === '0 1');
};
