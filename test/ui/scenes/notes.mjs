// The game's small signs as a stop of the touchpad: messages, claims, queues, mail
export default async ({ st, conf, logs, press, run, shot, check, saw, fire }) => {
  const last = s => logs.filter(l => l.startsWith(s)).pop() || '', count = s => logs.filter(l => l.startsWith(s)).length, enter = async () => { st.m = 0; await run(300); st.m = 5; await run(450); await press('touch'); await run(500); }; await run(500); await fire('hud'); await fire('chatwindow');
  await enter(); check('notes: no stop without a sign', !/ 76$/.test(last('now '))); await fire('post:come:8001', 1200); await fire('post:come:8002', 1200); await fire('post:envelope'); await fire('post:signs', 300);
  await enter(); check('notes: the touchpad stops there after the quest list', / 76$/.test(last('now '))); await shot('995-notes-message'); await press('cross'); await run(500); check('notes: Cross reads the message, once', count('MESSAGE') === 1);
  await enter(); await press('up', 'up'); await run(200); await shot('996-notes-claim'); await press('cross'); await run(500); check('notes: Cross clicks the sign itself', count('SIGN claim true') === 1);
  await enter(); await press('up', 'up'); await run(200); await shot('997-notes-queue'); await press('cross'); await run(500); check('notes: a queue opens the group finder', / 27$/.test(last('now ')));
  await enter(); await press('down'); await run(200); await shot('998-notes-mail'); await press('cross'); await run(500); check('notes: mail opens the mail', last('notes: opens') === 'notes: opens mail' && saw('press') && logs.some(l => /^press .*\bH$/.test(l)));
  await enter(); await press('touch'); await run(400); check('notes: the touchpad goes on', !/ 76$/.test(last('now '))); await enter(); await fire('post:nosigns', 900); check('notes: left by itself when the last sign is gone', /NONE$/.test(last('press ')) ); await enter(); check('notes: and no stop any more', !/ 76$/.test(last('now ')));
};
