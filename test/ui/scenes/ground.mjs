// Every part of the HUD over dark, bright and busy scenery: can each text be read? light() in drive.mjs measures it. Pictures: ground-<part>-bright and -busy. The windows are in ground2.
// What may be weak: the half of the hotbar whose trigger is not the one held (faded on purpose, setting "Opacity of the other side"), and the letter that stands behind the portrait of an agent.
const MAY = [t => t.p.startsWith('/bar/half') && t.alpha < 55, t => /^\/agents\/.*face\/t$/.test(t.p)];
export const judge = ({ light, check }) => async (name, least = 1, ...more) => { const skip = [...MAY, ...more]; const r = await light('ground-' + name, { keep: ['bright', 'busy'], skip }); const w = r.bad.sort((a, b) => a.ratio / a.need - b.ratio / b.need);
  check(`readable: ${name}, ${r.seen} texts, worst like ${r.low}` + w.slice(0, 6).map(e => `\n     ${e.ratio} of ${e.need}, ${e.on}: ${e.p} #${e.col} at ${e.alpha}% on #${e.ground} at ${e.at}, size ${e.size}, "${e.text.slice(0, 30)}"`).join('') + (w.length > 6 ? `\n     and ${w.length - 6} more` : ''), !w.length && r.seen >= least); };
export default async t => {
  const { st, conf, press, run, fire } = t, see = judge(t), open = async (m, ms = 500) => { st.m = m; await run(ms); }, set = async (k, v) => { conf.set(k, v); st.c++; await run(1200); };
  await fire('hud'); await fire('chatwindow'); st.w = 1; st.chat = []; const W = [['General', 'ChatgroupVicinity', 'Ann'], ['General', 'ChatgroupTeam', 'Bob'], ['General', 'ChatgroupCabal', 'Cleo'], ['General', 'System', ''], ['General', 'ChatgroupRegion', 'Dan'], ['Combat', 'ChatgroupCombat', '']]; for (let i = 1; i <= 24; i++) st.chat.push([i, ...W[i % 6], `line ${i} and a few more words that make it wrap at the edge`]); st.h = 24;
  conf.set('Party.Y', '40'); st.c++; await run(1500); await see('rest', 10); st.t = 2; await run(700); await see('r2', 10, t => t.p === '/tracker/body/words/q6' /* on this narrow screen the held side grows into its first letter */); st.t = 1; await run(700); await see('l2', 10); st.t = 0; await run(400);
  await fire('frames:start', 900); await fire('frames:set:77:hp=7500:barrier=2500:aegis=40'); for (const b of ['77:101:0:0:95:77', '77:102:1:3:9:1', '77:103:0:0:0:77', '1:201:1:2:12:5', '1:202:1:0:30:77']) await fire('frames:buff:' + b, 60); await fire('frames:aim:1', 400); await see('health-target', 12);
  await fire('frames:quietly:2', 700); await fire('frames:set:2:pink=500:blue=1000:red=1000:band=60:size=3:lock=33', 400); await see('boss', 12); await fire('frames:aim:0', 400);
  await fire('party:group:21:77:22:23:24', 1300); await fire('party:set:21:hp=1500:far=62:tank=80'); await fire('party:set:22:dead=1:heal=90:hp=0'); await fire('party:set:23:here=0'); await run(1300); await see('party', 14);
  await fire('cast:77:Healing burst:0', 100); await fire('progress:0.5', 100); await see('cast', 10); await fire('cast:77:end', 200);
  await open(15); await see('chat-open', 10); await open(0); await open(5, 700); await press('down'); await see('quests-selected', 10); await open(0);
  conf.set('Quests.TestEvent', '1 progress'); st.c++; await run(800); conf.set('Quests.TestEvent', '2 done'); st.c++; await run(3500); await see('quest-news', 10);
  await fire('map', 300); await open(18, 900); await see('map', 5); await open(0, 700); await see('map-behind', 5);
};
