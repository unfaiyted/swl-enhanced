// The real mouse for scenes, as the DLL tells it in state.xml (f). pointer(all of drive.mjs's tools) gives put, click, wheel, pull and names for what lies in the window that is open.
export default ({ st, logs, run, fire, screen }) => {
  let l = 5, r = 5, w = 5, c = [0, 0]; const last = s => logs.filter(x => x.startsWith(s)).pop() || '', U = (x, y) => [x / screen()[0] * 10000, y / screen()[1] * 10000].map(Math.round);
  const put = async (x, y, d = 0, ms = 160) => { st.f = U(x, y).join() + `,${d},${l},${r},${w},${c.join()}`; await run(ms); };
  const click = async (p, right) => { const [x, y] = p; if (!(x > 0 && y > 0)) throw new Error("nowhere: " + p); await put(x, y); c = U(x, y); right ? r++ : l++; await put(x, y, right ? 0 : 1); await put(x, y, 0, 400); };
  const twice = async p => { const [x, y] = p; await put(x, y); c = U(x, y); for (let i = 0; i < 2; i++) { l++; await put(x, y, 1, 60); } await put(x, y); }; // a double click
  const wheel = async ([x, y], d) => { await put(x, y); w += d; await put(x, y); }, pull = async ([ax, ay], [bx, by]) => { const a = [ax, ay], b = [bx, by]; await put(...a); c = U(ax, ay); l++; await put(...a, 1); for (let i = 1; i < 5; i++) await put(a[0] + (b[0] - a[0]) * i / 4, a[1] + (b[1] - a[1]) * i / 4, 1); await put(...b); };
  const see = async () => { await fire('windows?', 60); return JSON.parse(last('SPOTS ').slice(6)); }, ui = async path => { await fire('ui:' + path, 60); return last('UI ').slice(3); };
  const at = async path => { await fire('at:' + path, 60); return JSON.parse(last('AT ').slice(3)); }; // the middle of a clip of the UI, and its box
  const button = async (name, n = 0) => { const b = (await see()).buttons.filter(b => b[0] === name)[n]; if (!b) throw new Error('no button ' + name); return b[1]; };
  return { put, click, twice, wheel, pull, see, ui, at, button, last };
};
