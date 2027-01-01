// A fight of 10 and of 40 people as it is, with the controller: cooldowns, energy, range, hits, 40 effects, other targets, a friend that is chosen, the map open and shut, and a boss that falls with 40 lines of loot. What it costs (docs/performance.md, "Our interface in a raid") and what must not come back. Ways to count: test/ui/raid.mjs
import { tools } from '../raid.mjs';
export default async ({ st, conf, logs, run, check, fire, js, shot }) => {
  const T = await tools({ st, js, run, fire }), { look, cost, now, made } = T, tell = async () => { await fire('raid:tell', 0); const [name, kind, state, hp, effects, rows] = logs.filter(l => l.startsWith('RAID ')).pop().slice(5).split('|'); return { name, kind, state, hp, effects: +effects, rows: +rows }; };
  const per = (o, k) => o == null ? 0 : o.n(k) / o.s, say = (w, c, t) => st.chat.push([++st.h, w, c, '', t]); let marks = 0, v = 1;
  st.marks = () => { marks++; return `<marks v="${String(v).padStart(5, '0')}" p="3030" ok="1">` + Array.from({ length: 80 }, (_, i) => `<m k="4" i="${i}" x="${100 + i * 37 % 800}" z="${100 + i * 61 % 800}" r="0" s="0" l="Somebody ${i}" t="" b="${i % 3 ? 'minimap_vendor.tga' : ''}" d=""/>`).join('') + '</marks>'; };
  st.mk = () => v; await fire('chatwindow'); await fire('map'); await fire('map:at:330:380'); await fire('frames:start', 900); await fire('gains:ready', 300); st.chat = []; st.h = 0; for (let i = 0; i < 30; i++) say('General', 'ChatgroupVicinity', `line ${i}`); st.w = 0; st.hear = true; await run(4500); await fire('raid:quick', 60);
  const raid = {};
  for (const people of [10, 40]) {
    await fire('raid:start:' + people + (T.timed ? ':plain' : ''), 1500); await fire('frames:aim:2', 100); await fire('raid:effects:40', 300); await cost('battle:1'); await run(1000);
    check(`raid: everybody of ${people} is in the list`, (await tell()).rows === people);
    await now('raid:go'); await run(1000); const o = raid[people] = {}; o.fight = await look(`fight of ${people}`, () => run(10000));
    await now('raid:friend:22'); await run(300); o.friend = await look(`fight of ${people}, a friend chosen`, () => run(4000)); await now('raid:friend:0');
    await now('raid:map:1'); await run(3000); marks = 0; o.map = await look(`fight of ${people}, small map open`, () => run(10000)); o.marks = marks; await now('map:walk:2:0'); o.walk = await look(`fight of ${people}, small map open, on the move`, () => run(5000)); await now('map:walk:0:0');
    o.doors = await look(`fight of ${people}, map open and shut 5 times`, async () => { for (let i = 0; i < 5; i++) { await now('raid:map:0'); await run(500); await now('raid:map:1'); await run(500); } }); await now('raid:map:0'); await run(500);
    o.fall = await look(`the boss of ${people} falls, 40 lines of loot`, async () => { for (let i = 0; i < 40; i++) { const k = i >> 1, who = k % 7 ? `Mate${21 + k % 9}` : 'You'; say(i % 2 ? 'Loot' : 'Combat', 'ChatgroupLootItems', `${who} received [Spoils ${people} ${k}]`); } for (let i = 0; i < 3; i++) await now(`gains:add:Spoils ${people} ${i * 7}:3:1`); await run(3000); });
    await now('raid:stop'); await run(500); const e = await tell(); check(`raid: after it the target is right: ${[e.name, e.kind, e.hp, e.effects]}`, /Matriarch|Wendigo/.test(e.name) && e.kind === '2' && e.effects === 40); await cost('battle:0'); await run(9000);
  }
  // what must not come back. With room, so a little more of something new does not fail here
  if (!T.timed && !process.env.BEFORE) for (const people of [10, 40]) { const o = raid[people], f = o.fight, k = n => per(f, n).toFixed(1); check(`raid of ${people}, a second: name and rank of the target ${k('SwlPadFrames.title')}, tokens ${k('g:Spell.IsTokenState')}, new bags ${k('g:new Inventory')}`, per(f, 'SwlPadFrames.title') <= 5 && per(f, 'g:Spell.IsTokenState') <= 10 && per(f, 'g:new Inventory') === 0);
    /* making the list of people, drawing it and the look into the bags never share a step; two of them together are 310 and more */ const most = Object.entries(o).filter(([, x]) => x?.most).map(([n, x]) => [n, x.most.game]); check(`raid of ${people}, the largest step: ${most.map(x => x.join(' ')).join(', ')} questions, with the loot of a boss ${o.fall.most.ours} calls of ours`, o.fall.most.ours < 3000 && most.every(x => x[1] < 290)); if (made) check(`raid of ${people}: no functions are made: ${Object.entries(raid[people]).filter(([, x]) => x && x.functions).map(([n, x]) => n + ' ' + x.functions)}`, ['fight', 'friend', 'walk'].every(n => o[n].functions === 0)); }
  console.log(`     marks.xml read ${raid[10].marks} times in 10 s`);
  return { ...T, raid, per, tell };
};
