// The list of purchases beside the crafting window, with its question, in all sizes and on three screens.
export default async ({ st, conf, size, logs, press, run, shot, check, fire, faults }) => {
  const last = s => logs.filter(l => l.startsWith(s)).pop() || '', count = s => logs.filter(l => l.startsWith(s)).length;
  const state = async (what = 'state', ms = 200) => { const c = count('BENCH'); await fire('craftstate:' + what, ms); while (count('BENCH') === c) await run(50); return last('BENCH'); };
  const list = async (what = 'state', ms = 200) => { await fire('buy:' + what, ms); return last('BUYLIST'); };
  const open = async () => { await fire('craft'); st.m = 26; await run(900); }, close = async () => { st.m = 0; await run(1800); };
  await open(); await press('r1'); await run(200); await close();
  // the list beside the window at other sizes and on other screens, also with the question
  for (const [w, h] of [[1200, 750], [1800, 1125], [2560, 1440]]) { await size(w, h); for (const [menu, text] of [[70, 90], [100, 125], [170, 125]]) {
    st.m = 0; await run(300); conf.set('HUD.MenuSize', String(menu)); conf.set('HUD.TextSize', String(text)); st.c++; await run(700); await open(); await run(800); await state('pick:5'); await run(500); await press('cross'); await run(550); await press('left', 'down'); await run(500); await press('cross'); await run(600); await press('cross'); await run(200);
    const on = (await list()).startsWith('BUYLIST open') && (await list()).includes('asked true'), r = (await faults()).faults; if (w === 1800) await shot(`305-buy-${menu}-${text}`); check(`buy: whole and on the screen, ${w} x ${h}, sizes ${menu} and ${text}` + (on ? '' : ', NOT OPEN ') + r.slice(0, 5).join(' | '), on && !r.length); await fire('back'); await fire('back'); await close(); } }
};
