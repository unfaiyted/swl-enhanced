// The dressing room at the largest sizes, on a small and a large screen, with a long name and with a question.
import pointer from '../pointer.mjs';
export default async t => {
  const { st, conf, press, run, shot, check, fire, size, faults } = t, P = pointer(t), ui = w => P.ui('screens.29.' + w);
  const ready = async () => { let n = 0; while ((await ui('ready') !== 'true' || await ui('rested') !== 'true') && n++ < 80) await run(100); await run(200); }, open = async () => { st.m = 29; await run(1000); await ready(); }, shut = async () => { st.m = 0; await run(900); };
  const pick = async id => { for (let i = 0; i < 8 && await ui('pick_.list.items.' + await ui('pick_.list.sel') + '.id') !== id; i++) await press('down'); await press('cross'); await run(300); }, menu = async id => { await press('square'); await run(150); await pick(id); };
  const to = async (w, n = 14) => { for (let i = 0; i < n && !(await ui('list.items.' + await ui('list.sel') + '.name')).startsWith(w); i++) await press('down'); };
  await fire('chatway:declared'); await fire('wardrobe:some'); await fire('wardrobe:looks:v1;;Look with a very long nam|2=20040.5=5002');
  // sizes: the letters at their largest, and with a long name in the question
  for (const [w, h] of [[1200, 750], [2560, 1440]]) { await size(w, h); for (const [m, x] of [[100, 125], [170, 125]]) { conf.set('HUD.MenuSize', String(m)); conf.set('HUD.TextSize', String(x)); st.c++; await run(500); await open(); await menu('show'); await pick('1'); await to('Fedora'); await run(500); let r = await faults(); check(`fits: ${w} x ${h}, ${m} and ${x} %: ` + r.faults.slice(0, 3).join(' | '), !r.faults.length); await shot(`d34-${h}-${m}`); await press('l1'); await run(600); await press('down'); await run(800); await menu('over'); r = await faults(); check('and the question: ' + r.faults.slice(0, 3).join(' | '), !r.faults.length); await shot(`d35-${h}-${m}`); await press('touch'); await run(300); await shot(`d36-${h}-${m}`); await press('touch'); await press('r1'); await run(400); await shut(); } }
};
