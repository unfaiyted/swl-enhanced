# The client's code: loading scenery and long frames

Review of 2026-12-29, study only; 1 and 2 were built afterwards as `tree` and `lumps`, see "Built" at the end of each. Addresses with base 0x400000. Basis: the client's machine code, 170 seconds of samples of the drawing and the main thread on one run through zone 3030 (both 2,000 a second, one clock; "at 45.1 s" is counted from the first sample), an older recording with full call stacks inside Umbra, `perf.csv` and `spikes.csv`. One computer. Textures and the store of unused resources are looked at elsewhere.

| | What | Where | State | Costs | Gain | Risk |
|---|---|---|---|---|---|---|
| 1 | Visibility tree: each thing put in, moved or taken out walks the whole list of its node; when moving, the walk of the old node is done before the thing has left it and can change nothing | 0x14C8250, called at 0x14C8B14 | PROVEN | 0.43% of the drawing thread always; 12 and 7.5 ms in two frames in a row when much appears at once | 1: about half of it with two bytes; nearly all with new things only added | low |
| 2 | Steps of detail are asked for and taken in without a limit per frame | 0xD98E40 asks, 0xD1A630 takes in | the lump PROVEN, the repair LIKELY to help | 8 to 11 ms of the main thread while the drawing thread waits, 3 to 4 of the 19 long frames | these frames about 8 ms shorter | low to middle |
| 3 | The same border for loading and letting go, no margin | 0xD98EEE to 0xD98F76 | the missing margin PROVEN, that things flip OPEN | about 19 µs for each flip on both threads, and the reading of the file | unknown, probably small for the frame rate | low |

Together with `spread` (12 of the 19 long frames) 1 and 2 cover 16 of 19.

## The seven long frames without textures

| At | Length | What it was |
|---|---|---|
| 45.12 s | 26 ms | the drawing thread had finished and waited 15.6 ms: the main thread took in arrived models (0xD1A630, 10 ms in this pass) before it could start the next picture |
| 45.15 s | 39 ms | about 12.5 ms in the walk of finding 1, then 9.7 ms waiting for the main thread, which took in models again (8 ms) |
| 45.19 s | 31 ms | 7.5 ms in the same walk, then 6.4 ms waiting for the main thread (models, 5 ms) |
| 48.16 s | 26 ms | work: 11.5 ms visibility and 8.5 ms drawing, spread over many functions, nothing that stands out |
| 48.46 s | 24 ms | 11.5 ms waiting for the main thread: models, 10 ms |
| 56.60 s | 26 ms | 20 ms waiting for the main thread: 15 ms for messages of the server (0x4210B0, 0x62BA62), known, see performance.md |
| 124.05 s | 31 ms | everything longer than usual, effects most (9 ms); the main thread busy for about 20 ms with Flash and its own work. Not loading: nothing was asked for or taken in around it |

A pause of a thread in the samples is a time it was not running. In all five long pauses here the main thread was busy, so the drawing thread waited for it, not for the disk or the graphics card. The step at 0xD6ABD0 is part of the frames at 45.28 s and the other eleven.

**The four frames from 45.12 to 45.28 s are one event.** At 45.13 s the drawing thread asks for new steps of detail for 2 ms in one frame (0xD98F9E; normally hardly ever a whole sample). At 45.14 s the main thread takes in what has arrived, 10 ms. At 45.16 s the drawing thread puts the new things into the visibility tree, 17 ms of Umbra. At 45.28 s come the textures, 17 ms. The same at 48.4 s, smaller. By the average cost of one (below) some 600 were taken in in the frame at 45.14 s. They came within a frame of being asked for, so nothing was waited for on the disk.

## 1. The visibility tree walks whole lists for nothing

Umbra keeps all things in a tree of boxes. Each node has a list of its things and a mask, the "or" of the masks of all things in it and of its children (+0x14 in the table at [0x1EBC238], 24 bytes a node). 0x14C8250 works the mask out anew, by going through the complete list:

