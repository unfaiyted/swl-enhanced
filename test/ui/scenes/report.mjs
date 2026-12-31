// "Report a problem" in the settings, with the controller and in the small UI: at once, or with the line begun for the player's own words. What makes the report is the DLL's, see test/reportgame.sh.
export default async ({ st, conf, logs, press, run, shot, check, fire, mouse, setting }) => {
  const last = s => logs.filter(l => l.startsWith(s)).pop() || '', count = s => logs.filter(l => l.startsWith(s)).length;
  // the small UI
  await fire('chatwindow', 60); await fire('mode:clear', 60); await fire('mode:pointer:1', 60); conf.set('Settings.Mode', '2'); st.c++; await run(3000); const n = count('command '); await fire('chat:99:%1', 900); check('report: there as well', count('command ') === n + 1 && /^command \d+ 99 ?$/.test(last('command ')));
  { const nums = async () => { await fire('mode:button', 60); return last('BUTTON ').split(' ').slice(1).map(Number); }; const [x, y, k] = await nums(); await mouse(x + 15 * k, y + 13 * k, 'click'); await run(300); const [a, b, c, mx, my] = await nums(); await shot('997-report-small'); const m = count('CHATINPUT '); await mouse(a + (mx + 60) * c, b + (my + 22 + 4 * 30) * c, 'click'); await run(300); check('report: in the list of the small button, with the line begun: ' + last('CHATINPUT '), count('CHATINPUT ') === m + 1 && /^CHATINPUT \/padreport $/.test(last('CHATINPUT '))); }
  await fire('chat:6:%1', 900); check('report: the list of commands names it', logs.some(l => /^CHAT \/padreport  report a problem/.test(l)) || !logs.some(l => /^CHAT \/padaddons/.test(l)));
  // the large one
  await fire('chat:9:%1', 900); await run(1500); await fire('mode:pointer:0', 60); const was = count('command '); await run(1500); st.m = 1; await run(500); await setting('@-7'); await run(300); await shot('995-report'); check('report: nothing by itself', count('command ') === was); await press('cross'); await run(300);
  check('report: Cross makes it, once', count('command ') === was + 1 && /^command \d+ 99 ?$/.test(last('command '))); await shot('996-report-made'); await press('down'); await press('cross'); await run(400);
  check('report: in your own words, the line is begun: ' + (last('type ') || last('CHATINPUT ')), /^type \d+ \/padreport $/.test(last('type ')) || /^CHATINPUT \/padreport $/.test(last('CHATINPUT '))); st.m = 0; await run(400);
  await fire('chat:99:the', 900); check('report: the command goes to the DLL', /^command \d+ 99 the$/.test(last('command ')));
};
