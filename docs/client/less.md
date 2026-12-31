# Work that is done again in every frame

Study of 2026-12-29. Question: what does the client work out anew in every frame although the answer could be kept, or worked out less often?

Later on the same day `ahead` was run in the game to check A, and the counter `news` and the switches `told` (A) and `tide` (D) were built; all are worked in below.

Basis: 170 seconds of samples of both main threads (310,784 of the drawing thread, about 22,000 frames, 122 fps on average) and the machine code. All gains are estimates. Addresses are for base 0x400000. Costs are ms a frame, with everything called from there, and include waiting for memory. The samples are older than most switches; the table under "To measure" says what to look at again.

PROVEN: read in the code or counted in the samples. LIKELY: fits everything seen, one step not read. OPEN: not known.

**In short: the client already keeps more than expected.** The sun's shadow, the still part of lamp shadows and the poses of figures while drawing are kept. Four things are left. The largest is not drawing at all, but about 4% at most: the drawing thread asks thousands of groups in every frame whether they have news, and nearly all say no.

## Findings, by gain for the risk

The drawing thread takes 6.8 ms a frame in these samples. It limits the fps, so its share is the possible gain in mean fps.

| | What | Where | Cost | Estimated gain | Seen? | Risk | Work |
|---|---|---|---|---|---|---|---|
| A | All groups are asked for news in every frame | 0xDA5170 | 0.39 by the clock in Agartha (0.79 in the samples) | at most 0.34 ms, 3.3% | no | middle | built: `news`, `told` |
| C | Skeletons inside effects are posed in every frame | 0xDEE651 | 0.33 | 0.12 to 0.17 ms, about 2%, only above 100 fps | LOOK in theory | **left out**: a growing marking could come late | |
| D | Waiting for the graphics card's answer about water | 0xD57820 | 0.05 on average, up to 0.18 near water | up to 2 to 3% near water, else nothing | no, as built | low | built: `tide` |
| B | The UI is drawn anew although it changes at most 60 times a second | 0xB09E93 | 0.45 | 0.24 ms, 3% at 131 fps, 0.14 at 88, nothing at 60 | some glows too bright | middle to high | **not built**; days |

All four are the client's own work and help under Windows as well. How large they are there was not measured. D and B may differ most, as they depend on the driver.

A and D also help when the fps are low. B and C do nothing there: they only take away what is done more than 60 times a second.

## A. Groups should tell, not be asked

**What happens (PROVEN).** The client keeps what it can draw in groups of equal things, in a sorted tree (end 0x2708504, first 0x2708508, count 0x2708514). 0xDA5170, called only at 0xC5FA57, walks the whole tree in every frame, under the locks 0x270852C and 0x2708358. It asks each group three things:

| Question | If yes |
|---|---|
| `[g+0xC]` is 0: the group is empty | 0xDA4F60, free it, take it out of the tree |
| `[g+0x55]`: the bounds are out of date | 0xDA55E0 works them out |
| `[g+0x56]`: a lamp's shadow is out of date | 0xE18130, then clear the mark |

**What it costs.** Two numbers, and they do not agree:

| | ms a frame | How |
|---|---|---|
| samples, 170 s, several places | 0.79 (0.76 to 1.03 for ten seconds each) | nearly all its own time, at the loads 0xDA5203, 0xDA52A8, 0xDA531A, 0xDA5311; the work it finds, 0xDA55E0, is 0.006 |
| the clock, Agartha, a minute with `ahead` on | **0.385**, and 0.207 with `ahead` | one frame in 64 each, 3,486 groups, drawing thread 10.3 ms a frame, 88 fps |

Both are the same function with all it calls, so nothing else of the 0.79 belongs to it. Why they differ is OPEN: another place with another number of groups, or the sampling itself, which stops the thread 2,000 times a second and so hits hardest what waits for memory. The clock measures directly, so it counts: **at most 0.39 ms, 4% of the drawing thread there.** The 10% this page said first was wrong.

**Why this is not `ahead` again.** `ahead` fetches the memory earlier but still asks everyone, and as soon as one group says yes, the client walks as well. In that minute this was so in 4,268 of 4,268 frames (PROVEN). It saves 0.18 ms all the same, as the client then finds the memory warm. A list of news would save the walk itself: up to 0.39 ms, which is 0.2 ms or 2% more than `ahead`.

**How to know surely.** The marks are written at few places. All were searched for in the whole code (PROVEN for direct writes; a write through a copied block of memory would not be found):

