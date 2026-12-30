# The client's code: the way of a model, from the file into the picture

Study of 2026-12-29, nothing built and nothing tried in the game. Addresses with base 0x400000. Basis: the client's machine code; 170 seconds of samples of the drawing and the main thread in zone 3030 (0.5 ms, older than most switches, only threads that are running); 4,000 mesh files picked at random; `perf.csv` and `spikes.csv` of first visits to zones 3090, 3150 and 3050. **The loaders' threads were never sampled, and there is no recording of a first visit.** What is known from [loading.md](loading.md) is not repeated.

## In short

**Models are made by the loaders, and nothing found on their way explains a frame over 33 ms by itself.** The long frames of the drawing thread in first visits are still unexplained. The next step is a recording, not a repair.

| | What | Where | State | Costs in long frames | Gain | Risk |
|---|---|---|---|---|---|---|
| 1 | A loader holds the client's one drawing lock while it converts all points of a mesh, which needs no lock. **But it hardly ever does: the file brings the finished picture** (see 2) | 0xCE7E90 | PROVEN by the game and the files | none | none | |
| 2 | The drawing thread holds the same lock for the whole picture; loaders cannot make buffers meanwhile | 0xC60776 to 0xC607F0 | PROVEN; that it lengthens frames was NOT confirmed | at most 4 of 34 noted long frames | unknown, small | high |
| 3 | "17,000 meshes" are changes of step; at most about one file is loaded for nine of them | 0xD1A60B | PROVEN for the counter, LIKELY for the share | see below | a margin saves work, not long frames | low |
| 4 | One buffer for points and one for triangles for each part of a mesh, with a pool | 0xC44BA0, 0xC450E0 | PROVEN | about 0.1 ms a second on the drawing thread | none, dropped | |
| 5 | The order of loading knows nothing of the direction of travel | 0xD99010, 0x94AF80 | PROVEN for the choice of step | later appearance, not longer frames | none measurable | low |

## What the long frames say

First visits, from 22:42:40 on, without the lines at a change of zone (`perf.csv`; `by_` is the reason our own code gives):

| Zone | over 33 ms | long in all | main thread | drawing thread | shaders | waiting | loading |
|---|---|---|---|---|---|---|---|
| 3090 | 161 | 354 | 222 | 117 | 9 | 3 | 0 |
| 3150 | 60 | 165 | 99 | 41 | 22 | 3 | 0 |
| 3050 | 71 | 163 | 52 | 102 | 6 | 2 | 0 |

- `spikes.csv`, the same zones, more than 10 s after a change: 34 frames. In 19 the main thread worked more (4.6 s together), in 11 the drawing thread (1.2 s), **in 4 neither reached half (0.3 s)**. Only the last kind looks like waiting for a lock, the disk or the driver. So all waiting together is a small part.
- Over 52 half minutes of the evening with more than 1,500 meshes, long frames go with meshes only at r = 0.32, not 0.71; the latter came from 29 lines. With files loaded, meshes and the usual length of a frame in one calculation, **files loaded count (about 4 long frames for 1,000 files, 3.3 standard errors), changes of step do not (0.7)**. The files are of all kinds, textures too, and their number is worked out from three columns. A hint, not proof of a cause.

## 1. The way of one model

| Step | Thread | Where | Locks |
|---|---|---|---|
| choose the step of detail, up to 5,000 things a frame | drawing | 0xD99160, 0xD98E40 | none |
| ask for the meshes of the step, about 3 µs | drawing | 0xD19880, 0xCA8510, 0x94AF80 | 0x26C4F70 and the manager's |
| read and unpack the file | loader | [data.md](data.md) | |
| take the mesh apart: format, points, triangles, materials | loader | 0xCA5EF0, 0xCE89E0 | the mesh's own (+0xAC) |
| texture with place and normal of each point, for light at the points | loader | 0xCE7E90 | **0x26C2408 throughout** |
| buffers for points and triangles | loader | 0xC44BA0, 0xC450E0 | 0x26C2408 |
| data for the depth pass, shares the buffers | loader | 0xCECA10 | 0x26C2408 briefly |
| all meshes there: job for the main thread | | 0xD19C60, 0xD1A680 | 0x26C4F70 |
| put into the model: part, material, textures, about 16 µs | main | 0xD1A060, 0xCDA820 | 0x26C2408 |
| into the visibility tree, first draw | drawing | [loading.md](loading.md), 1 | 0x26C2408 |

