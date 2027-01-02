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

(Older. With `watch` two changes were recorded since, see the next section.) There was no recording of one, only the tables. **What they say:** it is the main thread, working, not waiting. In the first 10 seconds after a change (98 frames in `spikes.csv`) 76 have the main thread at 80% and more and the drawing thread below 50%; 12 are the drawing thread's alone, 74 to 133 ms. In the changes since about 11:26 the longest frame was 305, 344, 660 and 598 ms, with the main thread at work for 281, 285, 646 and 406 ms by the client's clock and 0 to 55 ms waiting for files. Before it was about 2 seconds; that it fell when our windows began to be built only when opened fits, but is not proven, and one such change in between still had 775 ms. So it is most likely the Flash engine loading the windows and starting ours: LIKELY, needs a recording of the main thread over a change.

The 12 frames of the drawing thread alone come 1 to 8 seconds after the change. The taking in of textures and finding 1 are both candidates, as all things of the area go into the tree at that time; the model says 29 ms for 2,000 at once. OPEN. A recording of the drawing thread over a change would settle both.

## A teleport inside a zone, and the end of a change of zone

Study of 2026-12-30, from one session with `watch` on in zone 3140 and around two changes of zone. One computer, under Wine. What was built from it since says so below; none of it has run in the game yet. The samples lie about 2 ms apart early in a frame and 5 ms later, and the first 25 ms of a frame are not seen. So all times are estimates by the gaps between samples, good to about 10 ms, and pieces below that are left out.

**In short.** A teleport is not one hitch but six frames, about 1.1 s together. Three pieces of it are work done for nothing: the picture is made in a dozen smaller sizes nobody looks at, Flash cleans up its memory once for each window it closes, and all of the interface is closed and opened again within one frame. A fourth is a loader that holds the lock of the whole drawing while it unpacks a picture.

### The frames

| When | Length | What the main thread did |
|---|---|---|
| 08:58:48 | 124 ms | about 98 ms making the teleport picture (A) |
| 08:58:48 | 577 ms | about 93 ms Flash cleaning up at closing windows (B); about 180 ms Flash, scripts and layout of closing and opening them (C, D); about 132 ms waiting for the drawing thread (E); 11 ms unpacking pieces of the map; about 110 ms other small pieces |
| 08:58:48-49 | 156, 98, 61 ms | mostly waiting for the drawing thread, which draws the new place for the first time: 57, 46 and 21 ms |
| 08:58:49 | 81 ms | about 50 ms Flash, the interface settling |
| 08:55:39, 09:01:41 | 125, 132 ms | start of a change of zone: the picture again, 94 and 106 ms (A) |
| 08:55:40, 09:01:41 | 98, 197 ms | Flash cleaning up at closing windows, 39 and 87 ms (B) |
| 08:55:47, 09:01:45 | 468, 414 ms | end of a change: about 230 ms Flash opening the interface (D), 22 and 31 ms cleaning up (B), 23 and 25 ms waiting |

The picture that was seen being unpacked is all of the frame of 124 ms, before the long one; in the long one only about 11 ms are pictures, pieces of the map.

### A. The teleport picture is made in all smaller sizes

`0xAC71E0` puts up the picture at a teleport and at the start of a change of zone. `0xACF630` picks one for the zone by chance, waits for the file (`0x94BE70`), and hands it by `0xB97A80`, `0xD4D390`, `0xD4F910` and `0xD38250` to `D3DX11CreateTextureFromMemory`, on the main thread and under the lock of the whole drawing (`0x26C2408`): PROVEN. The number of sizes is left at "all", so d3dx makes every smaller one down to 1 x 1. By the samples 35 to 40% of the time is unpacking the jpg or png, about half (48 to 55 ms) the smaller sizes, about 8 ms the driver.

There are 168 of these pictures, nearly all 2560 x 1440 or 1600. A smaller size is only looked at when the picture is drawn smaller than it is. In a window as large as the picture or larger it never is.

- **Repair:** ask for one size only, if the window is at least as large as the picture both ways; otherwise leave it. About 50 to 55 ms of 100 at every teleport and every change of zone: LIKELY.
- **Another thread, later:** no. The next frame is the long one, so there would be black instead of the picture. **Earlier:** the choice is made by chance at that moment. **Risk:** low; to check: that the picture is never drawn smaller while it comes or goes.
- **Built:** `splash` in Perf (`addons/perf/t_splash.h`), off by default. It looks at the width and height of what is drawn into and makes as many sizes as can be looked at.
- **In the game on 2026-12-30 it made things worse:** the frame of the picture took 194, 201 and 198 ms instead of 135, 128 and 143. It asked d3dx11 how large the picture is, and Wine unpacks the whole picture for that answer (about 50 ms, seen in the samples). And the pictures of Kingsmouth are larger than this screen of 1800 x 1125, so they were made in all sizes as ever. Repaired the same day: the size is read from the first bytes, and a larger picture gets one or two copies instead of ten. Not tried again yet.

### B. Flash cleans up once for each closed window

When a window's file is let go, `0xB16D90` (told so by "ClipUnloaded", registered at `0xB14EAC`) makes the movie collect its unused memory: `0xB16EFC`, `0x1336460`, `0x11BE7A0`. A full pass each time, about 10 ms (our log: 3,447 objects, 11 ms), and one for each window: PROVEN in the code; about 8 in a row in the teleport from the samples.

**A clean-up inside a release stands the client still for good** (barber shop, 2026-12-30, seen on two computers). The engine gives up objects from a list in its collector (+0x20 to +0x30; bit 0x8000000 of +0x2C while in use, `0x11BEBB0`). The end of the barber shop's object (`0xA8F9A0`) changes the client's marks, windows close, and `0xB16EFC` asks for a full clean-up. `0x11BE7A0` does not look at that bit and begins the same list anew under the release. CERTAIN from code and the record of the standing thread. Without our files the same call stands there, so it is LIKELY the client's own mistake; not tried. Built: `onFull` in `src/sweep.h` leaves the clean-up out while the list is in use.

- **Repair:** note that it is due, and do it once after the last window has gone, in the same or the next frame. About 80 ms of the 577, and 50 to 100 ms over a change of zone, except for the one pass that stays: LIKELY.
- **Risk:** low. The memory is freed a frame later. The movie has to be held until then, and a movie that goes itself must drop the note.
- **Built:** `onesweep` (`addons/perf/t_onesweep.h`), off by default. The one pass comes at the end of the same round over all windows, so nothing is freed later than before the first new window opens, and it does not matter if memory is tight.
- **Built, 2026-12-31:** `latesweep` (`addons/perf/t_latesweep.h`), off by default, for windows that close outside such a round, and for the full look of `0x1334ED0` that `0x134ABB7` asks for when a file has been loaded for a clip that is gone. Its place once a frame is the call at `0x4211DC`, right after the windows have been played. **Why not longer than half a second:** the game's `Signal` does not hold its listeners, so what is left of a closed window goes on hearing signals until the look frees it. That half a second of it does no harm is LIKELY, not proven: a release that is under way already puts the look off until the next one (see above).

### C. The whole interface is closed and opened within one frame

Our own log shows it: our interface was told to stop and to start again 79 ms apart, in the same frame. All windows of the client whose rule asks for `INPLAY` go the same way, about 100 of the 140 in `Modules.xml`. `0x4AA3A0`, `0x4AA500` and `0x4AA1A0` take that mark away while one of the marks 4, 8 or 16 is set or the client's state is not 12; the teleport picture alone (mark 32) does not.

**Who takes it away: the client's own state.** All read in the code, so PROVEN there, if nothing else is said. `0x427760` sets the state (`+0x24` of the object at `[0x2561484]`) and tells everybody who listens. `0x426640` has the names:

| | | | |
|---|---|---|---|
| 0 IntroVideo | 4 ConnectingToTerritory | 8 WaitingForFullUpdate | 12 InPlay |
| 1 LoggedOut | 5 WaitingForTerritoryAuthentication | 9 WaitingToSendInPlay | 13 LocalTeleport |
| 2 ConnectingToUniverse | 6 WaitingToEnterGame | 10 WaitingToReceiveInPlay | 14 DeepTeleport |
| 3 WaitingForUniverseAuthentication | 7 WaitingForGameServerConnection | 11 WaitingForCinematic | 15 WaitingForLogout |

1. The server's message "a teleport begins" (`0x5390E0`) gives the signal at `+0x38` of `[0x2561500]`. `0x428FD0` hears it and goes from 12 to 13 or 14, by a mark in the message.
2. `0xAC4020` hears the new state. It puts up the picture (`0xAC71E0`; for 13 only with the option `ShowLocalTeleSplash`) and calls `0x4AA1A0` with "is it 12", at `0xAC4254`. That takes `INPLAY` away, and about 100 windows are to close.
3. The server's message "it is over" (`0x538ED0`) gives the signal at `+0x3C`. `0x429070` goes back to 12, `0xAC4020` gives `INPLAY` again, and they are to open.

Marks 4, 8 and 16 are not needed for any of this: 4 is only set in the states 0 to 7. That closing and opening come so close together is then because the two messages do: LIKELY, and `watch` now shows it. OPEN is why both fall into the long frame and not the closing into the one with the picture.

**Who else listens to the beginning** (from the code; what each does was not read): `0x437100`, `0x533AB0`, `0xA85760`, `0xB3FFD0`, and places that sign up at `0x4A5869` (also for the end), `0x69AC23`, `0x9E5CB6`, `0xA8F7C4`. They hear the message or the state, not the marks, so holding back the marks alone would change nothing for them. Besides `0x4AA1A0` only the four checks of a window's rule read the mark (`0x4AA27C`, `0x4AA470`, `0x4AA5D6`, `0x4AA81A`).

**Measured on 2026-12-30** (zone 3030, three teleports within the zone; `watch` on). Both messages come in the same frame every time, and it is the long one: `INPLAY` goes, and 24, 23 and 24 ms after the windows have closed it is back. 19 files are let go, 48 windows opened. On a jump pad to another zone (state 14) 3 to 6 seconds and a loading picture lie between the two. What the long frames are made of, from the samples of the main thread, in ms:

