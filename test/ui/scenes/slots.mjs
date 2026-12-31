// The slots of the cross hotbar, every kind of them, at rest and while something happens to them. The meaning of a slot is in SwlPadAction, which other bars use too; the pictures of this scene
// are there to be compared with earlier ones, byte by byte: test/ui/same.sh.
export default async t => {
  const { st, conf, logs, run, shot, check, js } = t; await run(3000);
  const ask = async (p, ms = 60) => { await t.fire('ui:' + p, ms); return logs.filter(x => x.startsWith('UI ')).pop()?.slice(3); }, slot = async (i, f) => ask(`slots.${i}.${f}`);
  await run(25000); await shot('950-rest'); const was = new Map(conf);
  const kinds = { 'HoldLT.DpadUp': 'Q', 'HoldLT.DpadRight': 'Z', 'HoldLT.DpadDown': 'C', 'HoldLT.DpadLeft': 'TAB', 'HoldLT.Y': 'SHIFT+1', 'HoldLT.B': 'E', 'HoldLT.A': 'TAG7101', 'HoldLT.X': 'MAPWINDOW', 'HoldRT.DpadUp': 'NONE' };
  for (const [k, v] of Object.entries(kinds)) conf.set(k, v); st.c++; await run(500); await shot('951-kinds');
  check('slots: an ability', await slot(0, 'kind') === 'spell' && await slot(0, 'pos') === '100'); check('slots: the ultimate', await slot(1, 'pos') === '1000'); check('slots: gadget and potion', await slot(2, 'kind') === 'gadget' && await slot(3, 'kind') === 'potion');
  check('slots: a quick item', await slot(4, 'kind') === 'pocket'); check('slots: a mount', await slot(6, 'kind') === 'tag' && await slot(6, 'id') === '7101'); check('slots: a window of ours, by its word', await slot(7, 'isname') === 'MAP'); check('slots: nothing', await slot(8, 'kind') === 'empty' && await slot(8, 'path') === '');
  check('slots: out of range is dim', await slot(0, 'dim._visible') === 'true'); check('slots: a cooldown runs', await slot(5, 'cd._visible') === 'true' && +(await slot(5, 'istime')) > 0); await run(4000); await shot('952-later');
  const p = st.p || 0; st.p = p + 32 - p % 16 + 5; await run(120); await shot('953-pressed'); await run(1200); await shot('954-let-go'); st.t = 1; await run(900); await shot('955-l2'); st.t = 0; await run(12000); check('slots: and is over', await slot(5, 'cd._visible') === 'false' && await slot(5, 'istime') === ''); await shot('956-over');
  for (const [k, v] of was) conf.set(k, v); st.c++; await run(1500); await shot('957-as-before');
};