| Place | Group in | What |
|---|---|---|
| 0xDA3CB2 | ebx | +0x55 = 1, a thing moved or changed size |
| 0xDA4019 | esi | +0x55 = 1, a thing's kind changed |
| 0xDA4E5D | esi | +0x55 = 1, a thing left the group |
| 0xDA36D4, 0xDA3F31 | esi | +0x56 = 1 |
| 0xDA4F42 | esi | new group: `mov WORD [esi+0x54],0x100`, so +0x55 = 1 |
| 0xDA4E46 | esi | `dec [esi+0xC]`; if it is 0 now, the jump at 0xDA4E4F sets no mark: the group is empty |

**The lock.** All of this happens under the lock 0x2708358, the count too (PROVEN): 0xDA4D40 takes it at 0xDA4DCA, before anything else, and gives it back at 0xDA4E68. Around the mark it is taken a second time, which is allowed on the same thread. A new group is made under it as well (0xDA4B21 to 0xDA4B7F). The doubt this page had here is gone.

**Tried to refute.**
- The walk may warm the memory for later steps. Then part of the wait only moves. OPEN; only the switch itself can show it.
- If groups become empty in most frames, the client walks anyway. The counter says.
- Somebody may set a mark in a way we did not find. The counter says.

### The counter: `news`

Built (`addons/perf/news.h`, `t_news.h`), off by default, under For testing. It changes nothing in what the client does. It stands where the client gives back the lock after each of the six writers, and where the walk takes its two locks. There it goes through the groups itself, before the client, and compares. What `/perf` writes into the log:

| Number | What it decides |
|---|---|
| nobody told | **must be 0**, over hours, zone changes, fights and crowds. One is enough to end A, until the writer is found. The log says so at once; `/perf` adds the kind of news and what the group is |
| told outside the lock; came or went unseen | must be 0 (only shown if not): otherwise the client works in another way than we read |
| news a frame, up to | how long the list is. Below some 200 on average it is worth it |
| empty, in how many frames | if in fewer than a quarter: let the client walk in these. If in more: empty groups must be taken out singly, see below |
| told, by writer and thread | which threads the list must serve |
| made | how often a group is new, and with it the tree changes |

Tested outside the game with the client's own functions for all six writers and for the walk: 3 threads, 4,000 frames, every report counted once and by the right thread; the groups, their order and the list of 0x1BDF9D4 the same with and without; marks set behind its back are found, each kind; switched on and off while three threads are inside. Not yet run in the game, nor together with all other switches.

### The switch: `told`

Built (`addons/perf/t_told.h`), off by default, before the counter has run in the game. **`news` must have said "nobody told: 0" over a long trip first.** It uses the places and the table of `news`.

**In a frame.** At the point where the client's walk holds both locks (0xDA51B9):

1. First frame, or more news than the table holds: all are looked through and the client walks.
2. The net, every 16th frame and at the latest 200 ms after the last time all were looked through (only a single frame that is longer can make it later): the same, and it is compared with the list. This look is timed; it is the measure for what the walk costs.
3. Else the list is sorted by the group's own key, `[g+4]` first, then `[g]`, without sign: the order of the tree (0xDA5F50). That matters, as 0xDA55E0 changes the list 0x1BDF9D4 and others read that in its order. Then for each the client's three questions and its own functions. After that the client goes on at 0xDA5344, where it gives back the locks. It jumps there itself if there is no group at all (0xDA51C5).

**Empty groups** are taken out singly, by the client's steps: 0xDA4F60, 0x8B1C00, the count 0x2708514, 0x1119DB0 for the tree, the node to the free ones at 0x2708518. In the test they came in nine of ten frames, so leaving these frames to the client would have won nothing. Afterwards the tree has the same shape and colours as the client's.

**PROVEN by reading:** the functions that do the work (0xDA55E0, 0xE18130) set no marks themselves. Groups are given free only at 0xDA5214, inside the walk, so all in the list are alive.

**A missed report** stays as a mark in the group and is put right within 16 frames or 200 ms. Until then a thing at the edge of the picture may be missing or a lamp's shadow old. That could be an enemy, so it is an error, not a price. At the first one the switch stops until the game is started again, also if the addon is loaded anew, and the log says so. `ahead` and `news` then work as if `told` were off.

**Switching off:** nothing is handed over. The marks stand in the groups, and the client's next walk finds them.

