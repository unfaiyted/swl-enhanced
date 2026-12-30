// What the game opens (shop, trade, crafting, questions, loot, talking), over dark, bright and busy scenery, as in scene "ground".
import { judge } from './ground.mjs';
export default async t => {
  const { st, press, run, fire } = t, see = judge(t), shut = async () => { st.m = st.light = 0; await run(400); };
  await fire('hud'); await fire('chatwindow'); await fire('tips'); await run(500);
  await fire('walkto4:10'); for (const i of [3, 3, 5]) { st.i = i; st.u++; await run(400); } await run(500); if (!st.m) st.m = 12; await run(500); await see('target-menu', 4); await shut(); st.i = 4; st.u++; await run(300);
  await fire('person', 900); if (st.m !== 12) throw new Error('no menu for a player'); await see('person', 4); await shut();
  await fire('prompt:dead:on', 50); await fire('prompt:fallen:3', 1700); await see('fallen', 3); await fire('prompt:gone', 300); await fire('aim'); await fire('prompt:dead:off'); await shut();
  for (const [what, name] of [['ready', 'group-ready'], ['roles', 'roles'], ['pvp', 'pvp'], ['kick', 'vote'], ['reward:2', 'report']]) { await fire('prompt:' + what, 1200); await press('down'); await see(name, 1); await fire('prompt:gone', 200); await fire('aim'); await shut(); }
  await fire('loot:5', 1500); await see('loot', 3); await fire('loot:gone', 200); await shut();
  await fire('shop', 900); await see('shop'); await press('square'); await see('shop-menu'); await shut();
  await fire('trade', 1200); await see('trade'); await shut(); await fire('bank', 1200); await see('bank'); await shut(); await fire('craft', 1200); await see('craft'); await shut();
  await fire('near'); await fire('use', 1000); await see('talk', 2); await shut();
  await fire('world:keypad:metal', 1500); await see('keypad', 2); await shut();
};
