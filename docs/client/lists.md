# Lists, trees and sorting in the client

Study of 2026-12-29: containers, searching and sorting on the drawing and the main thread. From the client's machine code (base 0x400000), 170 seconds of samples of both threads (310,784 of the drawing thread, 173,952 of the main thread) and two small programs outside the game. Nothing was tried in the game. The recording is older than most switches; at each finding stands which of them touches it.

**What came of it (2026-12-29), after a second reading ([second-reading.md](second-reading.md)).** 1 and 2 are one switch of Perf, `lists`, by name only: the sort only up to 32 entries, longer lists stay with the client; no work area of our own, as a thing without a material leaves its key as it was in the client's; the searches all from the front, not from the end as proposed below, since nothing proves that an entry is never there twice. 3 is not built: the samples speak for the caches and against the main memory. The switch `cold` counts it. 4 is dropped: every entry of the shaders is freed at 0xDC1B50, and a table by address could then hand out a layout that is gone, for at most 0.02 ms.

PROVEN: read in the code, seen in the samples, and for a gain also measured outside the game. LIKELY: one named doubt is left. OPEN: not settled.

"All" is the whole recording (7.64 ms a frame), "busy" the seconds 15 to 33 (13.2 ms a frame), "quiet" 85 to 100 (5.5 ms). One sample is 0.55 ms.

**In short: no container here ruins a frame.** The large ones wait for memory and have switches already. What is left is small, but two of the four are certain, give the same result to the last bit and need little code. All four are on the drawing thread and count towards frames per second; 2 may also matter for long frames when much is cleared away at once.

| | What | Where | State | Cost all / busy, ms a frame | Gain, estimate |
|---|---|---|---|---|---|
| 1 | Putting the draw list in order has a high fixed price for each list, and the list is lengthened one byte at a time | 0xDE66E0, 0xD9E030, 0xD11080 | PROVEN, size of the lists estimated | 0.046 / 0.094 | about 0.035 / 0.06, 0.45% |
| 2 | Each model that goes is searched for in three lists of all models, from the front, though it stands near the end | 0xD87760, 0xDA9A70, 0x61DF40 | PROVEN, length of the lists OPEN | 0.035 / 0.061 | about 0.03 / 0.05, 0.4% |
| 3 | The parts in a draw list are read one after the other, though the list names them all beforehand | 0xD9D670 | cost PROVEN, gain LIKELY | 0.075 / 0.26 | 0.02 to 0.05 / 0.08 to 0.17 |
| 4 | A tree is searched for the layout of the vertices at each draw | 0xE20650 | cost PROVEN, gain LIKELY | 0.033 / 0.074 | at most 0.025 / 0.055 |

The gains must not be compared one by one in the game: each is below the noise of a comparison (about 3%).

## 1. The draw list

0xD9D670 (one caller, 0xC63D1E) makes a list ready for drawing: a key of 64 bits for each entry, sort, put equal ones into groups. It runs for each list of each pass, also for the small ones Umbra asks for in the middle of its way.

| part of it | return address | all | busy | quiet |
|---|---|---|---|---|
| the sort | 0xD9D7FE | 0.0287 | 0.0547 | 0.0147 |
| lengthening the table of groups | 0xD9D8D4 | 0.0111 | 0.0295 | 0.0055 |
| taking and giving back the work area | 0xD9D6D6, 0xD9D970, 0xD9D821 | 0.0059 | 0.0094 | 0.0022 |

(The keys themselves, return address 0xD9D753, are 0.23 / 0.71 ms: `onceonly` and `keepblocks`, see [drawing.md](drawing.md).)

**The sort.** 0xDE66E0 sorts entries of 12 bytes (key 8, pointer 4) by single bytes of the key, always eight rounds, each with a table of 256 counters:

```
de6700  push 400 / ... / call 1197740     ; clear 1,024 bytes
de6725  movzx ecx,[eax] / add [ebp+ecx*4-408],3 ... ; count
de6750  add  [ebp+eax*4-408],ecx          ; 256 sums, each waits for the one before
de6757  mov  ecx,[ebp+eax*4-408]
de675e  inc eax / cmp eax,100 / jb de6750
de6774  ...                               ; move all, from the end
de67b1  cmp edi,8 / jl de6700             ; eight times, whatever is in the list
```

