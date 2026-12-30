// "Settings" and "Controller" at small and large sizes, every category of both. A scene of its own: together with "settings" it takes too long on a busy computer.
export default async ({ st, conf, press, run, shot, check, menus, size, faults }) => {
  const now = () => menus('settings'), open = async n => { st.m = 0; await run(300); st.m = n; await run(600); }, name = async () => { const s = await now(); return s.pages[s.page].name; }; let s;
  for (const [menu, text, w, h] of [[70, 90, 1200, 750], [170, 125, 1200, 750], [100, 125, 1200, 750], [100, 100, 960, 600], [100, 100, 1920, 1080]]) { st.m = 0; await size(w, h); conf.set('HUD.MenuSize', String(menu)); conf.set('HUD.TextSize', String(text)); st.c++; await run(700);
    for (const n of [1, 35]) { await open(n); s = await now(); let bad = 0, cut = ''; for (let i = 0; i < s.pages.length; i++) { const f = await faults(); if (f.faults.length) { bad++; console.log('     ' + (await name()) + ': ' + f.faults.slice(0, 4).join(' ; ')); } cut += (await now()).cut; await press('r1'); } check(`sizes: ${n} at ${menu} and ${text} on ${w} x ${h}`, !bad); if (cut) console.log('     cut there:', cut); await shot(`S5-${n}-${menu}-${text}-${h}`); } }
  await size(1200, 750);
};
