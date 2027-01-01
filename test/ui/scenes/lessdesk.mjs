// What keeps our hotbars for mouse and keyboard cheap, and that changing the way of playing leaves nothing behind. See lesscost.mjs
export default async ({ st, conf, logs, run, check, fire, js }) => {
  const last = s => logs.filter(l => l.startsWith(s)).pop() || '', walks = async () => { await fire('raid:walks', 0); const [n, f] = last('WALKS ').slice(6).split('|'); return { n: +n, f }; };
  await fire('chatwindow'); await fire('mode:clear', 60); await fire('mode:calm', 60); await run(2500); await fire('raid:wheels', 0);
  for (let i = 0; i < 3; i++) { conf.set('Settings.Mode', '1'); st.c++; await run(3000); conf.set('Settings.Mode', '0'); st.c++; await run(3000); } await fire('raid:wheeled', 60); check(`changing the way of playing three times there and back leaves no listener for the wheel: ${last('WHEELS ')}`, last('WHEELS ') === 'WHEELS 0');
  conf.set('Settings.Mode', '1'); conf.set('Settings.HotbarTrial', '1'); conf.set('Style1.OnA', '1'); st.c++; await run(4000); await fire('raid:pointer:1', 600); await walks(); await run(10000); let w = await walks(); check(`with a pointer the windows are gone through ${w.n} times in 10 s`, w.n > 0 && w.n <= 20 && w.f === '0');
  await fire('raid:keypad:1', 700); w = await walks(); check('a keypad that opens is seen', w.f === '1'); await fire('raid:keypad:0', 170); w = await walks(); check('a hidden one does not count', w.f === '0'); await fire('raid:keypad:1', 170); w = await walks(); check('shown again it is seen at once', w.f === '1');
};