For long lists that is a good way. But clearing and summing cost the same for one entry as for a thousand: 1,240 ticks of 0.5 ns, 0.62 µs a list. Of 1,168 samples 543 stand in the summing (0xDE6757, 0xDE675E) alone.

**How long are the lists?** Not counted, worked out: about 0.017 ms a frame of fixed price at 0.62 µs gives some 25 to 30 lists a frame, and the rest at the measured 10 ns an entry some 1,000 entries, so about 40 in the middle. There is no telling from this how many are very short. A counter at 0xDE66E0 (lists by size 1, 2 to 8, 9 to 32, 33 to 128, more) would.

**Lengthening.** 0xD9E030 makes the array at 0x1BDF994 (data +4, length +8, room +0xC) longer and fills it one byte at a time, with the length in memory raised at each byte:

```
d9e1cc  mov eax,[ebp+8] / mov cl,[eax] / mov [esi],cl
d9e1d3  inc dword [1bdf99c]
d9e1f3  inc esi
d9e1f4  cmp [1bdf99c],edi
d9e1fa  jb  d9e1b0          ; 415 of its 453 samples
```

The caller passes a 0 (0xD9D8CB) and then writes over nearly all of it (0xD9D900 to 0xD9D966). At 1.6 ns a byte the samples stand for about 7,000 bytes a frame.

**The work area.** The function takes one of the client's three areas of 2 MB (0xD11080: one WaitForSingleObject on a semaphore, up to three more calls to find which is free, and ReleaseSemaphore afterwards) for a few hundred bytes.

