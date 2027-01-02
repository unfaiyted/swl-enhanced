# What waits for a trial in the game

Everything here is built and tested outside the game. What has a number from the game stands under the next heading; the rest waits. The order is by what it may bring. One thing at a time: a switch that is on with others tells nothing about itself.

## 0. One whole dungeon

One word before, one after, nothing in between. The same with the controller, with our hotbars and with the game's own look.

1. The addon Perf has to be on. `Record` and `Watch` may stay off; the recording brings what it needs. If you can, close what works in the background first (builds, videos): the report says how busy other programs were, but it cannot take that out again.
2. Before you go in, type `/perf record`. The chat says "Perf: recording ...", and a small red dot stands at the top left.
3. Play. Loading screens, cutscenes, death, `/reloadui`: it goes on. Even if the game crashes, all but the last second is there. Typing it twice does no harm. `/perf ab`, `try` and `shaders` have to wait until it is over.
4. If the game stops for a moment: `/perf mark <word>` or "Mark this moment" on a slot, within 20 seconds. Outside a recording it keeps those seconds by itself.
5. At the end type `/perf record stop`. Five lines come in the chat, and the last one says where the report lies. If you forget it, it ends after two hours, or a few seconds after you have left for the character list.
6. For us: the folder `swlpad/addons/perf/recordings/<date and time>`. `tools/recording <that folder> --exe <the game's exe>` makes the long report of it, `tools/recording <one> <other>` compares two.

