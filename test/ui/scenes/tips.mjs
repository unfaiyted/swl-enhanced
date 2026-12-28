// Button tips: twice for each screen, gone at a press or by themselves, never in the way; their settings.
export default async ({ st, conf, logs, run, check, saw, press, fire, shot, setting, size, reload }) => {
  const count = s => logs.filter(l => l.startsWith(s)).length, last = s => logs.filter(l => l.startsWith(s)).pop() || '';
  const tip = async () => { await fire('tip:tell', 60); const v = last('TIPSTATE').slice(9).split('|'); return { on: v[0] === 'true', text: v[1], seen: v[2], y0: +v[3], y1: +v[4], top: +v[5], end: +v[6], x0: +v[7], x1: +v[8] }; };
  const open = async m => { st.m = 0; await run(300); st.m = m; await run(1100); return tip(); };
  const free = t => (t.y1 <= t.top || t.y0 >= t.end) && t.y0 >= 0 && t.y1 <= 750 && t.x0 >= -2 && t.x1 <= 1202;
  await run(400); let t = await open(3); check('tips: at the edge of the main menu', t.on && free(t) && t.text.includes('Left stick') && t.seen === 's3.'); await shot('900-tip-menu');
  const help = count('press '); await press('right'); t = await tip(); check('tips: gone at the first press, which still counts', !t.on && st.m === 3 && count('press ') === help); await run(1500); t = await tip(); check('tips: and not back', !t.on);
  t = await open(3); check('tips: a second time', t.on && t.seen === 's3.3.'); await run(9500); t = await tip(); check('tips: gone by itself', !t.on); t = await open(3); check('tips: not a third time', !t.on && t.seen === 's3.3.');
  for (const [m, n] of [[1, 'settings'], [2, 'bags'], [4, 'quests'], [6, 'teleport'], [7, 'character'], [20, 'lore']]) { t = await open(m); check(`tips: ${n}, beside the window`, t.on && free(t)); await shot('901-tip-' + n); }
  t = await open(8); check('tips: none where the line of help says it all', !t.on);
  st.m = 0; await run(300); await fire('map'); t = await open(18); check('tips: small map', t.on && free(t)); await shot('902-tip-map'); await press('triangle'); await run(1100); t = await tip(); check('tips: the large map has its own', t.on && /goes away/.test(t.text) && free(t)); await shot('903-tip-large'); await press('circle'); t = await tip(); check('tips: Circle takes it away too', !t.on);
  await fire('tip:fight:1'); await fire('tip:new', 100); await fire('tip:fight:1'); t = await open(4); check('tips: remembered by the game', t.seen.startsWith('s3.3.1.2.4.')); check('tips: none in a fight, and that does not count', !t.on && t.seen.split('.').filter(x => x === '4').length === 1); await fire('tip:fight:0'); t = await open(4); check('tips: afterwards again', t.on);
  await run(200); await fire('tip:fight:1'); await run(700); t = await tip(); check('tips: gone when a fight begins', !t.on); await fire('tip:fight:0');
  conf.set('Settings.Tips', '0'); st.c++; await run(600); t = await open(7); check('tips: switched off', !t.on); conf.set('Settings.Tips', '1'); st.c++; await run(600);
  st.m = 1; await run(500); await setting('Settings.Tips'); await shot('904-tip-setting'); await press('down'); await shot('905-tip-again'); await press('cross'); await run(200); await shot('906-tip-again-done'); t = await tip(); check('tips: start again from the settings', t.seen === 's'); t = await open(3); check('tips: and the main menu has them once more', t.on);
  st.m = 0; await run(300); st.light = 1; st.m = 4; await run(1100); t = await tip(); check('tips: none beside the game', !t.on); st.m = st.light = 0; await run(300);
};