| | without switches: 525 / 484 / 583 | with `onesweep`, `splash`, `outside`: 533 / 451 / 399 |
|---|---|---|
| not seen by the samples, at the start | about 25 | about 25 |
| closing the windows | 97 / 110 / 174 | 40 / 40 / 42 |
| moving to the new place | about 24 | about 20 to 40 |
| marking 48 windows as open | about 15 | about 15 |
| Flash loads and starts the new windows, with one or two clean-ups of 20 to 30 ms | 200 to 230 | 200 to 240 |
| pieces of the map | about 30 | about 30 |
| waiting for the drawing thread | 115 / 75 / 67 | the rest |

The addresses 11be88b to b16f06 in the samples are not the layout of new windows but Flash cleaning up its memory (B).

**Built: `keepui`** (`addons/perf/t_keepui.h`), off by default. In the game on 2026-12-30: three teleports within Kingsmouth, 8 windows stayed each time, none given up; what it saves is not measured cleanly yet. Not the mark is held back, as proposed first, but only the answer of single windows. The state, the marks, `guimode`, all messages and all who listen stay as they are. There is one place where the client asks a window's rule (`0x4CCBCC` in `0x4CCA30`). If the answer is no, the window is open, the state has just become 13, and the window is on a list, the answer is yes. When 12 is back the rule says yes by itself.

- **Never beyond the frame.** If the mark is not back when the interface moves on (`0x4211CA`), the client's own round (`0x4AB000`) closes what was held, before a picture shows it. The same at any other state, if the character is not the same one afterwards (address and number), and when the switch goes off. Only state 13. In state 14 the character and the zone are new, and it takes seconds.
- **Everything not on the list goes the client's way,** at the same moment as today. So shop, bank, talk, crafting, claims, trade, loot, bags and the like close as ever, without us having to know them.

| Window | | Why |
|---|---|---|
| ours (`SwlPadBar`, `SwlPadSmall`) | stays | `SwlPadArrive` does what counted on a new start |
| `AbilityBar`, `UltimateAbility`, `LeftWeaponStatus`, `RightWeaponStatus`, `LeftEnergy`, `RightEnergy`, `DodgeBar`, `HUDXPBar`, `Compass`, `HUDBackground`, `LatencyWindow` | stay | show your own character, by news of the client |
| `MissionTracker`, `GetEffects` | stay | quests and notices; both hear of the mark themselves |
| `Nametags` | client's way | loaded anew it brings the names back one a frame. Kept, somebody would be seen sooner |
| `TargetInfo`, `TargetCastBar`, `PlayerCastBar`, `DamageInfo`, `FriendlyMenu`, `TeamGUI`, `PlayerInfo`, `ScreenWaypoints` | client's way | show others, effects or places |
| `SignUpNotifications` | client's way | asks the server something when it starts, and that has to stay |
| `MainMenu`, `AnimaWheelLink`, `PassiveBar`, `FIFO` and all others | client's way | end a mode, forget signs or messages when they start, or were not read |

**Our own interface.** It counted on a new start for: a window of ours that is open (closed now, and the DLL told), who is near (heard of anew, so nobody can be chosen sooner), whose effects and cast bar are followed, the potion, bags and quest list (read again). The map beside the game, the chat, the wells, signs, the group and the crosshair look for themselves all the time. It hears of the teleport by `guimode`, with a listener, as the mark is back before the next frame.

**What will remain.** Moving, the map, the wait for the drawing thread and the start of the frame: about 150 to 215 ms stay whatever is kept. Of the 250 to 300 ms for closing and opening, only the share of the windows that stay is saved. How much that is, the samples cannot say, as all windows are one movie to them. The files suggest about half, so a long frame of 270 to 380 ms is a guess, not a measurement. The frame of the picture before it is not touched.

- **If it were left out:** B in this frame, and most of the Flash time, up to about 300 ms of the 577. It is the largest piece by far.
- **Risk:** middle to high. Windows may count on starting afresh after a teleport, and what hides them may be meant. Not for a change of zone, where they are closed for seconds.

### D. How much of the opening is ours

Both ours and the client's: PROVEN that ours is unloaded and built again at every teleport and every change of zone. How much is ours the samples cannot say, as Flash code has no names in them. By the times in our log it is about 50 to 90 ms of the 190 to 230: LIKELY, the log is only good to 40 ms.

- **Repair of our interface:** `start()` in `ui/SwlPadBar.as` builds the bars and about 35 windows at once. Bars first, windows a few per frame, and at once when one is opened. Moves the time to frames that are short, does not save it.
- **Risk:** low to middle: whatever talks to a window must cope with one not built yet. **First** measure it: a line in the log with the time `start()` took.
- **Built:** the bars and all small parts as before; the parts of the eight largest windows that were still made at the start (main menu, settings, chat, shop, teleports, menu of the target, edit mode, claims) come one window a frame (`ui/SwlPadLater.as`). The windows themselves are there from the start and hear everything; if one is opened first, it makes its parts at once. `swlpad.log` says how long the start took, how long the rest, and the longest of them. The other large windows were made only when first opened already. Since 2026-12-30 only the main menu, the menu of the target and the keyboard are made ahead ([uicode.md](uicode.md), "Lighter").

### E. What the drawing thread did while the main thread waited

In the 577 ms frame the main thread waits from about 445 to 575 ms.

- **Until about 513 ms** the drawing thread was itself blocked, again and again, at the lock `0x26C2408` (`0xD69CB0`). It was held by a loader unpacking a picture: `0xCABD40` calls `0xD6A950` at `0xCABDAE` directly, on the loader's thread, when all textures are wanted at once (`+0x238` of the settings at `[0x2561758]`). This is the path `unpack` leaves alone. About 55 to 60 ms.
- **From 518 ms** its own work after the leap: new steps of detail, the visibility tree, first drawing.
- **In the frames of 156, 98 and 61 ms** all is of this second kind.

The same lock is held in the same way while a zone loads: about 300 to 450 ms of waiting over the frames from 08:55:42 to 45.

- **Repair:** unpack before taking the lock, with the same call and the same numbers, and hand the finished texture in. About 55 to 60 ms in the teleport, and perhaps 0.3 to 0.4 s less of loading picture: LIKELY; that part only if nothing else is waited for then.
- **Risk:** low to middle. The order in which textures arrive must stay. d3dx only makes a texture on the device there, which any thread may do (see `unpack` in performance.md).
- **Built:** `outside` (`addons/perf/t_outside.h`), off by default. At most two at once, as each needs memory for a moment; when addresses are short it leaves everything to the client.

**Asked what it is, unpacked for the answer.** The client asks d3dx11 about a picture at one place only (`0xE38EF7`, `D3DX11GetImageInfoFromMemory`): when it takes in the first file of a texture that is a PNG, on the thread that takes it in. All nine numbers of the answer are copied into the texture. Under Wine every PNG is unpacked for that answer and a second time to make it. With `unpack` and `outside` on neither happens under the lock any more: in the measurement of 2026-12-30 all 59 pictures went through them, and of the 28 taken in on the spot none had to be unpacked. But our own threads asked as well and so did the work twice. No switch of its own, then, but a part of those two: the size stands in the file, the other numbers are kept from the first picture of the same sort (depth, colours, the same parts in the same order). A file that is not whole, by its own check numbers, or a new sort is asked about as ever. The lines of `unpack` in `/perf` say how many were read and how many asked. How much sooner the pictures are ready is not measured.

**A second way in.** `0xD69B80` takes the lock at `0xD69CAE` and calls `0xD6C280` at `0xD69FB7`, which `0xD6A950` calls too. It would be tempting to let go of the lock inside `0xD6C280` and so mend both. That is not safe: the one who called holds an entry, a request and a place in a queue in its hands, and without the lock another thread could take the same request or free all three. It could be done before the lock is taken, as in `outside`. But only pictures that must be unpacked gain by it, PNG and TGA, which are the ground and about a hundred others; the common kind (DDS) goes to the graphics card as it is. So `outside` counts first how often and how long this way is used, and how many of them had to be unpacked. `/perf` says so.

### F. The frame of 197 ms at 09:01:24

The drawing thread took 167 ms to be stopped, at `0xD69314`. That is a comparison while sorting the requests for textures: arithmetic, no call into the driver or the kernel. So **no buffer, texture or map was being made**: PROVEN for this one sample, and it is the only one of 1,294 above 10 ms. Both threads together had about 6 ms of processor time in that frame. The drawing thread was not running. OPEN why: other programs had the processors, a page of memory was being fetched, or Wine's own server was held up. In the last case `watch`, which stops the threads, made the frame itself.

**Seen again without `watch`.** 2026-12-30, 09:15:01, zone 3030, `watch` off and `lockwait` on: one frame of 182 ms, both threads busy for 5% of it, nothing from the graphics card, Wine's server at 0.06 processors, other programs at 2.9. So `watch` is probably not the cause. In the same half minute the client gave up 892 things of 114 MB, and its heap went from 802 to 718 MB. That giving back memory stopped both threads is a guess from the time only: OPEN.

**Repair:** none yet. **Built:** `watch` notes for each long frame, under Wine, how long the two threads ran, were ready without a processor, and slept, and how many pages were fetched and came from the disk. That tells the three apart.

### G. Looked at and left

- Frames of 212 and 134 ms behind the loading picture: about 100 ms of them the main thread connecting to the zone's server (`0x8BE689`). Network, not to be touched.
- Pieces of the map, unpacked on the main thread after arrival (`0xB9DEF0`): 6 to 15 ms in a frame. One size only might do here too, but the map is drawn smaller when zoomed out, so the picture would change.

### Ranking

