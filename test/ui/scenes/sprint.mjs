// The addon "sprint" with the controller: when it asks the game for the sprint, when not, and that it asks once. And its slot and those to follow: lit while on, a short rest after a press.
// The stand-in for the game's function switches the sprint on and off like the real one, so one request too many would end the sprint.
export default async ({ st, conf, logs, run, shot, check, saw, fire }) => {
  const last = s => logs.filter(l => l.startsWith(s)).pop() || '', asked = () => logs.filter(l => l === 'MOUNT undefined').length, walk = async (v, ms) => { await fire(`map:walk:${v}:0`, 50); await run(ms); }, stand = () => walk(0, 900);
  const use = async i => { st.i = i; st.u++; await run(400); }, off = () => fire('pets:off', 400); let n;
  await fire('hud'); await fire('chatwindow'); await fire('pets'); await fire('pets:off'); conf.set('Addons.sprint', '0'); conf.set('Addon.sprint.After', '2'); st.m = 0; st.c++; await run(1500);

  await walk(5, 6000); check('sprint: off, nothing is asked', asked() === 0); await stand(); conf.set('Addons.sprint', '1'); st.c++; await run(1500); await run(4000); check('sprint: on, but you stand: nothing', asked() === 0);
  await walk(5, 1300); check('sprint: not after a few steps', asked() === 0); await walk(5, 2000); check('sprint: once you have run for a moment', asked() === 1); await walk(5, 12000); check('sprint: once, and it stays on', asked() === 1 && saw('sprint: on'));

  n = asked(); await off(); await walk(5, 8000); check('sprint: ended by hand, it is left alone', asked() === n && saw('sprint: ended, not by us')); await stand(); await walk(5, 3500); check('sprint: until you have stood still', asked() === n + 1);
  await off(); await walk(5, 3000); n = asked(); await use(43); await walk(5, 1500); check('sprint: or have pressed its slot', asked() === n + 1); await run(600);

  await fire('fight:1'); await off(); await run(2000); n = asked(); await walk(5, 5000); check('sprint: not in a fight', asked() === n); await fire('fight:0'); await walk(5, 4000); check('sprint: nor right after it', asked() === n); await walk(5, 4500); check('sprint: a fight has ended it, not you', asked() === n + 1);

  await stand(); await fire('pets:off', 600); await stand(); n = asked(); await fire('cast:0:Test:5'); await walk(5, 5000); check('sprint: not during a cast', asked() === n); await fire('cast:0:end'); await walk(5, 3000); check('sprint: but after it', asked() === n + 1);

  // the game says no: it answers nothing. Pauses of 10 and then 30 seconds
  await stand(); await fire('pets:off', 600); await stand(); await fire('pets:deny'); n = asked(); await walk(5, 3000); check('sprint: asks once', asked() === n + 1); await walk(5, 10000); check('sprint: refused, it waits: ' + last('sprint: refused'), asked() === n + 1 && last('sprint: refused 1 ').includes('10 s')); await walk(5, 8000); check('sprint: then once more', asked() === n + 2); await walk(5, 20000); check('sprint: and waits longer', asked() === n + 2 && last('sprint: refused 2 ').includes('30 s'));
  await stand(); await walk(5, 2600); check('sprint: standing still does not shorten the pause', asked() === n + 2); await fire('pets:allow'); await walk(5, 12000); check('sprint: after it all is well again', asked() === n + 3 && last('sprint: ') === 'sprint: on');

  // as short as somebody may want it
  await stand(); await fire('pets:off', 600); await stand(); conf.set('Addon.sprint.After', '0.5'); st.c++; await run(1200); n = asked(); await fire('map:walk:5:0', 300); check('sprint: half a second is not over after 0.3', asked() === n); await run(450); check('sprint: but soon after', asked() === n + 1); const took = Number((last('sprint: asked the game').match(/after ([\d.]+) s/) || [])[1]); check('sprint: no later than it has to: ' + took, took >= .5 && took <= .75); await stand(); conf.set('Addon.sprint.After', '2'); st.c++; await run(1200);

  // walking is not running, also if the places come unevenly; without the setting it is two seconds
  { await fire('pets:off', 600); await stand(); conf.delete('Addon.sprint.After'); st.c++; await run(1200); n = asked(); await walk(1.6, 6000); check('sprint: walking does not start it', asked() === n); await walk(5, 1300); check('sprint: nor does it count as running', asked() === n); await walk(5, 900); check('sprint: two seconds if nothing is set', asked() === n + 1); await stand(); await fire('pets:off', 600); await stand(); conf.set('Addon.sprint.After', '2'); st.c++; await run(1200); }

  // another place, a window of ours
  await stand(); await fire('pets:off', 600); await stand(); n = asked(); await walk(5, 1200); await fire('map:at:900:900'); await walk(5, 1000); /* 1.6 s after the jump, as no wait is shorter than nine steps: clearly less than the two seconds, and without the jump they were long over */ check('sprint: after a jump to another place you have to run anew', asked() === n); await walk(5, 1500); check('sprint: and then it starts', asked() === n + 1);

  // the slots
  const was = ['HoldLT.DpadLeft', 'HoldLT.DpadRight'].map(k => [k, conf.get(k)]), ui = async f => { await fire('ui:slots.' + f, 60); return last('UI ').slice(3); }; conf.set('HoldLT.DpadLeft', 'CMDSPRINT'); conf.set('HoldLT.DpadRight', 'CMDFOLLOW'); st.c++; await run(1200);
  check('slot: lit while it is on', await ui('3.lamp') === 'true' && await ui('1.lamp') !== 'true'); await shot('410-sprint-slot'); conf.set('Addons.sprint', '0'); await use(44); check('slot: off, the light is out at once, and it rests', await ui('3.lamp') !== 'true' && +await ui('3.time.text') > 0 && saw('NOTE Sprint by itself: off')); await shot('411-sprint-off');
  await stand(); await fire('pets:off', 600); n = asked(); await walk(5, 5000); check('slot: off is off', asked() === n); await stand(); check('slot: and rests no longer', await ui('3.time.text') === ''); conf.set('Addons.sprint', '1'); await use(43); check('slot: on again', await ui('3.lamp') === 'true' && saw('NOTE Sprint by itself: on'));
  conf.set('Addons.follow', '0'); st.c++; await run(900); await use(45); check('follow: the addon is off, it says so', !saw('CHATINPUT /follow') && saw('follow: no, switch on')); conf.set('Addons.follow', '1'); st.c++; st.say = []; st.o = 100; await run(1500); await fire('party:group:21:77:22', 1300);
  await fire('party:set:21:far=14'); await fire('party:set:22:far=6'); await fire('party:focus:0', 200); await use(45); await run(1000); check('follow: nobody chosen, the nearest of the group: ' + last('TARGET'), last('TARGET') === 'TARGET 22' && last('CHATINPUT /follow') !== ''); st.say = [[++st.o, '[follow] 1 50000 22']]; await run(900); check('follow: lit while you follow', await ui('1.lamp') === 'true'); await shot('412-follow-slot');
  n = logs.filter(l => l === 'CHATINPUT /follow').length; await use(46); st.say = [[++st.o, '[follow] 0 ']]; await run(900); check('follow: ended, the light is out and nothing is asked', await ui('1.lamp') !== 'true' && logs.filter(l => l === 'CHATINPUT /follow').length === n);
  await fire('pets:off'); await fire('map:walk:0:0'); for (const [k, v] of was) conf.set(k, v); conf.set('Addons.sprint', '0'); conf.set('Addons.follow', '0'); st.c++; await run(900);
};
