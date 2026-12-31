// After a long frame the engine runs several steps at once: ours leaves the later ones out, but never when a window is open, nor when the game's clock goes on.
export default async ({ st, logs, run, check, fire, press }) => {
  const m = async (n, ms, stands) => { await fire(`madeup:${n}:${ms}:${stands}`, 200); return logs.filter(l => l.startsWith('MADEUP ')).pop().slice(7); }; await fire('hud'); await run(1500);
  let r = await m(1, 0, 1); check(`madeup: a step of its own is done: ${r}`, r === '1 1'); r = await m(3, 4, 1); check(`madeup: of three at once only the first: ${r}`, r === '1 1'); r = await m(3, 4, 0); check(`madeup: with a clock that goes on, all: ${r}`, r === '3 3');
  r = await m(3, 20, 1); check(`madeup: steps as far apart as usual are all done, whatever the clock says: ${r}`, r === '3 3'); r = await m(6, 1, 1); check(`madeup: never more than two left out in a row: ${r}`, r === '2 2');
  st.m = 2; await run(700); r = await m(3, 4, 1); check(`madeup: with a window open, all: ${r}`, r === '3 3'); st.m = 0; await run(600); await press('right'); await run(300); check('madeup: goes on as before', (await m(1, 0, 1)) === '1 1');
};
