// A quest is finished and handed in while many things come at once: how much our UI makes in one frame (docs/client/uicode.md, "A quest handed in"). The client does its own work for it in the same frame
import fs from 'node:fs';
export default async ({ conf, st, run, check, js, fire, shot, saw }) => {
  const names = fs.readdirSync('ui').filter(f => /^SwlPad\w*\.as$/.test(f)).map(f => f.slice(0, -3)).join(','), cost = w => js(`p.swlcost(${JSON.stringify(w)})`), now = w => js(`p.swlfire(${JSON.stringify(w)})`);
  const K = { fields: 'native.createTextField', clips: 'native.createEmptyMovieClip', quests: 'asks.GetAllActiveQuests', goals: 'asks.GetQuest', loot: 'SwlPadGains.draw', list: 'SwlPadTrack.draw' }; await cost('wrap:' + names); await cost('game'); await cost('peak:' + Object.values(K).join(','));
  const look = async (what, ms, work) => { await run(300); await cost('start'); await work(); await run(ms); const c = JSON.parse(await cost('stop')), o = {}; for (const [k, v] of Object.entries(K)) o[k] = { most: c['peak:' + v] || 0, all: c[v] || 0 }; console.log(`     ${what}, at most in a frame / in all: ${Object.entries(o).map(([k, v]) => `${k} ${v.most} / ${v.all}`).join(', ')}`); return o; };
  await fire('frames:start', 900); await fire('gains:ready', 300); conf.set('Quests.HandIn', '2'); st.c++; await run(9000);
  const two = await look('two reports from before', 6000, async () => {});
  const burst = await look('finished, with four things', 6000, async () => { await cost('quest:done'); for (let i = 0; i < 4; i++) await now(`gains:add:Reward ${i}:2:1`); }); await shot('994-burst');
  check('burst: the report was handed in', saw('ACCEPT 703')); check('burst: few new texts in a frame', Math.max(two.fields.most, burst.fields.most) <= 36 && burst.fields.all > 60); check('burst: each list is drawn once a frame', burst.loot.most <= 1 && burst.list.most <= 1);
  const tasks = await look('six steps of quests told at once', 1000, async () => { for (let i = 0; i < 6; i++) await cost('quest:say:SignalTaskAdded'); }); check('burst: few looks at all quests for many signals', tasks.quests.most <= 2);
  const same = await look('a setting that is not of the list', 800, async () => { conf.set('Cast.Y', '-300'); st.c++; }); check('burst: another setting makes nothing of the list anew', same.fields.all === 0);
  const other = await look('its own size', 800, async () => { conf.set('Quests.Size', '110'); st.c++; }); check('burst: its own does, all at once', other.fields.most > 60); await shot('995-size'); await cost('peak:0');
};
