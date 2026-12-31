// "/perf record" with the game's own controls: the small interface tells Perf the same, see record.mjs
export default async ({ st, conf, logs, run, check, fire }) => {
  const lines = (k, from = 0) => logs.slice(from).filter(l => new RegExp(`^meter \\d+ ${k}( |$)`).test(l)).map(l => l.replace(/^meter \d+ \w+ ?/, '')), num = l => l.split('|')[0].trim().split(' ').map(Number);
  await fire('chatwindow', 60); await fire('mode:clear', 60); await fire('mode:pointer:1', 60); conf.set('Settings.Mode', '2'); st.o = 100; st.say = []; st.c++; await run(3000); await fire('mode:tell', 60); check('recordsmall: only the small interface is there', (logs.filter(l => l.startsWith('LEFT ')).pop() || '').includes('swlpadsmall'));
  const order = async s => { st.o++; st.say.push([st.o, '[meter] ' + s]); await run(700); }; let from = logs.length; await order('on'); await run(8000); const S = lines('s', from), n = lines('n', from);
  check(`recordsmall: begins, with the names of its parts (${n.length})`, lines('b', from).length === 1 && ['the small button', 'the step itself', 'state.xml, asking'].every(x => n.some(l => l.endsWith(' ' + x)))); check(`recordsmall: a line each second (${S.length} in 8), and all steps in it (${S.slice(-1)})`, S.length >= 6 && num(S.slice(-1)[0] || '')[1] > 20 && S.every(l => num(l).length === 13));
  check('recordsmall: nothing of it in the chat', !logs.some(l => l.startsWith('CHAT ') && l.includes('meter'))); await order('off'); from = logs.length; await run(2500); check('recordsmall: ends', !lines('s', from).length);
};