What to look at first: how many processors other programs took, then the hitches by cause, then the share of our interface in fights. See [performance.md](performance.md#a-whole-run-perf-record).

The short names (`lists`) stand at the bottom of the card of each setting; its first line is the name you see in the list.

Before each block: no tests and no updates running, other programs quiet. `/perf` before anything is changed, because each change sets the counters back to 0.

## Measured on 2026-12-30

Until 09:38 that day the computer was short of memory (left-over helpers of our own tests had filled the swap), so single long frames from before may have come from that and not from the game.

A new number goes onto the card of its switch (`Measured` in `addons/perf/cards.ini`) in the same commit: that is where players read it.

| Switch | In the game | So |
|---|---|---|
| `ready` | 21,619 shaders in 76.7 s at the login. After that 1 shader held up the drawing in The Carpathian Fangs (19 ms), 2 in The Savage Coast, none in Kingsmouth Town and The Shadowy Forest | works; about 11,000 of 66,300 were still open |
| `lists` | longest frame of the lists 11.5 ms instead of an estimated 91, and 24 instead of 106 | stays on |
| `symbols` | 110 MB given back, but the game froze at the first change of character, 5 of 5; without it 5 of 5 were good, and so were two changes with everything else on but `stacks` and `jobstacks` | taken out on 2026-12-30 |
| `lumps` | put off 2,338 of 2,407 changes in 15 frames in Kingsmouth Town, nothing elsewhere | on for everybody; comparison with and without still open |
| `copies` | 0.07 ms a frame in Agartha, 0.05 elsewhere | stays on |
| `held`, `odds` | 0.05 and 0.02 ms; about 0.04 ms, reckoned | stay on |
| `news` | "nobody told: 0" in 57,559 frames | `told` may be tried |
| `gather` | large pages from 60 to 188 MB | frames not measured yet |
| even camera | uneven share of the turning 19 to 43% with it, 55 to 153% without | on by default |
| `onesweep` | teleports inside Kingsmouth Town: closing the windows 40, 40 and 42 ms instead of 97, 110 and 174; the long frame 533, 451 and 399 ms instead of 525, 484 and 583 | stays on |
| `splash` | the frame of the picture 50 to 60 ms longer, see [loading.md](client/loading.md) | repaired, try again |
| `outside` | the drawing lock free for 222 ms more over four teleports and one change of zone | stays on |
| `pointer`, repaired | 0.27 ms of the main thread for each frame | stays on |
| `steps`, `stacks`, `told` | 201 of 201 pieces came as large pages; 84 MB of addresses back; 0.03 ms a frame, nobody missed in 1,430 checks | stay on, also `stacks` under Linux. Its session with two changes of character is still owed, see part 4 |
| `points` | never reached: the files already hold what it would make | taken out |

## 1. What the longest frames are made of (first, it decides what is built next)

1. `watch` on. Go to one or two zones not seen since the start of the game, at least 3 minutes in each, and leave them in the usual way.
2. `/perf`, then `watch` off.

## 2. The big list of shaders

1. `ready` on, then start the game anew and wait at the login until the line about shaders is through (reckoned: half a minute for the most important ones with 24 threads, 2 minutes for all).
2. Go to a zone never visited with the addon: Carpathian Fangs or The Shadowy Forest. Only the first visit counts.
3. `/perf` and `/perf shaders`. Good is: 0 or nearly 0 shaders held up the drawing.

## 3. The camera with the right stick

The new setting in the camera section, once off and once on, turning evenly at the same spot. It is a matter of feeling; the speed must be the same both ways.

## 4. Against stutter

| Switch | How | Good is |
|---|---|---|
| `lists` | on, one change of zone, `/perf` | its line shows time saved |
| `downloads` | on, a zone whose files are not all there yet | files come sooner, no longer frames |
| `lumps` | after its repair: the same run through a zone with much scenery (3030) a few times, off and on, then `/perf`. Not by being put down somewhere: after a leap of the camera it does nothing on purpose | many changes "put off", the longest frame shorter, and the limit in metres known in nearly all frames. It is on for everybody meanwhile, decided for pre.12: smooth frames come before how soon a far thing has its right outline |
| `soundroom`, `texts` | on, start anew, play as usual, `/perf` after some zones | more free addresses |
| `stacks`, `jobstacks` | on, a session of their own, with two changes of character in it | more free addresses, and the game goes on after each change; `stacks` is for Linux only. Both are on meanwhile, and so are played with every day, but **this trial is still owed**: the first thing to switch off if a change of character ever freezes |
| `onesweep`, then `splash` | one at a time: three teleports inside a zone without, three with it, `/perf` after each three | the frame of the teleport is shorter; `splash` says "made in one size" and how long the picture took |
| `latesweep` | `watch` and `onesweep` on. Ten minutes without, ten with it, the same things: open and close the game's own windows (character, clothes, skills) five times each, two teleports, one change of zone, `/perf` after each ten minutes | `/perf`: fewer looks "made instead" than "put off". In `frames.csv` fewer long frames of the main thread with `b16f06` or `134abbc`. Windows open, close and answer as ever, above all one that is opened again at once; nothing is done twice |
| clean-up in a fight | no switch. Two long fights, `swlpad.log` after them | lines "clean-up of the UI's memory ... in a fight" with about 12,000 objects and mostly 10 to 20 ms, none much above 30. If they take as long as the large ones did, a higher limit is better again (`FIGHT` in `src/sweep.h`) |
| who makes the garbage | two fights of two minutes or more against the same enemies, one as ever, one with the game's own fight numbers switched off in its options | objects looked at, divided by the seconds after the last, in the same line of the log: if it falls to less than half without the numbers, they are it, and a switch for them is worth building |
| slow moments at a quest | `watch` on, `/perf record`. Answer in three dialogues, hand in three quests, switch the pointer mode five times, `/perf mark` after each, `/perf record stop` | for each long frame: whether a slow step of ours stands beside it, and which part. Without one it is the game's |
| `keepui` | `watch` and `onesweep` on. Three teleports inside a zone without, three with it, `/perf` after each three. Once with the bags open. Then a jump pad to another zone, and a teleport with somebody chosen as target | the long frame shorter; the log says "a teleport within the zone" and names the windows that stayed, and "arrived somewhere else, the interface stayed"; `/perf` says 0 given up. Everything on the screen right afterwards: hotbar, cooldowns, energy, quests, group, target |
| `arrive`, third version | with `reads` and `watch` on. In Agartha four jump pads without, the same four with it, then walk up to a crowd, `/perf` after each. Then one arrival from another zone, a run past many enemies, and a fight that begins right after an arrival | "the longest time for messages in a frame" near what making one took, before it was 166; people appear one after the other, the nearest first, the last after a few seconds. On the screen: nobody missing after 15 s, nobody without clothes, name or buffs, nobody standing where he has left. A fight right after an arrival still makes all who wait at once |
| `physics` | on during a run through 3120 past many enemies, `/perf` afterwards | "nobody at work" near the whole wait: no processor was free, and the main thread could do the work itself. Near 0: the physics itself is slow. "in more than one step" often: the long frame before is the cause |
| `letgo` | on, `watch` on. Two changes of character, two of zone, each followed by half a minute of walking and `/perf` | a long frame of its line with one slow texture: spreading would not help. With many short ones: it would |
| `keepscene` | `watch` and `onesweep` on. A cutscene that can be seen twice, once without and once with it, `/perf` after each. Then: skip one; one that ends in another place; one that begins out of a talk; one with the bags open. Leave the game during one | the frames at the end shorter; the log says "a scene has begun, at rest" with the names; `swlpad.log` says "the interface rests" and "the interface is back". During the scene nothing of the windows seen or heard. Afterwards everything on the screen right: hotbar, cooldowns, energy, quests, bags, target, chat; the ability bar not doubled. After a scene out of a talk `swlpad.log` says "windows ended for it: 10", and the next talk opens as ever. Weapon gauges: no sound in the scene, right afterwards, and again in the next fight |
| `fetch` | `watch` on. In Agartha and in places not visited lately, pads and teleports more than a minute apart, `/perf` after each few. First without, then with it | `/perf`: questions "answered at once", and how long our own took. In `frames.csv` no more long frames with `render` at `94c4e1` or `main` at `958eb0`. New rows `files` and `net` say who held the two locks: that settles the open step in client/loading.md. Files still arrive, nothing stays missing. Since 2026-12-31 also, in the first minutes after the start, when the first file comes: `/perf` has "during N of these the lock of the downloads was free" with N as high as the number "waited for", and the line "the lock of the downloads was taken" names no wait of more than a few ms for the main thread. If it does, the place behind it says who (client/loading.md, "The third of them") |
| `logwait` | `/perf record`, half an hour of play with `logwait` off, `/perf`, `/perf record stop`. Then switch it on and the same again. If a hitch is felt, `/perf mark`. At the end leave the game the normal way, once with it on | Off: the line "logwait is off" in `swlpad.log` says how long the game stood for its log, the longest above all. On: that longest wait is well under 1 ms, "0 times it was full", "0 could not be written". Buttons, chat window and menus answer as before (our interface talks to our DLL through this file). After leaving, the last lines of `ClientLog.txt` are whole |
| `givenup` | In our own tests, with its download server that answers 404 (or none), the same missing files before each run, `log` channels ResourceManager and HTTPManager on. Twice without, twice with the switch on from the start: arrive among people, wait ten seconds, two journeys. Then once with a server that sends each file after 20 s. And closing the game, from the world and from the list of characters, with many given up; ten times with settings changed just before | Without: loading screens of about 100 s. With: as long as with all files there, and the line "did not wait for files whose download was given up" with the number of files and seconds. The slow server: it is waited for, and no such line. Nothing else is missing afterwards than without the switch. Processor time of the client's threads the same with and without, a minute after arriving. Closing: `swlpad.log` says "given up and not waited for" and less than a second of waiting; the changed settings are there at the next start. That the process stays is known |
| `loadsign` | First `fetch` alone, as above: it should end these stops by itself. If `frames.csv` then still shows `main` at `be8bc9` or `be8c2a`, switch `loadsign` on as well, with the game's top bar on the screen, and visit places not seen lately | `/perf`: "times the lock was taken and it got the last number at once". No more `main` at `be8bc9`. The download sign in the top bar still comes when something is being downloaded, and goes when it is done |
| `Notices` | `Record` on. An evening with fights, once without and once with it. Look at the notices of achievements and lore: name, text and picture as ever | in `frames.csv` no more frames of the main thread with `1030b70`, `1031bc0` and `1031a10` right after a line "found:"; the line "clean-up of the UI's memory" with fewer objects. None missing: each "found:" of kind achievement or lore has a "finds: ... is shown", or "is hidden" for those the game does not show either |
| `keeppics` | `watch` on. Open and close the game's own character window, clothes and skills three times each, without and with it, `/perf` after each | the second and third opening shorter; `/perf` names how many would have been loaded anew, and the ms of loading go to nearly 0. All pictures of these windows right, also after a change of zone |
| `mapback` | `watch` on. A cutscene, and the large map opened, moved, zoomed and closed a few times, without and with it, `/perf` after each | little: look at "instead of waiting" and "at most ... in a frame". The map whole and right at every size. If nearly all found the lock free, it can go again |
| `outside` | the same, and one change of zone, with `lockwait` on both times | shorter waits for the drawing lock. Also walk through a new zone for some minutes: "taken in on the spot ... to unpack" says whether the second way is worth building |

### `nofreeze`: a shader nobody knew of

It needs `ready`. To have shaders missing again, the ones made for places nobody has been to have to go first.

1. `ready` and `nofreeze` on, then `/perf shaders clear`. Leave the game and start it anew.
2. Do **not** wait at the login and on the character list: what `ready` makes there is no longer missing. Go into the game at once, to a zone with much to see, and walk about for some minutes, also through a fight. Loading screens make some of them, too; so rather one long walk than many teleports.
3. Look at walls, floors and clothes that come into view: is anything black, wrong in colour, or flickering? A surface that gets its gloss a moment later is what is meant to happen.
4. `/perf`. Its line says for how many the very same one was there, for how many a plainer one and how long it was in use, and for how many there was none. Then `/perf shaders`: "held up the drawing" counts only those for which nothing was there.

Good is: few or none held up the drawing, the plainer ones in use for less than half a second, "took too long" 0, and nothing odd to be seen. If it says "should have been the same were not", switch it off and tell us. Afterwards wait once at the login until everything is made again, or take the old ones back with `/perf shaders restore`.

## The bosses of the Polaris, fetched by the launcher

On the computer where they could not be seen. Of these nine meshes (kind 1010001) none was there on 2027-01-01, looked up in `le.idx`: 5560210, 5997686 (Ur-Draug), 6388901 (Dweller), 6451731, 6451736, 7209611 (Varangian), 9291247 and 9469435 (boxes of loot), 7039496 (a boss's shield); and of the Dweller four textures (1010004): 6388741, 6388742, 6388744, 7079968.

1. Start the launcher with "Full client" ticked and let it fetch until the strip over Start is gone by itself. `swlpad_launcher.log` then says "done".
2. **Before anybody enters the Polaris:** close the launcher, and look the same numbers up again. All but 7039496 have to be there; that one is in no list of ours.
3. Then the dungeon. Are the three bosses there from the first moment?

If one of the eight is still missing, its number stands in `swlpad/extras.txt` if it was asked for and did not come; otherwise the list is wrong.

## Do rooms and things of dungeons cost stops?

The launcher leaves out the files of dungeon rooms and the things in them: 873 files, 258 MB missing on one PC. This run says whether that is right.

1. After the trial above, so that monsters, persons, clothes and weapons are no longer missing. `/perf record`.
2. One dungeon from its beginning to its end, one that was not played on this computer before. `/perf mark` when it stands still.
3. `/perf record stop`. The report says how often and how long the game stood still for downloads, and who wanted the ten longest.

Stops of more than 100 ms for things of the dungeon itself, more than once or twice: fetch those folders as well. None, or only short ones: leave it.

## Missing clothes and weapons before the world

Five minutes, with a character for whom it does not matter. It is off until you switch it on.

1. In the game: settings, "For testing", "Fetch before you enter the world (on trial)" on. With mouse and keyboard: `/pad`, under "On trial". Then quit the game.
2. Start the launcher. If it holds Start to fetch clothes, weapons and figures, wait half a minute, then press "Play now anyway": some have to be missing, or there is nothing to try. "Full client" has to be ticked there.
3. Log in, and press play with a character. A small window should come, with MB that go up. Watch it for two minutes. Does the picture stand still now and then, or the music stop?
4. Press "Go on without waiting" or "Play now". You should be in the world as quickly as ever.
5. Look for the last line in `swlpad.log`, in the folder of the game, that begins with **`files ahead:`**

It went well if that line is like one of these, **with more than 0 files here, 0 that did not come, and less than 20 ms of lock**:

    files ahead: no more orders now, 412 of 6900 files are here; 0 did not come. The index was locked for 3.1 ms at most when we looked, an order took 0.4 ms at most
    files ahead: done, 6900 of 6900 files, 870 MB in 540 s; 0 did not come. The index was locked for 3.1 ms at most when we looked, an order took 0.4 ms at most

| The last line says | It means |
|---|---|
| 20 ms of lock or more | it works, but can be felt: we take fewer at a time |
| "nothing comes any more" | the connection was gone, or the server sent nothing. The window said so, and "Play now" let you in. "they come again" behind it: it went on by itself |
| "not as expected" | another version of the game. Nothing was done |
| "0 files are missing" | the launcher has them all already: nothing to try |
| "this is not the full client" | tick "Full client" in the launcher's options |
| there is no such line | the switch was off on the list of characters |

If anything is odd, switch it off again. Nothing has to be repaired: the game itself has fetched and checked each file. What we look at beyond this, such as a lost connection or the game killed in the middle: [client/loading.md](client/loading.md#before-the-world).

## 5. More frames, all small

`/perf ab long <switch>` in Agartha, standing still, for the first group. The second group is too small for that: read its line after `/perf`.

| Switch | Reckoned | How |
|---|---|---|
| `gather` | large pages, Linux only, open | on, one loading screen, then `/perf ab long gather` |
| `steps` | the same for the heap | on, start anew; look at "came as a large page" first, 0 means no gain |
| `ahead`, then `told` | 2% each at most | for `told` first a long walk with `news` on and both off: it must say "nobody told: 0" |
| `tide` | at water only | `/perf ab long tide` where much water is in the picture |
| `sunglow` | where the sun is in the sky, `latent` on | first off with `Record` on: two minutes, `/perf`, and `swlpad.log` says how long the client waited. Then on, the same way. Look at the sun past trees and corners: the glow comes and goes smoothly |
| `copies` | 0 to 1% | on for two minutes; its line must show at least 0.03 ms less, else leave it off |
| `pointer`, `held`, `odds` | 0.1, 0.02 and 0.02 ms | their "worth ... ms" lines |

## Loading from the disk

Both off, both not run in the game yet. What they do: [ideas-2027.md](client/ideas-2027.md).

| Switch | How | Good is |
|---|---|---|
| `beside` | on for some changes of zone, `/perf` after each, look into `swlpad.log`. Best on real Windows | many "wanted a file that somebody was reading". Under Linux only this count says anything, and on Windows it will rather be higher |
| `foresee` | needs a hard disk, a memory card or a computer just started. Visit a zone once and stay a minute after it has loaded. Start the computer anew, visit it again, `/perf` | "the game's own reads: ... of these" are many and take much less time each than the others. The loading screen is shorter by the clock |
| `resting` | on, the game in a window or on one screen, click another window, then back | the fan gets quieter; back at full speed at once |

## 6. Only counting

`groups` for half a minute each in Agartha, outdoors and indoors, with `instance` on. The line about the other half of the drawing thread's core comes with every `/perf`. `cold` and `starts` now and then, but not during `/perf ab`.

## Rumble

In this order, with "Strength: our menus" at 100. The patterns are stronger and longer since 2026-12-30, not felt yet. Details: [rumble.md, "The test"](rumble.md#the-test).

| What | How | Good is |
|---|---|---|
| Strong enough, and each its own (on) | "Try it" for menus, hits and blows; once with the eyes off the chat | nothing is weak at 100; hit, heavy hit, dodge, strong blow, heartbeat, find, step, button and refusal are known without looking |
| Menus (on) | the rows "Try it", then twenty quick taps down a long list, then hold down | no step missing, none late; a step and a button can be told apart |
| "When the picture shakes" (off) | on, go where the game shakes the picture | it begins with the picture; the log has lines `shake: power` |
| "When your blows land" (off) | on, an easy fight with a quick and a heavy ability | felt when the number appears, not tiring after five minutes |
| "While you cast" (off) | last, a few long casts | helps, or annoys |

## Our own interface (branch `lighter`)

Built on 2026-12-30, not run in the game yet; what it does and what the tests say stands in [uicode.md](client/uicode.md), "Lighter". Best once with the version before and once with this one, in the same place. The command `/pad cost` is only in the new one, so the comparison goes by `perf.csv`.

1. Record on (`perf.csv`). Stand still in a quiet place, no window open: 60 s as it is, `/setoption SwlPadBar false`, 60 s, `/setoption SwlPadBar true`, 60 s. Twice. Compare `main_ms` (our scripts), `render_ms` and `c_flash_ms` (only the drawing of the interface), without the lines in which it changed. Before: 8.45, 8.79 and 1.83 with ours, 7.38, 7.83 and 0.43 without (one round).
2. `/pad cost`, stand still until the answer comes.
3. `/pad cost 60`, then fight for that minute. The answer says which part had the slowest step and how often the game's signals came, and in "With no window open ... in a fight" what counts most. Before the last changes, with the old meter: 3.21 ms a step, of which up to 0.57 were the measuring; longest 31 ms, the quest list.
4. One teleport, then `swlpad.log`: "the interface was built in .. ms" (54 before) and "the parts of the windows took .. ms, longest .." (72 and 20 before).
5. Open Settings and the hotbar window once each: does the first opening hitch? If it does, they can be made ahead again (`SwlPadLater.left`).
6. By eye: shop, bank, a trade with another player, a prompt (reviving, leaving a dungeon), a keypad or computer, loot: does ours come as quickly as before?

## Hidden displays at rest (Steam Deck first)

"Let hidden displays rest" ("Our windows", "What the game itself shows"; `RestHidden` under `[HUD]`), off until this is done. It matters with many effects, so in fights. What it does: [uicode.md](client/uicode.md#what-the-games-own-displays-do-while-we-hide-them).

1. `/perf record`, five minutes of fights against several enemies, `/perf record stop`. Then the setting on, and the same again in the same place, on battery or plugged in both times. `tools/recording <one> <other>` compares; what counts is "one step of all scripts" in fights and how many long frames have scripts as their cause.
2. With it on: switch our health and our target off in the menu. The game's displays must be there at once with all effects, and the times must run. Choose another target, then switch ours on again.
3. Die and get up, go through a cutscene, change the zone, type `/reloadui`, then look at 2 again. Also once with the game's own HUD editing.

## 7. The whole, anew

`/perf ab off mine` in Agartha. The +46.1% of 2026-12-29 were measured with about 20 switches fewer than are recommended now.

## keepui, first try in the game (2026-12-30, about 12:03)

Kingsmouth, teleports within the zone, the computer full of our own tests (load about 38). Longest frame of each: without 629 and 686 ms, with 494, 477 and 742. Eight windows stayed each time, none of the three was given up, hotbar and interface looked right afterwards. Too few and too noisy to say how much it saves. **To do again on a quiet computer: three without, three with, three without, `/perf` after each three.**

## The mouse as in The Secret World

What it is: [classic.md](classic.md). Somewhere quiet, with a person to talk to and one weak enemy, not in a group. **Back at any time, also without the mouse: Enter, `/padmode mouse`, Enter, then one step.** `/padmode game` ends the hotbars as well.

1. `/padsetup`, card "Our hotbars", tick "The Secret World's mouse", Next, Done. Is the pointer there without Alt? If not, or if it goes with the first step, stop here: `swlpad.log` has a line beginning with `classic:`
2. Walk with W. Does the pointer stay? Open the bags and walk: do they stay open?
3. Hold the left button and drag, then the right one, then both. Camera; camera and you; run? Is the pointer back where it was? Let both go: do you stand still at once? Then these, new since the first trial: run with both and steer with the mouse; W with the right button; stand and turn with the right button; look round with the left one, then add the right one (you turn to the camera, the view must not jump); let go of the right one first (the camera goes on, you do not turn). `swlpad.log`: `classic: ran with both buttons, you look to 40, the camera to 41, 1 apart; you turned 85, the camera 86`. More than about 10 apart, or "you turned 0" while the camera turned, means it does not work
4. A and D without a button, then with the right one held: turn, then step aside?
5. Click on the person, once with each button: do they become the target, and do they talk? Walk away during the conversation: does it close after a step or two? The same with an open bag of loot, a keypad, a computer and the window of somebody you look at; then go back to the bag: is everything still in it? **New, as no click found anything in the first two trials:** stand close and click once with each button on a door, a bag of loot, a sign or lore, a mailbox and somebody with a mission. Each is used once. From about 10 metres: nothing but "This is too far away". Then switch off "Click on people and things in the world" ("Hotbars and keys", "Mouse, on trial"): clicks must do nothing now, and the buttons and F go on; switch it on again. Then F in front of a door. Does the pointer change over them? `swlpad.log`: `classic: left click, kind 51320, 2.3 m away: used`. If it says "used" and nothing happened, the server or the client refused: that line is what we need. If nothing is found again, the lines `classic: pressed at ...` say why, see "Who is under the pointer" in [classic.md](classic.md)
   New in pre.12: a target is chosen when the button goes up, not down. Choose the enemy, then press on the other person and turn the camera: the enemy must stay your target, also if you press on empty ground. Hold the button on a door for a second and let go: nothing. Is the click quick enough for you?
6. Click on the enemy. It must only choose, never attack (`an enemy, only chosen`). The same for another player. Click on empty ground: is the target gone? Then Tab several times with enemies, people and players near: enemies first, then the others? And in a fight enemies only?
7. Choose the enemy, press 1. Then with him at the side of the screen: does it hit? Then behind you, with several abilities: none may hit him, and he stays chosen. What does the game say?
8. Shift with W, S, A and D, and the dodge by pressing a direction twice
9. An ability with a circle on the ground, then a left click. Is it set down, and is the pointer still there? A short right click must not set it down
10. Num Lock: do you run on, and does W end it? Alt+Tab and back; a mount; a teleport: is the pointer there afterwards?
11. Click another window, then back into the game with the pointer on a door or on empty ground: nothing is used, and your target stays. The next click counts. Hold 1 while you change windows with Alt+Tab, come back still holding it: nothing may be used
12. In a group: `/pad`, Hotbars, "Your group", switch on "Point at somebody of your group to heal them". Point at somebody in the game's list and press a heal: does it reach them? Is your former friend the target again when the pointer leaves, and is your enemy chosen all the time? Turn the camera with a button that went down beside the list: nothing may change. Switch it off: pointing does nothing
13. Press Tab and an ability at once after it, several times: does it always go to the new one?
14. `/padmode mouse`, one step: is everything as Legends has it?

## Sprint by itself, and the slots to follow

What it is: [pets.md](pets.md#sprint-by-itself). Somewhere quiet, with a weak enemy near; for the last point a friend in your group. `swlpad.log` has a line beginning with `sprint:` for everything it does.

1. Addons, "Sprint" on. Run: does the sprint start after about 2 seconds, and only once? Does it stay on? Then lower "Starts after running for" step by step, to 0.5 or less: which value feels right, without a few steps starting it? That one becomes the default.
2. End it with your own key while you run: does it stay off (`ended by you` in the log)? The same with a controller button that has the sprint. Stand still, run again: does it come back?
3. Fight while sprinting and run on when it is over. Is it quiet in the fight, and back at once after it? The log tells it from `the fight is over` on: after how many seconds it was asked and answered, how many quick tries it took, and what `the game says`. That shows whether the game itself keeps the sprint back for a while. If the sprint goes on and off again at once, the answers come later than half a second: send the lines.
4. Use an ability that takes time to cast outside a fight, talk to somebody, go through a loading screen, ride a lift. Does it start at a wrong moment?
5. Somewhere the game forbids sprinting (indoors): how many `sprint: refused` lines come in two minutes? More than 3 would be too many
6. Walk, do not run (the game's key for walking). Does it start? It should not; if it does, the log line and your speed help
7. The slots "Sprint by itself" and "Follow: on / off": is the lit edge easy to see in a fight, and does the slot rest after a press? With a friend: does a press on "Follow: on / off" while following end it and not begin anew?

## New commands for slots and buttons

Somewhere quiet, in a group of two or more. `/pad`, Hotbar (or Hotbars, with the mouse), "Targets and group".

1. Member 1 to 5 and "Your friend's target": does each choose the right one? Is member 1 really you, and do 2 to 5 stand in the same order as in the list?
2. Group search and lockouts open and close with the same slot. The weapon is drawn and put away. Walk, then run.
3. A screenshot: does the file appear where the game puts its own? Hide the interface, then the same press again: is all of it back?

## The score of a PvP match

Play one match to its end with the controller. The score comes up: does one Cross close it, and do you aim again at once? The line of hints must not hide anything of it. If you are still being attacked then, D-pad left first.

## Timers and counters of missions at a place of your own

Main menu, "Move the HUD", L1 a few times: "Mission timer". Put it somewhere else and make it larger. Then a mission with a timer, or a scenario: does it stand there, in that size? Open "Move the HUD" while it runs: is the frame around the real one? The same for the score of PvP in a match.

## Top menu, sign for mail, and examples while moving

1. "Top menu: Only in menus". Does the letter come at the top right when mail arrives, and does it go after the last one is read, in our window and in the game's?
2. "Move the HUD": bring the minimap up to the edge, then open the main menu. Does the bar lie over the minimap, or under it?
3. Without any quest, with mouse and keyboard: "Move things on the screen". Move the example of the quest list, press Done, then take a quest. Do its words stand where the example stood? The size was worked out from the game's scripts, not measured.
4. The same for a mission timer, and with the controller for our own quest list.

## Health and target above the weapon displays

With a file in which nothing was moved: do health, target, effects, cast bars and dodge keep clear of the game's displays of both weapons, with every weapon you have? Above all the rifle as the second weapon, and the shells of the shotgun.

Then "Size of everything" at 75 and at 125 %: do the game's two weapon displays take the same size at once, and stand between hotbar and health as at 100 %? Move one with the game's own lock at the top right, change the size again: it must stay. Change to the game's own hotbar: both are as the game had them.

With our hotbars for mouse and keyboard, two and three rows, nothing moved: do they keep clear of weapons, energy, health, target and cast bars? They stand higher than before; is that better than smaller ones further down?

When a character is made, on the page of names: after Circle no field may look active, and the line of help no longer says "Type with the keyboard". The same after leaving the fields with the D-pad.

A portal that asks whether you want to go somewhere: on which answer does the very first question after starting the game open? By our code always on "No", also the first one.

## Currencies and group search in the main menu

Main menu, Activities, "Currencies". Are the names and amounts those of the game's wallet (R3 opens it)? Is there an "of ..." behind any of them, and is it right? That decides whether the addon Reminder can speak of full currencies. Then "Group search": does the game's window open?

## Your buttons, and the question about rumble

1. Main menu, System, "Your buttons". Is it the right controller? Does what stands at each button happen in play? Hold L2, then R2: is that side of your hotbar there, with its pictures, and does it go when you let go?
2. Hold Create, then the touchpad: do their pages come, and does nothing of the game open when you let go?
3. Cross on a button, choose something else, and back with Circle the second time. Then put it back.
4. `/padsetup` in the chat, close the chat and wait a few seconds: "Should the controller rumble?" Does "Try it" shake it, by cable and by Bluetooth, and on the Deck? Then the picture of the controller comes, once.

## The launcher on real Windows

Five things no test of ours can show, as Funcom's launcher is not ours to run there. Somebody with Windows needs about ten minutes. "The log" is `swlpad_launcher.log` in the folder of the game.

1. **Is the launcher still there while you play?** Open the launcher, press Start, wait until the game is there. Press Ctrl+Shift+Esc, choose "Details" and look for `ClientPatcher.exe`. Write down: there, or not there.
2. **Does a broken start really cost only one?** Open the launcher. Within 20 seconds end it: Task Manager, "Details", right click on `ClientPatcher.exe`, "End task". Open it again: our panel is missing, and the launcher works as always. Close it and open it again: the panel is back. End it once more within 20 seconds, then open and close it twice: no panel either time. Start the game: a line in it says so. Type `/padlauncher` in the chat, leave the game and open the launcher: the panel is back.
3. **Installing twice in one window.** Open PowerShell, the blue one that comes with Windows. Enter the line from our README, then the one for removing, then the first again, all without closing the window. Each has to end without red text, and at the end the mod is there.
4. **While the launcher loads or checks files,** does our panel stay, and does the launcher feel as quick as without us? Afterwards the log must not say "too slow".
5. **Sleep.** Leave the launcher open, put the computer to sleep for a minute, wake it. The panel still answers, and the log does not say that the launcher stood.

GitHub's Windows plays what it can of this with each release: 2 with a stand-in for the launcher (`test/release/loader.ps1`), 3 with a server of its own (`test/release/online.ps1`).

## Reminder

Switch the addon Reminder on. Use something that lasts longer than ten minutes: does the line come two minutes before its end, once, with the right name? Send an agent on a short mission: does a line come when he is back, and is the line of the game itself not enough? Somewhere between 06:30 and 07:00 UTC: does the line about the day come, and do the challenges really start over at 07:00?