**Tested outside the game** with the client's own functions: 1,500 frames with the same groups, order, list and tree as by its own way; three threads, 4,000 frames, nothing missed; on and off under load, with and without `news`; too many at once; one report lost on purpose. Not tested: the client's real lamps (0xE18130 is a stand-in there).

**Gain:** in Agartha at 88 fps at most 0.34 ms, 3.3% of the drawing thread: 0.39 saved in 15 of 16 frames, and up to as much again spent in the 16th, where both we and the client go through all. At 30 fps every 6th frame is such a one, which leaves 0.26 ms. The list itself costs a few thousandths to hundredths. `ahead` saves 0.18, so at most 0.16 ms or 1.6% come on top of it. That is below what `/perf ab` can see, so `/perf` writes its own clock into the log, reckoned from the frames counted. OPEN: whether later steps then wait for the memory the walk had warmed. That the clock cannot see.

## C. Skeletons inside effects at 60 a second

**Left out:** a marking on the ground that grows by its skeleton could be a frame late. Kept here as a description.

**What happens (PROVEN).** 0xDEE070 runs once a frame for each model in an effect. At 0xDEE651 it does `mov byte [eax+0x50],0`: the pose of this skeleton is out of date. Then 0xCDCEB0 asks this byte at 0xCDCF0F and poses with 0xD04CB0. All others that pose ask the same byte (0xCE0C63, 0xCE1939, 0xD04CBD). 0xD04CB0 costs 0.33 ms a frame on this way, in all parts of the recording between 0.31 and 0.42. The byte is set to 1 at 0xD04D32.

**Repair.** Leave the byte alone in some frames, so that each skeleton is posed at least 60 times a second. At 120 fps that is every second frame. Below 100 fps nothing changes. Spread the skeletons over the frames by their address.

**Why this may be looked at again.** A lower rate for effects was dropped earlier, as it could delay ground markings. This does not touch that: place, size, colour, time, start and end of every effect stay exact in every frame. Only the bend of a skeleton inside a model is at most one frame old, about 8 ms. No list of "important" effects is needed.

**If it is wrong.**
- The first pose must never be left out. The constructor seems to write 0 at 0xD045E9 (LIKELY), and a byte that is 0 is posed by the client itself. We only leave out the clearing, so the first pose comes.
- If the byte is 1 from long ago because the effect was out of sight, the first picture could show an old pose. So clear it always if this skeleton was not seen in the last frame.
- If a marking on the ground is a model whose *skeleton* makes it grow, the growth is one frame late at most. It is never missing. If even that is unwanted, C falls.
- Poses must not contain the place in the world. 0xD04CB0 is given no such matrix (LIKELY).

**Gain.** Half of 0.33 ms at 120 fps. `math` made the same function faster, so perhaps only 0.12 is left. Too small for `/perf ab` in one run; use samples of 0xD04CB0 with and without.

**Test outside the game:** run 0xD04CB0 on made-up skeletons as in the study of [arithmetic](math.md); check that a kept pose equals the last one exactly.

## D. The question about water

**What happens (PROVEN).** The client asks the card whether any water was visible: Begin at 0xD57522, End at 0xD57540, "asked" in `[q+0x12C]` at 0xD5754D. Later in the same frame 0xD24F7D calls 0xD57820, which asks for the answer again and again until it is there or time is up. The answer is kept in `[q+0x12D]`. It happens in 9% of the frames, near water, where it took 0.64 ms in the frames in which it was seen at all (samples, so too high for the average frame there). `latent` does not cover this place.

**What this page had wrong.** Not only the mirror goes by the answer. The same function is asked at 0xD276F2, 0xD27914, 0xD30C4D, 0xD3130F and 0xD31C25, and each leaves out what it draws for this water if the answer is no. So with an old "no" the **water itself** would be missing for one to three frames.

**Built as `tide`** (`addons/perf/t_tide.h`), so that this cannot happen:

| Last answer | What it does |
|---|---|
| in view | takes the new answer if it is there, else goes on with "in view" |
| not in view, or never asked | waits, as the client does |

Water that goes out of view is drawn up to three frames longer, behind what hides it. A question still open is not put again; after two frames the client waits for it. An answer from an earlier frame never stands in for the new one.

