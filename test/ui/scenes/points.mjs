// The next ability point and the next skill point as two lines under the experience line (Xp.Points=2): how far, when one is earned, at the highest level, with nothing left to earn, switched off, and that nobody asks the game while nothing changes.
export default async ({ st, conf, logs, run, shot, check, fire, scenery, size, setting }) => {
  let n = 0; const tell = async () => { await fire('frames:tell:p' + ++n, 150); const l = logs.filter(x => x.startsWith(`FRAMES p${n} `)).pop() || ''; return { xp: (l.match(/xp=(\S*)/) || [])[1], two: (l.match(/points=(\S*)/) || [])[1], looks: +(l.match(/looks=(\d+)/) || [])[1] }; };
  const f = (s, ms = 200) => fire('frames:' + s, ms), set = async (k, v) => { conf.set(k, v); st.c++; await run(1200); }, is = (name, r, xp, two) => check(`points: ${name} (${r.xp} ${r.two})`, r.xp === xp && r.two === two); const near = { x: 280, y: 600, width: 640, height: 150 }; let r;
  await fire('hud'); await fire('chatwindow'); await f('start', 900); await set('Xp.Points', '2'); r = await tell(); is('both below the level', r, '38', '75,25'); await shot('220-points', near);
  await scenery('linear-gradient(#f4f6f8,#d9dfd6)'); await run(200); await shot('221-points-bright', near); await scenery();
  // only when something of it changes
  const before = r.looks; await run(4000); r = await tell(); check(`points: nobody asks while nothing changes (${r.looks - before})`, r.looks === before); for (let i = 0; i < 20; i++) await f(`set:77:hp=${8000 - i * 50}`, 20); r = await tell(); check(`points: nor while only your health does (${r.looks - before})`, r.looks === before);
  await f('points:100:1400'); r = await tell(); is('more experience', r, '38', '90,30'); check(`points: asked once for it (${r.looks - before})`, r.looks === before + 1);
  await f('points:1000:400'); r = await tell(); is('an ability point earned, the next begins', r, '38', '0,80');
  // the client says something else about what one takes, or nothing: known from the first point that is earned
  await f('points:50:400:0:0'); r = await tell(); is('without what one takes', r, '38', '95,73'); await f('points:5000:300:300:0'); await f('points:2500:300'); r = await tell(); is('more missing than one is said to take', r, '38', '50,80');
  // nothing left to earn, and the highest level
  await f('points:0:500:1000:2000'); r = await tell(); is('no ability point left', r, '38', 'none,75'); await shot('222-points-one', near); await f('points:0:0'); r = await tell(); is('none of either', r, '38', 'none,none');
  await f('points:250:1500:1000:2000'); await f('set:77:next=0'); r = await tell(); check(`points: at the highest level they take the place of the line (${r.xp} ${r.two})`, r.xp === 'none' && !r.two.includes('none')); await shot('223-points-highest', near); await f('points:0:0'); r = await tell(); is('highest level and everything earned: a full line', r, '100', 'none,none'); await shot('224-points-all', near);
  // switched off: as it was before
  await f('points:250:1500'); await set('Xp.Points', '0'); r = await tell(); is('switched off, at the highest level the way to the next ability point', r, '75', 'none,none'); await f('set:77:next=9000'); r = await tell(); is('switched off, below it', r, '38', 'none,none'); await set('Xp.Points', '2'); await set('Xp.Show', '0'); r = await tell(); is('they go with the line', r, 'none', 'none,none'); await set('Xp.Show', '1'); r = await tell(); check('points: and come back with it', r.xp === '38' && !r.two.includes('none'));
  await f('zone', 600); r = await tell(); check(`points: another zone, a new character (${r.xp} ${r.two})`, r.xp === '38' && !r.two.includes('none'));
  for (const [w, h] of [[1920, 1080], [3440, 1440]]) { await size(w, h); await shot('225-points-' + w); } await size(1200, 750); st.m = 1; await run(400); await setting('Xp.Points'); await run(300); await shot('226-points-setting'); st.m = 0; await run(300);
};
