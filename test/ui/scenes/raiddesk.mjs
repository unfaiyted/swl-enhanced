// The same fight with our hotbars for mouse and keyboard, five bars full: cooldowns, energy, range, quick items, first aiming, then with a pointer as in the classic mouse. See raid.mjs
import { tools } from '../raid.mjs';
export default async ({ st, conf, logs, run, check, fire, js }) => {
  await fire('chatwindow'); await fire('mode:clear', 60); await fire('mode:calm', 60); await run(1500); conf.set('Settings.Mode', '1'); conf.set('Settings.HotbarTrial', '1'); const keys = ['Q', 'MOUSE1', '1', 'MOUSE2', '2', 'E', 'Z', 'C', 'TAB', 'SHIFT+1', 'SHIFT+2', 'SHIFT+3'];
  for (const [n, b] of [...'ABCDE'].entries()) { conf.set('Style1.On' + (n ? b : ''), '1'); conf.set('Style1.On' + b, '1'); keys.forEach((k, i) => conf.set('Style1.' + b + (i + 1), k)); } st.p = 127; st.c++; await run(4000); await fire('raid:quick', 60); const T = await tools({ st, js, run, fire }), { look, now } = T; await fire('raid:start:10' + (T.timed ? ':plain' : ''), 300);
  await fire('mode:bars', 60); const slots = (logs.filter(l => l.startsWith('BARS ')).pop() || '').split('|')[1].split(';').length; check(`raiddesk: five hotbars, ${slots} slots`, slots === 60); await run(8000);
  const quiet = await look('hotbars, nothing happens', () => run(5000)); await now('raid:go'); await run(500); const press = async ms => { for (let i = 0; i < ms / 500; i++) { st.p = 128 + i % 60; await run(500); } };
  const aim = await look('hotbars in a fight', () => press(10000)); await now('raid:pointer:1'); const pointer = await look('hotbars in a fight, with a pointer', () => press(10000)); await now('raid:pointer:0'); await now('raid:stop'); await run(9000);
  if (!T.timed && !process.env.BEFORE) check(`raiddesk: in a fight no new bags: ${aim.n('g:new Inventory')}` + (T.made ? `, no functions: ${aim.functions} ${pointer.functions}` : ''), aim.n('g:new Inventory') === 0 && aim.functions + pointer.functions === 0);
  return { ...T, quiet, aim, pointer };
};
