// The Addons page of the settings, and telling the DLL about the game while an addon is on.
export default async ({ st, conf, logs, press, run, shot, check, entry, setting }) => {
  const data = () => logs.filter(l => l.startsWith('data ')).map(l => l.replace(/^data \d+ /, '')); await run(800); check('addons: silent while all are off', data().length === 0);
  st.m = 1; await run(500); await setting('Addons.status'); await shot('90-addons'); await press('cross'); await run(1500); check('addons: switched on', conf.get('Addons.status') === '1'); await shot('91-addons-on');
  st.m = 0; await run(1000); const d = data(); check('addons: tells about the player', d.includes('level=3') && d.some(l => /^health=\d+$/.test(l)) && d.includes('combat=0')); check('addons: repeats only after a settings change', Math.max(...d.map(x => d.filter(y => y === x).length)) <= 3); // sent every 8 frames it would be far more
  st.m = 1; await run(400); await press('cross'); await run(1500); const n = data().length; await run(1500); check('addons: silent again when off', conf.get('Addons.status') === '0' && data().length === n);
};
