// Healing by pointing at the game's list of the group (ui/SwlPadSmallPoint.as): one value of the game, set only when it was off, given back when the setting, this way of playing or our UI goes, and never one the player has set.
export default async ({ st, conf, logs, run, check, fire }) => {
  const value = async () => { await fire('mode:dv:MouseOverTargeting', 60); return (logs.filter(l => l.startsWith('DV MouseOverTargeting')).pop() || '').split(' ')[2]; }, put = async v => { await fire('mode:set:MouseOverTargeting:' + v, 60); }, on = async v => { conf.set('Style1.PointHeal', v); st.c++; await run(1800); };
  await fire('chatwindow'); await put(0); conf.set('Settings.Mode', '2'); st.c++; await run(3000); check('pointheal: off at first: the value is the game\'s', await value() === '0');
  await on('1'); check('pointheal: on: the game goes back to the former target by itself', await value() === '2'); const n = logs.filter(l => /pointing at the group/.test(l)).length; st.c++; await run(1800); check('pointheal: read again, nothing is set again', logs.filter(l => /pointing at the group/.test(l)).length === n && await value() === '2');
  await on('0'); check('pointheal: off: as it was', await value() === '0');
  await put(1); await on('1'); check('pointheal: a value the player had set stays', await value() === '1'); await on('0'); check('pointheal: also when it is switched off', await value() === '1');
  await put(0); await on('1'); await put(1); await on('0'); check('pointheal: changed by the player while it was ours: theirs', await value() === '1');
  await put(0); await on('1'); conf.set('Settings.HotbarTrial', '1'); conf.set('Settings.Mode', '1'); st.c++; await run(3000); check('pointheal: with our hotbars it stays', await value() === '2'); conf.set('Settings.Mode', '0'); st.c++; await run(4000); check('pointheal: with a controller it is given back', await value() === '0');
};
