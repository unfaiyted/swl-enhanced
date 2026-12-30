# What the other studies overlooked

A look across all of them, 2026-12-29. Read: the documents in `docs/`, the machine code (addresses with base 0x400000), the two old recordings of both threads (170 s in Agartha, about 22,200 frames of 7.64 ms, a look every 0.5 ms, older than most switches) and the table of today's tour (312 lines, all recommended switches on). Nothing was built, nothing was run in the game.

PROVEN: read in the code or counted. LIKELY: follows from it, not tested. OPEN: a question with a way to answer it. All gains are estimates unless it says measured.

**In short**

- There is no second large thing lying around. The drawing thread limits about 92% of the frames, and each large part of it has a document already. What is left are single gains of 0.5 to 2%.
- Best new find: **do the hint of `copies` earlier**, while the main thread waits anyway. Built.
- The client has a finished way to draw the depth of a whole model with one call, and ships it switched off ("Merge DPP Meshes"). Read further, it is worth nearly nothing: the client itself forbids it where most depth is drawn. Dropped.
- For how the game *feels*, not for its frame rate: **the clock of a frame counts whole milliseconds**. At 118 fps the world moves by 8 or 9 ms in turn. And the main thread reads the input half a frame earlier than it must.
- `latent` breaks the rule by which other ideas were dropped. That is for the user to decide, see [below](#for-the-user-to-decide-latent).

## Where a frame goes

### Both threads side by side (old recording)

| | ms a frame | share |
|---|---|---|
| drawing thread at work | 7.0 | 91.4% |
| drawing thread stands, main thread hands over | 0.46 | 6.0% |
| drawing thread stands, main thread does something else (mostly answers of the card, or another program had the processor) | 0.11 | 1.5% |
| both stand | 0.04 | 0.6% |

So waking up costs no more than 0.03 to 0.08 ms. Waiting in a loop instead of sleeping (an idea that suggests itself) wins 0.5 to 1% at the very best, costs a processor, and hurts on four cores. Dropped.

Today, with all switches (medians of the tour):

| zone | fps | 1% low | main ms | drawing ms | handover ms |
|---|---|---|---|---|---|
| Agartha | 96 to 99 | 39 | 4.9 | 9.9 | 0.24 |
| Kaidan | 68 | 31 | | 13.8 | |
| The Scorched Desert | 76 to 79 | 24 | | | |
| The Blue Mountain | 101 to 103 | 39 | | | |
| New Dawn | 110 | 28 | | | |
| Seoul | 258 to 269 | 77 | | | |

(Two figures: median of the zone lines alone, and of all lines.) The card is hardly waited for anywhere (0.03 to 0.23 ms). **The 1% low is a third of the mean**: long frames are the larger complaint in play, and there the work on loading counts more than anything here.

`c_rest_ms` was too high, 1.4 ms in the middle where the averages leave 0.6. PROVEN by arithmetic: for times of the same frame the mean of `total - max(main, drawing)` cannot be above the mean total less the greater mean, but it was in 283 of 312 lines. Frames below 0, which come from times that belong to the neighbour, had been counted as 0. Corrected in `grow.h`.

### Drawing thread, by subject

Inclusive shares of all its samples, old recording. A quarter of the samples have no complete chain (mostly Umbra), so the sum is not 100.

| part | share | who looked at it |
|---|---|---|
| particles 0xC60A30 | 22.5 | `sparks`, `lists`, [math.md](math.md) |
| drawing 0xC60DF0, of it colour 12.8, shadows 4.3 | 35.5 | `instance`, `consts`, `shade`, `twice` |
| walk over the groups 0xDA5170 | 11.5 | `views`, `asked`, `ahead`, `told` |
| depth of single things from inside Umbra 0xD9B0E0 | 4.7 | `twice` only for large fixed models; **the merge below** |
| Flash 0x512460, drawing 5.9, fetching 1.7 | 8.0 | fetching: `walk`. **Its layer to the card 3.5: nobody** |
| update of a frame, with 0xD99160 | 4.2 | `texlod`, `box` |
| water, blur, sky and the like | below 1 each | `less.md` |

### Hot, but in no document

| address | share | what it is |
|---|---|---|
| 0x14AC350, 0x14AC0F0 | 3.5 | **not Umbra but Scaleform's layer to Direct3D**: for each batch a constant buffer mapped (0x14A82D0, 0.58), matrix and colour written with the old x87 commands (0x14A93A0, 1.42, of it 0.87 in DXVK), unmapped, drawn |
| 0xCDC8F0, 0xCD96E0 | 0.81, 0.79 | per particle emitter, called by 0xDEE070 behind the parts `sparks` prepares |
| 0xD88470 | 0.94 | tells Umbra that a thing has moved (from 0xDA39xx, 0xDA40xx) |
| 0xDD2BF0 | 0.89 | sets up a pass over the whole screen |
| 0xD73830, 0xD76960 | 0.89, 0.87 | under 0xD765A0 (2.5), lamps |
| 0x130DB70, 0x132B1D0, 0x12C3AA0, 0x12BC9D0 | 0.2 to 0.4 each | Scaleform's tree and matrices |
| **main thread** (1% is about 0.04 ms) | | |
| 0x91BE50 | 4.8 | movements of figures, from 0x8F9681; with 0x915210 (2.4) and 0x8F9C40 (2.3) about 8% together |
| 0x8DF3F0, 0x8DFCC0, 0x8E0180 | 5.3 together | questions to PhysX, nearly all inside its own DLL. 0x8DF3F0 comes from one place, 0x526888 |
| 0x765A10, 0x69EA60 | 1.3, 1.6 | state of characters |
| 0xADA660 | 2.3 | under the pointer (0xADC685) and once from 0x424FFC |
| 0x84AA70 | 1.6 | messages; nearly all in 0x981910 |

Nothing on the main thread's list raises the frame rate while the drawing thread is the limit. Physics, network, sound and scripts together are below 1% of the frame rate here. They matter only on another computer, see [Other computers](#other-computers).

## The ideas, best gain for the risk first

| # | idea | evidence | gain | risk | work | Windows |
|---|---|---|---|---|---|---|
| 1 | `copies` earlier | built, tests only | 0 to 1% | small | done | yes |
| 2 | depth of a model in one call | DROPPED, see there | at most 0.7%, rather 0.1 to 0.3% | middle: memory, hidden parts | | |
| 3 | exact clock of a frame | cause PROVEN, effect LIKELY | no fps, evener picture | small to middle | hours, a day with a test | yes |
| 4 | main thread begins later | LIKELY | no fps, 2 to 4 ms less delay | middle | 1 to 2 days | yes |
| 5 | things used together stored together | NOT BUILT: the client has pools for them, see there | at most 0.05 to 0.08 ms, below 1.2% of the drawing thread | middle | | |
| 6 | drawing thread warms itself up while it stands | OPEN | 0 to 1% | middle | 1 to 2 days | yes |
| 7 | the stages in the plain text scripts | OPEN | weak card only | the picture changes | hours | yes |
| 8 | interval of lamp shadows | OPEN | below 1% | the picture may change | hours to look | yes |

The percentages overlap and should not be added up with those of other documents. 1 and 6 together: 0 to 2% if they hold, which only a comparison in the game shows.

### 1. The hint of `copies` before the wait, not after it

**Where.** The handover 0xC601A0 first waits for the drawing thread (0xC5FB20, called at 0xC6029F), and then, while both stand still for each other, copies the state of all moving things (0xCBAA20). `copies` tells the processor right before 0xCBAA20 what will be read.

**Overlooked.** `copies` was measured as nearly useless: 0.483 to 0.437 ms, its own time included. But its own walk runs inside the expensive stretch. Before 0xC5FB20 the main thread waits for several ms with nothing to do. The same walk there costs nothing. PROVEN that the tree changes only through 0xCBAB70 and 0xCBABD0, both under the tree's own lock, which `copies` takes too.

**Gain.** 0.05 to 0.12 ms of 10, LIKELY. Limits: between hint and copying the drawing thread may write to the same places, which takes them away again, and small caches may have dropped them.

**What could go wrong.** The lock must not be held long: whoever adds a thing waits for it. Take it in pieces or measure how long. The hint must run only if the drawing thread is not done yet, else it delays the frame. The net against vanished places stays as in `t_copies.h`.

**Built** as `CopiesEarly`, on while `copies` is on. What came out while building:

- **Asking once is worth nothing.** What was asked for is lost again within one to two milliseconds, whether the thread sleeps or goes round in a loop: 10,000 places over 64 MB, read one after the other, took 1.6 ms without, about 1.0 with a hint 0.3 ms before, and 1.6 again with one 3 ms before (busy computer, so rough). So it goes round and round from 0.7 ms before the wait usually ends until it does, at most 1.5 ms.
- **`prefetcht1` does next to nothing** on this processor (Zen 5), `prefetcht0` works. Asked for too fast, much is dropped; a look at the semaphore after every 32 places gives it time.
- The drawing thread is still at work, so no pointer may be followed. We ask for addresses noted down right after an earlier copying. That needs no lock and can touch nothing that is gone.
- Tests, memory thrown out of all caches, 400 things: both threads stand 0.12 to 0.16 ms without and 0.02 to 0.03 with (the middle of 60, three runs). **This does not foretell the game.** The first way too takes a third of the time in the same test (0.114 to 0.037 ms) and won only a tenth in the game (0.483 to 0.437). Part of the stretch there is something else, and the drawing thread writes to some of the same places meanwhile, which no test here shows. So 0.05 ms is a fair guess, 0.1 the best case.
- Price: the main thread keeps its processor busy up to 1.5 ms more in each frame. On four cores that may cost more than it brings.

**Proof in the game.** The log line of `copies` has the time in which both stand, with and without, by chance one frame in four without. Two minutes in Agartha are about 2,500 frames without. If the mean with it is not at least 0.03 ms lower, the switch can go.

### 2. The depth of a whole model in one call ("Merge DPP Meshes")

**Where.** One byte, 0x2564690, off in the file. The only writer is a check box of the developers' menu. PROVEN, read in full:

- When a model is ready (0xDB93D0), 0xDB8DF0 takes its simple parts: indexes of 16 bits, triangles, no special bit, at most 24 parts and 65,536 points. From two parts on it builds one buffer of positions (16 bytes a point) and one of indexes (6 bytes a triangle), by 0xDB8690.
- Models with the same parts share it (table at 0x2708F34, counted at +0x150).
- 0xDBA1A0, which collects the depth, then puts in the one mesh from +0x300 of the model and leaves out the parts marked with 0x10.

So the client's makers did for depth what `instance` does for colour, and left it off. Nobody knows why.

**Cost today.** Depth from inside Umbra: 0.91 ms a frame in a busy scene ([drawing.md](drawing.md)), 0.08 in a quiet one. `twice` has taken a part of it since.

**Why it falls.** 0xDBA1A0 has three callers, and its last argument says "no merged mesh" (0xDBA356). PROVEN in the code, the shares from the old recording:

| caller | argument | samples | for what |
|---|---|---|---|
| 0xDBAC39, by 0xDA0C35 | **1: forbidden** | 4,952 (87%) | depth and slopes of nearly everything in view |
| 0xDBABC9 | 0 | 502 (9%) | shadows |
| 0xDBAB59, by 0xDA0C4C | 0 | 256 (4%) | depth of what fails the look at 0xDA09E0 |

LIKELY with a reason: with that argument the pass takes the material of some parts into account (0xDBA49F, 0xDBA58C), which a merged mesh does not have. So the byte would do nothing for the 0.91 ms of the busy scene but for a few hundredths.

What is left are shadows. All of them are 4.3% of the drawing thread, the drawing calls in them 1.0%, collecting 0.2%. A mesh file has 1.95 parts on average ([models.md](models.md)). If every part were simple and none hidden, half of the calls would go: **at most 0.7% together with the third caller**, and rather 0.1 to 0.3%, as parts with cut-out textures stay single and `shade` has taken shadows since.

**Price.** The copies in memory: about 28 KB for an average part (1,304 points of 16 bytes and 7 KB of triangles), so some 45 MB for the 1,700 parts that the 101 MB of points and triangles in [models.md](models.md) stand for, and the merged buffers on top. And a repair for hidden parts, which it does not look at.

No counter was built: 0.02 ms a frame for 45 MB of addresses is no trade, whatever it would count. Not known are the share of models with two simple parts in view and how often one is hidden.

### 3. An exact clock for a frame

**Read since: do not build.** Movement, animation and camera share one step, and its sum is sent to the server. See [clock.md](clock.md).

**Where.** 0x9ACC70. PROVEN: it asks `timeGetTime`, goes round until the value has changed, and takes the difference as the step of the frame.

**What it does.** Frames of an even 8.47 ms (118 fps) are taken for 8 or 9: an error of up to 6% in the speed of every frame. At 200 fps it is 5 of 5 or 6, about 20%. An even frame rate so does not look even. [housekeeping.md](housekeeping.md) knows that the clock counts whole milliseconds, but not this. Other engines know a related matter: the times a program measures are not those at which the pictures appear ([a note on Croteam's talk of 2018](https://www.gamingonlinux.com/2018/07/the-cto-of-croteam-has-written-up-a-post-about-the-elusive-frame-timing)).

**Smallest repair.** The step is a float in seconds (clock object +0x28, passed on in 0x355D6B0), so it can hold a fraction: take it from `QueryPerformanceCounter`. But the clock's total (+0x8, 64 bits) counts whole milliseconds, and the seconds at +0x10 are made from it. Whatever moves by the total instead of the step stays uneven, unless +0x10 gets its fraction too. OPEN which things use which; 33 places in the code touch 0x355D6B0, and they have to be read first. A smoothed time is a second step, not needed.

**What could go wrong.** The own figure moves by it, and its position is sent to the server. The sum of all steps must stay the same as now to the millisecond, or it is out by the rule. Physics may be tuned to whole steps. The client's modes 2 and 3 at 0x25617B4 (fixed step, step from outside) show that the engine can take other steps.

**Proof.** Outside: both clocks against the same list of frame times, comparing the sum. In the game: camera with a held stick past a wall, with and without.

### 4. The main thread begins later

**Judged since: do not build.** The careful rule sleeps almost never, a bolder one costs 1 to 3% of frame rate. See [clock.md](clock.md).

**Where.** Main loop 0x420F40: input 0x8D91D0, world, Flash, then the wait at the handover. In Agartha the main thread works 4.9 ms and waits about 5.

**What follows.** Input is read, then lies for half a frame, then is drawn. Sleeping *before* the input is read costs no frame and takes that time out of the delay. Drivers and some builds of DXVK do this for other games. [platform.md](../platform.md) speaks of queues behind the drawing, not of this one.

**Gain.** At 100 fps 2 to 4 ms less delay with a margin of 1 to 2 ms. No frame rate.

**What could go wrong.** A longer frame of the main thread than expected now costs a frame. So: sleep at most the shortest wait of the last 30 frames minus 2 ms, nothing for a second after any miss, nothing while loading. The client's own wait for finished files stands in the same place.

**Not to forget.** The picture is shown *by the main thread* at the handover (0xC5FC50). When the main thread is late, a finished picture lies there. So this helps only where the main thread is clearly the shorter one, and must switch itself off elsewhere.

**Proof.** Time from 0x8D91D0 to Present, counted by ourselves, beside the frame rate.

### 5. Things used together stored together: NOT BUILT, too little is left

The question was whether what both threads walk through in every frame lies scattered, and whether places of its own at creation would bring it together. Worked out 2026-12-30 from the code and the recordings of 2026-12-29 (from before most switches); the game was not running. **The client has done the main part itself, and what is left is reckoned below 0.1 ms a frame.**

**Who has a place of its own already** (PROVEN by reading; a pool is 0x8B1B60, given its size and how many a piece holds):

| what | bytes | where from |
|---|---|---|
| groups of things to draw | 0x74 | pool 0x1BDF9B4, 16,384 a piece (0xDA4B48) |
| nodes of their tree | 0x20 | one block of 1.5 MB of the tree's own, room for 48,000 (0xDA5EAF, 0xE609B0) |
| models | 0x384 | pool 0x1BDFA80, 128 a piece (0xCBCE7A, 0xDB902C) |
| the "things" whose distance is looked at | - | no block at all: they are the model from +0x200 on (0xCD88DE) |
| parts | 0x804 | pool 0x1BD8E80, 1,024 a piece (0xCDAAA0) |
| Umbra | - | 89 to 299 blocks for 4 to 14 MB (`memory.csv`), so large ones |
| **rows of a model: its parts (+0x254), its distances (+0x240)** | 4 for each entry | **the pools by size, together with everybody's blocks of that size** (0xCDD0F7, 0x909977) |

**What place is worth on this processor.** One read of each object, nanoseconds an object, about 8 of them for the work itself; 4 KB pages, 24 and 64 MB read in between, middle of 41 rounds, two runs, computer in use:

| | all over 256 MB | own pool, any order | own pool, in the order of the walk |
|---|---|---|---|
| 400 models | 59 to 103 | 42 to 51 | 12 to 13 |
| 1,300 parts | 39 to 90 | 47 to 54 | 10 to 11 |
| 1,300 rows of 8 bytes | 63 to 74 | 16 to 19 | 8 to 12 |
| 5,000 rows of 16 bytes | 37 to 61 | 21 to 26 | 8 to 12 |

So an object of 64 bytes or more gains little from a pool, as it takes the same lines of cache wherever it lies, and these have their pool. Small rows do gain, as several share a line. The order of the walk would gain most, but cannot be had at creation, see below.

**The reckoning.** 1% is 0.071 ms on the drawing thread and 0.040 on the main thread (samples of half a millisecond over 22,000 frames). A sample stands one instruction behind the read that waited.

| read | waits | could be won at most |
|---|---|---|
| rows of parts, drawing (0xCD9C66, 0xDBAA49, 0xDB995C and smaller ones) | 0.77%, 0.054 ms | three quarters, 0.041 ms |
| rows of distances, drawing (0xD98F69) | 0.51%, 0.036 ms | a good half, 0.020 ms. `distances` fetches them already |
| rows of parts, main (0xCDB756) | 0.18%, 0.007 ms | 0.005 ms |
| **rows together** | **0.10 ms** | **0.066 ms, 0.046 beside `distances`** |

That assumes that they lie all over the memory today. They lie in pools by size, so the truth is less. Adding the table of shaders (0xE1F820, 0.64%, size of its entries not looked up) would give 0.034 more, so 0.080 beside `distances`: still below 0.1, for two patches in the making of blocks.

**The order of the walk:**

- **Distances:** 5,000 models a frame, three lines and a row each, about 20,000 lines. The three lines wait 2.3%, 0.17 ms or 33 ns a model, less than one read from far memory. So most of them are in the cache or in good order already (LIKELY). A pool gives the place freed last first, so the order suffers with each change of zone. Handing out places by address would help here by perhaps 0.1 ms, but `distances` fetches the same reads and changes nothing in the allocator.
- **Parts and models while drawing:** the order is Umbra's and changes with the view. No order at creation fits.
- **Groups:** walked by their key, not by age, so no order at creation fits either. `told` leaves the whole walk out.
- **Flash and the keys of the animations** (the largest waits of the main thread): Flash has a heap of its own, and the keys are found by halving inside one row. Neither is a matter of the client's allocator.

**What would reopen this:** a new recording, with today's switches on, in which the three reads of the rows together still stand above 2% of the drawing thread. Page lookups are another matter: `gather` and `steps`.

### 6. The drawing thread warms itself up

The mirror of 1: it stands 0.46 ms at each handover. It could walk through the list of groups for its next frame meanwhile, as `ahead` does later at its own cost. But the main thread is changing things in exactly that moment, among them the lists. Only lists that change solely by orders carried out by the drawing thread itself are safe. OPEN, and only worth a look if `ahead` measures a gain at all.

### 7. Scripts of the picture in plain text

`<game>/Data/prog/script/*.lua`, among them `rendering_tsw.lua`, list the stages by which a picture is put together (`compose_lut`, `advanced_color_control`, `hdr`, `shockwave` are on). No document mentions them. They matter only where the card is the limit, and leaving a stage out changes the picture. Do not change the files (the patcher would restore them); a `look` could switch a stage in memory. OPEN.

`Data/settings.csv` beside it is a list of old graphics cards with the setting for the first start. Cards of today are not on it. So a new user may start with settings that do not fit. Worth a line in the instructions, no switch.

### 8. How often a lamp's shadow is made anew

0x1B96594 (180, "Min. Update Time" in the menu) with 0x1B96598, read in 0xD8D05D. OPEN what it does with lamps near the player. Shadows are 4.3% and `shade` has a part of that. Any longer interval makes shadows jerk, so at most for lamps far away.

## The developers' menu

A whole menu for the renderer is still in the client (built at 0xC53F00 to 0xC5B400, check boxes 0xC534B0, slides 0xC51120). It is the best list of what the engine can switch, and nobody had read it. Not shown and not to be shown to users. What it holds, with the state in the file:

| entry | state | use |
|---|---|---|
| Merge DPP Meshes 0x2564690 | off | nearly nothing to win, idea 2 |
| Use Fog Culling 0x1B70416 | **on** | nothing to win |
| Occlusion test for local lights 0x1B964FC | **on** | nothing to win |
| Enable DBT 0x1B973A2, Simple/Complex 0x1B97303 | on | nothing to win |
| Ground and objects tessellation 0x1B9678C, 0x1B9668F | off (the bytes mean "disabled") | nothing to win |
| Low Quality Alpha Lighting (0xC6A3A0) | not read | picture changes, weak card at most |
| Disable ParticleFog 0x1B70417, Disable Parallax, Rain shading | as shipped | picture changes |
| Thread Post Depth, Sync Data, Sunlight, Scene, Water Query | not read | [performance.md](../performance.md) has dropped threads in the drawing for good reasons |
| Disable Unrolled FBD 0x256426F | off | only the menu reads it: does nothing |
| distances for models, bones, grass, lamps | as shipped | used by the `look...` switches |

Hidden settings for sound and cloth exist as well (`AudioMaxChannels`, `AudioMaxVirtualChannels`, `AudioDspBufferCount`, `ClothFlags`, `Debug_ToggleCPUAffinity`). Sound has its own thread and hardly touches the two that count. Fewer channels could swallow a warning, so: hands off.

## Taken for granted, asked again

| what is said | verdict |
|---|---|
| "`copies` brings nothing" | proven only for its first place, see 1 |
| "another allocator brings nothing" | right, now for the place of things too: the large ones have their pools, see 5 |
| "the main thread does not matter" | right here. Wrong for the delay (4), and for a computer with a slow processor and few things in view |
| "`limit` gives an even picture" | half. The wait is exact, the client's clock behind it is not (3) |
| "DXVK's settings and builds bring nothing" | right for the frame rate. Version 3.2 has an exact show time, only with vsync and its own limit ([article](https://gamingonlinux.com/2026/11/dxvk-3-2-brings-improvements-for-frame-pacing-nvidia-reflex-vram-eviction-logic-and-more)). For evenness on a 60 or 120 Hz screen that is worth one try, beside section 5 of platform.md |
| "threads for particles and visibility: hard" | stands. Shared scratch memory, order and one card context, all read in the code |
| "Direct3D from a second thread" | stands, 0.2 to 0.3 ms at most |
| "questions to the card off" | stands, it changes what can be targeted |
| `instance` and `twice` overlap | yes, in the depth of large models. Their gains must not be added |
| `ahead`, `told` and `sparks`, `views`, `asked` overlap | yes. The first two take what the others left, hence no gain seen |

### For the user to decide: `latent`

`latent` is recommended and on. By its own description a thing that comes into view after a fast turn or a cut of the camera can be missing for one frame. Other ideas were dropped for exactly that one frame, and the rule says "never shows enemies later than now". `visibility.md` (still on its own branch) argues that this stays within the two frames the game itself allows for targeting. Both can be defended, but not both at once. Either the rule gets an exception with a number (one frame, about 10 ms), or `latent` goes to the switches that change something. This study does not decide it.

## The switches: drop, join, keep

| switch | proposal | why |
|---|---|---|
| `query` | out of the list for users | does nothing, by intent. A measuring tool |
| `onceonly` | drop | `keepblocks` covers the same and more |
| `keepblocks` | one long comparison in a busy place, then keep or drop | estimated 1.5 to 2.5%, never measured in the game. `consts` and `instance` came since and may have taken the cheaper half of what a kept block saves |
| `texkeep`, `trim`, `smallcache` | drop or leave without a card | `store` and `shaderroom` do the useful part; `smallcache` works against `store` |
| `ahead` + `told` + `news` | one switch, or drop all | the same walk over the groups. One last comparison, then decide |
| `copies` | moved (idea 1). Look at its line in the log, else drop | |
| `hash`, `box`, `math`, `distances`, `checks`, `views` | join as one, "quicker calculations" | estimated at 1 to 3.6% each, mostly too little for a short comparison, all without a change of the picture. Fewer lines for users, and one comparison that can show something |
| `lists`, `bones` | into the same one after a test | same kind |
| `gather` + `steps` | join, decide by one comparison | both are large pages; `steps` before, `gather` after |
| `soundroom`, `jobstacks`, `symbols`, `texts` | join as "more room in memory" | no speed, all for the 4 GB |
| `lookcrowd`, `lookpeople` | not under performance | they hide players. Not where players fight |
| `latent` | see above | |

Joined switches must still be able to go on and off one by one from the chat, or an error can no longer be found.

## Other computers

None of this is measured: there is one computer. It says where to look first.

| computer | limit | helps most | helps least or may hurt |
|---|---|---|---|
| 4 cores | both threads, and everything beside them | `instance`, `consts`, `sparks`, `twice` (they take work away) | `ready`, `unpack`, `gather` need a core that is not there: at most one at a time and not in a fight. `first` can starve DXVK's own thread, the sound and the download: test it there before recommending it. `cores`: takes the main thread off processor 0 on AMD, nothing else to win without two kinds of cores |
| weak card | the card; the main thread waits in Present | `looks`, resolution, later idea 7 | all switches for the drawing thread: no frame, only less heat. `texkeep` needs card memory |
| Windows | the drawing thread | the same switches; the driver's share is another than DXVK's, so `consts` and `instance` may do more or less | `gather` does nothing. Measured gains of loading (`loadwait`) are partly Wine's |
| 60 Hz | the screen | `limit` or vsync, 3 and 4 (delay), and whatever shortens *long* frames: `spread`, `lumps`, `unpack`, `shipped`, `ready`, `store` | everything that only lifts the mean above 60 |

What would help most here: one table of "which kind of computer, which switches", filled by three or four other people with `Record` on. The addon can tell by `c_main_ms`, `c_render_ms` and `c_gpuwait_ms` which row a computer belongs to and say it in `/perf`.

## From other old games

| practice | fits here |
|---|---|
| more than 2 GB of addresses | the client has it |
| heap replaced | partly, see 5 |
| own D3D library between game and driver | there already, DXVK. A newer one only for evenness |
| exact limit and exact clock | limit there, clock missing: 3 |
| begin the frame later | missing: 4 |
| known patches for Umbra 1.5, Scaleform, PhysX 2.8 | none found that would fit. PhysX is 5% of the main thread, so nothing to win |
| several draws in one, equal things together | `instance` |

## Looked at and fell

- Waiting in a loop at the handover: 0.03 to 0.08 ms at most, a whole processor for it.
- A helper that reads ahead for the drawing thread from another core: it only fills the cache both share, it needs to know the next frame, and it takes a core. Nothing in the samples points to a gain.
- Physics, network, sound, scripts: below 1% of the frame rate each, since they are not on the drawing thread.
- **One buffer for all batches of the interface** (0x14A82D0 maps one of eight in turn for each batch, with discard): `consts` stands in the table of the same device context and takes every write of the client's own code, Scaleform's included. LIKELY covered already; the recording is older than `consts`. Left are the x87 writes, about 0.4%.
- Fog culling and the occlusion test for lamps: on already.
- 0xCD96E0, 0xCDC8F0: about 0.8% each, spread over all emitters, a repair like `sparks` would win 0.2%.
- The client's own limit (0x42100A) sleeps whole milliseconds. `limit` is better already.

## In which order

1. The user decides about `latent`.
2. Idea 1 is built: two minutes in Agartha with `copies`, then the log.
3. The readers of 0x355D6B0 for idea 3.
4. In the game, in quiet: `/perf ab long gather`; `/perf ab long ahead`; `/perf ab long keepblocks` in a busy place.