"Loader" for 0xCE89E0 and what it calls: there is no sample of it on either recorded thread, and it is reached through the load function of the file's class. LIKELY, not watched.

**First appearance on the drawing thread.** The client uses the freedom of D3D11: buffers and textures of models are made by the loaders. In 170 s and some 35,000 changes of step there is one sample of a buffer being created on the drawing thread, and next to none of state objects (0xD41940) or shaders. Input layouts (0xDE4C60) belong to the setting up of shaders, not to the mesh. What is left there is known: putting textures in (`spread`, `unpack`), the visibility tree (`tree`), shaders at first use (`ready`). Taking old parts away costs 264 ms in 170 s (0xCDB200 from 0xD99338), well spread. The scene was not a first visit, so new combinations of shaders and states are missing from it. OPEN: what DXVK does at the first use of a buffer or pipeline. That happens inside the driver and was not looked at.

## 2. The lock that a loader holds for nothing

**Corrected on 2026-12-30: this happens to next to no mesh, so there is nothing to gain.** In the game `points` counted 0 parts, in 3 minutes of zone 3030 and on the first visit to zone 3130, with 16,995 things coming into the picture. The study had read the function and its cost, but not whether it is reached. It is asked for at 0xCE9409 only if all of this holds:

- The mesh has no such picture yet (+0x734, asked at 0xCE93BD). **Nearly every one has:** the file brings it. The part `INF0` of a mesh (read by 0xCEB4E0), from its version 3 on, holds the picture finished, 16 bytes a point. If its length is what the client expects (width x height x 16), the texture is made straight from it at 0xCEB5F9, and the lock is held for that alone, as `points` wanted it.
- It is not part of a tree: the four flags +0x48C to +0x48F are `g_bLeafBillboard`, `g_bFrond`, `g_bLeafMesh` and `g_bBranch` of the material (0xD1B597 to 0xD1B60C), not settings of the player.
- Its material is neither `river` nor `lava` (+0x62C, 0x1A and 0x1B).

No setting of the player stands in the way: PROVEN for this function.

| 4,899 parts in 2,500 files picked at random | |
|---|---|
| the picture is in the file, with exactly the length the client expects | 4,769 |
| length 0: 112 parts of trees and 15 rivers, for which the client wants none | 127 |
| older `INF0` (version 2), would be converted | 3 |

Our way in was right: the only call of 0xCE7E90 is the one at 0xCE9409, and the test ran the client's own function through both places and counted every mesh. What follows was written before and is kept for the mechanism.

0xCE7E90 is called for each part of a mesh (0xCE9409), unless a flag (+0x48C to +0x48F) or the kind of material (0x1A, 0x1B) rules it out. It fills a texture with 16 bytes for each point:

```
ce7efc: push 26c2408 / call [EnterCriticalSection]
ce7f22: ...                       ; memory, order of the points (0xDE60B0, has its own lock)
ce7fb3: ... idiv edi              ; for each point: two calls through pointers, conversion
ce81a3: jb   ce7fb3
ce8206: call d4f1a0               ; only here the device: CreateTexture2D and its view
ce82f8: push 26c2408 / call [LeaveCriticalSection]
```

0x26C2408 is the lock of the whole drawing, named in 249 functions.

**Size.** Of 37,327 meshes on the disk 4,000 were read: 1.95 parts a file; points in a part: median 348, mean 1,304, 95% below 4,990, 99% below 14,562, largest 63,283. The client's own function, run in the test of `points` on a busy computer, takes 25 to 80 ns a point in several runs, the first of a size longest, as the order of the points has to be worked out too (a first estimate with a loop of our own said 10):