**The other calls of these two functions** (PROVEN by reading): 0xC91982 puts the question, 0xC90DC6, 0xC91013 and 0xC91AA0 wait for it, and all take the surface from `[mirror+0x10]` of the client's named mirrors (tree at `[0x2564400]+0x14`). Such a surface is made at one place, 0xC91B4C, and written into its mirror only at 0xC91B97. The waters of `tide` come from 0xC50730: the list at 0x1BDF6DC, filled only at 0xCAEB6A with one just made at 0xCAEB0E, or the view's own at `[view+0x2F0]`, made at 0xD2458C, if the list is empty. So they never are the same surface, and `tide` need not know those calls.

**A water that goes away for good** while its answer is open keeps one of 16 places. It is freed when nobody has asked about it for three seconds.

**Gain:** only while water is in view, and hardly anything if the card answers three frames late or more, as the client then waits every third frame. How the samples divide into in view and not is not known, so 0.05 ms on average and 0.18 near water are upper limits. `/perf` counts both. If most of the waiting is out of view, `tide` is worth little, and only the form with missing water would help, which we do not want.

**OPEN:** the card is only 12 to 27% busy, so the wait is for the pipeline. Perhaps it hands work to the driver that is then done elsewhere, and the gain is smaller than the wait.

**Tested outside the game** with the client's two rounds and its own waiting, a card of ours that answers after 0 to 4 frames, three waters, 3,000 frames each: water in view was drawn in every one.

## B. Keep the picture of the UI

**Not built. It can be done nearly right, not exactly, for 1 to 3% of the mean and nothing in slow frames.** Read and measured on 2026-12-29.

**What happens (PROVEN).** 0xB09E93 calls 0xB16A40 in every frame. It fetches the newest state of each movie (0x125B520, 0.13 ms) and draws it (0x12B9040, 0.45 ms). The movies move at most 60 times a second, so above 60 fps some frames draw the same again.

**Do things fixed to the world move with the frame?** No, with the step of the UI already. PROVEN in the client's sources: name plates (`Nametag.onEnterFrame`, `GetNametagPosition`), damage numbers (`DamageInfo.onEnterFrame`) and signs on the screen (`ScreenWaypointRenderer.onEnterFrame`) all set their place in a step; crosshair and use bubble stand still. That the client itself moves clips from outside is not seen in the sources (LIKELY not). So keeping the picture adds no lag to them. Signals can change the UI between steps; the question for changes, 0x125AF10, catches these.

**The ways of blending.** Read from the table of the client (0x14A78F0), and counted in the 2,059 UI files on the disk:

| Way | What the client really does | Can it be kept? | Used by |
|---|---|---|---|
| normal, layer | over | yes | all |
| overlay, hardlight, screen | **the same as normal** | yes | several |
| add | adds | only nearly, with alpha left alone; see below | ability bar, both weapon displays, name plates, mission tracker: nearly always on the screen |
| multiply | multiplies | no | only `SkillHive.swf`, a window |
| lighten, darken, subtract | largest, smallest, take away | no | no file |

No script sets one. If multiply is drawn, that frame would have to be drawn directly.

**What is not exact.** "Add" is cut off at white. The client cuts after adding to the game's picture, and what lies over it then dims the result. A kept picture adds the game's picture last. Example: background 0.8, a glow of 0.8, black glass of 50% over it: the client gives 0.5, the kept picture 0.8. So glows under something half transparent get too bright over a bright background, such as sky or snow. No format of picture repairs this. Without something over the glow both are equal up to rounding.

