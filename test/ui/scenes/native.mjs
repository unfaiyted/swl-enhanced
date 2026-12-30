// Playing without a controller (docs/native.md): the large UI puts the game back as the player had it and the small one takes over, and the other way round, as often as one likes. The stand-in client loads each by its variable, see Modules.as.
export default async ({ st, conf, logs, press, run, shot, check, fire, mouse, setting, titles }) => {
  const left = async () => { await fire('mode:tell', 60); return logs.filter(l => l.startsWith('LEFT ')).pop(); }, has = (s, ...w) => w.every(x => s.includes(x)), last = s => logs.filter(l => l.startsWith(s)).pop() || '', count = s => logs.filter(l => l.startsWith(s)).length;
  const command = async (n, w = '%1') => { await fire(`chat:${n}:${w}`, 900); }, native = async () => { await command(9, 'game'); await run(600); };
  await fire('chatwindow', 60); await fire('mode:clear', 60); await fire('mode:set:CameraFollow:0', 60); await run(2500); let s = await left(); check('native: with the controller only the large UI is there', has(s, 'swlpadbar', 'ability_bar_visibility=false', 'CameraFollow=2', 'abilitybar hidden') && !s.includes('swlpadsmall'));
  check('native: what the player had is noted', has(s, 'ability_bar_visibility:b1:b0', 'CameraFollow:n0:n2'));

  // the menu asks first
  st.m = 1; await run(500); await setting('@-3'); await run(300); await shot('980-choose'); await press('cross'); await run(300); check('native: one press does not switch', conf.get('Settings.Mode') !== '2'); await shot('981-sure');
  await press('down', 'up'); await run(100); await press('cross'); await run(100); check('native: going elsewhere forgets the question', conf.get('Settings.Mode') !== '2'); await run(500); await press('cross'); st.m = 0; await run(1200);
  s = await left(); console.log('     ' + s); check('native: Cross again switches', conf.get('Settings.Mode') === '2' && count('MODULE - SwlPadBar') === 1); check('native: only the small UI is left, and it says that the world is there', has(s, 'swlpadsmall') && !s.includes('swlpadbar') && /^front \d+ 0$/.test(last('front ')));
  check('native: the game is as the player had it', has(s, 'ability_bar_visibility=true', 'left_energy=true', 'mission_tracker_visibility=true', 'player_cast_bar=true', 'CameraFollow=0', 'SwlPadKept=new') && !s.includes('hidden')); await run(1500); s = await left(); check('native: and stays so', !s.includes('hidden')); await shot('982-native');
  { const n = logs.length; await run(1500); const more = logs.slice(n).filter(l => !/^(stockbar|MODULE|LEFT)/.test(l)); check('native: silence, while no addon asks: ' + more.slice(0, 3).join(' / '), !more.length); }

  // the small UI
  st.o = 50; await run(700); st.say = [[51, 'perf: 60 pictures a second'], [52, '[follow] 1 0']]; st.o = 52; await run(900); check('native: lines of addons reach the chat', count('CHAT perf: 60') === 1 && !logs.some(l => l.startsWith('CHAT [follow]')));
  await command(104, 'on'); check('native: commands of addons go to the DLL', /^command \d+ 104 on$/.test(last('command '))); await command(104, 'config load none'); check('native: a typed none is a word too', /^command \d+ 104 config load none$/.test(last('command '))); await command(104); check('native: no words, none sent', /^command \d+ 104 ?$/.test(last('command '))); await command(3); check('native: what needs the controller says so', /only there with the controller/.test(last('CHAT '))); await command(9, 'native'); check('native: asked for what it is already', conf.get('Settings.Mode') === '2');
  await command(1); await run(400); await shot('983-settings'); const at = async (i, x = 600) => mouse(...await place(i, x), 'click');
  const place = async (i, x) => { await fire('mode:page', 60); const [px, py, k] = last('PAGE ').slice(5).split(' ').map(Number); return [px + (14 + x) * k, py + (82 + i * 30 + 14) * k]; }, tab = async i => { await fire('mode:page', 60); const [px, py, k] = last('PAGE ').slice(5).split(' ').map(Number); await mouse(px + (80 + i * 150) * k, py + 58 * k, 'click'); await run(300); };
  await at(3); await run(500); check('native: a click switches', conf.get('Settings.SmoothUI') === '0'); await tab(1); await at(0); await run(700); check('native: an addon is switched on', conf.get('Addons.status') === '1'); await shot('984-addon'); await run(1500); check('native: and hears of the game', logs.some(l => /^data \d+ level=3$/.test(l)));
  for (const n of ['perf', 'rumble', 'watch']) { conf.set('Addons.' + n, n === 'watch' ? '0' : '1'); titles.set('Addons.' + n, 'Addon ' + n); for (let i = 0; i < 5; i++) { const k = `Addon.${n}.o${i}`; conf.set(k, i % 2 ? '5' : '1'); titles.set(k, `Option ${i} of ${n}` + (i % 2 ? '" y="n" d="4" a="1" b="6" s="1' : '" y="b" d="0" a="0" b="0" s="0')); } } st.c++; await run(2500); await shot('987-options');
  const reads = async () => { await fire('mode:page', 60); return last('PAGE '); }; await at(1, 100); await run(900); await shot('988-perf'); check('native: the page of an addon is asked for', /^addon \d+ perf$/.test(last('addon ')));
  await mouse(...await place(5, 200), 'wheel', 400); await run(300); await shot('988-scrolled'); { const [px, py, k] = (await reads()).slice(5).split(' ').map(Number); await mouse(px + 590 * k, py + 20 * k, 'click'); await run(400); await shot('989-back'); }
  conf.set('Addons.perf', '0'); conf.set('Addons.rumble', '0'); st.c++; await run(2000);
  await fire('mode:page', 60); { const [px, py, k] = last('PAGE ').slice(5).split(' ').map(Number); await mouse(px + 670 * k, py + 20 * k, 'click'); } await run(300); await fire('mode:page', 60); check('native: closed again', last('PAGE ').endsWith('shut'));

  // an addon the DLL keeps off
  titles.set('Addons.watch', 'Addon watch" r="3'); conf.set('Addons.watch', '1'); st.c++; await run(1200); check('native: says which addons are kept off, once', count('CHAT The game ended early twice') === 1 && /Addon watch/.test(last('CHAT The game ended'))); titles.set('Addons.watch', 'Addon watch'); conf.set('Addons.watch', '0'); st.c++; await run(1200);

  // back, and again, with values of the player's own
  await fire('mode:set:CameraFollow:1', 60); await fire('mode:set:mission_tracker_visibility:false', 60); await fire('mode:set:CrosshairType:3', 60); await command(9); await run(1200); s = await left(); check('native: back to the controller', has(s, 'swlpadbar', 'ability_bar_visibility=false', 'CameraFollow=2', 'CameraFollow:n1:n2') && !s.includes('swlpadsmall') && conf.get('Settings.Mode') === '0');
  st.m = 2; await run(600); await shot('985-back'); st.m = 0; await run(300); conf.set('HUD.Reticle', '0'); st.c++; await run(2400); s = await left(); check('native: the reticle is noted, too', has(s, 'CrosshairType=11', 'CrosshairType:n3:n11'));
  await fire('mode:again', 1500); s = await left(); check('native: a zone change keeps the notes', has(s, 'CrosshairType:n3:n11', 'CameraFollow:n1:n2'));
  await native(); s = await left(); console.log('     ' + s); check('native: the player\'s own values are back, not the defaults', has(s, 'CameraFollow=1', 'mission_tracker_visibility=false', 'CrosshairType=3', 'ability_bar_visibility=true', 'abilitybar shown') && !s.includes('swlpadbar'));
  await fire('mode:again', 900); s = await left(); check('native: a zone change stays native', has(s, 'swlpadsmall', 'CameraFollow=1') && !s.includes('swlpadbar'));

  { const fronts = () => logs.filter(l => /^front \d+ \d$/.test(l)).length, sent = () => logs.filter(l => l.startsWith('command ')).length; const f = fronts(), c = sent(); await fire('mode:scene:begin', 400); check('native: a scene, the DLL is told once', fronts() === f + 1 && last('front ').endsWith(' 3')); const from = logs.length; await command(104, 'on'); st.c++; await run(1500);
    check('native: and nothing else', sent() === c && !logs.slice(from).some(l => /^(front|command|set|CHAT)/.test(l))); await fire('mode:scene:end', 600); check('native: back after it', fronts() === f + 2 && last('front ').endsWith(' 0')); await command(104, 'off'); check('native: commands go on', sent() === c + 1); }

  // the wrong UI for this character, and somebody from before there were notes
  await fire('mode:set:SwlPadSmall:false', 60); await fire('mode:set:SwlPadBar:true', 1500); s = await left(); check('native: a character that still has the large UI is handed over', has(s, 'swlpadsmall', 'ability_bar_visibility=true') && !s.includes('swlpadbar'));
  conf.set('Settings.Mode', '0'); st.c++; await run(2000); s = await left(); check('native: the file alone switches as well', has(s, 'swlpadbar') && !s.includes('swlpadsmall'));
  await fire('mode:set:SwlPadTips:x', 60); await fire('mode:set:SwlPadKept:none', 60); conf.set('Settings.Mode', '2'); st.c++; await run(3000); s = await left(); check('native: without notes the hidden ones come back at the game\'s default', has(s, 'swlpadsmall', 'ability_bar_visibility=true', 'left_energy=true', 'CameraFollow=0'));

  // new files, and the game was not restarted
  await command(9); await run(900); await fire('mode:known:0', 60); await native(); await run(900); s = await left(); check('native: not before the game was restarted', has(s, 'swlpadbar') && conf.get('Settings.Mode') === '0' && /restart the game once/.test(last('CHAT '))); await fire('mode:known:1', 60);
  for (let i = 0; i < 3; i++) { await native(); await command(9); await run(900); } s = await left(); check('native: again and again', has(s, 'swlpadbar', 'ability_bar_visibility=false') && !s.includes('swlpadsmall')); st.m = 1; await run(600); await shot('986-end'); st.m = 0; await run(300);
};
