// What keeps our interface cheap in a fight, each thing by itself, and that nothing looks different or comes later for it. The map: lessmap.mjs. The fight as a whole: raid.mjs
import { tools } from '../raid.mjs';
export default async ({ st, conf, logs, run, check, fire, js, shot, press }) => {
  const last = s => logs.filter(l => l.startsWith(s)).pop() || '', T = await tools({ st, js, run, fire }), { cost, now } = T, counted = async work => { await cost('start'); await work(); const c = JSON.parse(await cost('stop')); return k => c[k] || 0; };
  const tell = async () => { await fire('raid:tell', 0); const [name, kind, state, hp, effects, rows] = last('RAID ').slice(5).split('|'); return { name, hp, effects: +effects, rows: +rows }; }, gains = async () => { await fire('gains:tell', 60); return last('GAINS ').slice(6); };
  await fire('chatwindow'); await fire('map'); await fire('frames:start', 900); await fire('gains:ready', 300); await fire('raid:quick', 60); st.chat = [[1, 'General', 'ChatgroupVicinity', '', 'hello']]; st.h = 1; st.w = 0; await run(3000); await fire('raid:start:40', 1500);

  // 40 lines of loot in one step
  let c = await counted(async () => { for (let i = 0; i < 40; i++) st.chat.push([++st.h, 'Loot', 'ChatgroupLootItems', '', `${i === 39 ? 'You' : 'Mate' + (21 + i)} received [Spoils ${i}]`]); await run(800); });
  check(`loot of a raid: the client is asked for the group once a second, not for each line: ${c('SwlPadParty.order')}`, c('SwlPadGains.word') === 40 && c('SwlPadParty.order') <= 2); await run(2500); let g = await gains(); check(`loot of a raid: only yours is listed: ${g}`, /Spoils 39/.test(g) && !/Spoils (\d|[12]\d|3[0-8])\b/.test(g));
  c = await counted(() => run(5000)); check(`party: in a raid the rows are compared once a second: ${c('SwlPadParty.key')}`, c('SwlPadParty.key') <= 240 && (await tell()).rows === 40);

  c = await counted(async () => { conf.set('Map.Zoom', '140'); st.c++; await run(1200); }); check(`party: a setting that is not its own makes no row anew: ${c('SwlPadParty.make')}`, c('SwlPadParty.make') === 0 && c('SwlPadParty.apply') > 0); c = await counted(async () => { conf.set('Party.Back', '30'); st.c++; await run(1200); }); check(`party: its ground does: ${c('SwlPadParty.make')}`, c('SwlPadParty.make') === 40); conf.delete('Party.Back'); st.c++; await run(1200);

  // hits and effects of a target
  await fire('frames:aim:2', 100); await fire('raid:effects:40', 300); await run(1000); const first = (await tell()).name; c = await counted(async () => { for (let i = 0; i < 60; i++) { await now(`frames:set:2:hp=${9000 - i * 30}`); await run(1000 / 30); } });
  /* 540 steps */ check(`target: with 60 hits its name is asked for ${c('SwlPadFrames.title')} times, its health ${c('SwlPadFrames.read')}`, c('SwlPadFrames.title') <= 40 && c('SwlPadFrames.read') > 90); check('target: the last hit is shown', (await tell()).hp === '7,230');
  c = await counted(async () => { for (let i = 0; i < 10; i++) { await now(`raid:effects:${5 + i}`); await run(100); } }); check(`effects: known ones are not asked about again: ${c('g:Spell.IsTokenState')}`, c('SwlPadFrames.gather') > 5 && c('g:Spell.IsTokenState') === 0 && (await tell()).effects === 40);
  await fire('frames:aim:1', 0); let n = 0; for (; n < 12 && (await tell()).name === first; n++) await run(34); check(`target: another one has its name at once: ${(await tell()).name}, after ${n} steps`, n <= 7 && (await tell()).name !== first && (await tell()).name !== '');
  st.m = 13; await run(600); await fire('frames:aim:0', 400); check(`target: an example while the HUD is arranged: ${(await tell()).name}`, (await tell()).name === 'Your target'); await fire('frames:aim:2', 400); check('target: then the real one', (await tell()).name === first); st.m = 0; await run(400); check('target: and after it', (await tell()).name === first);

  // quick items, bags
  c = await counted(async () => { for (let i = 0; i < 30; i++) { await now('raid:cool'); await run(100); } }); check(`quick items: no new bag is made: ${c('g:new Inventory')}`, c('g:new Inventory') === 0);
  await run(9000); await fire('gains:silent:Silver Ring', 2200); check('gains: without a signal it is found', /Silver Ring/.test(await gains())); await run(12000); await cost('battle:1'); await now('raid:wear'); await run(6000); check(`gains: putting something on is none, also in a fight and without a signal: ${await gains()}`, !/Silver Ring/.test(await gains()));
  await cost('battle:0'); await fire('gains:add:Old Hat:2:1', 1000); await run(12000); await cost('battle:1'); await run(4500); await now('gains:away'); await run(4200); await now('gains:back'); await run(2500); check(`gains: gone and back is none: ${await gains()}`, !/Old Hat/.test(await gains())); await fire('gains:silent:Brass Key', 4300); check('gains: in a fight without a signal within four seconds', /Brass Key/.test(await gains())); await cost('battle:0');

  await fire('raid:pocketed', 60); check(`quick items look into the bags we listen to: ${last('POCKETS ')}`, last('POCKETS ') === 'POCKETS true,true,true');
};