| Points | about |
|---|---|
| 1,304, mean | 0.03 to 0.1 ms |
| 14,562, one in a hundred | 0.4 to 1.2 ms |
| 63,283, largest | 1.6 to 5 ms |

The busiest half minute loaded about 2,300 files. Were they all meshes, the lock would be held for 150 to 470 ms of 30,000, 0.5 to 1.6%. **So this makes no frame of 33 ms.** Several loaders in a row at the lock could add up; by memory, Wine hands such a lock on in order and Windows lets a running thread go first, which was not checked.

**Repair.** Take the lock only for the device:

- 0xCE7EFC: `68 08` becomes `EB 24`, a jump to 0xCE7F22 over the entering.
- 0xCE8206: the call `E8 95 6F 06 00` goes to a function of ours that keeps all registers (0xD4F1A0 takes values in eax and ecx), enters the lock, counts 0x2561908 up and notes the owner in 0x256190C as before, and jumps on to 0xD4F1A0. Both ways out leave the lock as now.

**Tried to refute it.** What lies between uses the mesh, which the loader holds by its own lock, the memory functions, and the store of point orders. That one is counted up under its own lock (0xDE60CC to 0xDE60D7) and emptied only when nobody uses it (0xCE8229 to 0xCE824C). Not checked: whether a caller further up already holds the lock; then nothing is gained and nothing breaks.
Who could change what it reads meanwhile, one by one: the part of the mesh is made in the same function a moment before (0xCA5F9B) and gets into the list of its mesh only after 0xCE89E0 has returned (0xCA603F), so no other thread knows it. The points lie in a buffer of the loader, which it frees itself. What the format says is read before the lock already (0xCE7EB5), and the store of formats has a lock of its own, 0x2709234 (0xDE03BF). None of the four was ever protected by 0x26C2408: PROVEN from the code.

**Built as `points`, and taken out again on 2026-12-30, as there was nothing for it to do.** The code and its test are in commit 74a6cf3. Not with the jump: a thread between the two places at the moment of switching would leave a lock it never entered. Instead the address in the call at 0xCE7F01 is exchanged, ours notes for this thread that the entering was passed over, and the second place enters only then. Off is complete when nobody is between the two. In the test the client's own function makes the same texture to the byte, for 120 meshes, also when the lock is held already, when the texture is refused, and while four loaders run and it goes on and off. The log says how long the lock was not held.

**Repaired after the third reading** ([third-reading.md](third-reading.md)): `points` and `lockwait` each count the threads inside them by themselves. Such a thread waits for the lock, up to a whole picture, and counted as inside for everybody it kept other switches from going off (8 of 8 times in a test with pictures of 12 ms). The second place of `points` also counts itself. When `lockwait` goes off, 0 is written over the lock's address in its page: the client keeps the address of that page in registers, and a late call now goes to Windows and never into a DLL that may be gone.

**Making the texture only when needed** would save more. Its one user on the graphics card is 0xD8DD00, for at most 128 things a frame out of the list 0x27082C8. How many meshes ever get there is OPEN, and the texture would then have to be made on the drawing thread. Not advised without the counter.
**Test.** Both places in the client's file; the client's function on a made-up mesh with and without, same bytes in the texture.
**Windows.** The same code; the gain is probably smaller.

## 3. The drawing thread holds the lock for the whole picture

0xC60720 enters at 0xC60776 and leaves at 0xC607F0; everything is drawn between. Meanwhile no loader can make a buffer and the main thread cannot put a model in.

**Tried to refute that it matters, with success for the main thread.** It waited for this lock 52 times while taking in models, 258 ms in 170 s, up to 12.3 ms at once, nearly always with the drawing thread at work. But in the 12 ms after such a wait the drawing thread paused for only 0.8 ms on average, against 0.6 ms at any other time. At most 43 ms of the 258 could have lengthened a picture. It is mostly time in which the main thread would have waited anyway. The loaders are not in the recording.