```
14c8286: mov ebp,[eax+4]          ; number of the thing
14c8289: mov eax,[eax+8]          ; next in the list
14c828c: or  ecx,[edx+ebp*8+4]    ; its mask
14c8290: test eax,eax
14c8292: jne 14c8286
```

It is called for every single thing: put in (0x14C8AC0 in 0x14C8A50), taken out (0x14C888F in 0x14C8820), moved to another node (0x14C8B14 for the old and 0x14C8B60 for the new one, both in 0x14C8AE0). So n new things cost n x n steps. A new thing goes into the root (0x14C99F0), and at the next look a node with 12 or more is divided by moving each to a child, one after the other (loop at 0x14CD370, 0x14CCD40).

**The mistake.** 0x14C8AE0 moves a thing:

```
14c8b06: lea  eax,[ecx+eax*4]     ; the number of things in the old node is one less already
14c8b09: push ebx / mov ecx,ebp / call 14c8040   ; old node: "look at me again"
14c8b11: push ebx / mov ecx,ebp / call 14c8250   ; old node: mask anew, through the whole list
14c8b19: mov  eax,[esi+0xc]       ; only now the thing leaves the list
...
14c8b55: mov  [edi+4],esi         ; and joins the new one
14c8b60: call 14c8250             ; new node
```

The walk at 0x14C8B14 still finds the thing that is about to leave. It cannot see that anything has gone. The function that only takes out (0x14C8820) does it in the right order, first out of the list, then the walk; so this looks like a slip.

**How often.** 730 ms of 170 s, 0.43% of the drawing thread and 4.5% of Umbra's own time, in every scene; 9 ms on the main thread. At 45.16 s 25 of 26 samples in a row, at 45.20 s 15 of 16. The recording of these samples has no call stack inside Umbra. An older one of another evening has: of 10 samples in the function 5 came from 0x14C8B14, the walk that is for nothing, 3 from 0x14C8B60, 2 from 0x14C888F. Few, but they agree with the code: in a model of the tree with made-up things, dividing it costs about 2 n x n steps in all, half of them this walk: 0.8 million for 650 new things, 8 million for 2,000 (29 ms there), 50 million for 5,000 (190 ms). The model ran as 64 bit with its own memory layout, so its times are only a rough guide. The two bursts would be some 1,000 to 1,500 things by it.

**Tried to refute it.** Could the walk be there to pick up masks that have changed since? The masks of things start as all ones (0x14C4573); of the functions that name the table directly none writes one without the node being worked out by its own call, but writes through a pointer were not traced one by one. Does somebody need the mask between the walk and the unlinking? No, there are only moves of pointers between. Is the walk needed to make the mask smaller for what was moved before? It does that, one step late. Without it a mask can keep bits of things that have gone until the next change of the node. That is the safe side: its only reader (0x14CD8E3) uses it to pass over nodes nobody may see, so at worst a node is looked at that could have been passed over. Nothing can go missing.

**Repair, smallest.** `EB 06` instead of `53 8B` at 0x14C8B11: jumps over the push and the call to 0x14C8B19. All registers used after it are loaded anew or untouched, and the called function takes its argument off the stack itself, so the stack fits. Saves about half.
**Repair, full.** In addition, where a thing is put in (calls at 0x14C8AC0 and 0x14C8B60) no walk either: the mask of the node "or" that of the new thing, and up to the parents while something changes. Same result as a walk if the mask was right before. Only taking out would still walk (2 of the 10 samples).
**Test outside the game.** Find the bytes in the client's file; run the client's own function and ours on made-up trees and compare all masks: ours must have at least the bits of a mask worked out from scratch.
**Measuring.** Not with `/perf ab` standing still, 0.2 to 0.4% drowns there. Same route with and without, counting long frames; better a counter in the switch: the longest list seen and calls in a frame.
**Gain.** The frame of 39 ms becomes about 27 to 33, that of 31 ms about 24 to 27. Larger where more appears at once, perhaps just after a change of zone (see below, OPEN).

