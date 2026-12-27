// Stepping through the enemies on the screen, left to right.
export default async ({ st, logs, run, check, saw }) => {
  const step = async d => { st.i = d < 0 ? 2 : 3; st.u++; await run(300); return logs.filter(l => l.startsWith('TARGET ')).pop(); };
  await run(500); check('target: nothing chosen by itself', !saw('TARGET ')); check('target: starts with the one ahead', await step(1) === 'TARGET 1'); check('target: asked for the names already there', saw('REFRESH'));
  check('target: right', await step(1) === 'TARGET 3'); check('target: right goes round, past friend, dead, hidden and far', await step(1) === 'TARGET 2'); check('target: left goes round', await step(-1) === 'TARGET 3'); check('target: left', await step(-1) === 'TARGET 1');
  await run(2500); check('target: reports whether it stuck', saw('a second later it is Foe1, kept')); const n = logs.filter(l => l.startsWith('TARGET ')).length; await run(1000); check('target: one press, one step', n === 5 && logs.filter(l => l.startsWith('TARGET ')).length === n);
};