**Measured outside the game** (the client's file laid at its own addresses, its own functions called; median of 401 rounds with a new list each, in turns; ticks of 0.5 ns, the middle half in brackets):

| entries | client | replacement |
|---|---|---|
| 1 | 1,260 (1,200 to 1,320) | 40 |
| 4 | 1,340 (1,260 to 1,520) | 80 |
| 16 | 1,660 (1,560 to 1,760) | 320 (300 to 340) |
| 32 | 2,080 | 680 |
| 64 | 2,900 | 2,160 |
| 256 | 6,700 | 5,320 |
| 1,500 | 30,980 (29,180 to 33,600) | 24,900 |

| bytes added | client | memset |
|---|---|---|
| 60 | 240 | 40 |
| 800 | 2,600 | 60 |
| 3,000 | 9,640 | 100 |

The replacement: up to 32 entries sorting by insertion; above, nothing if the list is in order already, else all eight counts in one pass, and rounds left out whose byte is the same everywhere. Both keep the order of equal keys, as the client's does. **60,000 lists of 0 to 1,499 entries with many equal keys: every one the same, order of equal keys included.** That order decides what is drawn over what and which entry leads a group, so it is a condition.

**Tried to refute.** Is the second half of the work area, which the sort uses, read afterwards? No, the table of groups is written there first (0xD9D82F, 0xD9D874). Does a switch cover it? `instance` reduces draws, not lists or entries; `scratch` only helps when all areas are taken; `onceonly` and `keepblocks` are about the keys. Is it called from another thread or from within itself? No sample shows either; the function itself asserts its thread.

**Repair.** The call at 0xD9D7F9 (`E8 E2 8E 04 00`) to our sort: number in eax, second area in ecx, list on the stack, taken off by the caller. The call at 0xD9D8CF (`E8 5C 07 00 00`) to ours: new length in eax, pointer to the byte on the stack, `ret 4`; if it gets longer and fits into the room (0x1BDF9A0), memset and the new length, else the client's own. The area: calls at 0xD9D6D1, 0xD9D81C and 0xD9D96B, a block of our own for this function, the client's if ours is taken. The first two are enough to begin with.

**What could go wrong.** A sort that is not stable: flicker between equal things. The test above guards against it. **In the game:** counters for lists and entries, and the shares of the addresses below; `/perf ab` cannot show 0.45%.

**Gain.** Half to two thirds of the sort (from the fixed part of the samples), nearly all of the other two: 0.03 to 0.035 ms of all frames, 0.05 to 0.07 busy.

## 2. Three searches for each model that goes

Every model (`ModelInstance.cpp`) enters lists that hold all of them, at their end:

| list | in | out | samples | all / busy, ms |
|---|---|---|---|---|
| all things of the visibility, pointers at 0x1BDF940, number 0x1BDF944 | 0xD876E0, from 0xDA32F2 | 0xD87760, from 0xDA344C | 558 | 0.0149 / 0.0256 |
| two lists of pairs, 0x27086E0 and 0x27086F0 | 0xDA99A0, from 0xDA322A | 0xDA9A70, from 0xDA34BB | 413 | 0.0102 / 0.0146 |
| the look at distances, `[0x21554CC]`+0x14, number +0x18, and a second one at +0x24 | | 0x61DF40, from 0xD996F0 and 0xD99764 | 415 | 0.0102 / 0.0212 |

When a model is destroyed (0xCE0A6B) each is searched from the first entry on:

```
d8779e  mov eax,[1bdf940] / lea edi,[eax+esi*4] / test edi,edi / jne ..
d877c0  mov ecx,[ebp+8]
d877c3  cmp [edi],ecx / je d877ce
d877c7  inc esi / cmp esi,ebx / jb d8779e     ; 414 samples

da9ad0  cmp ebx,[esi] / je da9ae1             ; 389
da9ad4  inc ecx / add esi,8 / cmp ecx,eax / jl da9ad0

61df6d  mov ecx,[eax] / cmp ecx,[edi] / je .. ; 341
61df73  add eax,4 / mov [ebp+8],eax / cmp eax,[ebp+c] / jne 61df50
```

Together 1,386 samples, 0.45% of the drawing thread and more than half of all it does to destroy a model (2,490 below 0xCE0A6B).

**What goes stands near the end.** The first list is closed up after a removal by moving everything behind the gap, one entry at a time (0xD88880 to 0xD88909), and a step of that is no cheaper than one of the search. In the samples the search has 494, the moving 15. So on average a few hundredths of the list lie behind what goes. It fits: what comes and goes is what was made last (effects, what is held, passers-by), while the scenery stays. In the second the moving (0xDA9AF0 to 0xDA9B02) has none.

**How long the lists are is OPEN.** One full search of the first costs 1.7 µs at 5,000 entries, 3.4 at 10,000 and 6.8 at 20,000. The time in the samples would be about 90,000 models destroyed in 170 seconds with 10,000 in the list. The numbers to read: 0x1BDF944, `[0x21554CC]`+0x18, and 0x27086E4 less 0x27086E0 divided by 8; and calls to 0xD87760 a frame.

**Long frames.** In this recording never more than 1 ms for one search in a frame. But the cost is number that go times number that are there. Clearing a zone of 10,000 models would take some 50 ms by arithmetic (three lists, half full on average, 0.34 ns an entry), 20,000 four times that. If the last made go first, it is the search; if the first go first, the search is short and the moving in the first two lists costs instead, which the repair below does not touch (one `memmove` would). Whether it happens so is OPEN: no recording covers a change of zone. It is one candidate for the 12 frames of 74 to 133 ms of the drawing thread alone in [loading.md](loading.md). The searches also hold the lock of all models (0x26C2408), except for the third list.

**Measured outside the game** (ticks of 0.5 ns, median of 201; the client's 0x61DF40, and with the locks and `free` taken out the whole of 0xDA9A70 and 0xD87760, median of 101):

| entries | 0x61DF40, entry in the last 3% | same with SSE2, 8 at once | from the end | 0xDA9A70, entry not there | 0xD87760, last 3% |
|---|---|---|---|---|---|
| 5,000 | 3,740 | 460 | 80 | 2,300 | 3,500 |
| 10,000 | 7,420 | 840 | 120 | 4,540 | 6,920 |
| 20,000 | 14,760 | 1,660 | 180 | 9,000 | 13,700 |

All searches found the same place.

**Tried to refute.** Is waiting for memory the real cost? The lists are read in a straight line, 20 to 160 KB, so hardly; the loop with the most instructions a step also has the most samples. Must the search begin in front? Only if an entry can be there twice. In the first list it cannot: 0xD876E0 enters what it has just made, and the function frees it afterwards. For the other two it was not shown, so there from the front, but eight at once: that finds the same place whatever is in them. Does the order of the lists matter? Then it stays as it is, as only the search is replaced. A switch of ours? No; `distances` goes through the third list, but does not take anything out.

**Repair.** 0x61DF40 as a whole for its two calls at 0xD996F0 and 0xD99764 (first and last on the stack, taken off by the caller; what is wanted at `[edi]`, answer to `[esi]`, esi also in eax). In the other two the loop inside: at 0xD8779E, with the number in ebx, on to 0xD877CE with the place in esi or to 0xD877EA; at 0xDA9ACB, list in edi, number in eax, wanted in ebx, on to 0xDA9AE1 with the place in ecx or to 0xDA9ADC. No structure beside the client's is needed, so nothing can get out of step.

**What could go wrong.** Little: a search that reads past the end; the last few entries singly. The main thread comes here too (26 samples), so nothing shared in the code. **Test:** the client's functions against ours on made-up lists, entry in front, at the end, twice, not there. **In the game:** counters for searches, longest list and time in one frame, also over a change of zone.

**Gain.** Seven eighths of it: 0.03 ms of all frames, 0.05 busy.

## 3. Fetching the parts of a draw list beforehand

Open since finding 3 of [drawing.md](drawing.md); this narrows it to the one place where it is easy. When 0xD9D670 begins, all entries of the list lie one behind the other (buffer at `[[list]]`, first entry at offset `[list+4]`, number in `[list+8]`; each begins with its own length), and each names its part at +0x88 (+0x84 behind the length, read at 0xE31571). The loop at 0xD9D732 then goes to one part after the other, and at each reads places that are not in the cache:

| instruction behind the read | place in the part | samples |
|---|---|---|
| 0xD0F3A8 | +0x1C0 | 720 |
| 0xD0B557 | +0xC8 | 267 |
| 0xD0F020 | +0x2B4 | 262 |
| 0xE315B1 | +0x734 | 229 |
| 0xD0DFCF | +0x180 | 174 |
| 0xD0DD3B | +0x1A8 or +0xE2 | 170 |
| 0xD0EBF1 | +0xB0 | 99 |
| 0xD0ED84 | +0x120, 96 bytes with `rep movs` | 1,138, part of it the slow start of `rep movs` |

Without the last 0.047 ms of all frames and 0.16 busy, the last 0.028 and 0.097. The other large waits in the build are places it writes to and do not count here.

**Repair.** At the call 0xC63D1E go once through the list and only ask for these seven lines of each part (0xC0, 0x100, 0x140, 0x180, 0x1C0, 0x280, 0x700 for a part that begins on a line; from the real addresses otherwise). Only the list itself is read, which the client reads next. Asking for a wrong address does no harm. No decision, no result changes. `onceonly` stands at the places where lists are put in order as well (`t_once.h`, `g_list`), so the two have to share.

**A model outside the game** (12,000 parts anywhere in memory, eight places of each, some arithmetic at each; ns a part, median of 41):

| since the parts were last used | 5 in the list | 40 | 300 |
|---|---|---|---|
| nothing | 126 and 126 with fetching | 120, 121 | 119, 121 |
| 3 MB of other things | 134, 132 | 123, 125 | 124, 124 |
| 48 MB | 564, 246 | 410, 171 | 364, 161 |

So what waits for the main memory falls by about four fifths, and where the parts are still in one of the caches it costs 1 to 2%.

**Why only LIKELY.** Collecting has just touched some of these lines (0xDB9790 writes +0x734 and +0x2B4 and reads +0xC8), and yet they have samples here. Whether that is the main memory or only the third cache the samples do not say. In the second case the gain is nil. `keepblocks` leaves out builds but reads the same places for its check, so the waiting should stay. **First see** in a new recording how much is left.

**Gain, if it is main memory:** 0.02 to 0.05 ms of all frames, 0.08 to 0.17 busy (0.6 to 1.3%).

## 4. The layout of the vertices, from a tree

At every draw 0xDBDF10 sets the shaders. For that it looks for the layout that fits the vertex shader and the kind of vertices, in a `std::map` with a 16 bit key in the shader's entry (+0x68), at 0xDBDF36:

```
e2065b  mov edx,[esi+4] / mov ecx,[edx+4]   ; head, first node
e20661  cmp byte [ecx+15],0                 ; 430 samples
e20665  jne ..                              ; 387
e20670  cmp [ecx+c],di / jae .. / mov ecx,[ecx+8] or [ecx]
e2067f  cmp byte [ecx+15],0 / je e20670     ; 76 and 322
```

1,353 samples, 0.44%; 0.074 ms busy. The trees are small: the walk from node to node has 398 samples, the way to the first node 881. So it is not the searching but two or three places in memory for one pointer that was the same at the last draw with this shader. The study of the shaders ([shaders.md](shaders.md), section 4) has this in its line for 0xDBDF10 but looks no further.

**Repair.** At the call 0xDBDF36 a table of ours, 256 places by the entry's address and the kind, with the layout. Only answers that were found are kept. The tree is only added to in 0xDBD2E0 (from 0xDBD439 and 0xDBDF4C), and a kept answer is not changed by that. **The doubt:** the table must be emptied when entries are given up (0xDC1B50), or it hands Direct3D a layout that is gone. Whether that is the only place was not followed; that has to be settled first. How often the same comes again was not counted either.

**Gain:** at most three quarters of it. The recording is from before `instance`, which has less than half the draws, so perhaps half of that is left. It would go together with the table for the shaders proposed in shaders.md, not by itself.

## What to look at in a new recording

With all switches on, the shares of: 0xD9D7FE, 0xD9D8D4, 0xD9D6D6, 0xD9D970 (1); 0xDA3451, 0xDA34C0, 0xD996F5, 0xD99769 as return addresses, and all below 0xCE0A6B (2); the instructions in the table of 3; 0xDBDF3B (4). And one recording of the drawing thread over a change of zone, for 2.

## Looked at and dropped

- **The hash table of the shaders** (0xE1F820): not a bad hash. Steps to a further entry of the chain (0xE1F8D0 to 0xE1F8DE) have 47 samples of 2,202. It waits for three first reads, as shaders.md says.
- **Collecting what is visible** (0xDBA1A0, 0xDB9790, 0xDA0B40, 0xDA0C60, 0xCE1560): first reads of 0.28 ms (part and its mesh) and 0.37 ms (the thing itself) in the busy stretch, more than anything above. But Umbra calls once for each thing, so nobody knows the next one, and one thing seems to have few parts (as many cold reads of parts as of things). Only a look into Umbra's own list of the node would help. OPEN, not tried.
- **Lamps and models** (0xDA4950, 0xDA4A60): sets with two keys, searched for each pair. 184 samples, up to 2 ms in a single frame twice.
- **0x679A30**, a `std::map` for settings of a pass: 0.19%, from a dozen callers.
- **Main thread**, which shows in few frames: sources of sound, a list of lists with one read each (0x778810, 0x7683E0), 1.95%, and it asks only every tenth time already; a character's values, by halving in a sorted list (0x6D1CD0 from 0x60E668), 0.73%, all of it one cold read, the structure is right; nodes of the animation (0x90A620, 0x9374C0), also by halving, 0.16 and 0.18%; who is near (0x528910), a tree of squares with short lists, 0.37%.
- **0x8B2130**, bursts of 3 ms on the main thread: the client's allocator, not this study.
- **Other sorting:** none of the functions with 0.12% or more of a thread, on either, is a sort but 0xDE66E0. The rest was not gone through one by one.

## Not reached

Umbra's own lists (0x14CC220, 0x14C2CF0, 0x14CA5A0, 0x14CD8A0, together 2.2%); which other arrays are lengthened a byte or an entry at a time, as 0xD9E030 is compiled anew for each kind; the three lists over a change of zone.