**Built: `tree`.** Another repair than the two above, as it needs no proof about who writes masks. At all four calls: if the first thing of the node has all bits and the mask of the node has all bits too, the walk is left out. It could only find all bits again and would then stop. Everything else walks as before.

**The gap about the masks is closed as well.** All 59 places that name the table of things (0x1EBB1DC) were followed through every path of their functions, wherever the pointer or one made from it goes. The mask is written in two places: all ones when a thing is made (0x14C4573), and exchanged between two things when one is taken out of the table (0x14C3AA5, 0x14C3AAB). The table is copied as a whole when it grows (0x14C3C90). So in this client every mask of a thing is always all ones: PROVEN for access by way of this table; a pointer kept elsewhere was not found.

**Test.** The client's own functions for putting in, moving and taking out, on a made-up tree: 1,000 things at once in the root, divided as the client does it, then 4,000 random changes. Masks, lists, counts and marks are the same at every look, also with random masks that are changed unseen. 21,698 walks over 2.0 million things become 299 over 267. 2,000 new things: 12.3 ms without, 0.6 with; 650: 1.2 and 0.2.

## 2. Steps of detail come in one lump

**What "19,000 meshes" are.** `meshes` in `perf.csv` is the client's counter "Streamed Meshes" (0x1BD8EA4). It goes up in one place, 0xD1A60B, at the end of the job that gives one thing its new step of detail (0xD1A060, `LODing\MeshStreamer.cpp`). It counts each change of step of each thing, also the change to "nothing" (-1), and each of a hundred equal lamps. So they are not 19,000 different meshes, nor files read: PROVEN. With the 5,000 things of an area, a border at 150 m and 200 m of running in half a minute, about 85% of the things in reach are exchanged. Coming and going, with one or two steps between, makes 10,000 to 20,000 without anything flipping. In the last 45 seconds, standing, nothing was asked for or taken in at all.

**The way.** Each frame 0xD99160 goes through all things and 0xD98E40 finds the step for each. If it is another than before (+0x2A), 0xD19880 asks for the meshes of the step. When all of them are there, 0xD1A680 puts a job into the list for the main thread, which does all jobs in the list at its next turn (0xC6BC79 below 0xC602B2). At that time the drawing thread stands still.

**Costs.** Around 35,000 changes in the recording (from `perf.csv`, which covers slightly other seconds): 115 ms of the drawing thread for asking, about 3 µs each, and 554 ms of the main thread for taking in, about 16 µs each: 12 for putting the meshes in, under 3 for removing the old. On average 0.4% of a core, nothing to gain. What hurts is the lump: of 1,003 passes seven took 3 ms or more, 42 ms together, five of them in the two events above. Freeing the meshes themselves was not seen on either thread; the making of their buffers on the graphics card was not followed up.

**Repair.** A limit where it is asked for, not where it is taken in (there the order of the jobs counts): in 0xD98E40 at 0xD98F78, `cmp bl,[esi+2Ah]`, act as if the step were the same once a frame has had its share, say 100. As +0x2A then stays, the thing asks again in the next frame by itself; nothing has to be remembered. Usual are 7 a frame, so the limit would be met only in lumps. 600 would take six more frames, about 60 ms, in which they keep their old step or are not there yet. For a change of zone the limit has to grow while it is reached in each frame, as in `spread`.
**What could go wrong.** Things appear up to a few frames later; letting go should be free of the limit, as it gives memory back. Not a gain if a lump comes from the disk at once and not from the asking; at 45 and 48 s it was the asking. Finding 1 and part of the textures get smaller with it, as less arrives in one frame.
**Test and measuring.** The limit as plain arithmetic in a test; the bytes in the client's file. In the game the same route, and in the log how often it was reached and the largest number asked for in a frame.