**What it costs to lay the picture over the game.** Measured with DXVK at 2880x1800 on an RTX 5070 Ti Mobile, outside the game: 0.15 ms on the card, under 0.001 ms on the calling thread (work of the driver's own thread not counted). The card has room; a slow or built-in one may not.

**What it saves.** 0.45 ms in each frame without a change, if every step changes something:

| fps | Frames without a change | Mean saved | Of the frame |
|---|---|---|---|
| 131 | 54% | 0.24 ms | 3.2% |
| 100 | 40% | 0.18 ms | 1.8% |
| 88 | 32% | 0.14 ms | 1.3% |
| 60 and less | 0 | 0 | 0 |

It takes nothing from the frames in which the UI changes, so the slow frames stay as slow, and fast and slow ones alternate a little more.

**OPEN:** how often a step changes nothing at all (then more is saved); whether the client's target counts brightness in the way of sRGB, which the kept picture must copy; icons that finish loading and figures in windows, which change without a new state, so it would have to be drawn anew at least every fourth frame.

**If it is wanted all the same,** first a counter that changes nothing: how many frames have no change, which ways of blending are drawn, and how often something half transparent is drawn over a glow.

## The six candidates

| Candidate | Answer |
|---|---|
| 1. Shadows | Mostly done by the client. **Sun** (0xD765A0, 0.17 ms): the shadow is kept in tiles, 0xD76960 draws at most one a frame, and none in 87% of the frames. **Lamps** (0xE18220, 0.12 ms): the still part is kept, figures are drawn anew each frame; `shade` takes away the unseen ones |
| 2. Movement of figures | Not on the drawing thread: figures come there posed. On the main thread 0.26 ms, which limits only about 8% of the frames; the unseen ones are in [mainthread](mainthread.md). Skeletons in effects: C, left out |
| 3. Particles | 1.5 ms, the largest block. A lower rate for whole effects stays dropped: nothing in the data tells a warning from decoration surely. C would have needed no such decision, but could still show the growth of a marking a frame late |
| 4. Water, sky, light, post-processing | Little processor time: post-processing 0.05, light 0.11, sky 0.03. New: the wait in D |
| 5. Resting camera | A holds with any camera. Lists of what is visible: see below |
| 6. Main thread | UI scripts already stop at 60 a second. The rest is in the studies of the main thread and the UI; nothing new with a gain in fps |

## Small or doubtful

| What | Why not now |
|---|---|
| Choice of the sun's tiles (0xD72E00) and its index picture (0xD73830, 0xD74A60) are redone each frame, 0.1 ms together | Could be kept only while the camera rests completely. LIKELY, under 1.5% |
| Lamp shadows: 0xE185E8 clears one common picture of 1024 x 1024 each frame. "Lamps in turns" is not possible, as all share it; keeping the whole every second frame would be, if lamps and places are the same | After `shade` perhaps 0.03 ms is left, and shadows of people would lag |
| Detail step of all fixed things, 0xD99160, 0.28 ms: a quarter of them each frame | `distances` has taken a part. New things must still be done at once, or they appear late. Worth a look only if a new recording still shows over 0.15 ms |
| Take over the list of visible things while the camera rests (about 1.2 ms) | Things move while the camera rests: an enemy could appear a frame late, and things may have been deleted. Would help only when standing still |

## Looked at and dropped

- Colours of models in effects (0xCD9B30, 0.10 ms) mark every part as changed even if the colour is the same: `keepblocks` went after what follows from it and showed no gain.
- Distant cascades of the sun every second frame: there are no cascades, the tiles are kept.
- Half rate for post-processing, sky or light: too little processor time, and it would be seen.
- Half rate for clothes and hair: no block of its own stood out in the samples. Their code was not searched for, so this is not proven.
- Fewer questions about what the mouse points at: already in the other studies.

## Switches that touch this

| Switch | Left over |
|---|---|
| `shade` | takes most of what could be won at lamp shadows |
| `told` | A, built |
| `tide` | D, built |
| `latent` | does not cover 0xD57820 (D) |
| `ahead` | same place as A; saves 0.18 of A's 0.39 ms; does nothing while `told` is on |
| `asked`, `onceonly`, `twice`, `keepblocks` | work inside one frame; nothing here overlaps |
| `news` | the counter for A; changes nothing |
| `math`, `distances` | make C and the detail steps cheaper, so the gain there is smaller than the old samples say |

## To measure

In a new recording with the usual switches on, compare these with the numbers above:

| Address | Old ms a frame | For |
|---|---|---|
| 0xDA5170, 0xDA55E0 | 0.79 (0.385 by the clock), 0.006 | A |
| 0xCDCEB0, 0xD04CB0 | 0.47, 0.41 | C |
| 0xD57820 | 0.05; stand at water | D |
| 0x12B9040, 0x125B520 | 0.44, 0.11 | B |
| 0xD99160, 0xE18220 | 0.31, 0.13 | the small ones |

For A: `ahead` was looked at, see there. Next, `ahead` off and `news` on for a long time: several zones, a dungeon, a fight, a crowd. `/perf` now and then writes its line into the log. "Nobody told" must stay 0.

In the game: `/perf ab` in one place, camera at rest, for A, with its own clock beside it, as 4% is near the noise of 3%. For D the gain is below it; use samples, not fps. For B compare at over 120 fps only.

## Order

1. A: let `news` run in the game. If it stays at 0, try `told`; if not, A falls or waits for the missing writer.
2. D: stand at water with `tide` on, `/perf`, and read its line in the log.
3. B: not built, see there. A counter first, if it is wanted.

C is left out.
