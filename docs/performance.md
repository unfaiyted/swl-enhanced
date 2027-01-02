# Performance: where the time goes, and what we could do

## In short: what the README says

The tables are in the [README](../README.md#faster-and-smoother). What stands behind them:

- Measured on 29 December 2026. What is recommended is what we play with ourselves: the switches of that day, which are measured, and since then some 20 more against hitches and for memory, most of which are not measured one by one yet; the card of each says so. One of them, `latent` ("Skip the wait for what is hidden"), has a price you should know: the game no longer waits for the graphics card to say what is hidden, which gave 3.5% more frames here, but somebody who comes into view is missing for one frame, and somebody who goes behind a wall can be targeted a little longer. We find that worth it. If you do not, switch it off.
- The game loads some 36,600 shaders at every start and uses one or two thousand. The rest is given back, and comes from the file if it is ever needed
- Its own store for files it may need again soon never worked, because of a mistake in it. Now it does: 1,340 files came back out of it in one round through a zone. It makes itself smaller when memory gets short
- **Hitches.** Large pictures are unpacked on another processor core, new textures and scenery are spread over several frames, and ready-made shaders are used instead of being made again while you play (0.5 ms instead of 11 to 142).
- In the round before those, right after switching, the game still made about 100 shaders, with hitches; we are working on that.

## The rule about who is seen (read this before you build)

**No switch may change when the client counts somebody as seen.** Not later for who comes into view, not longer for who has gone behind a wall. Not by one frame.

**One thing was loosened on 2026-12-30, and again later that day: how soon somebody is made.** In a long frame nobody can be seen, aimed at or answered, so it is worse than a person who appears later. The user's decision: characters may take much longer to appear as long as the game stays smooth, on slow computers too; there is no tight limit. So characters that the server has just named may be made over as many frames as it takes:

- the frame decides, not the clock: new people may make a frame longer by a quarter of what it takes on this computer at that time, 2 to 8 ms. A dear one is paid off by frames without anybody. A slow computer makes fewer in a second
- one person is the smallest part. Whoever alone takes 45 ms still makes one frame that much longer
- possible enemies first, then everybody else, each time the nearest first
- at once: who has a target, attacks, casts, marks the ground, is held; your target, group, raid and pet; whom a message names that has to be done now; everybody in a fight and where players may fight each other, also those who still wait when a fight begins
- nobody stays missing: a possible enemy after 3 s, anybody else after 10 s, goes before all others, and frames then give twice as much. At most 300 people and 6000 messages wait
- nothing sent to the server is changed by us, and each character's messages keep their order

In tests with 40 people of 4.5 ms and frames of 12 ms the last possible enemy (of 15) was there after 0.5 s and the last other after 0.9 s; with 12 ms each and frames of 30 ms the last of 40 after 2.4 s.

For everybody who has been made, the rule above holds as it did. `arrive` is the only switch that uses this.

Why: the client writes the number of the frame into every thing its search for the visible finds. The game asks for that number and takes a thing for seen while it is no more than 2 frames old. **The choice of the target under the crosshair asks it.** Who counts as seen behind a wall can be chosen there, which is an advantage in fights; who does not, cannot be, which is a disadvantage. Whether the server refuses such a target is OPEN, so do not count on it.

| Step | Address |
|---|---|
| the number of the frame, one up at the end of each frame | 0x2564748, raised in 0xDA4860 |
| written into the thing, at +0x134 | 0xDCF2B4 (all that the main view's search found), 0xDA4030 (people and things being drawn) |
| copied for the game's side, to +0x8C | 0xCBB41C |

These are all who ask. The client names the number in 12 places, writers included (PROVEN by reading):

| Who asks | Address | What for |
|---|---|---|
| **the crosshair** | 0xAB1016 | whom it may choose as target; not seen is passed over |
| `IsRendered`, a function for scripts | 0xB8BD79 | "is this figure to be seen"; also sends a ray against the world |
| places on the screen, for Flash | 0xB9401F | whether a person is in view |
| names over heads | 0xA891C4 | whether the name is shown as for somebody in view |
| movement of figures | 0x8F97F2 | who is not seen is not fully moved |
| the drawing side | 0xDA9CB8 | whether a thing is kept up to date; within 1 frame |

Casts and sound do not ask for it, as far as I found.

What this forbids, though the picture would look right:

- fewer questions about what is hidden, or answers taken later
- drawing something "to be safe" by way of the client's search, so that it is marked although a wall hides it
- leaving out a search, a frame of it, or the copy to the game's side

**How to prove it:** `ONLY=seen test/wine.sh findchat` runs the client's own search with 60 people walking behind walls, and knows for each frame who is hidden. It also lists every switch that changes code between the search and those who ask. A new name in that list fails the test, on purpose: read this first, then show that the same people are seen in the same frames.

### `latent` breaks this rule (tested 2026-12-30)

The client's own code outside the game, four times 20 s for each line, the graphics card played by us. "In view, not seen" is always exactly one frame: 33 ms at 30 fps, 8 ms at 130. Real zones will give other numbers; the direction is what counts.

| | came into view | not seen at first: client | with `latent` | behind a wall and seen, seconds of a person in each second: client | with `latent` | longest: client | with `latent` |
|---|---|---|---|---|---|---|---|
| 30 fps, turning | 413 times | 0 | 23 (6%) | 0.53 | 1.12 | 14 frames | 21 |
| 130 fps, turning | 418 | 0 | 31 (7%) | 0.12 | 0.34 | 14 | 22 |
| 30 fps, standing | 139 | 0 | 66 (47%) | 0.33 | 1.01 | 13 | 26 |
| 130 fps, standing | 153 | 0 | 66 (43%) | 0.09 | 0.35 | 15 | 28 |

- **In view, but not seen:** never in the client alone. With `latent` for one frame, never longer, also with a slow card: what is still open at the start of the next frame is waited for there.
- **Behind a wall, but seen:** the client does that itself for a while, as it asks again about a group in view only with a chance of 1 in 20 a frame. With `latent` it is 2.1 to 3.7 times as much. A group of which one part becomes visible counts as visible whole until the answers are in, and one hidden answer is no longer enough.
- **Nothing stays open for longer than one frame**, also when the card is slow or the switch goes on and off during play.

The other switches in use:

| Switch | Keeps the rule? | How known |
|---|---|---|
| `asked`, `onceonly`, `tide` | yes | none changes a byte between the search and those who ask, nor the word that says how the search asks (tested). What they do change was read, not run in this test |
| `sunglow` | yes | one call it replaces (0xDCF69D) stands after the drawing of the main view, so the test finds it on the way. It only puts the question about the sun, or leaves it out as the client does where a sky has none; no mark, no question of the search and no number of the frame is touched (read, not run) |
| `tree` | yes | it is part of the search, and the same people were seen, as far as two runs of the same agree (0.6% apart, with `latent` 5%) |
| `told` | yes, **as long as no report is missed** | it tells when the bounds of a group are out of date. Its own test misses none. A missed one would last up to 16 frames, and `news` has to show in the game that there is none |
| `lumps` | **as far as anybody can be aimed at, with one exception; beyond that not to the letter** | see "Steps of detail and the outline" below |
| `far`, `small`, `detail`, `range` | they show less, by the user's choice | they lower the client's own borders for size and distance, so things in the distance go sooner and nothing stays longer. The test knows the four by name and by place; anybody else who changes the look at a thing (0xD99149) or these borders fails it |
| `checks`, `math`, `blocks`, `news`, `query` | yes, by their own tests of the same results | they change code on the way, so they are in the list of the test |

There is no cheap repair: the late frame is what `latent` is. Without it the game loses about 3.5% (1.7 to 5.3).

**Recommended all the same, decided on 2026-12-30:** a smoother game is worth one frame of delay. So `latent` is an exception to the rule, known and written on its card, not a precedent: a new switch still has to keep it.

### Steps of detail and the outline: `lumps` (2026-12-30)

A thing's outline (+0x100) is made from the meshes it holds (0xCDAA10, 0xCDB3A0), so it differs from step to step. The search for the visible goes by it, and so does the ray of the crosshair. Things to click on come the same way as scenery, and scenery hides by the shape of the step it has. `lumps` puts off steps, so until this day it could shift what counts as seen ([client/third-reading.md](client/third-reading.md)). `margin`, which held steps back for as long as one stood still, was taken out for it ([client/models.md](client/models.md), 4).

**Now it touches nothing near.** Near is: from the camera to the character, and from there as far as somebody can be aimed at, and 15 m in reserve; at least 60 m. The crosshair reaches `TWK_Selection_Radius` (20 m) + 5 m + a value of the character, our own targeting 45 m. With the camera 5 m behind that is 65 m, zoomed out to 45 m it is 105. It is measured to the near edge of a thing, in every look. If the client has not said within two turns where camera and character are, nothing is put off at all.

How known: the test compares step and outline with the client alone in every frame, the box made by the client's own function (0xCDB3A0) from meshes of ours. Running, leaping, and with thousands of changes at once while the camera goes on, with the camera at 5 and at 45 m, nothing within reach differed. Without the limit, or with a fixed 60 m and the camera far out, the test fails.

**What is left over, known and not repaired:**

| What | Why it stays |
|---|---|
| **The camera leaps** while something still waits: by more than the reserve from one frame to the next (being moved within a zone, a cut in a scene). What was put off far away is then suddenly near, and the meshes the client has already asked for must first be read. In the test, with a leap two frames after a lump, 222 of 259,249 looks at near things had another step (694 of 778,628 with the camera far out); the last outline was right 13 frames after the leap. In the game it lasts as long as the loading | nobody can know beforehand where a leap ends. From the leap on nothing is put off for 30 looks, so all that waited is asked for at the next look at it and only the loading is left. A leap with nothing waiting changes nothing |
| names over heads (0xA891C4), `IsRendered` (0xB8BD79), places for Flash (0xB9401F), for somebody farther away than the limit | none of the three has a distance of its own that was found. Whoever is there cannot be chosen by the crosshair or by us |
| the mouse pointer (0x52CF60): its ray goes as far as one can see, so a thing beyond the limit can be hit by the outline of another step | the same |

To keep the rule to the letter, `lumps` would have to be off. It is on for everybody, as `latent` is, decided for pre.12: smooth frames come before how soon somebody appears. What `lumps` risks is a wrong outline far away for some frames; what is near is never late.

### Could scenery alone be late? Reckoned, and not built (2026-12-30)

The thought: wait as the client does for all that can count as seen, and take only the answers about pure scenery a frame late.

**It does not keep the rule.** Whether a person is hidden is asked against the depth drawn so far, and the depth is drawn of what the same search has found visible: before each question the client has the waiting depth drawn (0x14CB105). A wall whose own answer comes a frame late is not in the depth yet, so who stands behind it is answered "visible" and marked. The people are asked about in time, and the answer is still another one. Besides, groups are asked again by one row of dice for all, so leaving out some questions changes the row for the rest. Equality to the frame with the client alone is out of reach. (PROVEN by reading; there was nothing to run, as it is not built.)

**And little would be won.** The client does not wait for the oldest question once a frame. It waits in rounds: an answer opens a hidden group, its parts are asked, and it waits again. A round is saved only if no question in it is about people. Counted with the client's own search in the made-up world of the test, 2,500 things, 90 fps, with a card that answers in order (`ONLY=seen`, the lines "whom the client waits for"):

| people around | questions about people | waits a frame | of them with a question about people | so at most saved |
|---|---|---|---|---|
| 3 | 0 to 4% | 1.7 to 2.1 | 11 to 53% | 47 to 89% |
| 10 | 1 to 7% | 1.6 to 2.0 | 30 to 61% | 39 to 70% |
| 30 | 2 to 17% | 1.3 to 2.0 | 51 to 89% | 11 to 49% |
| 60 | 5 to 24% | 1.6 to 2.0 | 51 to 90% | 10 to 49% |

The lower number counts questions about one person alone, the upper one also groups that have a person within their box; the truth lies between. So nearly all questions are about scenery, but they do not wait alone. In a round with people, 39 to 74% of the questions come after the last one about people, but those cost next to nothing: the wait is mostly the way to the card and back, not the number of questions (LIKELY).

`latent` won 3.5% in Agartha, which is full of people. Of that 10 to 49% would be left, **0.4 to 1.7%**, less the work of knowing which groups hold people. The client's counters in `/perf` do not tell people from scenery, so there are no numbers for this from the real game.

**The other way, late answers for drawing and the client's full rules for the marks,** needs the full search too, with its rounds and its waits, before the marks go to the game's side. A second search for that would cost more than the waiting: Umbra's own work is about 10% of the drawing thread, the waiting 3.5%.

What would keep the rule, not studied: do other work of the drawing thread while it waits, instead of asking again and again.

## The result (2026-12-29)

`/perf ab off mine` in Agartha, standing still, 8 pairs of 20 s, computer otherwise quiet. Off: every switch off. Mine: `cores texlod views hash checks box walk distances math loadwait scratch spread store tree lumps unpack shipped consts instance shade twice sparks asked shaderroom first latent`.

| | off | on | |
|---|---|---|---|
| frames per second | 92.6 | 135.2 | **+46.1%** (45.2 to 46.9), measured with `latent` on |
| 1% low | 46.5 | 63.7 | +37.9% (13.7 to 67.2) |
| render thread, time a frame | | | -31.3% (30.7 to 31.8) |
| main thread, time a frame | | | -17.7% (16.3 to 19.0) |
| draw calls a frame | about 3,400 | about 1,500 | |

`latent` was on in this, and is recommended although it is an exception to the rule above. Since 2026-12-30 everything the author plays with is recommended and on for somebody new, about 20 switches more than here; the whole has to be measured anew.

Steps on the way, same place: the first ten together +18.4%; `latent` +3.5%, `asked` +3.0%, `sparks` +2.3%; `instance`, `shade`, `consts`, `twice` together +11.7% (11.1 to 12.4); `math` and `distances` together +2.1% (-1.3 to +5.6, not certain). **One place, one computer.** Fights, indoor areas, other processors and Windows are not measured.

Running, zone 3030, the second of two rounds each (5 lines of `perf.csv` around the most loading): 123.1 to 145.0 fps (+18%), 1% low 51 to 66, longest frame 67 to 40 ms, frames over 33 ms 10 to 1, over 50 ms 1 to 0. One round each, so the frame rate is rough. In the first round after each change about 100 shaders were made again (longest frames 177 and 93 ms), which is not counted here. `store` held 335 MB of 384 and 2,336 files (85.6 MB) came back.

Memory, after a start of the game each time: shaders in memory 38,328 (226 MB) without and 2,572 (14 MB) with `shaderroom`; the client's heap 929 and 552 MB; addresses free 943 and 1,449 MB. The two starts were in different zones (3070 and 5060), so only the 212 MB of the shaders are certain to come from the switch.

Analysis of 2026-12-28, by reading the DX11 client and by measuring one scene from outside on one computer (Linux, Proton Experimental, DXVK, a CPU with fast and slow cores). When it was written nothing was built. Addresses with base 0x400000.

## Memory from zone to zone (2026-12-29, 19:51 to 20:02)

One session with all switches on, from a fresh start, each trip from Agartha and back. Names and numbers: [zones.md](zones.md).

| back in Agartha after | addresses free (MB) | cost | heap held | of it in use |
|---|---|---|---|---|
| the start | 1,398 | | 552 | |
| The Savage Coast (3040) | 1,001 | 397 | 726 | 634 |
| Kingsmouth Town (3030) | 960 | 41 | 786 | 635 |
| The Scorched Desert (3090) | 756 | 204 | 823 | 584 |
| The Besieged Farmlands (3120), read there at the end of the visit | 724 | 32 | 831 | 564 |

A trip costs much when a zone needs more than any before it, not each time. What Agartha itself uses does not grow, so there is no sign of a leak in the heap; the room stays taken. About 225 MB of the first and 165 MB of the third loss are outside the heap. No shader was made on the three ways back that were recorded, longest frame after landing 61 instead of 167 ms on the first.

### The same trips with counters (20:27 to 20:40), `store` as it was

| back in Agartha after | addresses free (MB) | heap held | of it in use |
|---|---|---|---|
| The Savage Coast | 1,041 | 712 | 597 |
| Kingsmouth Town | 934 | 754 | 582 |
| The Scorched Desert | 784 | 782 | 556 |
| The Besieged Farmlands | 719 to 735 | 778 | 556 to 573 |

- **The tidy order ended after one round where it was seen, and 98 to 180 MB of the old zone went only up to 15 s later**, in every change of zone but the first. That is the mistake in `store` found by reading (docs/client/memory.md); this run is what its repair is compared with.
- **No leak**: Agartha uses less at the end than after the first trip.
- Of the empty 199 MB, 98 lie in whole areas that splitting could give back at most.
- The pools for small blocks hold 280 MB and use 128.
- By owner (`memory.csv`), never changing: the game's texts, "LDB-Load buffer" 69 MB and "LDB-Init inplace" 59 MB. To be looked at.

## What limits it

One thread. The client's render thread was at 92% of a core at about 60 to 65 fps (worked out from thread wakeups, not read), the main thread (which runs Flash) at about 46%, the graphics card at 12 to 27%. The job workers, about 1.5% each, have almost nothing to do. So whatever only relieves the graphics card (upscaling, smaller shadow maps, lower resolution) gains next to nothing here; fewer objects, particles and shadows drawn does.

The profile of that thread is flat, its largest function 3.6%: no single fix makes the game fast. Drawing batches about 26%, deciding what is visible (Umbra) 18%, particles 17%, inside DXVK 23% (upper bounds, they overlap).

Separately, the addon `watch` showed frame rates falling within 10 to 20 minutes in some sessions, for example from 97 to 32. Reloading the UI did not bring it back. Memory does not grow with it, so it is no plain leak. The cause is not known; places and fights were not kept the same. The recording of "Perf" is made to find it.

## What came of it (first round)

Everything is a switch of the addon "Perf", the proven ones on for somebody new ([perf-addon.md](perf-addon.md)). **This list was written before the measurements**; what the game said since stands at the end of a line or in "The result". The shares are samples of the render thread and upper limits; several overlap, so they must not be added up.

| Switch | What | At most | Reviewed |
|---|---|---|---|
| `instance` | the client's own drawing of equal things in one call, complete but switched off by its makers. Single until the shaders are ready | unknown, the largest lead: draws and uploads for models are 18.5% | twice |
| `cores` | render thread on the fast cores (it spent 26% of its time on slow ones) | 9% of its time, only with two kinds of cores | yes |
| `texlod` | textures of resting things are not sorted anew | 4 to 4.5% | yes |
| `latent` | visibility answers a frame later. **Breaks [the rule about who is seen](#the-rule-about-who-is-seen-read-this-before-you-build)** | 4.4% | yes, but this was found only later |
| `views` | the check "is this texture being drawn into" keeps its answers | 3.6% | yes |
| `hash` | quicker check values of render states, kept while they come again | 5% (its loops); less, by how much comes again | yes |
| `checks` | no question which thread this is at every step of drawing; since then also none about the memory of the process, 0.013 to 0.017 ms a frame | 1.9% | yes; the second part tests only |
| `box` | where things lie on the screen, in a tenth of the time | 1.5% | yes |
| `consts` | the numbers of each draw in one large buffer | 2 to 4%, estimated for roughly 3,500 writes a frame | yes, repaired since |
| looks | hidden steps of the game's own detail settings, one switch each | unknown | yes |
| `loadwait`, `scratch`, `smallcache` | against stutter, not for more frames | | yes |
| `spread` | new textures are unpacked over several frames instead of all in one | against stutter: steps of 7 to 18 ms become about 3 | game, 2 rounds each: longest frame 57 and 56 to 45 and 40 ms, frames over 50 ms 2 a round to 0; fps the same (2026-12-29, zone 3030) |
| `onesweep` | Flash looks through its memory once when all windows close, not once for each | against stutter: about 45 ms of a teleport's long frame, reckoned from recordings | written, tests not run yet |
| `latesweep` | that look waits for a quiet frame when windows close alone, one for several, and is left out for a file that came too late | against stutter: 14 to 60 ms out of a long frame, see [the hitches that are left](#the-hitches-that-are-left-2026-12-31-evening) | compiled, tests not run yet |
| `keepui` | windows that show only yourself stay open at a teleport within the zone | against stutter: a part of the 250 to 300 ms for closing and opening all windows; how much is not known yet | tested outside the game, not tried in it yet |
| `arrive` | who comes into view is made over several frames, possible enemies first | against stutter: 94 of the 184 ms after a jump pad proven to be this, up to 165 likely | game, once, its first version (2026-12-30, Agartha, pads, processors 94% busy): nobody missing; long frames 273, 128, 153, 122, 141, 225 ms without, 164 and 170 with. The second version, 16:29 to 16:36 the same day: the longest time for messages in a frame still 166 ms of 179, mostly because lists of movements made everybody at once. The third, of now, only in tests: 40 people, longest part 5 ms instead of 186 |
| `fetch` | the address of the file server is remembered, nobody waits while the network is asked for it, and a file that is waited for is taken when it is there | against stutter where files are still being downloaded: up to about 70 of the 101 ms of a teleport on a pad (likely), part of a frame of 231 | game, 2026-12-31, its first version: a frame of 109 ms with it on, as the first question still held the lock. Repaired since, tested with the client's own library and a server outside the game ([client/loading.md](client/loading.md#the-third-of-them-with-fetch-on)) |
| `logwait` | the lines of the game's log are written by a thread of ours, so nobody waits for the disk | against stutter while the disk is busy: stops of 384, 231, 135 and 40 ms of the main thread seen in one day (2026-12-31); nothing otherwise | with the client's own code outside the game, on a disk made slow and one that stands still; not in the game yet ([client/mainthread.md](client/mainthread.md#the-log)) |
| `givenup` | the loading screen and the end of the game do not wait for files whose download was given up; what really loads is waited for | against loading screens that hang for up to two minutes: in our own tests 102.8 and 129.9 s without, 7.0 and 10.4 s with it (2027-01-01); closing the game with many such files: 87.1 s of waiting without, 0.1 s with it, and the process ends by itself after 13 to 16 s instead of staying (2027-01-02) | in the real client in our own tests, not with Funcom's server ([client/loading.md](client/loading.md#a-file-that-was-given-up-2027-01-01)) |
| `loadsign` | the game's download sign takes the last number instead of waiting for the lock of the downloads | against stutter while files are being downloaded: one stop of 336 ms seen (2026-12-31). `fetch` is against the same wait and helps in more places | with the client's own two functions outside the game; not in the game yet ([client/loading.md](client/loading.md#two-more-of-them-and-what-they-have-in-common)) |
| `Notices` (in our interface, not in the DLL) | a find is looked up alone, the game's whole list is not read for its notice | against stutter: frames of 35 to 166 ms, about 30 in three hours of play (2026-12-31), part of them clean-up; how much of each goes is not measured | same answers for all entries of the stand-in, 1,119 entries read before and 0 now for two finds; not in the game yet ([client/uicode.md](client/uicode.md#a-find-reads-everything)) |
| `keeppics` | pictures of the game's own windows (`.tga`) stay once loaded, and a shorter way to ask whether a file is there | against stutter: opening such a window took 109 to 149 ms in one frame, about 60 of them for files; most of that from the second time on, reckoned | tested outside the game with the client's own code, not tried in it yet ([client/loading.md](client/loading.md#one-of-the-games-own-windows-opens)) |
| `mapback` | old pieces of the map given back at the end of the frame when the drawing thread holds its lock | against stutter: small, about 20 ms of a frame of 213 at the end of a cutscene, reckoned | tested outside the game, not tried in it yet |
| `keepscene` | the same windows only hidden during a cutscene, not thrown away and made anew | against stutter: a part of the 0.8 to 1.4 s of long frames at the end of a scene (four slow cores); how much is not known yet | tested outside the game, not tried in it yet |
| `splash` | the picture of a teleport is made in the one size that is looked at | against stutter: about 50 of 100 ms, measured outside the game | written, tests not run yet |
| `outside` | when all textures are wanted at once, pictures are unpacked before the drawing lock is taken | against stutter: 3 to 20 ms of waiting for each picture; how many come at once is not known | written, tests not run yet |
| `store` | the client's own store of unused files works | against stutter, unknown | game, zone 3030, a round each: 652 files (20 MB) came back with 128 MB, 1,340 (45 MB) with 256; the main thread waited 5 instead of 21 ms for files in the loading stretch; hitches and fps not better (2026-12-29) |
| `texkeep` | textures stay on the graphics card in case they come back | against stutter: at most 0.36 s in 170 s, and the 22 steps of 7 to 18 ms as far as their textures were seen before | game: 2,448 textures came back and spared 632 ms in 3 rounds, but the long frames were no fewer. Off (2026-12-29, zone 3030) |
| `trim` | after a change of zone the client gives back memory it no longer uses | addresses, not speed: `heap_back_mb` in `perf.csv` says how much, see [client/memory.md](client/memory.md) | game: 3 to 13 MB came back at a change of zone, too little to matter (2026-12-29) |
| `tree` | new things are sorted into the visibility tree without walks that change nothing | against stutter: some 10 ms in single frames of the recording, 0.4% otherwise | game: 99.6% of the walks left out; longest frame 42 and 36 ms. Small, could be chance (2026-12-29, zone 3030) |
| `lumps` | steps of detail change over several frames, only for what is in the picture already and beyond the reach of any targeting (65 m and more) | against stutter, unknown: it depends on how many of a lump change and how many appear | **before the limit**, game, zone 3030: 5,433 of 42,636 changes put off, longest frame 29 and 33 ms after 32 and 47; just after a restart, so not certain (2026-12-29). With the limit only tests: a lump while the camera goes on, the most changes in a frame went from 837 to 473, and to 401 with the camera 45 m out; by an estimate of 16 µs each 6 to 7 ms. **Nothing is gained when the camera leaps** (338 stay 338), nor where things appear. Off and not recommended until it is measured in the game again |
| `asked` | "are all textures there?" is asked again only every 8th frame once the answer was yes | 1.2%, both threads stand meanwhile ([client/mainthread.md](client/mainthread.md)) | game, zone 5060: +3.0% (0.5 to 5.5), the hand-over 0.54 to 0.28 ms (2026-12-29) |
| `copies` | what the client copies for its drawing thread is fetched from memory beforehand | 0 to 1% (estimate) | game, zone 5060, in place: no clear difference, 0.483 to 0.437 ms of its part (2026-12-29). Since then `CopiesEarly`, while the main thread waits: tests only: over cold memory both stand 0.02 to 0.03 instead of 0.12 to 0.16 ms, but the first way did as well there. A single round is worth nothing: what was asked for is lost again within one or two milliseconds |
| `unpack` | large pictures are unpacked by two threads of our own | against stutter: the single textures of 3 to 21 ms that `spread` cannot divide | game, with `spread` and `tree`: longest texture step 19.1 to 3.2 ms, waited 14 ms on average; frames over 33 ms in the loading stretch 3 and 2 to 0 and 1 (2026-12-29, zone 3030) |
| `shipped` | shaders the client refuses though they are right come from its file instead of being made again | against stutter: 994 of the 1,559 shaders made on this computer, 11 to 142 ms each; only what was never seen before ([client/shaders.md](client/shaders.md)) | game, two zones, one of them new: 122 ready-made ones used, 0.49 ms on average, 4.9 at most, 1 not in the file, none too late or damaged; the client still made 15 others. 38,411 shaders held, 227 MB, 1,526 of them used. No comparison with it off (2026-12-29) |
| `shaderroom` | shaders the client loads but never uses leave its memory | memory, not speed: about 200 MB inside its own heap (`shaders_mb` in `perf.csv`) | game, zone 5060 after a restart: 2,380 shaders and 13 MB held instead of about 38,000 and 226; `heap_mb` 537 instead of 929, `open_mb` 1,478 instead of 943, against another zone. When the addon started anew, 159 shaders were compiled within 30 s, the longest frame 1,102 ms; repaired since, the repair is not yet tried in the game (2026-12-29) |
| `nofreeze` | a shader nobody knew of is made by the second process while another one stands in for it | against stutter: the drawing thread no longer waits for most of them ([client/shaders.md](client/shaders.md#one-that-stands-in)) | tests only: with the client's own functions and the real compiler the stand-in was there at once and the right one 24 to 264 ms later, the longer the busier the computer was |
| `soundroom` | the sound begins with 64 MB, not 100 | addresses, not speed: up to 36 MB, see [client/addresses.md](client/addresses.md) | tests only: with the client's own code, also filled with more than it holds |
| `jobstacks` | the workers of the job system have 1 MB of stack, not 2 | addresses, not speed: 23 MB with 24 processors, see [client/addresses.md](client/addresses.md) | tests only |
| `stacks` | under Wine each thread gives back a stack that nothing runs on | addresses, not speed: about 88 MB with 94 threads, only under Linux, see [client/addresses.md](client/addresses.md) | tests only |
| `downloads` | one thread takes a breath of 1 ms in each round of asking for files that are being downloaded | processor time of up to half of the cores while something is downloaded, frames unknown ([client/allocations.md](client/allocations.md), section 1) | tests only: with the client's own job system and 10 or 60 files 816,000 and 1,323,000 turns in about a second became 5,200 and 31,700, the processor time of the helpers 5.4 and 5.8 s became 1.0 and 1.2, with the same orders; files that were there already took 0.6 ms instead of 0.01 to 0.2 (on a very busy computer 1 to 13 instead of 0.3 to 4) |
| `pointer` | what is under the mouse is asked once a frame, not three times ([client/mainthread.md](client/mainthread.md), 3) | 0.13 ms of the main thread, which sets the pace in about 8% of the frames | tests only |
| `held` | the meshes of a model are not let go and taken again in every frame if they are the same ([client/mainthread.md](client/mainthread.md), 2) | 0.3%, both threads stand meanwhile | tests only |
| `odds` | a search for a byte sixteen at a time, and a library not looked up by name again and again ([client/open-finds.md](client/open-finds.md), 3 and 4) | 0.2 to 0.3% | tests only |
| `texts` | a text is cut into pieces when it is first asked for, not all 395,025 at the start | memory, not speed: about 68 MB, see [client/addresses.md](client/addresses.md), section 8 | tests only |
| `bones` | names of bones that cannot have the mark for an effect are passed over at a glance | against stutter: up to 4 ms in the frames in which many characters appear, 0.02% otherwise ([client/data.md](client/data.md), section 1) | tests only |
| `gather` | Linux puts the client's memory into large pages while a zone loads ([platform.md](platform.md), section 1); nothing under Windows | 4 to 13% of the drawing thread is spent looking up small pages (counted in Agartha, 2026-12-29, times an estimated price); less can be won | tests only |
| `steps` | the heap grows by 2 MB instead of 64 KB, so that Linux can use large pages from the start ([platform.md](platform.md), section 1); under Windows only fewer requests | a part of the same 4 to 13%, not to be added to `gather` | tests only: the client's own allocator, also with three threads at work |
| `query` | **does nothing**: DXVK flushes either way for these queries. Kept as a control for the comparison | 0 | yes |

**Taken out: `symbols`** (2026-12-30). It let go of the names of all functions, about 100 MB of addresses. The game needs them for a report of its own: at the first change of character a check in its shadows fails (`ShadowmapsPool.cpp`), with or without us, and the drawing thread writes a report about it while it holds the drawing lock. With the names gone it had to read them all again there and never came back, so the game stood still for good. See [client/loading.md](client/loading.md), "The freeze at changing characters".

Dropped after a close look: threading particles, visibility or batches (shared lists that cannot be proven safe), a lower rate of particles (could delay markings of attacks on the ground), skipping the advance of the hidden ability bar (it could come back half set up), one XML object for `state.xml` (broke buying), skipping equal constants (some code writes past the client's copy), the points of a new mesh converted without the lock for drawing (built as `points`, taken out on 2026-12-30: the files bring the finished result, 0 parts converted in zones 3030 and 3130; [client/models.md](client/models.md), 2).

### Second round

Where the time of the render thread goes, from one recorded scene (inclusive, the parts overlap): particles 19.6%, visibility 13.5% (with its queries and depth passes about 22%), colour pass about 23%, depth 8.9%, lamp shadows 6.5%, sun shadows 3.3%, Flash 4%. No single function takes more than 3.6%.

| Switch | What | At most | Reviewed |
|---|---|---|---|
| `consts` | numbers for drawing go into one large buffer instead of new memory for each draw | 2 to 4% (estimate) | twice |
| `hash` | now remembers what comes again, and rests where little does | 2 to 3%, depends on the scene | twice |
| `checks` | 733 questions "is this the right thread?" are jumped over | 1.9% | yes |
| `box` | the box of a thing on the screen, same result in a ninth of the time | 1.5% | yes |
| `distances` | the look at the distance of 5,000 things a frame, fetched from memory beforehand | 1.5% (estimate): with cold memory it took a half to a quarter of the time, in the cache 10 ticks a thing more | tests only |
| `math` | five slow sums done quicker, on the drawing thread only ([client/math.md](client/math.md)) | 1 to 1.5% (estimate) | tests only |
| `twice` | large fixed models are drawn into the depth once; the client does it twice in a row | 2 to 3% | yes |
| `onceonly` | the numbers and textures of a part are put together once for a drawing in colour, not twice | below 1.4% in a busy place, 0.3% in a quiet one; part of it is exempt | tests only, see "Blocks built for nothing" |
| `keepblocks` | these blocks stay from frame to frame while nothing they are made of changes | 1.5 to 2.5% in a busy place (estimate), next to nothing in a quiet one | tests only, see "Blocks built for nothing" |
| `lists` | short lists sorted by hand, the three lists of all models searched eight entries at a time ([client/lists.md](client/lists.md), 1 and 2) | at most 0.8% (estimate); perhaps a long frame at a change of zone | tests only: a list of 4 things 2,360 to 870 ticks, a model out of three lists of 10,000 19,300 to 3,950 |
| `told` | groups of things to draw tell when something is new, instead of being asked in every frame ([client/less.md](client/less.md), A) | at most 0.34 ms a frame, 3.3% of the drawing thread in Agartha at 88 fps, 0.26 ms at 30 fps; at most 1.6% more than `ahead` | tests only: with the client's own functions the same groups, order and tree in 1,500 frames, nothing missed in 4,000 with three threads. `news` has to say 0 in the game first |
| `tide` | no waiting for the answer about water while it is in view ([client/less.md](client/less.md), D) | at most 0.18 ms a frame near water, 0.05 on average (samples), only while it is in view; hardly anything if the card answers three frames late | tests only: water never missing, with answers 0 to 4 frames late |
| `sunglow` | no waiting for the answer how much of the sun is in view ([perf-addon.md](perf-addon.md)) | in one hour of 2026-12-30 the wait was in 65 long frames, about 3.4 s of 140 s, the longest 0.25 s. Between them: not known | tests only: answers 0 to 5 frames late, or none |
| `cold` | changes nothing, times the first read of parts in a list | costs a little | tests only |
| `blocks` | changes nothing, counts whether `keepblocks` would have been right | costs time | first version ran in the game |
| `shade` | no lamp shadows of figures whose shadow cannot reach the picture | below 6.5%, only near lamps | yes |
| `lampfar` | no lamp shadows of figures beyond 30 m | looks | yes |
| `first` | the two main threads go first on a busy computer | 0 to 10%, nothing on an idle one | yes |
| `passes` | changes nothing, times the parts of a frame | | twice |
| `starts` | changes nothing, counts files that wait because of the limit of 100 a turn, and loaders with nothing to do meanwhile ([client/data.md](client/data.md), section 3) | | tests only |
| `physics` | changes nothing, counts how long the main thread waits for the physics ([client/loading.md](client/loading.md#the-wait-for-the-physics)) | costs next to nothing | game: 0.33 to 0.36 ms on average, longest 9.6, so not worth work in Agartha |
| `letgo` | changes nothing, counts the textures that the drawing thread gives back for the interface | costs next to nothing | not in the game yet |
| `reads` | changes nothing, counts the files that the main thread reads from the disk itself | costs next to nothing | tests only |
| `lockwait` | changes nothing, counts who waits for the lock for drawing and how much of it falls into long frames ([client/models.md](client/models.md), 2 and 3) | costs a little | tests only |
| `news` | changes nothing, counts whether groups of things to draw could tell their news instead of being asked in every frame ([client/less.md](client/less.md), A) | costs a little | tests only |
| `groups` | changes nothing, counts groups of equal things in the colour of the picture, why they are not joined, and changes of material ([client/visibility.md](client/visibility.md), 2 and 3) | costs a little | tests only |

Closed in this round: another allocator (0.2% of the render thread), locks (no contention seen), a deeper queue between the threads (needs a second copy of everything to draw), effects hidden by walls (the client's data does not tell smoke from a marking that warns of an attack), sun shadows in turns (distant ones are kept already), lamps in turns (they share one texture), anything in Proton or DXVK's options.

**Is 30% possible?** Yes, see "The result" at the top. What we thought before: not known until it is measured. The gains overlap and must not be added up: `instance` removes draws that `consts` and `hash` make cheaper. Without `instance` it is unlikely. What to build next should follow from measurements (`passes`), as the obvious places are used up.

A warning before the 32-bit address space runs out would not make it faster, but might save a crash: 3.7 of 4 GB were used at the highest.

## More processor cores (2026-12-29)

In zone 3030 at about 134 fps the render thread uses 93% of a core, the main thread 47%, the client's job workers about 3% each.

**Direct3D calls on a thread of ours: not built.** 26.6% of the render thread's samples lie outside the client's code, but only 11.7% (about 0.77 ms a frame) is work that could move; 8.9% (0.6 ms) is waiting for visibility answers, about 4% our own Perf. The work comes in bursts, most of it after the last wait, so in a simulation on 5,818 recorded frames a second thread saves 0.2 to 0.3 ms, 0.4 at best, and nothing on a slow core. For that every call of the context would need a hook, and `consts` and `instance` reduce the same work.

**What came out of it:** the waiting. About 0.46 ms is the loop at 0xDA13D2, which `latent` is made for (not measured yet), and about 0.14 ms a loop at 0xD57820 that asks whether water is to be seen, which `tide` was built for later. All of these are estimates from samples.

**`latent` can move a wait instead of ending it.** The drawing thread waits for the card at 0xDA13D2, and right after that part of the frame at 0xC78FC0 for how much of the sun is in view, a question from the frame before. With the first wait the card has caught up, and the second answer should be there. Without it (`latent`) the second wait can show instead, up to 0.25 s. This order is read from the client. In the game all 65 long frames with the sun's wait had `latent` on, and two stretches without it had none, but other switches changed too, and nobody knows whether the sun was in view then. So this is likely, not shown. `sunglow` takes the second wait away as well; what the card is behind then shows in `c_rest_ms`, if anywhere.

## Would not help

The "4 GB patch" (already set), another allocator, timer resolution, thread priorities, less logging, filtering repeated render states (the client does), async shader patches (the pipeline library does it), moving drawing to other threads (the client forbids it all over).

## Not known

How it is in fights and crowded places, what loading a zone costs, which render passes cost most, anything on Windows, and why the frame rate falls over time.

## Measured in the game, 2026-12-29

Agartha, standing still, Ryzen AI 9 HX 370 and RTX 5070 Ti Laptop under Proton, one evening on one computer:

| | without | with | |
|---|---|---|---|
| `query` (control) | 74 fps | 74 fps | no clear difference (-2.1 to +2.7%), as it should be |
| `all` | 76 fps | 90 fps | **+18.4%** (+16.0 to +20.9) |
| `cores` | 74 fps | 74 fps | no clear difference (-2.7 to +4.9%) |

The graphics card was about 30% busy, so the drawing thread sets the pace.

**The stutter once a second was the Flash engine's garbage collector.** While a story scene had unloaded all windows the long frames stopped; with only our UI unloaded (`/setoption SwlPadBar false`) they went from 72 in 30 seconds to 0, the slowest 1% from 19 to about 60 fps, and the main thread from 5.2 to 2.0 ms a frame. Samples of the main thread (4,000 a second, 25 seconds, 28 long frames of 58 to 71 ms) had 76% of these frames in the collector at 0x11BE7A0, called from 0x1334C30, which decides once a frame. It counts objects that may belong to a ring (`+0xC`), and cleans up above a limit (`+0x3C`, here about 1,550, never below `+0x58`, 1000). That was reached every 0.7 to 1 second; each time it walked through our whole UI and freed 280 to 480 objects.

Two changes: `SwlPadBar.poll` and `SwlPadLogin.poll` made a new `XML` for each question whose `onLoad` held it in turn, a ring each time, and now use one object for all; and `src/sweep.h` lets the collector run only in a quiet moment.

Also seen: the first visit to an area compiles shaders (22 in half a minute, frames of 90 to 130 ms); a change of zone ends with about 2 seconds in which the windows are loaded, ours among them; open addresses fall with new areas (1,177 to about 640 MB in 50 minutes) and then stay about there, also with our UI unloaded.

**Every element of a window costs time, also while the window is closed.** The Flash engine keeps a short list of what moves; each time a script anywhere sets or deletes an `onEnterFrame`, it goes through all elements (0x123E5A0) to make that list anew: 4 to 5 ms with our UI, up to 13, and 1 ms without it, 85 times in 50 seconds of running. It also walks a list in every frame that had about 4,700 entries with our UI and 40 without, most likely the text fields. Standing in the hub the main thread needed 6.6 ms a frame with our UI and 4.1 without. So a window has a constructor for what must be there from the start (state, signals, its clock) and `make()` for its parts, called by the first `show(true)`. New windows are to do the same; the scene `elements` counts and has a limit. `ui/SwlPadIdle.as` takes away what has been closed for five minutes (one minute while more than four are built) and puts a new, empty window in its place, so what a window has to remember for longer belongs in the settings or a static; its `stop()` must leave nothing behind. A new window goes into its list, unless it keeps track of something while it is closed.
## Third look: running, Flash, crowds (2026-12-29)

From three recordings of the main thread (50, 34 and 44 seconds, one computer) and the client's code. **The two new switches are not measured in the game yet.**

**Read recordings by real frames.** A stretch in which the main thread is busy without a pause can be several frames, so the "15 to 28 ms" of the earlier list were often two to four frames added up. Told apart by the steps of the client's own frame loop, 50 seconds of running (100 fps) had six frames above 28 ms, and in five of them the main thread worked only 5 to 7 ms: it waited for the drawing thread. Hitches while running have to be looked for there next.

- **The unknown load while running** is the player's own character: moving it with collision against the world, and a second time as the server is thought to see it, to decide when to send the position. It rose once, for 0.2 seconds, by 3 to 4 ms a frame, probably while pushing along something complicated. It decides where the player stands and what is sent. Not to be touched.
- **The heaviest single frames of the main thread** are messages of the server, mostly characters that come into view: 6 to 25 ms, 13 times in 50 seconds. The client has a limit of its own for that loop, one second. A lower one would spread them, but would also hold back later messages, perhaps the warning of an attack. Not built.
- **The full pass of the Flash engine** (after each time some clip gets or loses `onEnterFrame`): 4 to 5 ms, up to 13, two to seven times a second. A frame with one is 1.6 to 2.4 ms longer. It also cleans up elements the short pass never visits, and text fields join by the focus without telling anybody, so a cheaper replacement cannot be shown to do the same. What helps is on our side: fewer elements, and clips that keep their `onEnterFrame` and return at once instead of setting and deleting it.
- **The list of text fields** costs 8 to 12% of the main thread, nearly all in one instruction that waits for the memory: about 0.6 ms in every frame for 4,700 fields. The table of Perf also has moments with only 2 to 40 fields, so nearly all of them are probably ours. `walk` makes the waiting shorter; windows that are built when first opened take away the reason.

**What one other person costs**, from 174 lines of `perf.csv` (figures count players and characters of the game alike, and a full place has more of everything, so this is an upper estimate, not a measurement): about 0.04 to 0.05 ms of the main thread and 0.05 to 0.1 ms of the drawing thread, and 8 to 9 draws. If 40 of the 80 in Agartha were hidden, that would be 2 to 4 ms of a drawing thread's 11 to 14.

**The client hides other players by itself:** every two seconds it asks for everybody within 80 m, passes over characters of the game and hides players beyond its own distance. `crowd` stands at that question and uses the client's way of hiding, so nothing new is done to a character. `/perf ab crowd` in a busy place gives the true cost: the gain divided by the number hidden, which is in the log.

## Visibility and the lists of things to draw (2026-12-29)

From 44 seconds of samples of the drawing thread (zone 3030, about 137 fps, about 6.8 ms of work in a frame of 7.3 ms) and the client's code. A share of 1% is about 0.07 ms.

| In this order | Address | Share | Kind |
|---|---|---|---|
| all groups of things to draw: does one need something? | 0xDA5170 | 15.2% | waits for the memory |
| particles | 0xC60A30 | 26.3% | computation, and uploads |
| detail by distance, 5,000 things a frame | 0xD99160 | 4.1% | three quarters of it waiting for the memory ([client/math.md](client/math.md)), `distances` |
| visibility for the main view (Umbra) | 0xDCED40 | 17 to 19% | see below |
| collecting what is visible | 0xDCF360 | 0.9% | computation |
| shadows of lamps and sun | 0xD7BF20 | 4.4% | draws |
| light | 0xDCF520 | 1.6% | draws |
| colour | 0xC624F0 | 10.0% | draws |
| Flash | 0x512460 | 8.0% | draws |

The rest is small parts, and about 10% that could not be told apart.

**Visibility cannot go to another core.** All samples with Umbra in them are 20.2%: 7.4% Umbra itself, 4.2% drawing depth that Umbra asks for in the middle of its way through the scene, 3.5% waiting for the graphics card's answers that decide where it goes next, 5.1% other questions back to the client. So it draws, waits and computes in turns, on Direct3D's one immediate context. Each call into Umbra also takes one lock for the whole library (0x1B68178), so two views could not be worked out side by side anyway. And there is nothing to put beside it: after the main view, all other views together (sun, lamps, mirrors) take 0.07%, 5 microseconds a frame.

**What the client can run beside the drawing thread, it does already.** Its settings have `thread.Enable`, `thread.Sunlight` and `thread.WaterQuery` (on), `thread.PostDepth` (off: the collecting, at most 0.06 ms, and it has to be waited for soon after), `thread.SyncRenderables` and `thread.UpdateScene` (off, and nothing asks for them: left over). Jobs go to the job manager through 0x465510 and are waited for with an event each.

**What was found instead:** the first line of the table. The function walks a sorted tree of all groups and waits for the memory at each, 1 ms a frame, for three questions that nearly every group answers with no. More cores would not help with that, asking the memory for many places at once does. The switch `ahead` does so. On made-up trees of 2,000 to 20,000 groups the way through took a quarter to a third of the time (0.4 to 1.0 ms became 0.11 to 0.29 for 5,000 to 10,000), so 0.6 to 0.8 ms a frame are to be expected, 8 to 12% more frames while the drawing thread sets the pace. If one group or more needs something the client goes through itself as well, over warm memory; then it is about 0.3 to 0.6 ms (4 to 9%). How often that is, the samples cannot say: at least in 90 of 6,028 frames, perhaps in most. The log counts it. **Not measured in the game yet.**

## Particle effects on several cores? (2026-12-29)

From today's samples of both threads (zone 3030, 134 fps) and the client's code; addresses with base 0x400000. **Answer: no, but most of what threads would have won can be had without them.** The switch is `sparks`; it is not measured in the game yet.

**What it costs.** All effects together 26% of the drawing thread, 1.7 ms a frame; the client's own clock says the same (`c_particles_ms`). It is one pass, 0xDAA040: first the models that moved since the last frame (0xDA9E20, 1.5%), then each effect in view (0xDA9C00 calls 0xCC29B0, 24%). In an effect: flat particles (0xD21DA0) 2.8%; models as particles (0xCC3120, one 0xDEE070 for each) 17.9%, of which moving their skeletons (0xD04CB0) 6.1%, placing them in the world (0xD4EA00) 4.6% and colours 2.7%. The corners of flat particles are not made here but when drawing, and nothing of this pass is sorted or drawn.

**Why no threads.** Each particle with a model is an object of the world, and working it out changes things that belong to all:

- a list of the models that moved (0x1BDF9A4) that grows without any lock (0xDA4130)
- the visibility engine's own state, when a model is placed (0xDA3710)
- one lock for the parts of all models (0x26C2408), taken for colours, transparency and place, so several threads would mostly wait for each other
- two random numbers without a lock (0x1BD8C8C, 0x1BD9380), used for each new particle, and new and deleted objects
- the client asks at each of these steps whether it is the right thread

Only the movement of the skeletons is pure arithmetic for one model: it reads files that do not change and writes to its own model. But the next step needs its result at once (the size of the model, for its place), so it can only go to another thread if its time and weights are worked out beforehand and all particles are put off to the end of the pass. That leaves about 0.42 ms a frame to share, perhaps 0.2 to 0.3 ms to win, for a second copy of the client's rules, and a slow core could hold up the frame. Not built.

The client's job manager (0x466A40: a function and what to give it) is made to start something and forget it: one queue with a lock for all, and no way to wait for a single job was found.

**What it really waits for** is the memory: about 0.6 ms of the pass is spent at the first look at one more small object, some 35 places in the code, each 3 to 60 microseconds a frame. `sparks` asks for them early, for several effects at once. Our own `texlod` is among them: the look at textures at rest is 2.8% of the drawing thread, almost only waiting. In a made-up world of 200 particles the hint took away about two thirds of the waiting, its own time included; what it does in the game has to be measured.

**What `sparks` may read.** It runs before the client's own checks, so it makes the same ones itself: whether effects are worked out at all (0x1B9678D), which effects surely have their turn (seen in this frame or the last by the number at 0x2564748, or waiting for over half a second), when flat particles and emitters begin, which particles in a list are over or over 1000 m from their start, and which are done. All of it with the client's arithmetic on the same numbers, before the client changes them. Two things cannot be known beforehand, and stay read under weaker conditions than the client's:

- the material of a part (+0x2C) and its box, the numbers of its textures (+0x7CC) and their entries, and the visibility object of a model (+0x13C): the client reads them only if the particle's place has changed by more than 1e-10. It has no other check before it does, so they have to be valid for any model that is alive. We ask in addition whether they are null
- another thread that deletes something without the two locks: the client says at each step that only this thread may

**If a place is gone all the same** the game goes on: a handler of exceptions (vectored, there only while the switch is on) takes a failed read of our own code on the drawing thread while it is in the hint, and nothing else. The thread goes on where the hint was called, with the registers and the stack of that moment, gives back the locks it has, and there is no hint any more until the switch is set again; the log says so once. The net cannot help if a place was given to something else in the meantime: then the hint reads nonsense, which only ends in wrong hints, as all its lists and loops have limits. The one exception would be the manager of textures, whose lock is written to; it is made once and stays.

**Left over:** the last step of a skeleton (0xD05280, 2.1%) keeps the size of the model in memory at every bone and waits for it each time; the same arithmetic with the size kept in registers would save perhaps 0.03 to 0.06 ms. Too little to be seen in a comparison; now part of `math`.

## Keeping files outside the game's memory (2026-12-29)

The idea: hold files the client has read in memory outside its 4 GB, and hand them back when a place is visited again. **Not built: nothing that sets the pace waits for files.** From the client's code, 170 seconds of samples of both threads on a route that loads much, 547 lines of `perf.csv`, and reads of 500 random files, all on one computer.

- **Who reads.** The two main threads only ask for a file (0x94B810) and go on. In 310,784 samples of the drawing thread and 173,952 of the main thread not one is inside the reading of files (0x872B70 to 0x873700). Samples do not see a thread that sleeps, but `c_load_ms` does for the main thread: with 10,000 and more new meshes in 30 seconds it waited 5 to 29 ms in all, in 20 of 22 lines (the other two, 251 and 301 ms, were changes of zone). Long pauses of the drawing thread next to file code: 11 ms in 170 s.
- **Little to unpack.** No file looked at is packed as a whole. The client knows such ones (`IOg1`, `IOz1`, `IOz2`), but for the way from the publisher to the disk; none of up to 60 files of each of the 18 largest types that are downloaded had one. Inside, the shapes of the ground, particle effects and most Flash files are packed with zlib; ground and effects are unpacked by the loaders, not by the two main threads, in 0.02 to 0.3 ms each. Which thread does it for Flash is not known ([client/data.md](client/data.md), section 2). What costs time with textures is done on the drawing thread after reading (`spread`).
- **What a second store would save** is the disk: 1.1 ms for a middling texture and 0.6 ms for a mesh the first time, 0.03 and 0.01 the second. For 250 MB of textures about 1.2 s of reading, on the loaders' threads. Things could appear a little earlier; no frame gets shorter. Changes of zone, where the main thread waited up to 0.9 s, are the only place where it might be felt.
- **Linux does keep these files.** An earlier count said 11 to 13 MB of the 35 GB; counted again in the evening it was 2,320 MB, with the game running. So a file read once mostly comes from the computer's memory the second time, outside the 4 GB. See [client/memory.md](client/memory.md), 6.

The client's own store for such files keeps nothing, because of two mistakes: next section.

## Keeping what comes back (2026-12-29)

From the client's code, 170 seconds of samples of both threads on a route that loads much, and the lines of `perf.csv`. Nothing here is measured with the switches on yet.

**The client's own store: a bug, repaired by `store`.** On a timer (500, so probably twice a second) the client looks at the next 500 things it has loaded (0x94D8B0) and collects what only the store still uses. After the last it decides; its own log text calls the two ways "released" and "kept".

- It releases a thing if last use (+0x74) + 1000 x time to live (+0x78) is later than now (0x94DBD3). Now is the time in seconds (0x119670E divides by 10,000,000) minus the start of the client, last use is written from the same two (0x94BC38, 0x962F04), and the time to live is 65,535 or, for some, 1,800. So everything is released for the first 20 days. Not only the unit is wrong: also with the right one it would release what is not too old and keep the rest.
- It sorts by last use, the oldest first (0x94D870), and keeps until the limit is full. So the latest would have gone.
- The proof is in test/findperf.cpp: the client's own code, run on 280 made-up things without a user, releases 280. With `store` the latest 128 MB stay.

What a kept thing still has: a mesh (`RDBMesh_t`) owns its parts with their buffers on the graphics card and gives them back only when it is deleted, so it comes back finished. A texture keeps only its small version, as the client gives up the full one as soon as nothing shows it (0xD6CCB0). Hence `texkeep`.

**Textures: `texkeep`.**

- *What lets them go:* distance (a thing gets its full texture at a distance that follows from its size on the screen, and loses it 10 m further away), the last user going, and a limit of 512 MB for all. Age plays no part. A larger margin than 10 m would only help with the first.
- *Which is which:* the number of the file (24 bytes), how it is used, and how many sizes the settings leave out.
- *Addresses:* `tex_mb` from 192 to 448 cost 14 MB of `open_mb` at most. Strong evidence, not proof.
- *What is spared:* the unpacking on the drawing thread, 361 ms in 170 s. Nearly all of the 22 long steps were single textures that are not in the client's own format, 11 to 15 ms each. The ground uses such: 256 x 256 as PNG. The file is still read, by other threads.
- *Not known:* how many of the long ones come back. The log of `texkeep` answers that.

**Unpacking on another core: `unpack`.**

- *What takes the time:* of 20,976 textures on the disk 20,869 are in the client's own format and cost next to nothing. The rest are 65 TGA, 36 PNG and 6 DDS; the 38,620 pieces of the ground are all PNG, 256 x 256. Of 22 long steps 19 had a PNG and 3 a TGA, the TGA being the longest. Another 16,292 textures are not on the disk here and were not looked at.
- *Where in them* (real files, the game's d3dx11, DXVK, at the lowest priority): a piece of the ground 1 to 2 ms to ask what it is, as d3dx11 decodes it for that already, and 2.3 to 3.6 ms to make it, half of that for the smaller sizes. For TGA nearly all goes into the smaller sizes (`D3DX11FilterTexture`): 1.2 ms for 256 x 256, 9 to 10 for 1024 x 512, 18 to 27 for 2048 x 512. Nothing is compressed; copying is small.
- *What can move:* the client makes its device without `SINGLETHREADED` (0xC73D53), so other threads may make textures. `D3DX11CreateTextureFromMemory` was watched: of the device it only calls `CreateTexture2D`, never the context. Three threads at once made 4,375 textures without a wrong one. `FilterTexture` needs the context, but a DDS in memory loaded by the first function gives the same smaller sizes, bit for bit. `D3DX11CreateThreadPump` was not taken: it wants to be served on the drawing thread, and has no priority or limit.
- *Where it waits:* in the client's own queue, as with `spread`. The queue is only touched during the client's step, under its locks. A worker has its own copy of the file, so the client may drop the texture at any time.
- *Attacks on the ground:* effects use the client's own format. The few PNG and TGA that could be part of one (glows, clouds) are left out: only the ground and 50 pictures that were looked at one by one are taken.
- *Checked* with test/unpack.sh, and once with 50 + 300 real files: all the same to the last pixel. For the drawing thread a piece of the ground went from 1.9 ms to 0.1 (middle; longest 17.4 to 0.6), the 50 others from 15.8 to 0.3 (longest 265 to 4.3).
- *Not known:* how it does in the game itself, and on Windows with its own Direct3D.

**Meshes: no cache of our own.** `meshes` in `perf.csv` does not count new ones: it goes up each time a model gets one of its meshes (0xD1A606), also one long loaded. That took the main thread 0.2 s in 170 s, and a cache would not spare it. Making the buffers took both threads about 2 ms together, giving them back about 25 ms on the drawing thread; the rest happens on the loaders' threads, which were not sampled. They go when the last model lets go of the file, through the store above, and `store` keeps them with their buffers. What it can spare is loading, so that things appear sooner, not long frames. What the buffers cost in addresses could not be told from `perf.csv`.

## Blocks built for nothing (2026-12-29)

**Measured in the game the same day: not worth it.** `blocks` found no wrong picture in about 9 million cases over two and a bit quarters of the parts, and `untold` named only +0xE0 and +0x6A4, which the check covers. But `/perf ab` in zone 5060 shows no difference for `onceonly` (-3.7 to +2.0%, 244 builds a frame left out) nor for `keepblocks` (-2.8 to +2.2%, 661 kept and 693 built): a build takes only 0.15 to 0.23 microseconds, and a check 0.05 to 0.08. Both stay off.

The study is in [client/drawing.md](client/drawing.md), findings 1 and 2. Finding 1 is the switch `onceonly`, finding 2 is `keepblocks`: the client declares the block of every ordinary part out of date in every frame, without looking whether anything changed.

**The first run of `blocks` in the game** (5 minutes, about 42,000 frames: Agartha, a change of zone, one round in zone 3030; whether there was a fight is not known):

| | |
|---|---|
| second builds unlike the first | 0 of 1,255,408, so `onceonly` passed |
| first builds looked at (a quarter of the parts) | 4,329,138, about 410 a frame for all parts |
| came out as before, nothing announced | 4,203,711 (97%) |
| came out differently, nothing announced | 351, all "the part itself", all kind 2 |
| unclear | 912,052 |
| builds a frame | 0, which was a mistake of ours |

- **The 351.** A repair that trusts the client's announcements would have shown these wrongly. One cause is certain from the code: the build changes the part itself ("The build changes the part" below), so the build after that comes out differently and nobody has said a word. That it explains all 351 is likely, not shown; the old count did not keep which field it was. `blocks` now names the fields. If it is this one, the line says `+E0`.
- **Unclear.** The client collects parts once for each list (depth, shadows, mirror, colour), and each time clears the byte without looking. If a part is collected twice before it is built, the second time finds the byte cleared by the first, not by somebody with news. The watcher now compares what the build would read at both times: if it is the same there was nothing to announce. What is left as unclear has really changed in between.
- **0 builds a frame.** The client's sum at 0x1BBD964 does not grow over the frames as we had assumed. Both switches now follow the counter 0x21556DC itself, before and after each list, and know that it starts again from 0. Builds after the last list of a frame are missed, so the number is a lower bound.

**How `keepblocks` decides.** It does not ask whether a change was announced. Before each build it takes a check value of everything the build reads, and the block stays only if that value and the block's running number are those of the last build. So it does not matter who changed what, or whether they said so. What the build reads was found by following every way through 0xD0B540 with all registers:

| read | handled |
|---|---|
| the part: +0x64, +0x70 to +0xBF, +0xD4, +0xE0 to +0xF3, +0x100 to +0x2BF, +0x340, +0x350, +0x408, +0x6A4, +0x7E0 | in the check value |
| two flags of the parent (0x2000110 at +0x16C), 0x256471A, 0x256471B, 0x1B96AE4, 0x256450D, width and height of the picture drawn into (0x21554E0, 0x25645E0) | in the check value |
| surroundings for a mirror picture (0x256470C), the time (0x2564514) | such parts are always built |
| passes 0xD, 0xE, 0xF, 0x29, 0x2C (textures, more of the parent) | always built |
| kinds 0x1A, 0x1B, 0x16; a mesh of its own choice (+0x330); an impossible number of rows | always built. Effects and markings on the ground are among them |

The two functions that take the finished block for a draw (0xDC27B0, 0xDD5240) only read it, but for what is worked out from it (0xDC24D0). What they call was not followed to the end; `blocks` watches that, too, as it compares the block as it lies there before the build. A kept block gets a new running number and is left to the last byte as a build leaves it, so that part is worked out again and no pointer to a state of Direct3D from an earlier frame is trusted.

**What it would gain.** The builds at sorting time are 0.41 to 0.45 ms of a busy frame. With the client's code outside the game the check takes a quarter of the time of a build, all in the cache. In the game both wait for the memory of the part, so the difference is smaller. That leaves about 0.2 to 0.3 ms, **1.5 to 2.5% of a busy frame**, and next to nothing in a quiet one (0.05 ms at most). This comes on top of `onceonly`. Not measured.

**What `blocks` says now.** It builds everything as the client does and asks at each build what `keepblocks` would have done, with the very same code. `keepblocks` keeps nothing while it is on.

- **of N: kept A and B**: of N first builds A would have been left out; and B of the second ones (none if `onceonly` is on).
- **WRONG**: kept, but the build came out differently. **Must be 0.** One case means the build reads something that is not in the table above. The kind follows at the end.
- **exempt**: always built. **in vain**: built, though the same came out; something changed that did not matter.
- **second, unlike**: the check on `onceonly`. Must be 0.
- **check, build**: what one of each costs in the game. The gain in a frame is about 4 × A × (build - check) - 4 × (N - A) × check, divided by the frames.
- **untold**: changed without a word, and in which fields of the part most often (`+E0:351`). No danger to `keepblocks`, only the answer to what the 351 were.

**Before `keepblocks` goes on for anybody:** `WRONG` 0 over at least three zones, one of them indoors; water with a mirror picture; day and night; a fight; a crowd; changing clothes; every graphics option changed once; and all four quarters of the parts (each switching on takes the next). Then somebody looks at the picture.

**The build changes the part.** This is what the test of `onceonly` found. At 0xD0F48D the build takes bit 7 of the part's +0xE0 and sends it as 0 or 1. Then it sets the bit for good if +0x2B8 is above 0.5 (0xD0F4CA). So the first build after that value has risen sends 0, and every later one 1. The client draws after its second build and sends 1 at once; leaving that build out would show 0 for a frame. `onceonly` therefore builds every part above 0.5 as before. `keepblocks` needs no such rule: the bit is in its check value, which is taken before the build, so the next build is not left out. What the value stands for is not known, nor how many parts have it; the more, the smaller the gain. The build's only other lasting change to a part, bit 0 of +0xE4 (0xD0F7F4), comes out the same however often it is done, and the build does not read it. In the passes 0xD, 0xE and 0x2C the build asks for sizes and contents of textures, which another thread may just be loading, so these are built as before, too.

**How it is tested** (`test/findonce.h`, alone with `ONLY=onceonly test/wine.sh findchat`): the client's own code sorts, builds, and builds again 120 made-up parts of 30 kinds for 600 frames, three times from the same start: twice as the client is, once with the switch. Each time the free stack and the block's memory are filled with another number first. Where the client alone differs from itself, it sends something it never set: the rows above, and the last 8 of the 48 bytes that 0xD24030 fills. Everything else must be the same with the switch, and is, in all of about 190,000 draws. Without the rule for +0x2B8 the same test fails, always at that one number. Not covered: real parts, textures and bones, what 0xD81BE0 does for things on the ground (exempt), and virtual calls between sorting and drawing.

`keepblocks` runs through the same frames, with `onceonly` and alone: 0 of about 190,000 draws differ each time. Between frames parts change with and without a word, blocks are replaced, options and passes change. A second test asks whether the check value knows everything: for parts of 26 kinds in 10 passes every single word of the part, its parent, the picture drawn into, and the numbers around is changed three times and the block built each time. Of 1.7 million changes 203,536 changed the block, and the check value saw every one. With 16 bytes taken out of the check value on purpose it fails at once and names the two fields.

`onceonly` asks whether a block is from this very list. A kept block gets a new running number, so the two go together.

## A whole run: `/perf record`

Step by step for the player: [trials.md](trials.md#0-one-whole-dungeon). Code: `addons/perf/rec.h` (files and arithmetic, tested in `test/rec_test.cpp`), `record.h` (the thread that writes), `scripts.h` (the time of the scripts), `ui/SwlPadRecord.as` (what our interface says of itself). In the stand-in game: `test/record.sh`; in the player: `test/ui/scenes/record.mjs`.

**What it does.** `/perf record` begins, `/perf record stop` ends. For that time it looks at the threads in long frames as `Watch` does, already from 18 ms on, reads the client's own times, counts the scripts, and starts the meter of our interface. All of it is taken back at the end. The count of the scripts leads two calls of the client through us; `RecordScripts=0` in `addon.ini` leaves that out and records all the rest. The waits for downloads lead eleven more through us, one where the client waits and ten where it makes a figure; `RecordDownloads=0` leaves those out. It goes on when the addon or our interface starts anew. A game that broke off leaves its folder, and the next start makes the report of it and says so once. It ends after two hours (`RecordSeconds` in `addon.ini`), or when the login screen has been there for five seconds.

**The files,** in `swlpad/addons/perf/recordings/<date and time>/`. In all of them `t_ms` is the time since the beginning, by one clock:

| File | What |
|---|---|
| `report.txt` | for people. Its first line says how busy other programs were |
| `frames.bin` | every frame, two bytes each (0.02 ms), and once a second the time and whether there was a fight, a loading screen, another window in front |
| `scripts.bin` | for every turn of the main thread: the time of all scripts of the interface, the game's and ours, and how many steps ran in it |
| `hitches.csv` | each frame from 25 ms on that took at least 1.5 times the usual: its cause as we reckon it, the client's times, scripts and steps, shaders, files, textures, people arriving, clean-up of the Flash memory, our own step and the largest part in it, and what came in the second before (signals, chat lines, windows opened) |
| `seconds.csv` | a line each second: frames, threads, things drawn, our interface, scripts, steps, players and enemies near, chat lines, processors that other programs used, what the recording cost, the game's log (`log_lines`, `log_kb`; `log_ms` and `log_most_ms`: how long the game waited for it, all together and the longest; `log_main_ms`: the longest on the main thread; `log_write_ms`: the longest write of our own thread, with `logwait`; `log_flush_ms` and `log_flush_most_ms`: how long the game waited for the flush after its lines) |
| `steps.csv`, `parts.csv` | our slow steps with the part to blame; each minute the sums of all our parts and of the game's signals |
| `ways.csv` | as `frames.csv` of `Watch`; at most 40 MB |
| `downloads.csv` | each time the main thread stood for a file that was still being downloaded: ms, kind and number of the file, who wanted it, the addresses of the callers, and how long before that the figure it belongs to was made (-1: not known). Its sums and the ten longest are in `report.txt`. What it does not see: [client/loading.md](client/loading.md) |
| `memory.csv`, `events.csv` | every 30 seconds; zones, fights, loading screens, reloads |

There are no names of people in them, no chat text, nothing of the account.

**How a cause is found.** In this order: a loading screen or the first seconds in a zone; clean-up of the Flash memory, if it was 40% of the time that was too much; our interface, if our steps were half of it; the scripts of all windows, if they were half; else what the client's own times say (files, card, main thread, drawing thread, helpers). What fits nothing is "not known". It is a reckoning for each hitch, not a proof: the paths in `ways.csv` are the way to check it.

**Around a loading screen.** The client begins to leave before its interface calls that loading, and is still busy with arriving when it no longer does: in the raid of 2026-12-31 frames of 175 ms 0.3 s before, and of 190 ms just after. The 1.2 s before a loading screen and the 2 s after it therefore count with the change of zone: not in the frames a second, the lows, the longest frame or the hitches, but in lines of their own, with their times ("Leaving and arriving"). `hitches.csv` still has them as they came.

**What it cannot tell.** Which window of the game a script belongs to. What the card did inside a frame. Anything about the network. Whether an enemy is a boss: the client's own answer was no for one in the raid of 2026-12-31, so the recording says nothing of it. Our own parts are measured in whole milliseconds: sums over a minute are right, a single step is not finer than that.

**Other programs.** In the raid of 2026-12-31 they used 15 to 21 of 24 processors. The report says so first, and `tools/recording <one> <other>` refuses to call two runs comparable whose load differs by two processors or more.

**The long report:** `tools/recording <folder> --exe <client>`: fights, minutes, hitches by cause and size, the longest one by one, who takes how much of a second (main thread, all scripts, ours among them, the drawing), our parts, what goes with slow seconds, and the paths of the threads. `tools/recording --perf <addon folder> --zone 7720` reads what Perf writes without a recording.

**What it costs.** The recording says so itself, in the last line of its report. In the stand-in game, on a computer with 18 of 24 processors busy with other things: about 2.6 ms of each second on a thread of its own, at most 8 ms at a time. The game does not wait for that thread. The game's own threads only note the time of each frame and, for the scripts, two more looks at the clock for each frame and a counter for each step. For downloads they look at the clock when a wait begins and ends and when a figure is made. Files are written outside the frame, once a second, into buffers of a fixed size. The meter of our interface costs about 0.07 ms a step (measured in the game with `/pad cost 60`, 2026-12-31), 4 ms of each second, and is itself inside what the report calls ours. Room on the disk: about 1 MB an hour for the frames, 2 to 4 for the scripts, and at most 40 for the paths of the threads. What it costs in the game is not measured yet.

### A marked moment

`/perf mark`, or "Mark this moment" on a slot, without a recording (`addons/perf/moment.h`). Perf holds the last seconds in memory, a mark writes 20 s before it and 10 s after into `marks\<time>_<word>`, in the files of a recording: `report.txt` to read, and `tools/recording <folder>` reads it too. Each long frame stands there with the seconds before or after the mark and its cause. A second mark within the ten seconds is noted in the same folder. The last 20 folders stay; of the older ones only files we wrote are deleted. While `/perf record` runs, a mark is a line of the recording, and its report lists the long frames around it. `Marks=0` in `addon.ini`, or the switch "Keep the last seconds for a mark", leaves all of it out.

| what is held | how much | where it comes from |
|---|---|---|
| each frame: when, how long, the wait for the graphics card | 256 KB, there before | the drawing thread, as with `/perf` |
| 128 hitches with the client's own times, 64 waits for downloads, slow steps, when a fight began | 65 KB | Perf's own thread, four times a second |
| turns of the scripts, figures made | 40 KB, there before | two calls and eleven more, as for a recording |

**What it costs** (`test/moment.sh`, 2027-01-01, on the PC): 0.19 us a frame on the drawing thread, 0.41 us on the main thread, each without the few ns of the way through us; under 0.05 ms of each second on Perf's own thread, and 0.4 while the ten seconds after a mark are written down. No file, no lock. A mark is written in about 10 ms on Perf's own thread, never while a zone loads. Our interface measures its whole step and nine parts that do much at once (the recorder: some forty), makes no object and says nothing until there is a mark.

**What the 20 seconds before do not know:** the smaller parts of our interface, its signals, who is near, files opened for the interface, and how busy other programs were. Those need the recorder. Before the world and while a zone loads nothing is noted. While something is compared (`/perf ab`, `try`) it rests, so that it changes no result.

## The hitches that are left (2026-12-31, evening)

From three hours of play with `watch` on (13:41 to 16:47), by what the main thread was seen doing in its long frames. PROVEN: read in the samples and the machine code. LIKELY: reasoned. OPEN: not known.

**Who has Flash look through its memory.** Seven places in the client call the full look (`0x11BE7A0`). In long frames:

| Who | Long frames | ms in all | What we do |
|---|---|---|---|
| the engine's own count, once a frame (`0x1336457`) | 45 | 1,047 | `src/sweep.h` says when |
| a window's file was let go (`0xB16F04`) | 53 | 871 | rounds through all windows: `onesweep`. Alone: `latesweep` |
| a file has come, its clip is gone (`0x134ABB7`) | 27 | 551 | `latesweep` |
| the heap has passed a limit (`0x133658E`) | 5 | 47 | nothing |

The last three are in no line of our log and do not ask `sweep.h`. 14:04:25: windows closing one after the other, eight frames of 60 to 80 ms in two seconds. 14:13 to 14:20: 13 files that came too late, 14 to 47 ms each.

**In smaller pieces?** Not with the client's own code, PROVEN: it takes all possible roots at once, marks, looks again and frees, and the objects are inconsistent until it is through. A collector of our own that passes over whatever has lived through an earlier look would cost only what is new, about a tenth. It would replace the engine's bookkeeping; not built.

**Who makes the garbage of a fight.** LIKELY the game's fight numbers: for each one the game's script makes a chain of three or four functions, one inside the other, each a ring with its prototype, which hold some 25 to 40 objects until the clean-up. 5 to 10 numbers a second make 175 to 400 objects, which is what was counted. Not proven: [trials.md](trials.md) has the test, which needs no code.

**Leaving and arriving.**

- Leaving, 187 ms: 94 to 175 unpacking the teleport picture on the main thread (also with `splash`), 25 to 58 connecting to the server. Both stay: the picture is wanted in the next frame, and the connection is not ours to touch.
- Arriving, 322 ms in the recorded one: about 190 scripts and windows, 60 waiting for the drawing thread, 10 the map. **Ours are 15 to 20 of it**: building the interface took 15 to 19 ms, the windows after it 11 to 14 over several frames, 7 at most in one. The rest are about 48 windows of the game. PROVEN from our log.
- Looks through the memory outside the rounds: 22 to 80 ms in five of the arriving frames. `latesweep` moves those out of the long frame, unless another window of the game opens after them in the same frame, as the look has to come first. So how much it saves there is OPEN.

**An answered question, a quest handed in.** 81 ms after an answer in a dialogue of the game (our screen 10), about 50 in Flash, nearly all below the client's own functions for quests and for making windows. Our quest list makes two new lines a frame and one look at all quests (2.4 ms) for any number of signals, so ours is LIKELY under 10 ms. The samples have no names of scripts, so the shares are OPEN. `/perf record` has them: it writes each slow step of ours with its part and time beside the long frame. **Switching the pointer mode** is OPEN as well, in the same way.

**The chat.** LIKELY the large file: a window that has just been made, or has fallen behind, read up to 600 lines in one step. Now it looks at 40 in a step. And each of the files read, up to six a second, left a ring behind for the clean-up; now one object reads them all.

**The dressing room.** 197 and 85 ms were measured before it was built anew. By now all of ours has a frame for each piece of work (`test/ui.sh dressopen`). What still happens at once is the game's: its own dressing room has to be opened below ours, as it holds the character (76 and 120 ms frames in this recording, 44 of them a look through the memory as a window closed, about 50 the client's own code for items), and closed again, with another such look. `latesweep` takes the looks out of both.

## When something goes wrong with the shaders, and what the log costs (2027-01-01)

Found by reading, tested outside the game with the client's own code, **not seen in the game yet**. The rule for all of it: what may take long happens on threads of ours or in a loading screen, never in a frame of play.

- **A slow read in a loading screen.** The client's loaders asked our reader, which had 40 ms; while it was late, everybody else went to the compiler at once. With a reader that takes 60 ms and four loaders nothing of 12 shaders is compiled now. With one that stands for 3 s all four are back after about a second, together, the drawing thread after a tenth of a second; after five in vain nobody waits that long any more. While somebody plays the limits are the old ones, 10 and 40 ms.
- **`ready` tries again** in loading screens: a file that somebody has open, a failed write, a second process that did not start. Three times, on its own thread. Inside the game it makes only what was asked for, no longer the list of some 30,000.
- **Counting the free addresses** takes 4 to 6 ms for 12,000 areas, on Perf's own thread; the longest single step, which is all that another thread could ever wait for, was 0.02 to 0.14 ms. While somebody plays it is done no more often than before (every 30 to 240 s, because `store` and others need it); the new lines take their numbers from there and from loading screens.
- **The count of what the driver is asked for** (`LoadCount`) is one look at a flag and two counted numbers for each buffer, texture or shader that is made: 17 ns (`test/findperf.sh 3`). By itself it is off on real Windows, where it costs nothing then.
- **Not built:** a lock around the writing of our patches, against two of our DLLs writing into the same page at the same moment. Nobody has seen that, and the lock could hold up a thread of the game.

## The chat under load (2026-12-31)

In the game a fight of one player brought 140 lines in a minute. `test/ui/scenes/chatload.mjs` feeds 10, 50 and 100 lines **a second**. The times are of the tests' player on a busy computer, so only before and after can be compared, not with the game:

| All work of the chat, ms of each second (longest step, ms) | before | after |
|---|---|---|
| another tab open, 100 lines a second | 47 (24) | 15 (8) |
| the same, each with two links | 86 (30) | 19 (9) |
| the tab of the fight open, 10 a second | 42 (16) | 16 (9) |
| the same, 100 a second | 94 (42) | 31 (13) |
| 100 a second, each with two links | 234 (72) | 50 (16) |
| 100 a second, long lines | 87 (25) | 26 (7) |

Nothing grew worse than in proportion, but single steps were long, and **lines were lost**: the window kept 300 lines of all tabs together and the DLL 200, so after 500 lines of a fight no whisper, no word of the group and nothing of the other tabs was left. Above some 200 lines a second, or after a short standstill, lines could also be missing between `chat.xml` (the last 40) and `chatall.xml` (written every 5 seconds). What changed:

- **Each tab keeps 120 lines of its own,** in the DLL (`src/history.h`) and in the window (`SwlPadLogLines`). Of a full tab the oldest line of the fight goes first, so nothing said is pushed out by blows.
- **The two files together always have everything.** `chatall.xml` is written again after 80 new lines, and `chat.xml` holds all that came since. A window that has fallen behind reads the large one, then has no gap.
- **Lines of a fight are taken in a few in each frame** (4, more if many wait). What people say, and what else is no blow, at once. Blows that a full page of newer ones would push out at once are left out.
- **A line is taken apart, measured and painted only when it is seen,** and painted once: when others come it only moves. At most five drawings a second, as before.
- **Where links stand** is looked for only when a pointer or the cursor can reach them.

How many lines are taken in, measured and painted in one step is counted in the test, so it fails on any computer if this comes back.

## Our interface in a raid (2027-01-01)

`makes` and `chatload` never played a fight as it is: no cooldowns, energy, range, effects, loot or other people. The scenes `raid` (controller) and `raiddesk` (five hotbars for mouse and keyboard, 60 slots) do. In a second come 6 cooldowns, 14 times "enough energy", 10 times "near enough", 3 abilities used, 60 hits on the target, 15 or 45 changes of the 40 effects on it, now and then another target; the boss falls with 40 lines of loot and three things for you, all in one step. **How often each comes is a guess**, apart from the chat and the hits. The tests' player makes 30 steps a second; the game makes more, so what is done in every step counts more there.

A question is a call into the client (not `ID32`, which is ActionScript there, too). Before is pre.11.

| A second of it | questions, before | after | things made, before | after | of them functions |
|---|---|---|---|---|---|
| fight of 10 | 2,589 | 1,559 | 858 | 781 | 33, now 0 |
| the same, small map open, on the move | 2,698 | 1,575 | 1,002 | 865 | 36, now 0 |
| fight of 40 | 3,358 | 1,654 | 1,518 | 1,432 | 33, now 0 |
| the same, small map open, on the move | 3,393 | 1,684 | 1,583 | 1,430 | 35, now 0 |
| the boss of 40 falls (3 s) | 5,730 | 1,758 | 2,494 | 1,521 | 73, now 0.3 |
| hotbars of mouse and keyboard, a fight | 1,456 | 1,279 | 972 | 762 | 33, now 0 |
| the same, nothing happens | 400 | 371 | 160 | 130 | 0 |

| The largest single step | questions, before | after | calls of our functions, before | after | things made, before | after |
|---|---|---|---|---|---|---|
| fight of 10 | 396 | 210 | 453 | 430 | 94 | 92 |
| fight of 40 | 398 | 209 | 542 | 495 | 116 | 102 |
| map open and shut, 40 | 396 | 231 | 812 | 630 | 111 | 123 |
| the boss of 10 falls | 1,795 | 183 | 2,975 | 1,232 | 552 | 217 |
| the boss of 40 falls | 6,834 | 213 | 11,411 | 1,407 | 1,979 | 225 |
| hotbars of mouse and keyboard, a fight | 120 | 105 | 654 | 667 | 164 | 147 |

For a while one step asked 497 questions, seen where the map was opened and shut, though the map had no part in it. Traced (`WHY=1 test/ui.sh raid` says who asked what in the largest step): making the list of 40 people 169, drawing ten of them 140, the look into the bags 158. Each comes up by its own clock, and now and then all three came up together, in any fight. Now each has a step of its own: the list is made in one step and drawn in the next, and whoever is due together with the bags waits for one step, never longer, as two looks into the bags are 0.3 s apart at the least. A window that opens or shuts is answered at once, and the list waits for the step after it. The scene `raid` fails when two of the three share a step again.

Time of a whole step in the tests' player, in ms, the interface and the player's own work together (the least of three runs for each step, before and after in turn, on a busy computer; only to be compared with each other, not with the game; taken before the list, its drawing and the bags got steps of their own):

| | median, before | after | 95 of 100 steps below, before | after | longest, before | after |
|---|---|---|---|---|---|---|
| fight of 10 | 14.2 | 12.4 | 21.3 | 18.1 | 155 | 96 |
| fight of 40 | 17.5 | 15.2 | 26.8 | 20.7 | 93 | 92 |
| map open and shut, 40 | 22.4 | 19.9 | 31.2 | 26.3 | 109 | 105 |
| the boss of 10 falls | 14.4 | 10.9 | 20.6 | 17.1 | 104 | 77 |
| **the boss of 40 falls** | 24.6 | 19.4 | 34.6 | 27.4 | **304** | **105** |
| hotbars of mouse and keyboard, a fight | 12.8 | 12.4 | 20.9 | 19.2 | 28 | 24 |
| the same, nothing happens | 7.9 | 8.1 | 12.4 | 12.1 | 16 | 16 |

Each stretch has two to four steps of 60 ms and more, before and after, also where our code does no more than in the step next to it. They are LIKELY the player's own clean-up of memory, so "longest" says something only where it is far above them, as in the one of 304 ms.

What was done:

- **Loot:** each line of it asked the client for the whole raid, to see whether somebody else got the thing. It now looks into the party list, which is made anew every second anyway.
- **The party list was made anew with every setting that changed,** and opening or closing the map, or its zoom, is one. With 40 people these were ten thousand calls in one step. Now only for its own setting.
- **The four signals of the hotbars** made a function each, which only the large clean-up of the Flash engine can free. Nothing is made now.
- **Name and rank of the target** (some twenty questions) were asked for with every hit, now for a new target at once and then twice a second at 30 steps, four times at 60. While the client has no name for a new target yet, every hit in the first 15 steps asks again, so a late name is no later than before. **Effects:** whether one is only a mark of the game is asked once for each, not for all forty with every new one.
- **Quick items** made an object for the bag 30 times a second with nothing going on, 177 times in a fight. Now there is one for each bag, and for your own bag and the mission items it is the one we listen to anyway.
- **The open map** took its file with all markers apart every two seconds (5 times in 10 s, now only when there is a new one: the DLL says its number in `state.xml`, which is read anyway), and looked for pieces of the picture in every step on the move.
- Smaller: the bags in a fight every 4 s without a signal, the cast bar, the friend in the party list, the order of the colours on the map, the chat's question for the mouse, the walk through the game's windows with a pointer (twice a second, was 15 times).

What is left is mostly `SwlPadFrames.gather`: one object for each effect with every change of one (1,180 of the 1,432 things a second with 40 effects). They are let go at once.

## Our interface on a Steam Deck (2027-01-01)

Measured in the game with pre.11, [on battery, alone against up to six enemies](client/uicode.md#on-a-steam-deck-2027-01-01): our scripts took 126 ms of each second, 2.1 ms a step, and the script steps were the most frequent cause of a long frame. So what counts is the large step more than the mean one. Below is counted work in the tests: calls of our own functions, and questions to the game. **It says nothing about fps**; that only a new recording on the Deck can.

| a step, scene `work` | before: middle, one of ten over, one of a hundred over, largest | after |
|---|---|---|
| nothing happens | 87, 153, 295, 298 | 74, 116, 175, 193 |
| a fight | 99, 193, 312, 531 | 81, 126, 296, 343 |

The largest step of that fight is a goal of a quest that moves on. Asking the game for the quests and writing the lines of the list are now two steps, one after the other (524 calls in one before), and looking up what a new step of a quest is a third. So such news is written one or two steps later, 17 to 33 ms at 60 fps.

| a second, scene `raid` | questions, before | after | calls, before (largest step) | after |
|---|---|---|---|---|
| fight of 10 | 1,585 | 1,475 | 4,974 (436) | 4,053 (309) |
| the same, small map open | 1,581 | 1,452 | 5,476 (504) | 4,575 (372) |
| the same, on the move | 1,604 | 1,466 | 10,832 (613) | 4,700 (397) |
| the boss of 10 falls | 1,619 | 1,496 | 5,787 (1,238) | 4,860 (1,134) |
| fight of 40 | 1,680 | 1,576 | 5,972 (494) | 5,061 (440) |
| the boss of 40 falls | 1,781 | 1,683 | 6,696 (1,413) | 5,930 (1,383) |
| five hotbars for mouse and keyboard, a fight (`raiddesk`) | 1,279 | 579 | 7,079 (667) | 7,257 (671) |

Looks for the own character (each goes through a list in the client): 2.86 a step, now 1.81. The tests' player makes 30 steps a second, the game 60.

**What was changed**

- **Contents of the hotbar:** all 16 slots in every 15th step; now one or two in each step, so each is looked at as often as before. The game's signals still come through at once, and a cooldown that the game tells of a thing is on all slots in the next step. The name of a picture's file is asked for only when it is another picture. Full bags are counted 24 places a step.
- **Drawing the hotbar:** after news all slots are gone through, then only those in which something goes on.
- **Clocks at rest** (`SwlPadRota`) are not gone through: of some twenty only the one or two whose turn it is.
- **One large job a step:** quest list, facts for addons, bags, group. The first two also wait after a long frame (over 24 ms), for four steps at most. Your health and your target are read anew at different steps, and so are their effects.
- **Energy of the weapons:** at the game's signal and four times a second, no longer asked in every step.
- **Labels for keys, messages that were moved, the dodge bar, facts for addons:** nothing is set or put together while it is as it was.
- **Looking for the game's windows:** the question "pause this mission?" and the keypads and computers of the world are known only by going through all windows. While the client has opened none, the first is done twice a second instead of six times, the second a quarter of the windows at a time.
- **The small map while you walk:** the place of each sign is reckoned without two calls each.

**Left as it was:** `state.xml` is loaded in every step (0.33 ms a step on the Deck, twice 9 to 10 ms in 107 s). Every press comes this way. To get rid of it the DLL would have to hand over its news without a file, which needs work in the client: [a design](client/presses.md).

**What can come later than before:** energy, by a quarter of a second at most, should the game change it without its signal (its own display uses the same one); the count of a thing in a slot, by some steps with very full bags; the quest list and the facts for addons, by four steps after a long frame. Presses, casts, cooldowns, health, target and warnings: nothing.

## The chat's files (2027-01-01)

`chat.xml` and `chatall.xml` were put together and written by the thread that reads the controller, up to six times a second, and the large one every 5 seconds or 80 lines. While it copied the lines, the client's thread had to wait with the next one. Now a thread of our own with lower priority does all of it. The client's thread hangs a line onto a list without any lock, and the controller's thread only wakes the writer. What is in the files, and when which one is written, is as before, so the window falls behind no sooner and reads the large file no more often.

`test/chatcost.cpp`, 150 lines a second for 20 seconds with the files really written, under Wine on a busy computer, before and after in turns, twice each:

| Microseconds | before | after |
|---|---|---|
| the client's thread, in a second | 4,775 and 4,384 | 1,931 and 1,288 |
| the same, one line: usual / longest | 32 / 286 and 27 / 1,499 | 12 / 111 and 7 / 69 |
| the controller's thread, in a second | 2,720 and 2,806 | 146 and 105 |
| the same, one look: 99 of 100 below / longest | 374 / 1,606 and 411 / 1,180 | 7 / 17 and 6 / 28 |

Two ideas were **not** built, as they would cost more than they save:

- *Ten lines at least in `chat.xml` instead of 40.* In a raid a hundred lines a second come. The window would find a gap after each tenth of a second in which it does not look, and read the large file with up to 600 lines. Keeping the lines of the last seconds instead saves nothing where many come, and after a loading screen with few lines it would also lead to the large file, where now there is no gap.
- *`chatall.xml` less often.* Then `chat.xml`, which is read six times a second, grows instead.

**In the window** the times did not change: in `chatload` every row lies within what two runs of the same code differ by (100 lines a second on its own page: 32 and 29 ms of each second before, 30, 28 and 40 after; longest step 4 to 6 ms in all of them). What became less is what a drawing leaves for the engine's clean-up. The tabs and the bar on the left are only made anew when they have changed, the mouse is only asked where it is while there is a pointer, and two text formats serve for all pieces of a line. Before, `MAKES=1 test/ui.sh chatflood` counted 78 new things for one drawing with new lines: 36 for the formats, about 5 elsewhere in `SwlPadLog`, 37 in the other classes. Of those 37 now 19 are left. `SwlPadLog` itself has become too large for the counters, so for its own 41 there is no second number, only the code: the formats make none any more. At most five drawings a second happen, and only while lines come.