**Built: `lumps`, only for what is in the picture.** Who comes by this way: only a thing with somebody who orders its meshes (+0x2C). These are made in two places (0x920C9B, 0x923B4F), both of `VisualMesh`. Characters are another class and change at once (0xD98DD0), so they are not touched. But a `VisualMesh` is not only scenery: treasures and other things of the game world (0x52D7D0 from 0x69ECC0), models of effects and spells (0x9148D0), and tracers (0x93AF40) use it too, and nothing in the thing says which it is. So the way itself does not rule out the marking of an attack. Therefore only a change from one step to another waits, if the thing has a step in the picture (+0x29), one asked for (+0x2A), and another one is wanted: whatever is not there yet, comes back or goes passes at once. In the test the same things are in the picture in every single frame, with and without.

**And only far away** (2026-12-30): a thing's outline differs from step to step, and the crosshair and the search for the visible go by it. So what has its near edge within the reach of any targeting (65 m with the camera 5 m behind, 105 at 45 m) changes at once. Where the camera and the character are comes from the client's own question at 0x4D6192, asked in every turn for the character we play; how far the crosshair looks is read at 0xAB09B7. The border at 50 m, below which the client always gives full detail, thus lies within the limit and is never spread. After a leap of the camera nothing is put off for 30 looks, so that what waited is asked for at once. **So the lump that a leap itself brings is no longer spread**, only one that comes while the camera goes on.

**What that costs.** In a jump most of a lump appears, and that part stays as it is. In the made-up scene, over the whole run, three of four changes that need meshes were things appearing. How it is in the game nobody knows yet; the numbers of `lumps` in the log say it. If it is mostly appearing there too, the switch gains little, and the next step would be a sure mark of fixed scenery.

**Order.** The client goes through its list in the order of the list, 5,000 things a frame, not by distance. To sort would cost something; free of charge is only to keep the last quarter of the share for full detail, which is what is near.

## 3. No margin between loading and letting go

0xD98E40 works out the distance to the edge of a thing and its size on the screen, squared, and compares (values as in the file, the settings may change them):

- nothing, if the size is below 225 (15 squared) and the distance over 50 m: 0x1B964CC, 0x1B964D0
- nothing, if the size is below 40,000 (200 squared) and the distance over 150 m: 0x1B964D4, 0x1B964D8. In effect the border for nearly everything
- full detail nearer than 50 m: 0x1B964E4
- between, the borders of the thing itself (+0x40), from coarse to fine

The step it has now (+0x2A) is only compared with the result, never used to find it. So there is no margin at all: PROVEN. A thing at 150 m that is loaded at one step and let go at the next would be loaded anew each time, and as the store of unused resources keeps nothing (performance.md), from the disk.

**Whether that happens is OPEN.** The samples cannot tell which thing it was. Running straight on crosses each border once. Turning the camera may move the eye by some metres and with it a ring that holds, in an evenly filled area, about a tenth of the things; that the distance is taken from the eye and not from the figure is likely, but not traced. To find out: a counter at 0xD98F80, how many things change back to the step they had less than 10 seconds before. Only if that is a good part of all changes, a margin is worth building: let go only 5% beyond the border. It would keep a little more in memory, which is short.

## The freeze at a change of zone

There is no recording of one, only the tables. **What they say:** it is the main thread, working, not waiting. In the first 10 seconds after a change (98 frames in `spikes.csv`) 76 have the main thread at 80% and more and the drawing thread below 50%; 12 are the drawing thread's alone, 74 to 133 ms. In the changes since about 11:26 the longest frame was 305, 344, 660 and 598 ms, with the main thread at work for 281, 285, 646 and 406 ms by the client's clock and 0 to 55 ms waiting for files. Before it was about 2 seconds; that it fell when our windows began to be built only when opened fits, but is not proven, and one such change in between still had 775 ms. So it is most likely the Flash engine loading the windows and starting ours: LIKELY, needs a recording of the main thread over a change.

The 12 frames of the drawing thread alone come 1 to 8 seconds after the change. The taking in of textures and finding 1 are both candidates, as all things of the area go into the tree at that time; the model says 29 ms for 2,000 at once. OPEN. A recording of the drawing thread over a change would settle both.

## The freeze after a jump pad in Agartha

