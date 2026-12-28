// The real mouse in the window for looking at another player
import pointer from '../pointer.mjs';
export default async t => {
  const { st, conf, run, shot, check, fire, saw } = t, { put, click, wheel, see, ui, at, button } = pointer(t); await fire('hud:aside'); conf.set('Test.Gear', '1'); st.c++; for (let i = 0; i < 80 && !saw('GEARSTUB ready'); i++) await run(100); await fire('hud:aside'); await fire('chatwindow'); await fire('inspect'); await fire('aim'); await put(600, 3);
  await fire('inspect:ask:21', 1300); check('inspect: open', st.m === 30); const top = async () => +await ui('screens.30.view.body.scroll'); { const a = await top(); await wheel([700, 400], -2); check('inspect: the wheel reads on', await top() > a); }
  await click(await at('screens.30.view.cells.5.mc')); check('inspect: a place on the body', await ui('screens.30.sel') === '5'); await click(await at('screens.30.view.rows.4.mc.hot')); await run(400); check('inspect: a piece of clothing', await ui('screens.30.sel') === '14' && st.m === 30); check('inspect: a frame', (await see()).over.startsWith('spotl14')); await shot('940-inspect');
  await click(await at('screens.30.view.rows.4.mc.hot')); check('inspect: a second click does nothing, as Cross', st.m === 30); await click(await button('Circle')); await run(300); check('inspect: closed', st.m === 0);
};