| | What | Teleport | Change of zone | Another thread / earlier / spread / left out | Risk | What would be felt | Proposal |
|---|---|---|---|---|---|---|---|
| 1 | C: interface not closed for one frame | up to 300 ms, B and D included | - | left out for some windows | middle | the hitch shorter | built: `keepui` |
| 2 | B: clean up once | about 80 ms | 50 to 100 ms | left out | low | long frame shorter | built: `onesweep` |
| 3 | E: unpack outside the lock | 55 to 60 ms | perhaps 0.3 to 0.4 s of loading | on the loader, without the lock | low to middle | long frame shorter, loading shorter | built: `outside` |
| 4 | A: picture in one size | 50 to 55 ms | 50 to 55 ms | left out | low | the stop before the picture halved | built: `splash` |
| 5 | D: our interface in steps | up to 50 to 90 ms | the same | spread | low to middle | last frame shorter; our windows ready some frames later | built, with its time in the log |
| 6 | F: more notes in `watch` | - | - | - | none | nothing | built |

2, 3 and 4 together: the 124 ms frame becomes about 70, the 577 about 430 to 440. With 5 about 350 to 390. The hitch gets clearly shorter but stays one; only 1 could take away most of the rest. None of them touches who is seen or what can be targeted, nor what goes to the server. All are the client's own code or d3dx, so they should work on Windows too; that is not tested.

## A cutscene

Two scenes in zone 3120 on 2026-12-30, the game held to four cores of 3.3 GHz, `onesweep` on. A scene sets the mark 16 (`0xADFD67`, end `0xAE008C`), which takes `INPLAY` away as a teleport does. But here seconds lie between closing and opening. The kinds below are the main thread's samples, shared out over the frame; where there are only two or three samples they are rough.