Not solved: the code gives candidates, no proof. Recorded on one day in zone 5060: 14 frames of 0.39 to 0.78 s (and one of 2.6 s) in which both threads did next to nothing. The lengths vary, so it is no fixed time. The log, which covers the three of the afternoon, shows no change of the client's state then, so neither the picture for a teleport (`0xAC71E0`) nor the change of zone (`0x51EAE0`) takes part.

One blocked thread is enough: the main thread waits for the drawing thread at `0xC5FB92` and `0xC600D3`, the drawing thread for the main thread at `0xC6086E`, all without a limit. What can block one of them:

1. `0x94AF80`, a file wanted at once (97 callers, among them figures, effects and the camera): the main thread waits in rounds of 50 ms at `0x94B3F6` until a loader is done. If the file is not in `RDB`, `0x968FF0` takes it from the file server first (`0x96930D`), which takes as long as the network does. The client did add files during play: `RDB/le.idx` and the newest `.rdbdata` were written 12 times in bursts within two and a half minutes in Agartha. That one of the freezes fell together with such a write is not shown.
2. The lock of the local files (`+0x30` of `LocalRDBSource_c`). `0x96DA90` holds it alone while it writes a downloaded file and its place in the index; every lookup (`0x96E550`, `0x969830`) needs it, also those of the main thread. If the disk makes that write wait, everybody waits. `0x96B7E0` writes the whole index of 60 MB under the same lock, but from its conditions at most once a minute, and as a new file. That it ran during play was not seen: `le.idx` was changed in play twice in one evening, each time together with an `.rdbdata`, but its time of creation stayed that of the game's start, so single entries were written into it, not the whole. No long frame was noted at the second of these times. One evening, so weak evidence.
3. `0xCCCD00`, the ground: `Sleep(50)` until nothing of it is outstanding. In a frame it is reached through `0xC5FEE0` only if the ground is marked for rebuilding (`+0x606`, set in `0xCCBB80`), and through `0xC60162` only when the client changes how drawing commands are handed over (`+0x74` and `+0x78` of the command buffer differ). A jump alone gives no reason for either.
4. `0xBC2280` (a Flash file, `Sleep(20)`), `0xD11080` (working memory for ground, water and shadows), and waits inside the graphics driver.

`tools/waits` tells them apart. What could be done depends on it. For 1: ask for the file earlier, or let those callers that can do without it for a while go on; risky for whatever expects a finished object, and never for the ground and what one stands on. For 2: write outside the lock; a mistake there damages the game's files, so rather not from outside.

## First visits, the main thread's side

Study of the evening of 2026-12-29. Data: `perf.csv` and `spikes.csv` of first visits to 3090, 3150 and 3050, all switches of the user on, other tests running beside it; and the 170 s of samples of the main thread in zone 3030, which are older than most switches and hold no first visit.

**In short.** No step of taking in models on the main thread was found that makes a frame of 33 ms by itself; the longest seen is 11 ms. What there is above 50 ms on the main thread during these visits lies mostly in the last seconds before leaving a zone, not in arriving scenery. The rest cannot be named from the tables. `watch` was built to name it.

### What the tables say

- **Who is busy.** By `by_*` the long frames are work: `by_gpu` and `by_jobs` are 0 in every line, `by_wait` 0 to 3, and files the main thread waits for (`c_load`) 1 to 16 ms in 30 s outside changes of zone. In 3090 and 3150 more of them count for the main thread, late in 3050 for the drawing thread (39 against 9 in the half minute with 15,000 `meshes`).
- **Frames over 50 ms from 8 s after arrival** (`spikes.csv`): main thread 20, drawing thread 11, neither 4. But 12 of the 20 are two rows of six: 3090 at 207 to 211 s and 3150 at 190 to 195 s, each the last frames before the next zone began (16 and 4 s later). The same row stands before every other change of that evening. So this is most likely the leaving, not play. LIKELY, from the times alone; the tables have no column for it. The frame of 484 ms in 3090 belongs there.
- **What is left on the main thread during play: 8 frames**, 61 to 110 ms and two of about half a second: 3150 at 17 s (625 ms, noted as 571 ms of work) and at 180 s (546 ms, 511 ms of work), with 1 ms of files. The second is 11 s before that zone was left. Something done once, not a sum of small steps. OPEN what.
- **"Neither"** is four frames of 70 to 88 ms, one of them within a row of leaving. The processor time behind it goes in steps of 10 ms and the time of such a frame is itself rounded, so part of it may be the two threads by turns. What is excluded: the graphics card and the job helpers (0 throughout), files (too few ms). Not excluded, and not to be told apart from the tables: a lock held by a loader, memory swapped out, the driver, and other programs taking the processors (3 to 8 of them were busy with our tests). Correction of the question: this is a small group, not a quarter of the problem.

