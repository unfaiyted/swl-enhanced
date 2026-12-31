// The game's own camera is held still, also if the game brings its old value back, unless the setting says otherwise
export default async ({ st, conf, logs, run, shot, check, setting }) => {
  const last = () => logs.filter(l => l.startsWith('dv CameraFollow=')).pop(), count = () => logs.filter(l => l.startsWith('dv CameraFollow=')).length;
  await run(2500); check('camera: the game leaves it alone', last() === 'dv CameraFollow=2'); const n = count(); await run(4500); check('camera: said once', count() === n);
  conf.set('Settings.CameraFollow', '1'); st.c++; await run(900); check('camera: the game may again', last() === 'dv CameraFollow=0'); conf.set('Settings.CameraFollow', '0'); st.c++; await run(900); check('camera: and not any more', last() === 'dv CameraFollow=2');
  st.m = 1; await run(500); await setting('Settings.CameraFollow'); await shot('960-camera'); await setting('Settings.FreeCamera'); await shot('961-freecamera'); st.m = 0; await run(300);
};
