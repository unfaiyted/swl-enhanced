// The menus for settings (scene settings): going through all of them after an update changes nothing in a file with its own values.
export default async t => { const { st, conf, press, run, shot, check, menus, setting } = t;
  const now = () => menus('settings'), open = async n => { st.m = 0; await run(300); st.m = n; await run(600); };
  // ---- an update leaves everything as it was: a file with its own values, a hotbar of its own on four pages, also keys that no list has ----
  { const old = new Map(conf), sets = () => t.logs.filter(l => /^set \d+ /.test(l)).length, keys = []; for (const n of [1, 35, 34]) { await open(n); keys.push(...(await now()).pages.flatMap(p => p.rows).map(r => r.key).filter(k => k && k[0] !== '@')); } st.m = 0; await run(300);
    let i = 0; for (const k of keys) { const v = conf.get(k); if (v === '0' || v === '1') conf.set(k, v === '1' ? '0' : '1'); else if (+v >= 20) conf.set(k, String(+v + 5)); else if (v && /^(Buttons|TabTarget)/.test(k)) conf.set(k, ['CTRL+F5', 'ITEM7000001', 'TAG7101', 'PAGE2', 'NONE'][i++ % 5]); }
    for (const p of ['', '2', '3', '4']) for (const s of ['HoldLT', 'HoldRT']) for (const b of ['DpadUp', 'DpadRight', 'DpadDown', 'DpadLeft', 'Y', 'B', 'A', 'X']) conf.set(`${s}${p}.${b}`, ['CTRL+F5', 'ITEM7000001', 'ITEM123456', 'TAG7101', 'TAG9', 'MOUSE2', 'SHIFT+2', 'NONE', 'PAGE3', 'G'][i++ % 10]);
    const mine = JSON.stringify([...conf]), other = [...conf].filter(([k, v]) => old.get(k) !== v).length; st.c++; await t.reload(); const n0 = sets();
    for (const n of [1, 35]) { await open(n); const N = (await now()).pages.length; for (let c = 0; c < N; c++) { await press('r2', 'r1'); } } await setting('Buttons.L3'); await press('cross', 'r1', 'r2', 'l1', 'circle'); check('update: Circle in the list changes nothing', JSON.stringify([...conf]) === mine);
    await open(34); for (let p = 0; p < 4; p++) { for (const b of ['right', 'down', 'right', 'up']) { await press(b, 'cross'); await press('r1', 'down', 'circle'); } await press('square', 'right', 'circle', 'r2'); } await press('r1', 'down', 'l1'); await shot('S43-own'); st.m = 0; await run(900);
    check(`update: ${other} own values and assignments are the same after going through all three menus`, other > 120 && JSON.stringify([...conf]) === mine && sets() === n0); conf.clear(); for (const [k, v] of old) conf.set(k, v); st.c++; await t.reload(); }
};