**No repair advised.** The loaders fill buffers through the immediate context (`UpdateSubresource`, 0xD54F90, 0xD38B60), which only one thread may use at a time. The lock is needed for that. New buffers could be created with their contents instead, without the context and the lock; those from the pool could not.

## 4. Are 17,000 meshes real?

No. The counter counts changes of step for each thing ([loading.md](loading.md), 2). New here is the share of files. In 16 half minutes of first visits, files loaded (change of `things`, plus `went` and `once_went`) come to 2 to 14% of `meshes`; over the evening 42,096 against 372,096, 11%. As files of all kinds are counted, **at most about one mesh file is loaded for nine changes**. The exceptions are lines at a change of zone.

- `lumps` in one visit: 8,038 things came, 37,124 changes from one step to another. That is 4.6 changes for each thing that came. Walking past a thing gives a few of these without anything flipping.
- `store` in the same visit: 1,644 files came back out of it, 7,988 found no room at 128 MB.

**A margin**, first idea (let go only 5% beyond the border; built only for steps of detail, see below): the ring at 150 m grows by 10% in area, so about 10% more meshes are held. Points and triangles were 101 MB in main memory and as much in buffers ([memory.md](memory.md)), so **about 10 MB in main memory and 10 MB in buffers**; how much of the buffers lies in the 4 GB of addresses depends on the driver. It saves at most 19 µs for each flip avoided, spread over many frames: work, not long frames. Later appearance is ruled out, as only letting go changes. LOOK: some things stay a little longer.
**A larger store** (256 MB) is known and measured in [performance.md](../performance.md). It saves reading, which runs on the loaders, and costs its size in addresses.
**Built as `margin`, tested, and taken out again on 2026-12-30, before anybody had it.** The code and its test are in commit caab3cf. The reasons: running straight on it spared next to nothing (7,174 orders became 7,119), and it could hold a step for any length of time, so when the camera leaped, something near had another outline than in the client alone until its meshes were read ([../performance.md](../performance.md), "Steps of detail and the outline"). How it worked: at 0xD99149, the place `lumps` uses too, the client's own function (0xD98E40) is asked first as ever. If the answer is a step with less detail than the thing has, it is asked again with the distance divided by 1.05 and the size on the screen enlarged to match. If that would still give at least what is there now, the thing stays. So all borders and settings of the client hold. Nothing was held within the reach of any targeting. Three limits:
- **A thing that goes altogether goes at once.** The first version held those too. Treasures and other things to click on come this way, and whether they would then count as seen for longer was not known; [the rule about who is seen](../performance.md) leaves no room for that. The test compares every frame: the same things are there as in the client alone.
- Only what is in the picture is held. The test showed why: a change to less detail that is asked for later while a thing is still being read for the first time can start its reading again, and it would appear later than without us (3 cases among 2.8 million looks).
- Under 256 MB of the largest free piece of addresses there is no margin, until it is over 384 again.