| Frame | What it is |
|---|---|
| first, start: 100, 94 ms | Flash closes the windows and cleans up |
| 107, 116, 142, 113 ms | the main thread waits for the drawing thread, which draws the new view for the first time (2 or 3 samples each) |
| end: 81 ms | the end of the scene itself, then Flash |
| **213 ms** | the main thread waits for the drawing lock `0x26C2408` (`0xB87530`), all 12 samples. Pieces of the map are exchanged (`0xB9ADF0`, nine pictures; their callers are the map's), and giving back the old picture (`0xB98660`) needs the lock. The drawing thread has it during the whole frame. It is the map: `0x108D960` and `0x10902EB`, which lead there, are the region map's (`RegionMapWindowTitle`, `Views/MapGUI/RegionMapView.xml`) |
| **611 ms** | Flash builds 48 windows, ours among them: about 480 ms, its clean-up about 100, the last sample a piece of the map. The drawing thread has nothing to do |
| 181, 73, 61 ms | mostly waiting for the drawing thread, which draws the new windows for the first time; 40 ms clean-up |
| 169 ms | Flash fills the new windows |
| second, start: 108, 87 ms | Flash closes the windows; more than half of the second frame is clean-up |
| end: 92 ms | the same pieces of the map (2 samples) |
| 435, 98, 176 ms | Flash builds and fills the windows, about 470 of 710 ms; clean-up about 150 |

**Built: `keepscene`** (`addons/perf/t_keepscene.h`), off by default, not tried in the game yet. The client knows windows that it only hides when it closes them (flags `0x60` at `+0x40`; `HUDBackground` and `GetEffects` are such). For the windows on the list it is told so during this one closing (`0x4CCC88`). It signs them off, calls `OnModuleDeactivated`, and sets `_visible` to false; at the end it finds them alive, shows them and calls `OnModuleActivated`. A hidden clip gets no mouse, and signing off is the client's own.

- **On the list:** ours, `AbilityBar`, `LeftEnergy`, `RightEnergy`, `HUDXPBar`, `Compass`, `LatencyWindow`, `DodgeBar`, `AnimaWheelLink`, `PlayerCastBar`, `LeftWeaponStatus`, `RightWeaponStatus`. Their scripts were read for sounds and for things sent to the game.
- **The gauges of the weapons** are the largest files of all that the scene closes (1.5 MB each; the ability bar has 0.7, the next 0.2). They play a sound when a weapon is ready or empty, but only while `m_PlaySound` is set, which they themselves clear while they start. Ours clears it for the scene and sets it afterwards; if ours does not rest, the gauges do not either.
- **Not on it:** `MissionTracker`, `MainMenu` (play sounds when something happens), `UltimateAbility` (shows itself), `SignUpNotifications`, loot, trade, shop and rewards (would open on news), `InspectionController` (an inspected player's window would be back after the scene, now it is gone), and as with `keepui` everything that shows others or places.
- **Let go** before the client does anything else, by its own closing: any change of its state, another character or none, death, not in the world, few addresses left, the switch going off. Also a window it does not open again at the end.
- **Our own interface** (`ui/SwlPadRest.as`) stops all its clocks, says "gone" to the DLL as before, ends its signals for quests, bags and gains, and ignores what the game says meanwhile. Back again it reads everything anew, as after a teleport to another place. A window of ours that is open, put aside or busy with the game when the scene begins (a talk, a question, a shop, a trade, the bags) is ended through its own `stop()`, which is what being thrown away did before, so the game is told the same. Only that window is made anew at the end; `swlpad.log` names it by number. All of ours is made anew, as without the switch, only when the chat, the quest list or the large map has the pad, or something is just being moved about on the screen.
- **Skipped, and the character is gone:** a skipped scene can lead to another server, and between the two there is no character. Asking for the weapon slots then once ended the game (`src/gone.h`, CHANGELOG 2026-12-28, twenty-eighth round). Ours now waits for a character before it starts anew. Tested with the character gone before the end, in the same moment and before the scene; the stand-in has no servers, so the change itself is not tested.
- **One thing left:** a tooltip open over the ability bar at the moment the scene begins. Flash should close it when the clip is hidden; not checked.

**What will remain,** and what could be done. Nothing of this is built.

| | Size (first / second scene) | Idea | Risk |
|---|---|---|---|
| windows not on the list, about 35 of the 48 | the rest of 622 / 489 ms Flash | during the scene there is time: the client can load a window hidden (`0x4CE160`, `0x4CDB20`), one every few frames. But a window's script runs when it is loaded, so each one must be read for what it says, plays or asks. First look at which cost most: the log names them all | middle |
| map pieces waiting for the lock | 213 / up to 92 ms | built: `mapback`, below. It saves about 20 of the 213 ms | low |
| waiting for the drawing thread at the start | about 365 ms / hardly any | the first drawing of a new view: steps of detail, shaders, textures. `ready`, `lists` and `unpack` already work on it. Nothing of its own proposed | - |
| first drawing of new Flash shapes | about 100 to 200 ms / little | goes down with every window that stays, as its shapes are kept | none |

**Built: `mapback`** (`addons/perf/t_mapback.h`), off by default, not tried in the game yet. The map's pictures (`GuiTexture2D`, held by `ViewTextureNode_c` of `ViewSurface_c`) are given back by `0xB87530` under the drawing lock. If the lock is taken, the picture is noted and given back in the same frame, right before the client's own round `0xD4CFE0` (called at `0xC5FF8D`), when the main thread has waited for the drawing thread anyway.

- **Who else holds them:** nobody, once the holder is gone. Under its name (tables `0x2705B78`, `0x2705B4C`) a picture can be found again; it then gets another user, as today. The texture inside is kept by the client itself for three more rounds (`0x2705B20`), and ours arrives before the same round as today, so nothing lives longer than now.
- **Zone change, leaving, loss of the device:** nothing stays noted beyond the frame. If no round came for 3 s, addresses are short, or it is another thread, the client's way. D3D11 asks for nothing to be given back when the device is lost.
- **How much it can bring:** little. The drawing thread keeps the lock until its picture is done, and the main thread has to wait for it at the end of its frame in any case. Only the main thread's own remaining work can be done meanwhile: about 20 of the 213 ms. What the frame really costs is the first drawing of the new view.
- **Its share** of the 370 long frames recorded (19,863 ms): giving pictures back 264 ms in two frames (213 and 51), 1.3 %; making new ones, which waits for the same lock (`0xD4D3D8`), 92 ms in one frame, 0.5 %; other uses of the lock about 120 ms, 0.6 %. None of them at the jump pad. Waiting for the drawing thread at the end of the frame (`0xC5FB98`) is 6,769 ms, 34 %.

## The freeze after a jump pad in Agartha

Not solved: the code gives candidates, no proof. Recorded on one day in zone 5060: 14 frames of 0.39 to 0.78 s (and one of 2.6 s) in which both threads did next to nothing. The lengths vary, so it is no fixed time. The log, which covers the three of the afternoon, shows no change of the client's state then, so neither the picture for a teleport (`0xAC71E0`) nor the change of zone (`0x51EAE0`) takes part.

One blocked thread is enough: the main thread waits for the drawing thread at `0xC5FB92` and `0xC600D3`, the drawing thread for the main thread at `0xC6086E`, all without a limit. What can block one of them:

1. `0x94AF80`, a file wanted at once (97 callers, among them figures, effects and the camera): the main thread waits in rounds of 50 ms at `0x94B3F6` until a loader is done. If the file is not in `RDB`, `0x968FF0` takes it from the file server first (`0x96930D`), which takes as long as the network does. The client did add files during play: `RDB/le.idx` and the newest `.rdbdata` were written 12 times in bursts within two and a half minutes in Agartha. That one of the freezes fell together with such a write is not shown.
2. The lock of the local files (`+0x30` of `LocalRDBSource_c`). `0x96DA90` holds it alone while it writes a downloaded file and its place in the index; every lookup (`0x96E550`, `0x969830`) needs it, also those of the main thread. If the disk makes that write wait, everybody waits. `0x96B7E0` writes the whole index of 60 MB under the same lock, but from its conditions at most once a minute, and as a new file. That it ran during play was not seen: `le.idx` was changed in play twice in one evening, each time together with an `.rdbdata`, but its time of creation stayed that of the game's start, so single entries were written into it, not the whole. No long frame was noted at the second of these times. One evening, so weak evidence.
3. `0xCCCD00`, the ground: `Sleep(50)` until nothing of it is outstanding. In a frame it is reached through `0xC5FEE0` only if the ground is marked for rebuilding (`+0x606`, set in `0xCCBB80`), and through `0xC60162` only when the client changes how drawing commands are handed over (`+0x74` and `+0x78` of the command buffer differ). A jump alone gives no reason for either.
4. `0xBC2280` (a Flash file, `Sleep(20)`), `0xD11080` (working memory for ground, water and shadows), and waits inside the graphics driver.

**Since 2026-12-30 a fifth, and the likeliest for some of them:** the question for the file server's address, see [A file that is not there yet](#a-file-that-is-not-there-yet). Seen in frames of 101 and 231 ms; that it was behind the older ones is not shown.

`tools/waits` tells them apart. What could be done depends on it. For 1: ask for the file earlier, or let those callers that can do without it for a while go on; risky for whatever expects a finished object, and never for the ground and what one stands on. For 2: write outside the lock; a mistake there damages the game's files, so rather not from outside.

## A file that is not there yet

2026-12-30, 18:35:02, zone 5060, a teleport within the zone: a frame of 101 ms. In 18 of 19 looks, from 25 to 94 ms, the drawing thread waited at one place, and the main thread for the drawing thread. The same day at 18:20:55, zone 3030: 231 ms, there the main thread itself.

**The chain at 18:35:02**

1. PROVEN: in its round over the textures (`0xD6BB60`, `0xD6C840`) the drawing thread lets go of some that are still being loaded, and calls off the order (`0xCAC420`, `0x94C480`). For that it wants the lock of the file manager (`[0x2561758]` + 0x44, at `0x94C4DB`). It no longer has the lock of the drawing then.
2. PROVEN: whoever orders a file (`0x94B810`) holds that lock (from `0x94B839`) until the order is placed. If the file has to be downloaded, this also needs the lock of all downloads (`0x25B2F64`, at `0x956644`). At 77 ms another thread was seen waiting exactly there. LIKELY, as the holder was not noted: it was the one the drawing thread waited for.
3. PROVEN: the thread for downloads has that second lock while the library for downloads (curl, built in) does its work (`0x958105` to `0x958485`). The library asks for an address with `gethostbyname` (`0x155689A`), which returns only with the answer. At 51 ms the thread was seen inside it. LIKELY: this one question took the whole wait of about 70 ms.
4. The library forgets an address after 60 s (PROVEN, `0x1542D43`; nowhere set otherwise that we found). So the first download after a quiet minute asks again. That is why it shows at a teleport: a new place wants files that are not on the disk, in the same moment in which textures of the old place are let go of. Two files were being downloaded in that half minute.

**At 18:20:55** the main thread wanted a file at once that had to be downloaded. `0x958E50` looks whether it has come and otherwise sleeps for 100 ms (`0x958EAA`): 70 of 84 looks. In 10 more, from 102 to 118 ms, it waited for the lock of the downloads (`0x958E65`), and the thread for downloads was seen in `gethostbyname` at 72 ms. A frame of 620 ms at 10:44:02, 15 s after an arrival in zone 5060, was the same sleep in 97 of 100 looks.

**Whose fault:** the client's. None of our switches holds one of the two locks over a wait: `downloads` sleeps without them, `store` takes the first on the main thread for its round only (0.6 ms in that half minute).

**Built: `fetch`** (`addons/perf/t_fetch.h`), off by default. The one call at `0x155689A` leads to us: a known address is given at once, a thread of ours asks anew every 2 minutes. The sleep of 100 ms becomes 1. Not touched: the locks, connecting, how long a download takes, and the three other uses of `gethostbyname`. The first question of a session still waited, under the lock, until [the third of them](#the-third-of-them-with-fetch-on).

**Open:** who held the first lock. `watch` now has rows `files` and `net` for the holders of both.

### Two more of them, and what they have in common

2026-12-31, zone 3040, both with `fetch` off and the main thread standing:

| | frame | main thread | thread for downloads |
|---|---|---|---|
| 13:25:16 | 384 ms | 23 of 23 looks (28 to 349 ms) at `0x95664A`: it orders a file | 22 of 22 (40 to 349 ms) in `gethostbyname` (`0x15568A0`) |
| 13:49:31 | 336 ms | 10 of 11 (32 to 294 ms) at `0xBE8BC9`: the download sign | 9 of 9 (42 to 294 ms) in `gethostbyname` |

Four more frames of that day (09:13:04, 09:40:21, 09:45:25, 11:32:29) have the thread for downloads at the same place. In those of 383 and 350 ms the main thread stood for the lock of the drawing instead, and who held that was not seen.

- PROVEN: the thread for downloads takes the lock `0x25B2F64` at `0x958105`, works through all its transfers with it (`0x15418F0`, again as long as that says "once more"), and lets go at `0x958485`. The question for the address is in there. It does not hold the lock while it waits for data (`select`, `0x9580BD`).
- PROVEN: the second one is `GetTotalRemainingDownloads` (`0xBE8B90`), five counters added up, the lock taken twice for it. Only Flash can call it. In the game's scripts only its top bar does (`GUI/TopMenu/MainMenuWindow.as`): once a second (`SlotUpdateInterval`), and at each turn of the sign while that is there. It shows the sign if the number is not 0 and stops it at 0. `GetDownloadSecondsRemaining` (`0xBE8C50`) is asked when the mouse is over the sign, and the answer is not even shown.
- So the repair is `fetch`: it takes the wait away under the lock, for everybody.

**Built: `loadsign`** (`addons/perf/t_loadsign.h`), off by default, not in the game yet: if the lock is taken, these two get the last number. No loading screen hangs on it. Left alone, as each needs the right answer or was never seen waiting: ordering a file (`0x956644`), waiting for one (`0x958E65`), a progress bar of the client (`0xAD0720`, the same sum), `GetDownloadedBytes` for its Lua scripts (`0x7F0080`), and the client's own statistics (`0x94F930`).

### The third of them, with `fetch` on

2026-12-31, 17:18:03, zone 3040, 4:49 minutes after `fetch` went on. A frame of 109 ms; the main thread worked 8 ms of it. In 17 of 20 looks (26 to 95 ms) it waited at `0x95664A`, the lock of all downloads, to order a file, and the drawing thread waited for it. In 15 of 16 looks (30 to 91 ms) the thread for downloads had the lock and stood in `WS2_32+f652`.

- PROVEN: that address is inside `gethostbyname` of the Proton the game runs with (Experimental, `i386-windows/ws2_32.dll`, where it has just called Wine's Unix side), and the client's only way there is `0x155689A`: `0x15568A0` is on the stack. So it was the question for the address again, no connecting, sending or closing. Connecting does not wait: the library sets its sockets so (`0x1562F06`).
- PROVEN: `fetch` passes that question on only if it has no answer to give. Since it went on, no more than 5 minutes had passed, so age was not the reason.
- LIKELY: it was the first download of the session, and so the first question for that name. That `fetch` left this one to the client stood in its description, as a known gap. A question before it that failed, or a second server, would look the same; the log cannot tell.

**Repaired in `fetch`:** if the network has to be asked, the thread for downloads lets go of the lock for that time and takes it again before the library goes on. The wait stays his alone. With that it no longer matters why there is no answer, and a name that cannot be looked up at all, which takes many seconds, holds up nobody either. Who orders what, when and in which order stays the client's: no queue of ours, no order put off or made twice, no answer invented.

**Why the lock may be let go there**, read in the client:

- The question is asked at the end of making a connection (`0x1545370`): the connection is already in the library's list (`0x1545250`), and nothing read before the question is used after it but the connection and the transfer themselves, and the store of addresses, which only this thread uses.
- The loop around it (`0x15418F0`) goes from one transfer to the next. A new one is hung on at the end (`0x1541AE4`). The loop of the client around that (`0x958107`) keeps no place in its own lists over the call.
- Others do this under the lock: count; look for a file (`0x958ED0`); put it into a list (`0x95A800`); move it up (`0x956E50`); begin it at once, which makes a new transfer (`0x9589A0`, `0x15419B0`); set pause and speed of those under way (`0x9588D0`). Each of them finds the lists whole, as between two rounds.
- Transfers are taken out and thrown away by the thread for downloads alone, or at the end of the game (`0x956260`), which first waits until that thread has ended (`0x464CC0`).
- Somebody who wants a file at once still waits until it is there. That is the download itself.

**Tested with the client's own library** (`test/findfetch.h`): in each run 4 times 160 files from a small server, each with an address of its own and 40 ms for each question, while another thread orders, pauses and sets speeds as the client does. 159 of each 160 orders came in the middle of a question. Every file came once and whole, the server saw one request for each, and the memory was whole. Whoever ordered waited 0.4 to 1.3 ms for each file, and 3.3 in one round while the computer was busy (66 ms at most there, otherwise under 20). The client alone, with 25 files: 40 ms for each, up to 126 at once. Now and then another program of the computer asks the test's server for `/`, with `fetch` or without: the test counts by file and names such strangers. On Windows nothing of it is different in principle (the answer of `gethostbyname` belongs to each thread there too), but it has run under Wine only.

**Built too: a count of who still waits for this lock** (`addons/perf/t_netlock.h`), while `fetch` is on or Record runs: how often, how long and at which place, a line of `/perf`. `956644` is ordering a file, `958E65` waiting for one, `958EE3` looking whether it is ordered, `956E60` moving it up, `9589B4` beginning it at once. In `frames.csv` a row `net` with `15568a0` should not come again: it shows only who has the lock.

### Who waits, and how a file could be ordered without waiting (2027-01-01)

A recording on a Steam Deck, zone 5060, "Full client" installed: eight stops of 123 to 938 ms in which the main thread slept in `0x958E50` for a file being downloaded. Read in the client's code and in two copies of `le.idx`; nothing of this was run.

**What "Full client" leaves out.** PROVEN (without languages): only meshes (1010001: 32,430 missing, 3.7 GB), textures (1010004: 16,582, 3.3 GB), 1010043 (80,953, 623 MB; 42,348 of them, 181 MB, can ever be asked for, see [A file that was given up](#a-file-that-was-given-up-2027-01-01)), and small numbers of 1010221, 1066606 and 1010039. All lists of models (1010030), skeletons, animations, particles and items are there. Part of what is missing is named by no list of models (16,858 meshes, 11,731 textures), so LIKELY never wanted.

**What came last.** PROVEN: of the last 60 meshes the Deck took from the server, 38 are clothes, 14 weapons, 5 mounts. That they belong to the eight stops is LIKELY: the order is known, the time is not.

**Who waits.** The recorded ways do not show it: `0x956610` and `0x968FF0` keep 1.2 and 1.5 KB of old stack, which fills all 32 places. The code gives one caller that fits:

1. PROVEN: `ClothingSlot` (`0x928F90`), which puts a garment on a figure, calls `0x928130` at `0x929698` and `0x929782`. That asks for the list of a garment's meshes by name with bit 8, "at once" (`0x927ED0`, request at `0x927F50`), and if there is none for the mesh itself (`0x928010`, `0x92809F`), at once too.
2. PROVEN: a request made while another file is being read takes over bit 8 from it (`0x9742B5` to `0x9742C3`). The list is on the disk, but its mesh is asked for by the list (`0xCA7DE0`) and so becomes "at once". Lists with one mesh ask for it immediately; 4,288 of 4,293 of clothes have one. 1,966 of them have a mesh the Deck lacks.
3. PROVEN: with bit 8 the job runs on the thread that asks (`0x976220`), finds file 255 in the index, orders the download with 0x401 (`0x9693BA`) and waits.
4. LIKELY, not proven: this is the caller in most of the eight. Others with bit 8 that can reach a missing file: pictures of items (`0x91D160`), effects (`0x93B297`), the "finish now" way of `RDBAsyncLoader` (`0x531102`, `0x5312E2`), grass (`0xD5D290`), 1066606 (`0xD58FA0`). Textures come without waiting as a rule (`0xD69B80`).

**How the client orders without waiting.** PROVEN by reading:

- `0x94AF80` without bit 8. Then `0x968FF0` orders with 0x400 (`0x9694B0`), answers "later" and asks again until the file is there. Checking and writing are the client's as ever. It also loads the file into memory.
- `0x94E9D0` only downloads, and wants the entry of the index. The client's own `DownloadScheduler` uses it that way, see below.
- An order that is under way is not made twice (bit 0x80 of the entry). Bit 0x40 refuses; LIKELY a file that failed.
- Two downloads at once unless a start option says otherwise (+0xC8 of the manager, 1 to 16), 16 with those wanted at once. These begin immediately, and the others get a smaller speed meanwhile (`0x9588D0`).
- Ordering takes the lock of all downloads (`0x956644`). Without `fetch` that can wait for the question for the address. So ordering early on the main thread needs `fetch`.
- The index: a file that has come is written, with its one entry, under the lock of the local files by the thread for downloads (`0x94F890`, `0x96DA90`). The whole index is written only if bit 0x100 is set, at most once a minute (`0x96B7E0`). That a normal download does not set it is LIKELY (`0x96DE60` has both ways).

**`fetch`.** The eight were not all without it. PROVEN: the line of the loading screen at 856 s names it as on, and five of the stops came after that (153, 938, 245, 480, 429 ms), three before (123, 568, 832). It takes away the question for the address and the rounding to 100 ms, not the download.

**How much a figure needs** (PROVEN, missing on the Deck, mesh and textures of one list): clothes 0.16 MB in the middle, 0.92 for one in ten; weapons 0.09 and 0.37; mounts 1.3 and 6.

**Counted from now on.** `/perf record` writes `downloads.csv` and a part of `report.txt`: every stop of the main thread in `0x958E50`, with kind and number of the file, ms, the callers (by the chain of ebp, which the client's functions keep, so old stack does not hide them), and how long before it the figure was made. `addons/perf/awaited.h` notes, `addons/perf/halts.h` reckons.

- The call `0x956CB4` is led through us, and the ten calls of the two constructors of `VisualCATMesh_c` (`0x8EE530`, `0x8EEA10`). The client makes a figure while it takes the message with the description (PROVEN without `arrive`; with it, somewhat later). So the age of the figure is the time there would have been for ordering ahead, at most a little too short. The garment goes on when the wait ends.
- Which figure a garment belongs to is found by a pointer into the figure among the first four words its callers were given. That `ClothingSlot` has one there is LIKELY. If not, the age says -1, and the rest is still right.
- Not counted: the second way to wait, `0x94B3F6`, rounds of 50 ms for a file that another thread has ordered already. Nothing there tells a download from a slow disk.

### Before the world

Built on 2027-01-01 (`src/ahead.h`), on trial and off (`FetchInGame=0`), as it has **not run with the real client yet.** What the launcher has not fetched ([launcher.md](launcher.md#clothes-weapons-and-figures)) comes on the list of characters (login state 6), as long as the game has its window. What is missing is found out at the login screen already; that only reads files. The list is the launcher's (`extras.h`, with its file `swlpad/extras.bin`, and the files that failed in `extras.txt`), and so are the rules (`fetch.h`). Only the numbers differ:

| | |
|---|---|
| at a time | three, in the client's second list (0x100), behind everything it wants itself |
| begins | 3 s after the first login screen it looks what is missing, on a thread of ours with low priority; it orders from the list of characters on |
| nothing more is ordered | from the moment the login state is not 6, or the window is gone. What is under way ends by itself. Back on the list it goes on |
| nothing comes | after 30 s without a file, or four in a row that fail, what was under way is laid aside, and one file is tried at once, then after 15, 30 and every 60 s. When one comes it goes on. No file is ordered twice in a game. If the first try comes at once, it was not the connection, and the others are noted as failed |
| a slow server | as in the launcher: two failures in a row, or answers four times slower than at the beginning, and fewer are asked for at a time; if it stays slow with one at a time, it ends for this game |
| a file that failed | is noted in `extras.txt`, the one list for both: asked for again after a day, then after a week, after three times no more until a patch changes it. What was only under way when the connection was lost is not noted |
| it ends | half an hour without a file; less than 1 GB free on the disk (at the start: what is missing and 3 GB); another index; the switch `FetchInGame` (`FetchExtras` is the launcher's alone) |
| the window on the list of characters | lets the press through by itself only when all is there, and always has its button ([login.md](../login.md#clothes-weapons-and-figures-that-are-still-missing)) |
| it waits | while the client's own scheduler does (manager +0x238) |
| no full client, "Full client" not ticked in the launcher's options (`fullclient.txt`), or fewer than five files | nothing, and no window |

**Three places of the client**, all found by their bytes, all compared with each other: the order `0x94E9D0`, the scheduler `0x960070`, and `0x95FB20`, which says where the index is. If one differs nothing is done. We look into the index under its own lock, for some comparisons; the order is given without a lock, as the scheduler does.

**The open risk** is the lock of the index. The client's thread for downloads holds it while it writes a finished file, and whoever looks something up then waits. Our thread measures how long it stood there itself, and `swlpad.log` says it at the end: "The index was locked for 3.1 ms at most when we looked".

`test/findahead.sh` runs the client's own function for the index with an index of ours, and takes the orders itself: three at a time, each once, out at once in every case above. **To be tried in our own tests with the real client**, each with `swlpad.log` and a look at the list of characters:

1. Does a download work before the world at all? (On the Deck it does, 2027-01-01: 1,696 files in 12 minutes.) The line "files ahead: they are fetched", and a minute later numbers that go up. If none comes, "nothing comes any more" after half a minute, and the window says "Connection lost".
2. Does the client take an order from a thread of ours? If not, it ends at the first one. The order's own time stands in the last line.
3. How long is the index locked? The last line, on an SSD, on the Deck's memory card and on a hard disk. Above 20 ms on the list of characters: two at a time, or only while the window is open.
4. A new `rdbdata` (1 GB) is begun on the way: the longest lock of that run, and the free disk before and after.
5. Enter the world in the middle of it, with "go on": is there an order after the login state 7, and does the loading take longer than without?
6. Server gone in the middle (unplug, or a server of ours that is silent): after 15 s the window says "Connection lost" and stays; when the server is back, it counts on.
7. The game killed in the middle, then started again: it goes on where it was, and the launcher finds nothing wrong with the index.
8. Afterwards a place with many people: `/perf record`, and "Downloads: the main thread never stood for one".

### Fetching all clothes, weapons and figures once, in advance (design, 2027-01-01)

**Built for the launcher** ([launcher.md](launcher.md#clothes-weapons-and-figures)) **and before the world** (above). What follows is the study for both; the part about fetching in the world was not built, as the player decided. The player starts it once; then the client gets everything in this group that it lacks, and the stops for it are over. PROVEN: read in the client's code or counted in two copies of `le.idx`. Nothing of it was run.

**How much** (the Deck, without languages):

| Group | Files | Over the network | On the disk |
|---|---|---|---|
| gfx/gear/clothing | 4,164 | 454 MB | 1.2 GB |
| gfx/gear/weapon | 1,806 | 97 MB | 0.24 GB |
| gfx/character | 1,386 | 362 MB | 0.94 GB |
| together, each once | 7,317 | 910 MB | 2.3 GB |

**Two sizes for one file.** PROVEN: while a file is missing, the index holds the size it has on the way, packed; once it is there, the size on the disk. All 46,653 meshes and textures missing on both computers have the same size in both indexes. Those that one of them has are larger there: meshes 1.9 times, textures 3.3 times. So the smaller number goes over the network (717,985), the larger onto the disk (1,111,540). For meshes the smaller one is what zlib makes of the stored file, to the byte or nearly. The network column is counted. The disk column is counted where the other computer has the file, and reckoned with these two factors where neither has.

**Ordering without loading.** PROVEN: the client has its own way for this, `DownloadScheduler` (`0x960070`, `0x95FBD0`). It orders with `0x94E9D0(id, entry, 0x100, 0)`. That only downloads, checks (MD5), converts, and writes; no object is made and nobody waits. `0x94AF80` is the wrong way, with or without bit 8: it loads the file and makes the object.

- Memory: what is under way, and one unpacked file at a time on the thread for downloads. The largest here is 4.7 MB packed, the middle one 55 KB.
- 0x100 puts the order into a second list. The download thread serves it after the first, and while the first has something under way it pauses the second (`0x9588D0`). So the client's own files go first without our doing.
- If the main thread wants a file that waits in the second list, it is found there and begun at once (`0x958ED0`, `0x9589A0`). If it is already on its way there, it is not ordered twice; whether it then gets the full speed is OPEN.
- The search for an order goes through all that wait, under the lock of all downloads. So never more than three ordered at a time, as the client's scheduler does (`0x960070`). With thousands in the queue every order would be slow.
- The client's own scheduler does not help us by itself. Its packages (the lists at the end of `le.idx`) hold none of these files: of everything that is missing, only 26,265 files of speech (1020003, they begin with "LIP") are in one, `default-resources`, and both computers lack the same ones: LIKELY other languages, which the scheduler passes over (`0x95F8E0`).

**On which thread.** The client's scheduler orders on the main thread, once a frame (`0x9AB9A0`, signal `0x25C0EC8`). Its loaders order from their own threads (`0x968FF0`). PROVEN both. Ordering takes the lock of all downloads, which can be held for long while the network does not answer, so ours would order from a thread of our own, never from the main thread. That a thread the client does not know may do it is LIKELY: what the function keeps for a thread is made when it is first asked for (`0x8B1620`). To be tested in the stand-in.

**The list.** Made in the player's client from its own lists of models (1010030): each names the file it was made from, its meshes and its textures.

- To know which are clothes, all 23,294 must be looked at, 342 MB in about 3,500 places. In the order of the disk and with small gaps read along it is 850 MB: LIKELY 2 to 5 s on a fast disk, about 45 s on a hard disk. Read by a thread of low priority, one list at a time, as `foresee` reads; memory for one list, and for the result (about 60 KB).
- What lacks is taken from `le.idx`, read in pieces (28 of its 60 MB). Just before ordering the client is asked again, as another may have brought the file.
- Kept in a file of ours with the client's version and the date of `le.idx`'s lists; made anew after a game update. Then only what is new is fetched.
- Ordered by use: clothes, then weapons, then figures, small files first within each, so the first minutes help most.

**When.**

| Where | | Why |
|---|---|---|
| login, list of characters | yes, three at a time | PROVEN: manager and scheduler are made at the start of the program (`0x41F120`), and the program's one main loop (`0x420F40`) drives the scheduler. LIKELY that this loop runs and the downloads work at the login too |
| loading screens | nothing new | they need disk and network themselves, and the pause of the second list makes ours useless there |
| in the world | yes, when there is no fight and the last second had no long frame | |
| a fight | nothing new | what is under way, at most three, ends by itself |

**How long.** Requests and line together, three at once, reckoned for 7,317 files; the larger number if every file needs a new connection (whether the client keeps them is OPEN):

| | 16 Mbit/s | 80 Mbit/s |
|---|---|---|
| 30 ms a request | 9 to 10 min | 3 to 4 min |
| 100 ms a request | 12 to 16 min | 6 to 10 min |

Two at once: 9 to 20 and 3 to 14 minutes. Unpacking and converting come on top, one file at a time; not known, GUESS 20 to 60 ms for a file, which would be 2 to 7 minutes and run beside the download.

**What a finished file costs the main thread.** PROVEN: no work; all is done on the thread for downloads. But that thread writes data and index entry under the lock of the local files, which every look into the index needs. So the main thread can meet it: GUESS under 1 ms on an SSD, up to some tens on a hard disk or memory card. This is the one place where the fetching could make a stop of its own. Measured first in the stand-in, then with `/perf record`: frames with and without.

**le.idx and rdbdata.** PROVEN by reading: each file writes its one entry of 28 bytes, in place (`0x96DE60`); so 7,317 small writes, no growth. The whole 60 MB are written only when bit 0x100 is set, which the start of the program does, and `0x96DE60` itself only if a start flag (0x8000) is there. The data goes to the end of the newest `rdbdata`, or into a gap of an older one that is big enough: seen with the launcher, 60 of 1,111 files, the sizes of the older ones stayed ([launcher.md](launcher.md#clothes-weapons-and-figures)); with the game LIKELY the same. No file grows beyond 1 GB; then the client begins another (`0x96C080`): two or three here. LIKELY it is made at its full size at once, or smaller if there is no room (`0x96A950`). Making one happens under the same lock: LIKELY short, on an old hard disk perhaps not.

**Rules.**

- Off until the player says yes. Before that we say: how many files, how much over the network, how much room, about how long.
- A line of progress as for the shaders (`progress.h`): "Fetching clothes and weapons: 1,204 of 7,317, 140 of 910 MB. You can play meanwhile". Pause and stop in the settings.
- Goes on after a restart by itself, as the index knows what is there. Nothing of ours needs to be kept but the list and "yes".
- A file that fails is not ordered again in that session (the client refuses it too, bit 0x40 of the entry). In the next one once more; after three sessions never again until a game update.
- Ten failures in a row, or nothing for 60 s: rest for 10 minutes, then one file as a trial. No message.
- Free room on the disk first: what is still to come plus 3 GB, and it stops below 3 GB.
- No limit for an hour or a day here, as the player asked for it, it happens once, and three at a time is what the client does itself. Requests carry "no-cache" (the client's own header), so LIKELY some go through to the publisher's own server.

**What only the game can show:** whether the download works before the login; whether anybody feels it in the world; whether the stops are then gone. The last is what `downloads.csv` is for: a recording before and one after, in the same place.

**Ordering a person's clothes ahead, or dressing him later?** Not now. After this, nothing of the kind is left to wait for, except in the first minutes and for what an update brings, which the list finds at the next start. Dressing later changes the order in which the client does things and could leave somebody in the wrong clothes. It is worth another thought only if recordings made after the fetching still show stops for clothes.

### A file that was given up (2027-01-01)

Loading screens of 100 s and more. Found with the client alone in our own tests with a stand-in for the server: 28 small files were never answered, and the next journey took 100.2 s, the one after it 98.4 s. With a download server that answers every request with 404 it was 100.1 s. So the reason of the failure does not matter. Not seen with Funcom's server yet.

**What these files are.** PROVEN. Kind 1010043 is one picture of soft shadow for one thing in a zone, one byte for each point and 12 bytes in front ("FAO" in the client's own names). Each zone has a list of its own (1010039, the id is the number of the zone; read in `0xD94EC0`: version 6, four counts, then for each picture 24 bytes with the width and height used, the whole width and height, and the id). `0xD94CE0` asks for a picture as soon as its thing is drawn for the first time, and is the only place that does. The index has 87,097 of this kind, but the lists that are on the disk name only 48,492. All 25,633 that one computer had gathered are among those, so the rest is LIKELY never asked for. 15 of 64 lists are missing themselves, in all those zones nobody had been to. "Full client" leaves out 42,348 that are named: 181 MB to download, 2.0 GB on the disk, as they pack 11 times smaller.

**Why the loading screen waits.** PROVEN by reading:

1. `0x94C6E0` answers whether anything is still being loaded. Every request that is no more than 120 s old counts; older ones are written into the client's bug report ("takes more than 120 seconds", ResourceManager.cpp, 950) and no longer count. The loading screen asks it every fifth turn (`0x427DF2`) before it tells the server that the player is there.
2. A file that is missing is ordered (`0x94E9D0`), which sets 0x80, "being downloaded", in its place in the index. The request is put back and asked again later.
3. If the download fails, it is tried once more, and then `0x959D20` marks the task as failed and calls what was given with it, `0x94F890`. That looks whether the task failed, and if so **does nothing** (`0x94F8A5`). A file with a wrong checksum is marked as refused (0x40), and then its request ends as failed; this one is not.
4. So 0x80 stays for the rest of the session. Each time the request is asked again the answer is "being downloaded", and nobody downloads it. It ends by nothing but the 120 s.

**Built: `givenup`** (`addons/perf/t_givenup.h`), on. Tried in the real client in our own tests, never with Funcom's server:

| Journey (seconds) | without | with, first version | with, and a server that answers 404 |
|---|---|---|---|
| to London, nothing missing before | 10.7 | 10.9 | 13.8 |
| to Kingsmouth | 102.8 | 7.0 | 7.0 |
| to the Polaris | 129.9 | 10.4 | 10.8 |
| back to Agartha | 98.2 | 99.4 | 99.7 |

With a server that sent 16 files after 20 to 30 s and nothing of the rest, the journey to Kingsmouth took 70.5 s with and 102.6 s without: it ended 3 s after the last of the 16. Pictures of four places, 15 s after arriving, showed no difference.

The way back to Agartha still hung, on a file that is here and needs a missing one. That is repaired since (below).

 It writes down which files were given up (at `0x958553`). When the loading screen is told "still loading", it goes through the same requests under the same lock, and if each one that counts was given up and its place still says so, the answer is "no". One other, however slow, and the client's answer stays. The same goes for a file that is here but needs one that was given up: seen with a figure's physics (1010516) and its mesh (1010001), which held a journey for 99.4 s in the first trial. Such a request has read its own part (state 4 at +0x68 of the resource, set at `0x974D3F`) and waits for its children (+0x30 of the request, `0x974CF0`); it does not count if all of them were given up or wait for such ones themselves. If a loading screen waits for more than 5 s and something was given up, the log names what it waited for at the end. What follows is what the client does after 120 s: the request stays open, the thing has no soft shadow.

- Not done: setting 0x40 and taking 0x80 away, so that the request ends as failed. That would be tidier, but the third failure in a row goes through code that changes the index and may write it (`0x94E950`, `0x96DE60`), which the client never does in this case today.
- The requests that stay open do not keep the loaders busy: with 26 of them open each job worker used 7 to 8% of a core, with and without the switch. Not compared with a town where nothing is missing.
- Tested with the client's own two functions (`test/findgivenup.h`): one that loads first, last, for 60 s or beside 3,000 that were given up is always waited for. Looking through 6,000 things took 0.1 ms, and only happens at the end of a loading screen.

**Not beforehand:** the launcher leaves these files out ([launcher.md](launcher.md#clothes-weapons-and-figures)): with this repair a missing one costs a shadow, not a loading screen.

## Closing the game

At its very end (`0x420960`, the last thing its program object does) the client asks the same question as at the end of a loading screen, "is anything still being loaded?" (`0x94C6E0`), and goes round and waits until the answer is no (`0x420A41`, `0x420A60`). The window is gone by then. PROVEN by reading; so closing the game with requests open that nobody will ever answer ([a file that was given up](#a-file-that-was-given-up-2027-01-01)) takes until the youngest is 120 s old, with our mod and without. Measured in our own tests without a download server (2027-01-01, one run, with our mod): the window went 0.3 s after "Exit now", the client asked 10 s later with 178 files given up, and waited 89.5 s. After that the process was still there 75 s later, for a reason of its own, see below.

- Seen on the Deck on 2027-01-01, and our fault: 16 s of black. After leaving the world for good the login state is 1, as at the beginning, and `ahead.h` ordered three new files again and again while the client waited for them. Since then it orders only in login state 6 and while the game has its window.
- It asks twice more a little later: when it lets go of the graphics (`0xC70EF0`, calls at `0xC70F00` and `0xC70F23`, 20,000 rounds at most; the same function runs when the graphics could not be started) and when it lets go of its files (`0x94AE10`, calls at `0x94AE4E` and `0x94AE6D`, round and round without an end).
- **Files that were given up are not waited for** (since pre.14, part of Perf's switch `givenup`). Perf knows which downloads failed and offers the core a function (`atEnd`, its address is in the environment variable `SWLPAD_GIVENUP`, with the number of the process). `src/parting.h` leads all six calls through us and asks that function when the client says "something still loads", 20 times a second at most. Is nothing left but requests whose download has failed, the answer is no and the client ends in its own way. For everything else the client's own answer stands, and its own saving is not touched. In the real client in our own tests (2027-01-02, one run each): from the world with 221 open, 169 of them given up, 0.1 s of waiting, from the list of characters with 169 given up 0.0 s; with Perf off, 135 open, 87.1 s. The later places ask it only after the first one was reached, so never in play. With the switch off all is as the client has it.
- **A file that is just arriving is not waited for by the client either**, with or without us (2027-01-02, five quits in the real client in our own tests, a file of 186,757 bytes that came over 96 s, quit at 53 to 70 %): the process ended by itself after 13 to 28 s, the file was not in the store, no store file was damaged, and with this build, the one where it was looked for, it was asked for again at the next start. A quit in the very moment of writing into the store has not been tried.
- **Who keeps the process afterwards** (2027-01-02, `hang.txt` in the real client in our own tests, two runs, 62 looks of 62 at the same place): the main thread, taking down the graphics. There the client waits for its job threads and then works off what is left in their list itself, until the list is empty (`0xC70A4D` > `0x466BB0` > `0x466260`). A job for a file that is not here yet hears "later" and puts its request back into the same list (`0x976849`, [allocations.md](allocations.md) no. 1). For a file whose download was given up that never changes, so the list is never empty. The client has a mark that its job system is off (`0x2561497`), and with it the same code makes no new job, but it sets the mark only later (`0x420EC8`). The fault is the client's own: without any file of ours, and with Perf off, its main thread stands at the same place in every look from outside (`976849` ... `466297 466c32`), at 44 to 54 % of a processor, 172 s after the connection had ended. Only the pause of 1 ms in it is ours (`downloads`).
- **Such a job is not put back at the end of the game** (part of `givenup`): only after the client's first question at its end, only on the main thread, only if the download of this very file was given up and the file is still not here. Its request is let go of with the client's own function (`0x402C60`), as `0x96BDC0` does with one it does not take; the thing it belongs to has a hold of its own on it (`0x962F30`). The entry in the table is led only from then on, unless `downloads` or `Record` needs it anyway. Nothing is ended by force.
- **Measured** (2027-01-02, the real client in our own tests): with 169 files given up the process ended by itself in 5 quits of 5, 12.8 to 15.8 s after the connection had closed, as long as an ordinary quit takes (12.4 to 15.8 s); with the switch off it stayed. In ten quits with settings changed just before (one of the game's, a hotkey, one of ours), five of them with files given up, all changes were there at the next start, and `RDB/le.idx` was written each time. Going to the list of characters with such files open and in again changes nothing. Before this repair one file given up was enough for the process to stay. Never tried with Funcom's server.
- **What the client writes after that loop, by reading:** its index of the downloaded files, `RDB/le.idx`, in full when the source of files ends (`0x420ECD` > `0x94A540` > `0x9685B0` > `0x96B7E0`). In play it is written once a minute at most, if something has come. So a process that stays and is ended by hand can lose the entries of its last minute, and those files would be fetched again. No call from there on to the functions that write the settings, hotkeys, window layouts or `PersistentValues.xml` was found; calls through tables of functions cannot all be followed. Seen in the tests: the chat windows and `Prefs_2.xml` are written before the loop, `le.idx` after it.
- `src/parting.h` writes to `swlpad.log`: "quit: 3 downloads are still open: 1010043:70, 9 s old; ..." and "quit, window gone for 14.3 s, of these the client waited 4.2 s; 3 downloads were open, 0 of them given up and not waited for". Before the game ends nothing of it runs but a look at the window, 20 times a second, on our own thread.

## The freeze at changing characters (2026-12-30)

From the world back to the list of characters, the list was reached (state 6) and then no picture came any more. Never at the first login. Cause: our switch `symbols`, which is taken out.

**What was seen.** The main thread waits at 0xC5FB92 for the drawing thread to finish the picture. The drawing thread is no longer there: it ended while it held the drawing lock (0x26C2408), and Windows gives such a lock to nobody else.

**What the drawing thread did.** At the first change of character of a session a check of the client's own fails in its shadows, `nTotalDSTs <= nMaxDSTs`, `ShadowmapsPool.cpp` line 386 (0xD804F0, on the way 0xC60DF0 > 0xC62D00 > 0xC626F0 > 0xD800B0, all under the drawing lock). It does so without us, too, and the client goes on. But it writes a report first (0x45ED20):

1. Where are we? 0x468F50, at 0x45EDD6. It asks 0x468990 for the names of all functions, and that reads them if they are not there.
2. Only then: was this place reported before (list at 0x25688BC)? If so, nothing more.
3. What are the places called (0x468CC0), and into the log.

Because 1 comes before 2, a second change also needs the names, though it writes nothing.

**Counted**, from the client's logs of that day:

| | Names there | Names let go by `symbols` |
|---|---|---|
| First change of character | 5 of 5 went well, each with the report | 5 of 5 froze, each without it |

**How it was found.** All switches of Perf were tried in groups, each with two changes of character. The groups without `symbols` went well, those with it froze, and `store`, suspected first, was not needed for it. The client's own log then showed the difference: the report about the shadows stands in each good session and in no frozen one. The counter-check: everything on except `symbols`, `stacks` and `jobstacks`, two changes, both good. The same set with `symbols` and without `store` had frozen at the first. (`stacks` and `jobstacks` are on for everybody under Linux all the same; two changes of character with them on are still owed, see [trials.md](../trials.md).)

**Not known:** how exactly the thread ends while it reads the names. A program of its own, with 75 DLLs and 1 MB of stack, read them without trouble and used about 10 KB of stack (`test/findspace.h` does it as well). So there is no way known to be safe to let go of the names, and with the first report the memory would be taken again anyway.

**What stays of the search:** `hang.txt` says when the drawing thread ends and how, and the log says how deep its stack was used. `test/charchange.sh` goes list, world, list, world with all switches on; the made-up client has no shadows, so it would not have found this one.

## Everybody around you is made in one frame

2026-12-30, 12:31:48, zone 5060, a jump pad: one frame of 184 ms, 183 of them work of the main thread; 72 ms two seconds before. From the samples of `watch` (159 of the 184 ms were seen):

| Part | Share of what was seen | How sure |
|---|---|---|
| making characters from the server's descriptions (`0x6CD150`): clothes, feats, buffs and their scripts | 58%, probably 65% | PROVEN by the callers, the 7% likely |
| files read on the main thread | 14% | proven; that they belong to these characters is likely |
| memory work without a caller to be seen | 14% | open |
| an ordinary frame | 7% | |

So at least 94 ms, probably 150 to 165, in one round over the messages: about 35 to 45 people of 4 to 5 ms each (estimate). No single place stands out, so there is no cheap repair.

**The way of a message.** Once a frame `0x85BA70` goes through three connections with `0x8B8DF0`; `0x517930` takes a parcel apart and gives each message to `0x518080` (call at `0x517A16`), which has it done at once by `0x5189C0`, or puts it into a queue while `+0x3C` of the engine is set. All before the clock is read.

**Built: `arrive`** (`addons/perf/t_arrive.h`), off by default. It stands at that one call and puts aside full descriptions of characters that do not exist yet. 19 kinds of messages were read and concern only the one they are for, three of them a second one too: these wait behind him. Any other kind first makes everybody who waits. That the server sends no such other kind in the middle of an arrival is OPEN; if it does, the switch does little, and `/perf` names the kind. The limits are in [performance.md](../performance.md#the-rule-about-who-is-seen-read-this-before-you-build); they rest on an estimate of what one character takes, so they can be passed, by more if the processor is busy. "In a fight" is asked five times a second.

**First try in the game** (2026-12-30, 14:11 to 14:13, Agartha, pads, processors 94% busy): nobody missing, but still frames of 164 and 170 ms. 166 people put off in 8 arrivals, the longest time for messages 138 ms of the 144 it would have been.

- **What the two frames were:** almost only characters. Of the 5 samples of the first (74 to 134 ms) all lie in making them or in the scripts of their buffs and feats, of the 9 of the second (34 to 168 ms) 7, one is Flash and one a script. What came before the first sample is not known
- **Why they were still made in one go:** the limit of 50 ms. With frames of 25 to 40 ms there was no room for a second part, so everything was made at once, as the test had foretold for a slow computer. Two of three people in Agartha count as possible enemies, as characters of the game do. One arrival was also ended by a message not read until then, `MoveTaskIIR_c` (`96C46740`)
- **Why enemies came up to 162 ms later:** the time for one person and for the rest of a frame came from slow means, too small when the processor gets busy. This is likely, not proven

Changed since: 250 ms for possible enemies and larger parts beyond that, both times learned quickly upwards. `MoveTaskIIR_c` (`0x83E8C0`) moves one character and carries one movement (+0x2C). A path, a place, a turn, a wait and "onto the ground" name nobody else and wait behind him; a jump, a throw, a dodge or an animation has him made at once, alone; only following, linking, formations and lists still make everybody. The other kinds that can come with an arrival (doors, loot, statues, shapes, spells) were not met in 8 arrivals; `/perf` names them if they come.

**Second try, and why it won nothing** (16:29 to 16:36, Agartha): the longest time for messages in a frame was 166 ms, in one go it would have been 179. In 11 cases a message we had not read made everybody who waited, 6 of them `MoveTaskIIR_c` again. It was reached and read; that it still counted as unread leaves only a list, a link, a formation or a movement that follows somebody (from our code). Most likely lists, as the server sends whole courses (not shown: the kind was not written down). `642CD3D6` is `BehaviorControlCenterIIR_c`.

Changed in the third version: a list (`ListMoveTask`, its movements from +0x10 to +0x14) is judged by what is in it; a message not read makes only those it names; the frame decides how many are made, no longer a time limit. The nearest first: the place stands in the description at +0x28, +8.

**Can one person be made in parts?** Not built. One is made in one function, `0xF84DD0`: it is given its values, put into the zone, then come its feats (`0x674910`), its things (`0x724B20` and around) and its looks. Of the 8 samples of long frames that show that function (2026-12-30, from 15:10 to 16:36), 4 were in the feats, 3 in things, 1 elsewhere; that is few. The feats change values that later messages count on, so to put them off is not safe without more reading. The things he wears would be the first candidate.

### Characters taken away, and files read by the main thread

All long frames recorded in a zone on 2026-12-30, from 15 s after arriving: 1,184 frames, 81.4 s.

| | Time | Share | What could be done |
|---|---|---|---|
| taking a character away (`0x9BF690`, from many places that let go of the last use) | 0.6 s in 29 frames, up to 47 ms by few samples | 0.7% | put off the message that somebody leaves, a few a frame. He would then stand there some frames longer and could still be chosen as target, which the rule forbids today. `arrive` now counts how long it takes; not built |
| files read by the main thread (`0x96916A`) | 0.9 s in 26 frames, most of them the first long one after an arrival | 1.1% | open: the stack of these samples does not show who asks. `reads` counts the kinds and whether it happens while somebody is made. If so, the files can be ordered from the loaders while he waits in `arrive`, as his description is there already |

The 273 ms at 14:11:38 were 234 ms of such reading, by 5 of 7 samples; the 14% of the 184 ms frame were one or two samples.

### Other long frames, on four slow cores (12:38 to 12:49)

By the time over all long frames, main thread only:

| Where | Flash | waits for the drawing thread | the physics | new characters | scripts of buffs and feats |
|---|---|---|---|---|---|
| 5060, walking, 15 frames, 1048 ms | 23% | - | 2% | 14 to 20% | 15% |
| 3120, fights and a run past many enemies, 62 frames, 3195 ms | 39% | 20% | 5% | 2% | 2% |

New characters explain the four longest in 5060 (145, 139, 125 and 108 ms: about 103, 126, 62 and 45 to 60 ms of them), not the two of about 70, for which there are too few samples. In 3120 they matter for single frames only: the 123 ms at 12:49:11 were about 40 ms of new characters, 20 of Flash, 25 of the physics, and small things. Taking characters away (`0x9BF690`) was about 49 ms in 5060 in all; `arrive` does not touch it.

### The wait for the physics

`0x526883` calls `0x8DF3F0` once a frame. It cuts the time of the frame into pieces of at most 50 ms, and for each it starts a step (PhysX) and sleeps at `0x8DF4CC` until it is done. So one step up to 50 ms, two above, three above 100. The work goes through `0x8DCDD0` to the threads for jobs, the same that unpack and animate; the main thread does not help.

- **Not a chain:** before the 123 ms frame the last long one had 38 ms. But the clock is read after the messages (`0x4210D7` after `0x4210AE`), so what they take counts for the same frame: 50 ms of new characters give a second step at once. `arrive` would take that away
- **In the samples** it is one long sleep, up to 25 ms, in 21 of 370 long frames, 3% of their time in all. It comes together with new characters: of 14 frames over 50 ms in which some were made, 8 had it; of 49 others, 5. New bodies in the step, or more steps, would both explain that
- **OPEN:** whether the step is slow or no processor is free for it. The threads seen during it were asleep, but `watch` looks at only one other thread at a time. `physics` counts it (`addons/perf/t_physics.h`). In Agartha it was no matter: 7,223 waits, 0.35 ms on average, 9.6 at most; 27 times more than one step. Fights in 3120 are still to be counted
- If nobody is at work during most of it, the main thread could do the waiting pieces itself instead of sleeping. The step must not be moved or left out: the server is told what comes out of it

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

## One of the game's own windows opens

Records of 2026-12-30 and 31: 91 long frames in which the main thread was busy with files. The clearest are 109 to 149 ms, seven or more of them within three minutes, two only 1.5 s apart. They have the lengths that were noted as "pointer mode on: 135 to 149 ms"; that they are the same is LIKELY, from the lengths. The cause of the frames themselves is certain, from the code and the samples.

- **Where the time goes:** about 60 of 110 ms are for finding, opening and closing `.tga` files (of 493 samples 278 in FindFirstFile, 116 in CreateFile, 64 asking the size, 30 closing), about 5% for making the textures. The rest is Flash starting the window
- **Why again each time:** `0xD4D520` gives a picture by its name and counts its users. When the last one goes, `0xD4D0E0` takes it out of both tables, and its texture ends three frames later. So a window that was closed loads all its pictures anew
- **Why so slow:** before a file is opened, `0x8743C0` asks whether it exists with FindFirstFile, twice on some ways. Names are made lower case, and Wine then has to look through the folder. Measured under Wine on a busy computer: 108 to 191 us for this question, 44 to 87 with GetFileAttributes, 73 to 104 for opening
- **Built: `keeppics`** (`addons/perf/t_keeppics.h`), off by default. It adds one user to each `.tga`, so it stays, and asks for the marks of a file instead of searching. All 685 pictures are 13.0 MB as textures. It gives them back when addresses are short. On real Windows files are found faster, so it should win less there

## What differs on real Windows (2026-12-31)

A new installation on a laptop with real Windows loads zones much slower than a similar computer under Linux, and `beside` made no difference that could be seen. There are no numbers yet; the lines about each loading screen ([perf-addon.md](../perf-addon.md#what-a-loading-screen-was-spent-with)) are there to get them. Read in the client's code and in ours:

**PROVEN, and not the cause: the clock.** `Sleep(1)` lasts up to 15.6 ms on Windows if nobody asked for a finer clock. The client asks (`timeBeginPeriod(1)`) at its start (`0x127AA50`), when the graphics begin (`0xC7192B`) and with each of its clocks (`0x43C810`, `0x4619C0`, `0x5276F2`, `0x652DA5`, `0xB20619`), and takes it back only at the end. Our core asks too (`src/core.cpp`, the thread for the controller). Nobody calls `NtSetTimerResolution`. So a sleep of 1 ms is 1 to 2 ms there. Windows 11 may not keep to it while the window is put away or fully covered. `downloads`, `loadwait` and `fetch` rely on it; our second process for shaders does not. The line says how long a sleep really takes.

**PROVEN in the code, and different there:**

- The large files are opened once, for reading and writing, without `FILE_FLAG_OVERLAPPED` (flags 0x2B00), so Windows lets one reader at a time through. `beside` is for that. It only helps if the disk is what the loading waits for.
- All other waits of the client in loading are as long on both: 20 ms (`0xBC2301`) and 50 ms (`0x94B3F6`) after a read, which `loadwait` shortens, 100 ms (`0x958EAA`) for a file to be downloaded, which `fetch` shortens, 50 ms for the ground (`0xCCCD00`).
- The main thread is held on one processor when the graphics begin (`0xC71923`). `cores` lets it go.
- `consts` and `jobstacks` are off on Windows, as `options.ini` says. Neither is about loading.
- **Ours:** `ready` makes some 43,000 shaders beforehand, about 22 minutes of one processor, mostly in loading screens, and there with all processors that are free but one (on battery and up to four processors: half). A new installation has all of it before it; a computer that has played for weeks has nothing left to do. It has a lower priority, so it takes no processor from the game, but processors that share a core, heat and the speed a laptop can hold are shared. Not changed, as nothing shows yet that it costs anything: the line says how many processors it used, and `ready` off for one try shows the difference.

**LIKELY, the first the likeliest:**

1. A new installation does not have all files of the game. They are downloaded when a place wants them, in the loading screen. That is the same on Linux, but there it was over long ago. In the line: `downloads`, `open`.
2. The preparing of shaders, as above. In the line: `our shaders`, and `a fixed sum` that gets longer.
3. The Windows driver works when a shader or texture is made; DXVK puts much of it off and keeps what it has compiled. In the line: `driver`.
4. Defender looks at files when they are opened and written, also at those just downloaded. In the line: `other programs`, and a long `slowest`. We do not go around it and change no settings of Windows.
5. Battery, saving of power, fewer processors, less memory for files. In the line: `on battery`, `processors`, `memory free`.

Not seen from here: slowing down by Windows of programs in the background (that is for windows that are not in front), and what overlays of other programs do.

## Looked at and dropped

- The lists at 0x14C8310 (goes through all nodes only to fetch memory): 62 ms in 170 s, 0.04%.
- A limit on the jobs of the main thread (0xC6BC79): the list holds other commands too, whose order counts.
- The pass through all things for their step each frame (0xD99160, 2.3% in 0xD99010 and what it calls): about three quarters of it waiting for memory ([math.md](math.md)); `distances` fetches it beforehand.
- Tidying of the store (0x94D8B0): not one sample on either of the two threads; what it does wrong is with another review.