### The steps on the main thread

One pass is the time without a break in one step, 0.5 ms exact. Sums over 170 s.

| Step | Where | Longest pass | Passes over 8 ms | Sum | Limit per frame |
|---|---|---|---|---|---|
| characters come into view: messages of the server | 0x4210B0, 0x62BA62, 0x43BA3C | 15.2 ms (at least 8 characters) | 11 | 855 ms | one second, so in effect none. Must stay: later messages would wait too, perhaps an attack |
| of it: the script of a character's effects | 0x8F2F90, 0x778301 | 5.5 ms | 0 | about 60 ms | none; see below |
| of it: names of bones | 0x8F2D5A | 4 ms | 0 | 34 ms | taken away by `bones` |
| jobs of the drawing thread for the main thread, nearly all of it a new step of detail put in | 0xC6BC79, 0xD1A630 | 11.1 ms | 3 | 616 ms | none. The list holds other commands whose order counts. `lumps` limits what is asked for, but only for things already in the picture |
| files asked for | 0x95046C | - | - | - | about 100 files a turn, exists |
| a file wanted at once | 0x94AF80 | see above | - | - | none, it waits; `loadwait` shortens the waiting |

**What `spread`, `lumps`, `loadwait` and `unpack` leave:** first appearance of things (`lumps` lets it pass on purpose, as the marking of an attack may be among them), and the making of characters. `spread` and `unpack` work on the drawing thread.

**The script of a character's effects.** Making a character builds for each effect in its list a new object with its formulas and commands (0x8F2FD4 to 0x91CBC0, 0x91DF40, then 0x778F.. to 0x763440). The description itself is found in the store. The time is spread over the building (taking apart commands, joining lists, looking up properties), no single place above a quarter. Each character needs objects of its own, as they hold its state. So nothing is done twice for nothing. No repair.

### Ranking, by milliseconds saved in long frames

| | What | Saves in a long frame | State |
|---|---|---|---|
| 1 | `watch`: find out what the two frames of half a second and the drawing thread's frames are | nothing by itself; the two alone are over 1,000 ms, all else on this side together is at most 15 ms a frame | built |
| 2 | `bones` | up to 4 ms where people appear | built before |
| 3 | `lumps` | up to about 8 ms | built before |
| 4 | A limit for the first appearance of things | up to about 10 ms, 3 passes in 170 s | not built: nothing tells scenery from the marking of an attack there |
| 5 | A limit for the messages of the server | up to 10 ms | not built: would hold back warnings |

**To do in the game:** switch on `watch`, visit one or two zones that were not visited since the start, at least three minutes each, leave normally, `/perf`. Then `tools/frames frames.csv SecretWorldLegendsDX11.exe --after 8`, and `--each` for the frames above 300 ms.

## Looked at and dropped

- The lists at 0x14C8310 (goes through all nodes only to fetch memory): 62 ms in 170 s, 0.04%.
- A limit on the jobs of the main thread (0xC6BC79): the list holds other commands too, whose order counts.
- The pass through all things for their step each frame (0xD99160, 2.3% in 0xD99010 and what it calls): about three quarters of it waiting for memory ([math.md](math.md)); `distances` fetches it beforehand.
- Tidying of the store (0x94D8B0): not one sample on either of the two threads; what it does wrong is with another review.