In the test (the client's code, 4,000 things): swaying 3 m to and fro, 4,795 orders for meshes became 3,164, and 3,696 with the camera 45 m out (3,092 before near things were left alone, 1,560 while it held things that go, too); running straight on, 7,174 became 7,119. With leaps of the camera of 45 and 60 m, 61 of 153,219 looks at near things had another step, 141 of 472,955 with the camera far out. Nothing had less detail than without it in any frame.

## 5. Buffers

One for points and one for triangles for each part, sizes rounded up to steps of 256 bytes, four to each doubling (0xC44B20), so up to about a quarter is waste. Freed ones go into a pool of 32 MB and 8 MB (0x2154F10, 0x2154F0C), and at the start of each picture at most one of each that was idle for 15 s is really let go (0xC44280). Points of a part take 53 KB on average, 13 KB in the median; triangles 7 KB.

Parts of large buffers would save creation, which the drawing thread hardly sees (21 ms for letting go in 170 s, one sample for creating), and binding, where `instance` already helps. In exchange every place that takes a buffer would need an offset. DROPPED.

## 6. The order of loading

The step comes from the distance to the eye and the size on the screen alone (0xD990C4 to 0xD9910A: eye at +0x10, scale at +0x20 and +0x24); speed and direction are not used. Things are looked at in the order of their list, 5,000 a frame (0xD99184), and files are fetched in the order they were asked for ([data.md](data.md)).

Asking ahead in the direction of travel would let things appear earlier. It does not shorten long frames: in the recorded lumps the meshes were there within a frame of being asked for, and taking in costs the same. It needs more memory. Worth it only if things are seen to appear late. OPEN.

## Counters that are missing

In order of use. None changes what the client does.

1. **A recording of the drawing thread and of one loader during a first visit**, with today's switches. It would explain the 260 long frames that count for the drawing thread. Nothing else in this study can. The catcher for long frames built elsewhere should note the drawing thread's stack too.
2. **Waiting for 0x26C2408.** At 0xC60776 and 0xCDA820: time to get in, the longest in a frame, and the thread that held it before (0x256190C). In 0xCE7E90: time held, longest, number. This settles 2 and 3. Below 2 ms in all long frames: drop both.
3. **Flips.** At 0xD98F80: changes back to a step the thing had less than 10 s before. A margin would be worth another thought only if they are over a fifth of all, and then only with an answer for the leap of the camera.
4. **The look at all things.** `lumps` noted 37.8 ms for one, usually it is 1 to 2. Needed with it: seconds since the change of zone, things that came in that frame, time waited for 0x26C4F70. Probably it is the arrival of a whole zone: at 3 µs each, 8,000 new things take 24 ms. LIKELY, not shown.
5. **Use of the texture for light at points.** Meshes that pass 0xD8DE08 against meshes made at 0xCE9409.

**Built of these:** 2 as `lockwait`, for all places that enter the lock, not three. The time held by loaders was what `points` spared, had there been any (2). 3 and 4 in `lumps`, which stands at the look at all things anyway: "back within 10 s", and "looks over 5 ms". The time waited for 0x26C4F70 is not split off; the time for ordering the meshes, in which it lies, is.

## Looked at and dropped

- The lock as the reason of the long frames in the old recording: pauses of the drawing thread over 1.5 ms with an idle main thread are 26 ms in 170 s.
- Making buffers on the loaders instead of the drawing thread: the client does it already.
- A limit on things that appear for the first time: things one can stand on, and enemies, must not come later, and nothing marks them ([loading.md](loading.md), 2).

## Ground, grass and tessellation: no repair like `points`

The repair in 2 works because a *loader* does long private work under the lock while the drawing thread wants it. All functions that enter the lock and have a loop inside were looked through for the same. None has it:

| What | Where | Thread | Why not |
|---|---|---|---|
| a piece of ground, its buffers | 0xCCF5E0 | the one for drawing commands: the client itself checks for it ("isRightThread"); 0.5 ms in 170 s in the samples of the main thread | under the lock it only makes one buffer of points and two of indices; nothing is converted there |
| heights of the ground | 0xCCE340 | the same check | the client already leaves the lock (0xCCE45F) for the conversion and enters it again (0xCCE59B). What is left under it is a copy of 16-bit numbers. Not in any sample |
| a patch of grass | 0xDE8160, only from 0xDE74D0, only from 0xCB7CB0 | drawing, 6 ms in 170 s | a long loop over all blades is under the lock, but on the thread that holds it for the whole picture anyway (3). Nobody would wait less |
| grass, near the camera | 0xC7C260 | not known, in no sample | a short loop |
| lists for tessellation | 0xDF49A0, from the making of a mesh (0xCE89E0) | loader | the long part, finding neighbours (0xDF4FC0, 0xDF50B0), is before the lock. Under it: two buffers and one number written for each index |

PROVEN for what is under the lock (read), LIKELY for the threads (one recording of 170 s, no first visit). Spreading the grass over frames would be the only thing left; 6 ms in 170 s, never more than one sample in a row, is not worth it. **Dropped.**

## Not reached

Who fills the list 0x27082C8; the inside of DXVK.
