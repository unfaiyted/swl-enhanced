// Every window, menu and question over dark, bright and busy scenery, as in scene "ground".
import { judge } from './ground.mjs';
export default async t => {
  const { st, conf, press, run, fire, entry, addons } = t, see = judge(t), shut = async () => { st.m = st.light = 0; await run(300); }, open = async (m, name, least = 6, before) => { if (before) await fire(before); st.m = m; await run(900); await see(name, least); };
  await fire('hud'); await fire('chatwindow'); await fire('tips'); await run(500);
  await addons(); await open(32, 'addons'); await press('cross'); await run(600); await see('addon-page', 6); await press('down'); await see('addon-card'); await shut(); await open(1, 'settings'); await press('square'); await see('settings-choice'); await shut(); await open(2, 'bags'); await shut(); await open(3, 'menu'); await shut(); await open(4, 'quest-window'); await press('square'); await see('quest-actions', 6, t => t.p === '/quests/bodytext' /* half under the menu */); await shut();
  conf.set('Test.Gear', '1'); st.c++; await run(900); await open(7, 'gear'); await shut(); await open(8, 'skills'); await press('cross'); await see('skill-slot'); await shut(); await open(14, 'typing'); await shut(); st.m = 13; await run(900); await see('layout', 4, t => t.p.startsWith('/cast/gains/') /* half under the party here: the places are the usual ones, but the stand-ins are more than fit */); await shut();
  await open(6, 'travel', 6, 'travel:live'); await press('down'); await see('travel-choice'); await shut(); await open(19, 'agents', 6, 'agents:some'); await shut(); await open(20, 'lore', 6, 'lore:some'); await shut(); await open(22, 'mounts', 6, 'pets'); await shut(); await fire('daily:some'); await open(23, 'daily', 6, 'daily:login:two'); await shut(); await open(25, 'cabal', 6, 'cabal:member'); await shut();
  await fire('group:init'); await open(27, 'group', 6, 'group:finder'); await shut(); await open(29, 'wardrobe', 6, 'wardrobe:some'); await shut();
};
