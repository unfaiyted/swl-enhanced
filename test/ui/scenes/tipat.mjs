// The game's tooltip beside our windows: never over what is being chosen, upper edges level, inside the screen.
export default async ({ st, conf, logs, run, check, press, fire, shot }) => {
  const at = async (W, H) => { await fire(`tipbox:tell:${W}:${H}`, 60); const v = logs.filter(l => l.startsWith('TIPBOX ')).pop().slice(7).split('|'); const [x0, y0, x1, y1, a0, b0, a1, b1] = v.map(Number); return { x0, y0, x1, y1, a0, b0, a1, b1, back: v[8], bare: v[9], text: v.slice(0, 8).map(q => Math.round(+q)).join(' ') }; };
  const free = t => t.x0 >= t.a1 || t.x1 <= t.a0, inside = t => t.x0 >= 0 && t.y0 >= 0 && t.x1 <= 1200.5 && t.y1 <= 750.5, window = t => t.a0 >= -.5 && t.a1 <= 1200.5;
  const look = async (name, W, H, w, h, pic) => { await fire(`tipbox:${w}:${h}`); await press(name.startsWith('bags') ? 'right' : 'down'); await run(900); const t = await at(W, H); if (pic) await shot('32-tip-' + name); check(`${name}: beside the window, inside the screen (${t.text})`, free(t) && inside(t) && window(t)); check(`${name}: upper edges level, or as high as it must be`, Math.abs(t.y0 - Math.max(0, Math.min(t.b0, 750 - h))) < 1.5); check(`${name}: no arrow, and the nearer one is next to the window`, t.bare === 'true' && (t.back === 'true') === (t.x1 <= t.a0)); return t; };
  await run(400); await fire('tips'); st.m = 2; await run(800); await look('bags', 522, 502, 280, 420, true); await look('bags, a long one', 522, 502, 280, 700); st.m = 0; await run(400);
  st.m = 8; await run(3300); await press('cross'); await look('abilities', 1000, 632, 180, 300, true); await fire('back'); st.m = 0; await run(400);
  st.m = 2; await run(800); await fire('tipbox:420:300'); await press('left'); await run(900); let t = await at(522, 502); check(`too wide for either side: at the edge of the screen, not in the middle (${t.text})`, inside(t) && (t.x0 < 1 || t.x1 > 1199)); await shot('32-tip-wide');
  st.m = 0; await run(400);
  conf.set('Test.Gear', '1'); st.c++; await run(700); st.m = 7; await run(900); await look('character', 582, 654, 480, 400, true); st.m = 0; await run(400);
  check('all were closed', logs.filter(l => l.startsWith('TIP ')).length === logs.filter(l => l.startsWith('TIPCLOSE')).length);
};
