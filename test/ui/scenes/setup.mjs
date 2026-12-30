// The window of the first start (docs/native.md): once after a first installation, never for somebody who has a swlpad.ini already; by mouse and by controller.
import { names, main, options, row } from '../addonfile.mjs';
export default async ({ st, conf, logs, press, run, shot, check, fire, mouse, titles }) => {
  const last = s => logs.filter(l => l.startsWith(s)).pop() || '', count = s => logs.filter(l => l.startsWith(s)).length, setup = async () => { await fire('mode:setup', 60); return last('SETUP '); }, shut = async () => (await setup()).includes('shut'), at = async (x, y) => { const [, px, py, k] = (await setup()).split(' ').map(Number); await mouse(px + x * k, py + y * k, 'click'); await run(300); };
  const sets = n => logs.slice(n).filter(l => l.startsWith('set ')).map(l => l.replace(/^set \d+ /, '')), again = async o => { for (const k in o) conf.set(k, o[k]); await fire('mode:newgame', 60); st.c++; await run(2500); };
  for (const n of names.filter(n => !['stage', 'watch'].includes(n))) { conf.set('Addons.' + n, n === 'perf' ? '1' : '0'); titles.set('Addons.' + n, main(n)); } for (const o of options('perf')) { conf.set('Addon.perf.' + o.k, o.y === 'c' ? '0' : o.d); titles.set('Addon.perf.' + o.k, row(o)); }
  await fire('chatwindow', 60); await fire('mode:clear', 60); conf.delete('Settings.Setup'); conf.set('Settings.Mode', '2'); st.c++; await run(10000); check('setup: a file without the line has chosen: no window', await shut() && !count('screen ')); await again({ 'Settings.Setup': '0' }); await run(8000); check('setup: nor with 0', await shut());

  // by mouse
  await again({ 'Settings.Setup': '1' }); check('setup: not at once', await shut()); await run(6500); check('setup: some seconds later it is there, with the own controls chosen', / 0 0 true$/.test(await setup())); await shot('960-setup');
  await at(400, 150); check('setup: a click chooses the other card', / 0 1 true$/.test(await setup())); await shot('961-controller'); await at(100, 150); await at(500, 383); check('setup: Next leads to the question, yes is chosen', / 1 0 true$/.test(await setup())); await shot('962-better');
  await at(350, 383); check('setup: Back', / 0 0 true$/.test(await setup())); await at(500, 383); await at(240, 161); let n = logs.length; await at(500, 383); let s = sets(n); check('setup: Done with no: Perf off, not asked again, nothing else: ' + s, await shut() && s.join() === 'Addons.perf=0,Settings.Setup=0'); await run(9000); check('setup: and it stays away', await shut());

  // closed without a choice: later, but not in this session
  await again({ 'Settings.Setup': '1' }); await run(6500); n = logs.length; await press('circle'); check('setup: Circle closes', await shut() && conf.get('Settings.Setup') === '1' && !sets(n).length); await run(8000); check('setup: and it does not come again at once', await shut());
  await fire('chat:10:%1', 900); check('setup: /padsetup opens it', !(await shut())); await at(350, 383); check('setup: Decide later is an answer', await shut() && conf.get('Settings.Setup') === '0' && conf.get('Settings.Mode') === '2');

  // a cutscene with keepscene of Perf: nothing of ours stays open, and what was not answered comes again
  await again({ 'Settings.Setup': '1' }); await run(6500); check('setup: open before a scene', !(await shut())); await fire('mode:scene:begin', 400); check('setup: a cutscene closes it and lets go of the buttons', await shut() && /^press \d+ NONE$/.test(last('press ')) && conf.get('Settings.Setup') === '1');
  await run(8000); check('setup: not during the scene', await shut()); await fire('mode:scene:end', 400); await run(7000); check('setup: it asks again after it', !(await shut())); await at(350, 383); await run(300);

  // by controller, to the controller
  conf.set('Addon.perf.Cores', '0'); await again({ 'Settings.Setup': '1' }); await run(6500); await press('right'); check('setup: the first press of a controller chooses its card', / 0 1 /.test(await setup())); await press('left'); await press('right'); await run(200); await shot('963-pad'); await press('cross'); await run(300); check('setup: Cross goes on', / 1 1 false$/.test(await setup()) || / 1 1 true$/.test(await setup()));
  await press('circle'); await run(300); check('setup: Circle goes back one step', / 0 1 /.test(await setup())); await press('cross'); await run(300); await press('right'); check('setup: no', / false$/.test(await setup())); await press('left'); await shot('964-pad'); n = logs.length; await press('cross'); await run(1500); s = sets(n); console.log('     ' + s);
  check('setup: Perf on with the recommended settings, then the controller', s.includes('Addons.perf=1') && s.includes('Addon.perf.Cores=1') && s.includes('Settings.Setup=0') && s.includes('Settings.Mode=0')); await fire('mode:tell', 60); check('setup: the large UI is there', / swlpadbar/.test(last('LEFT ')) && !/ swlpadsmall/.test(last('LEFT '))); await shot('965-large');
  await fire('chat:10:%1', 900); check('setup: there /padsetup says what to do', /padmode/.test(last('CHAT The controller is chosen')));
};
