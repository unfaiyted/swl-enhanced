// Keys in the words of a quest become buttons
export default async ({ st, conf, logs, press, run, shot, check }) => {
  await run(600); st.m = 5; await run(350); await press('down', 'down', 'down', 'down', 'cross'); await run(300);
  { const ev = async (v, ms) => { conf.set('Quests.TestEvent', v); st.c++; await run(ms); }; await ev('90 keys', 2600); await shot('22b-quest-key'); const g = () => logs.filter(l => l.startsWith('GOAL')).slice(-6).join('\n'); check('quest text: the button instead of the key', /GOALTEXT Press Options: Abilities to open your skill window/.test(g()) && /GOALPLAIN Press Options > Abilities to open/.test(g()));
    await ev('94 craftkey', 2600); await shot('22d-quest-key-craft'); check('quest text: the key for crafting too', /GOALTEXT Press Options: Crafting to open the Upgrade window/.test(g())); await ev('95 keys', 2600);
    await press('triangle'); await run(300); await shot('22c-quest-key-journal'); st.m = 0; await run(400);
    conf.set('Settings.ButtonHints', '0'); await ev('91 keys', 2600); check('quest text: the game\'s own without button hints', /GOALTEXT Press \(N\)/.test(g())); conf.set('Settings.ButtonHints', '1'); await ev('92 part', 2600); check('quest text: a number in brackets is no key', /GOALTEXT Read the diary, part \(I\)/.test(g())); await ev('93 nokeys', 1200); }
};
