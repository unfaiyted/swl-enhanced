// A teleport within the zone while our interface stays (keepui of Perf): it notices by itself and lets go of what belongs to the place left behind.
export default async ({ st, logs, press, run, shot, check, fire }) => {
  const count = s => logs.filter(l => l.startsWith(s)).length, last = s => logs.filter(l => l.startsWith(s)).pop(), said = () => count('arrived somewhere else');
  const use = async n => { st.i = n; st.u++; await run(300); return last('TARGET '); };
  await run(800); await fire('hud'); await fire('chatwindow'); await fire('walkto4:10'); check('arrive: nothing said without a teleport', said() === 0); await shot('980-before');
  await use(3); const asked = count('REFRESH'); await use(3); check('arrive: who is near was asked for once', asked === 1 && count('REFRESH') === 1);
  await fire('teleport', 300); check('arrive: noticed, though the mark was away for less than a frame', said() === 1); await shot('981-after'); await use(3); check('arrive: who is near is found out anew, as after a new start', count('REFRESH') === 2);
  for (const [m, what] of [[2, 'bags'], [3, 'menu'], [6, 'teleports']]) { const n = said(), taps = count('press '); st.m = m; await run(700); await fire('teleport', 400); check(`arrive: an open window closes (${what}), and the DLL is told`, said() === n + 1 && st.m === 0 && count('press ') === taps + 1); }
  await run(400); { const taps = count('press '); await fire('teleport', 400); check('arrive: with nothing open nothing is closed', count('press ') === taps); }
  { const n = said(); await fire('teleport:away', 500); check('arrive: not before we are there', said() === n); await fire('teleport:back', 300); check('arrive: then once', said() === n + 1); await run(600); check('arrive: and only once', said() === n + 1); }
  st.m = 2; await run(700); await shot('982-bags'); await press('right'); check('arrive: windows open and work as before', st.m === 2); st.m = 0; await run(300); await use(1000 + 0); check('arrive: nothing asks for what is not there', count('CRASH ') === 0);
};
