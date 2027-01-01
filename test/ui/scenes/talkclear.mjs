// While somebody is talked to the quest list steps aside (HUD.TalkClear) and comes back however it ends; the hotbar stays.
export default async ({ st, conf, logs, press, run, shot, check, fire }) => {
  const ui = async p => { await fire('ui:' + p, 80); return logs.filter(l => l.startsWith('UI ')).pop().slice(3); };
  const both = async () => [await ui('bar._visible'), await ui('tracker.mc._visible')].join();
  const set = async v => { conf.set('HUD.TalkClear', v); st.c++; await run(1200); };
  await fire('near'); await run(1200); const before = await both(); check('talkclear: both are there before (' + before + ')', before === 'true,true');
  st.with = 'cross'; await set('0'); await fire('use', 900); check('talkclear: off, they stay', st.m === 10 && await both() === 'true,true'); st.m = 0; await run(700);
  await set('1'); check('talkclear: on, but nobody is talked to', await both() === 'true,true'); await fire('use', 900); check('talkclear: away in a talk', st.m === 10 && await both() === 'true,false'); await shot('89-talk-clear');
  st.c++; await run(1200); check('talkclear: still away after the settings were read again', await both() === 'true,false');
  await fire('ask:5:Join the group?', 600); check('talkclear: back for a question of the game', await both() === 'true,true'); await press('square'); await run(700); check('talkclear: away again in the talk', st.m === 10 && await both() === 'true,false');
  st.m = 0; await run(700); check('talkclear: back with Circle', await both() === 'true,true');
  await fire('use', 900); await fire('aim', 700); check('talkclear: back when the game closes it', st.m === 0 && await both() === 'true,true');
  await fire('use', 900); await set('0'); check('talkclear: switched off in a talk, back', await both() === 'true,true'); st.m = 0; await run(500);
};
