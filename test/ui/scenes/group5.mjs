// Group finder: the longest names, about as in German and French.
import pointer from '../pointer.mjs';
export default async t => { const { st, logs, press, run, shot, check, saw, fire } = t; const { ui } = pointer(t); const on = () => ui('screens.27.list.sel'), said = () => ui('screens.27.told.text'), asks = () => ui('screens.27.ask_.words.text');
  const count = s => logs.filter(l => l.startsWith(s)).length, last = s => logs.filter(l => l.startsWith(s)).pop() || ''; const open = async () => { st.m = 0; await run(300); st.m = 27; await run(700); }; const again = async () => { await run(600); await press('cross'); await run(700); };
  await fire('hud'); await fire('chatwindow'); await fire('group:init'); await fire('group:finder', 900);
  // the longest names
  await fire('group:long'); await open(); await press('cross', 'down', 'down', 'cross'); await run(300); await shot('333-group-long'); await press('square', 'cross'); await run(300); await shot('334-group-long-asks'); await again(); await shot('335-group-long-queued'); await press('cross'); await again(); await press('r1', 'r1'); await run(500); await shot('336-group-long-scenarios'); await press('l1', 'l1'); await fire('group:no:3:Euer Charakter hat eine zu hohe Stufe, level is too high.', 700); await press('down'); await run(400); await shot('337-group-long-own'); await press('cross'); await run(400); await shot('338-group-long-own-asks');
};
