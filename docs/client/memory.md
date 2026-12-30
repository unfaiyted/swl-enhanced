# The client's memory: what is not given back

Review of 2026-12-29, study only: the client's code, 577 lines of `perf.csv` and 446 of the addon `watch`, all from one computer. Nothing was changed and nothing tried in the game. Addresses with base 0x400000. The store of unused files (0x94D8B0) and the textures belong to another review.

## In short

**The client's allocator grows in pieces of 64 KB and in practice never hands one back.** What a busy minute or a zone needed at its highest stays taken until the game ends. The free space inside is used again by the client itself, so this is no endless leak; what it costs is addresses, and with them the largest free block.

| | what | where | | cost | gain of a repair |
|---|---|---|---|---|---|
| 1 | empty pieces of the heap are looked for only in a rare case | 0x8B6EE0 to 0x8B6F21 | cause PROVEN, size of the gain OPEN | part of the 300 to 520 MB by which a long session is larger than a fresh one | not known; count first (below) |
| 2 | Flash garbage held back made the heap grow | our `src/sweep.h` with our older UI | LIKELY (strong), already repaired | 8 to 14 MB a minute, about 75 MB in that session | done; keep an eye on it |
| 3 | pools for small blocks are never given back, up to 10.6 MB at once | 0x8AF740, sizes at 0x191AE8C | PROVEN, effect OPEN | at most some 10 to 50 MB | small |
| 4 | the emergency clean-up tidies the wrong heap | 0x4032FF | PROVEN | only when memory has run out | perhaps a crash less; rare |
| 5 | a buffer that grows is not freed: wrong constant | 0xCAB5F4 | PROVEN, probably never happens | 8 MB or more each time | about none |

What a tour through several zones leaves behind, what to record on one, and the ways to give it back: section 7.

## What the table shows

| | up | down |
|---|---|---|
| `areas`, three sessions, without the end of the second | +9,291 | -349 |
| `mapped_mb` | +1,401 | -338 |

- **It is lost while things are loaded, not by time.** 232 half minutes with 60 or more new meshes: +952 MB, +7,437 areas. 338 quiet ones: +111 MB, +1,505 areas, of which 69 MB and 1,067 areas in the two stretches of finding 2. The last 40 minutes of the third session stood still at 2,161 to 2,166 MB.
- **It is not only the first visit.** Zones seen before added 189 MB in the first session (first visits 333), and 220 in the third.
- **A long session is much larger than the same place needs.** Zone 3030 with nearly the same on the graphics card (textures 356 and 366 MB, buffers 73 and 68): 2,516 MB and 19,560 areas after 107 minutes, 1,993 MB and 14,288 areas in the third minute after the restart. The difference, 523 MB, is an upper limit: some of it may be in use.
- **Of 5,272 more areas** about 330 MB are explained if each is one piece of 64 KB. The rest are larger blocks.
- **The gap shrinks from both ends.** Pieces of the heap are taken from below (0x8B51BC, flags 0x3000), single blocks of 256 KB and more from above (0x8B4B2D, 0x103000, MEM_TOP_DOWN).
- `open_mb` falls faster than `mapped_mb` rises (335 against 246 MB in the third session). The difference is mostly in what `watch` calls set aside, +74 MB: scraps smaller than 16 MB, the piece we try out with.

## How the allocator is built

0x40DA80 and 0x40DAA0 lead to 0x8AD7F0 (take) and 0x8ADB50 (give back). Nearly 3,500 places call the first, and Scaleform's memory comes from there too (`SysAllocMalloc`, its Alloc at 0x402D10 and Free at 0x402D40).

| size | who | returned to Windows |
|---|---|---|
| up to 256 bytes | pools, one list for each size (0x8AF740, 0x8B2880) | never (finding 3) |
| larger | Doug Lea's allocator, an old version of the 2.8 line, one heap of its own: object `[0x2154AD0]`, the heap at `+0x10`, begun with 100 MB (0x8AF50A) | hardly (finding 1) |
| 256 KB and more, if no hole inside fits | a VirtualAlloc of its own (0x8B4B10) | yes, when freed (0x8B6E9C) |

Its settings (0x8B4A2A): own block from 0x40000, trim above 0x200000; the step is Windows' 64 KB (`dwAllocationGranularity`, 0x8B4AE5).

## 1. Empty pieces of the heap stay

After a free the client asks whether something can be returned in one place only, when the freed block touches the last block of the newest piece ("top") and that is then over 2 MB:

```
8b6eee  cmp ecx,[ebx+0x18]      next block is the top?
8b6ef1  jne 8b7018              no: into the lists of free blocks, done
8b6f15  cmp eax,[ebx+0x1c]      top larger than the limit (2 MB)?
8b6f18  jbe 8b7296              no: done
8b6f21  call 8b55e0             trim; at its end 8b56a5 calls 8b5340, which returns empty pieces
```

- 0x8B55E0 has two callers, this and the same place in the heap that belongs to nobody in particular (0x8B65AA). 0x8B5340 has one, 0x8B55E0. Later versions of this allocator also look every so many frees; this one does not.
- Each new piece that does not lie right behind the old one becomes the new top (0x8B4F61), at first smaller than 64 KB or a little more. Reaching 2 MB again needs a run of neighbouring pieces all free at the end.
- If a trim found nothing, the limit becomes 0xFFFFFFFF (0x8B56B4), until the next new piece sets it to 2 MB again (0x8B4BD6).
- A piece is returned only if all of it is free (0x8B53BD), and neighbouring pieces are joined into one entry (0x8B52A2, 0x8B5321). One small block then holds a stretch of many MB.

**Seen in the game:** at 10:26 our UI was reloaded, after five minutes in which its garbage had made the heap grow by 45 MB (finding 2). The whole movie goes then. `mapped_mb` fell by 4, `areas` rose by 14. In the ten minutes after, more than 76,000 meshes were loaded with only about 124 new areas: the space was there, but inside.

**Tried to refute:** the single blocks from 256 KB are returned, so the allocator is not altogether deaf (that is probably most of the -338 MB). The space is used again, so a session levels off. And how much of the 523 MB lies in entries that are wholly empty cannot be seen from outside: with joined entries it may be little.

**Smallest repair:** at a change of zone, call the client's own trim once: lock `heap+0x1B8` through 0x8B49A0 (lock in esi) as 0x8B6E64 does, `ecx = 0`, push heap, call 0x8B55E0, unlock as at 0x8B729F. No bytes are changed. More thorough, and much more work: also return whole 64 KB areas in the middle of an entry, which means splitting the entry. Not before the count below says that it pays.

**What could go wrong:** 0x8B4930 returns an entry area by area; if one in the middle were refused, the first ones would be gone while the heap still lists them. Each area in an entry was reserved by this heap, so no reason for it was found. The threads that load wait at the lock meanwhile; how long is not known (one look at each entry, one VirtualFree for each area).

**Test outside the game:** the same version of the allocator built for Windows, filled and emptied at random as here, trim called in between, contents and lists checked under Wine. **In the game:** `areas` and `mapped_mb` before and after a change of zone; `/perf ab` cannot show it.

**Built since:** the switch `trim` of Perf and the columns `heap_mb` to `pools_mb` (addons/perf/t_trim.h). Tried on made-up blocks with the client's own code (test/findtrim.h): 200 MB are loaded and most of it is freed, in any order.

| what stays | areas in a row, joined into one entry | areas apart, with other programs' memory between them |
|---|---|---|
| 0.1% of the blocks, mixed | nothing | 80% of what is free comes back |
| 1%, mixed | nothing | 39% |
| 5%, mixed | nothing | 10% |
| 20%, mixed | nothing | 1% |
| 1 to 20%, 300 loaded one after another stay together | nothing | 80 to 86% |

- So it is all or nothing, by how the areas lie in the game, and that cannot be known from here. `heap_back_mb` is worked out as the client does it, and was right to the byte in all 16 cases.
- It took 1 to 10 ms for 15 to 146 MB, all under the lock. A thread that wants memory then waits that long.
- What would work even with joined entries is the splitting: at 5% mixed, about 65% of what is free lies in empty areas of 64 KB. Risk: we would have to change the allocator's lists ourselves, and a mistake there shows up much later as a crash somewhere else. Worth it only if `heap_mb` stays far above `heap_used_mb` while `heap_back_mb` is small.
- A risk of any trim: if the client somewhere still reads a block it has freed, it reads old data today and would crash once the area is gone. Its own rare trim has the same effect.

**Another small change worth counting:** the limit for a block of its own, 4 bytes at 0x2154B24, from 256 to 64 KB. The client looks into its holes first (0x8B6DCA is the last resort), so it only concerns blocks for which the heap would grow, and these would be given back when freed. Price: up to 64 KB of rounding each, and a VirtualAlloc and VirtualFree. How many blocks of 64 to 256 KB there are is not known. **Not built:** each block knows itself how it was made, so the change would be safe, but such a block costs three times as much (130 KB: 25 instead of 8 microseconds with filling it), and that while playing. In the test the heap held 125 to 145 instead of 200 to 220 MB afterwards, but the share of such blocks was made up.

**Count first.** All can be read without a call, every 30 seconds, as new columns of `perf.csv`. `heap = [[0x2154AD0] + 0x10]`:

| | |
|---|---|
| `[heap+0x1AC]`, `[heap+0x1B0]` | bytes the heap has from Windows, now and at most |
| `[0x25616BC]`, `[0x25616B8]` | bytes and blocks handed out, pools included (0x8B3930, 0x8B3950; counted without a lock, so slightly off) |
| `[heap+0xC]`, `[heap+0x1C]` | size of the top; limit, 0xFFFFFFFF while trimming is off |
| `[0x2154AE0]`, `[0x2154AE4]` | number and table of the pools; in each `+8` free, `+0xC` size, `+0x10` places. Only under the lock at `[0x270D96C]` |

If "handed out" goes back after a change of zone and "from Windows" does not, it is the allocator, and the trim or the splitting is worth building. If both only rise, somebody holds on to blocks, and that somebody has to be found first.

## 2. Growth without anything being loaded: Flash garbage

Twice the memory rose steadily with no mesh loaded: 10:10 to 10:12 (up to 7 MB and 110 areas in 30 s) and 10:21 to 10:26 (4 to 5 MB and 72 areas in 30 s), 64 KB an area.

| zone 3030, same place | areas in 30 s | frames over 33 ms |
|---|---|---|
| 10:12:23, 10:12:53 | +110, +110 | 0, 0 |
| 10:13:23 | +17 | 69 |
| 10:13:54 | 0 | 69 |

The long frames are the clean-up of the Flash engine, once or twice a second. So while it was held back (`src/sweep.h`) the memory grew, and when it ran again the growth stopped in the same half minute. The garbage were the `XML` rings of our own older UI ([performance.md](../performance.md)). After the reload at 10:26 there is no such growth in the remaining recordings, with few long frames. LIKELY and not PROVEN, because nobody wrote down that the setting was changed at 10:13.

Worth keeping in mind: with `sweep` a ring made in a loop costs memory for up to ten minutes, and what the heap grew by then stays (finding 1). **Repair:** none needed. A cheap guard would be to let the clean-up run earlier when `open_mb` is low. Other addons with a UI may still make rings; the log line of the clean-up shows how many were freed.

## 3. Pools for small blocks

- A pool is one VirtualAlloc for as many places as the table at 0x191AE8C says for its size: 65,536 for ten sizes, so 10.6 MB for 156 bytes, 9.6 MB for 140, 6.3 MB for 88. One pool of each of the 64 sizes is 107 MB together.
- The number of pools `[0x2154AE0]` is only counted up while the game runs (0x8AF95F, 0x8AFA20, 0x8AFA35). The function that returns empty pools (0x8B3210) exists, but both callers (0x879198, 0x94DF21) give it only "IOBuffer Pool". New blocks go to the fullest pool with room (0x8B31D0), which only makes sense if empty ones were to be returned.
- Left from debugging: each free place is filled with a number and closed by a mark, `0xFEEDBABE` or `0xCAFEF00D` (0x8B1CAB, 0x8B2CD8). A new pool is therefore written, and resident, at once; each place costs 12 bytes more than its size. The time is small: the whole allocator with all below it is 0.8% of the samples of the drawing thread and 1.9% of the main thread.

**Repair:** call 0x8B3210 for each size and take the pool out of the sorted table as well, which it does not do: without that the next free finds a pool that is gone, and the game crashes. Not a small patch. Smaller numbers in the table would need only data, but the sizes seem to be made from measurements, and more pools make each free search longer. **Not recommended** before the count of finding 1 shows many free places.

**Counted 2026-12-29:** 0 or 1 pool is empty nearly always, 5 at most, so returning them brings nothing. But 100 to 130 MB are free places in pools that are partly full. Smaller numbers in the table are the way, see [addresses.md](addresses.md), section 9.

## 4. The emergency clean-up tidies the wrong heap

If an allocation fails, 0x8ADA41 calls "CollectGarbage" (0x4030A0, entered at 0x40339D). That empties several stores of the client and then calls `HeapCompact(GetProcessHeap())` (0x4032FF to 0x403308). The client's blocks are not in that heap but in its own, which is not trimmed. A retry (0x8ADA6C) for a small block then finds the holes; the graphics driver, which needs addresses from Windows, gains only the single large blocks.

**Repair:** the trim of finding 1 in place of the call at 0x403308. The lock allows the same thread in only once (0x8B49A0 waits with InterlockedCompareExchange until it is 0, without asking who holds it), so it must not be held there: 0x8ADA41 is reached after 0x8B5F10 has returned, which is fine, but every way in has to be checked. Rare: open addresses never fell below 424 MB in these recordings. Worth adding only if the trim is built anyway.

## 5. A buffer that is never freed

`RDBRainSnowMask.cpp` keeps one buffer for the heights of a rain mask and makes a larger one if needed (0xCAB5D0):

```
cab5f4  push 0x10000            MEM_FREE, a state; to release is 0x8000 (MEM_RELEASE)
cab5fb  push eax
cab5fc  call VirtualFree        refused, the old buffer stays
```

The result is not looked at. The same mistake stands at 0x17742C9, when the game ends. But the buffer begins with 8 MB (0x174C8F0), enough for 2048 x 2048 heights of 2 bytes, and only a larger mask would make it grow. None is known. **Repair:** two bytes, 0xCAB5F6 from 00 to 80 and 0xCAB5F7 from 01 to 00. Probably without effect, and not proven harmless: each mask keeps the address of the buffer (object + 0x98, 0xCAB6F1). Today an older mask still finds its old buffer because the release fails. With the repair it would read memory that is gone, unless no older mask is alive then, which was not shown. **Not built.**

## 6. What fills the addresses, with `store` on (2026-12-29, evening)

From 261 lines of `perf.csv` with the heap columns, 666 older ones, and the sizes of the areas of the running game (`/proc/<pid>/smaps`, half an hour after its start). PROVEN means counted there.

| part | after the start | after 30 min with `store` 256 | |
|---|---|---|---|
| the client's heap | 752 MB | 1,039 | 255 of it is the store. Without it: 850 to 874 in two hours |
| pools for small blocks | 241 | 256 | up to 299 in two hours. Much more than finding 3 assumed; how much of it is in use is not counted yet |
| everything else that is committed | 932 | 1,061 | 1,019 to 1,131 in the two hours before |
| ... of that the memory of DXVK and the driver from Linux's malloc | | 67 | 68 pieces, full |
| ... libraries and device memory of the graphics driver | | about 356 mapped | partly not in `mapped_mb` |
| stacks of 91 threads of Windows' kind, up to three each | | 267 reserved, 8 used | not in `mapped_mb`, but taken addresses |

- **`open_mb` falls while a zone loads, not by time.** The largest losses in one line of 30 s: 89, 85, 67 and 57 MB, all within five minutes after a change of zone. Standing still costs nothing: 14:18 to 14:34 and 17:07 to 17:17 not one MB.
- **Two hours without `store`:** `open_mb` 962 to 669. Heap +24, pools +52, everything else +112; the other 105 are pieces that became too small to count.
- **Why `gap_mb` stood still, and why that is over.** Everything the client asks for goes to the lowest free place, so below 2 GB; only the driver and the client's blocks of 256 KB and more come from the top. The large gap is the 640 MB from 2 GB upwards. Below 2 GB 114 MB are left, 63 in the largest piece. When they are used up, each further MB comes out of the gap.
- **What the stacks cost:** wine gives each thread at least 1 MB, whatever the program asks for (from memory of its source, not looked up here), and a second one for its own side. 23 workers of the client's job system (Intel's TBB, one less than processors) take about 4 MB each, 92 together. Eleven would save about 48, seven 64. The number is taken once from [0x2560B10] (0x4667AF), which is filled by 0xE4E090 if it is 0. OPEN: whether the addon is there before that, and what fewer workers cost in speed.

### Letting the store go at a change of zone

Made-up things on the client's own allocator: 16 changes between four zones, 2,600 things each, of which up to 45% may come back.

| | heap at most | trim returns, on average | came back |
|---|---|---|---|
| no store | 255 MB | 4 | none |
| 256 MB, oldest first (as it is) | 508 | 1 | 12,844 |
| 256 MB, all let go at a change | 310 | 9 | 10,015 |
| 256 MB, down to 64 at a change | 375 | 7 | 9,769 |
| 512 MB, oldest first | 774 | 0.4 | 15,042 |
| 512 MB, down to 128 at a change | 443 | 5 | 9,717 |

- It does not bring addresses back. It keeps the heap from growing, as the new zone moves into the room of the old one. The oldest going first does not do that: the store stays full and the new zone comes on top.
- It costs a quarter of what comes back, all of it when returning to a zone. So not always, only when addresses get short.
- Shrinking a full store by 128 MB returned 1 MB to the system, by the other 128 another 10.

### The store outside the 4 GB

**The files are there already.** The client opens them without any special flag (`/proc/<pid>/fdinfo`: neither O_DIRECT nor O_SYNC), and Linux keeps them: 2,320 MB of the 35 GB that evening, by `cachestat` and `fincore`, and the game had 1.3 GB read from the disk while it was handed more than ten times that (all its reads together, not only files). The 11 to 13 MB of the earlier study were not found again; why it saw so little is not known. The computer was short of memory by then (11 GB swapped out, 1.2 GB of these pages dropped).

What `store` saves is therefore mostly not reading but making the thing anew, and a finished thing is full of addresses and Direct3D objects: it cannot live outside, neither in another process nor on the graphics card. A raw copy outside would only repeat what Linux does.

### Shrinking when addresses are short

The rule in `store.h` (`Limit`): a quarter less each round under 256 MB, nothing under 128, 32 MB more each round from 384 on.

- **The thresholds are right.** The largest loss in 30 s was 89 MB, so 256 leaves about three such steps and 128 one. No single request near that size was seen: areas of the heap have 1 to 2 MB on average, pools up to 10.6, the driver's pieces 16.
- **The gap is the wrong thing to wait for.** What is let go goes to the client's heap, not to the system. The gap stays where it is, so the rule goes on down to nothing within a few rounds although the first step was enough, and 384 is never reached again: the store is off for the rest of the session.
- **Better:** take one step down, then the next only if the gap has fallen by another 16 MB since, or is under 128. What the step frees inside is used up first by the client. With `heap_mb` minus `heap_used_mb` this can be asked directly: no step while more than 96 MB are free inside (one zone's worst 30 s), and growing again while more than 192 are, because then the store fills holes and takes no addresses. Growing by the gap alone stays as it is, from 384.
- **Sum or largest piece:** from now on the same thing, as the gap is nearly all that is left (640 of 736 to 754). The sum should not decide by itself: 100 MB of it are scraps.
- **No trim after a step:** 1 of 128 MB came back in the test, 3 to 13 in the game.
- **Under 128** (2026-12-29, zone 3070): the store let go of all 298 MB and stayed empty, with about 440 MB free inside. The driver lives outside that heap, so this did not help it. Now everything goes there only with 192 or less free inside, and over 320 the store may fill holes.
- **Knowing zones** (made-up zones, 10 to 50% shared): keeping what this zone or several used first brings 4 to 20% more returns than the plain order when the store is cut to a quarter at a change of zone, and 0 to 2% without that cut. Emptying it of other zones' things over 2 or 4 minutes although there is room loses returns (47 instead of 92% going back and forth between two zones), so that is not done.
- **A larger limit:** 255 MB of store made the heap 287 larger. So 384 leaves a gap of about 550 now and 400 after two more hours; 512 about 400 now and near the threshold after two hours; 768 would reach it while filling. Estimates.

## 7. A tour through several zones (2026-12-29, night)

Study only: the client's code and the lines of `perf.csv` from 14:06 to 19:12 with the heap columns. Nothing built, nothing tried in the game.

**In short**

- The client leaks nothing that shows in its heap: back in the same zone the same amount is in use. What stays is the empty room, about 700 MB of 1,184 after a tour of four zones.
- The heap grew that far because old and new zone were in memory together. Without `store` a change raised it by 0 to 57 MB (105 once, first visit after a fresh start), with `store` by 71 to 318. The comparison is not clean: two of the zones with `store` were new.
- LIKELY our own `store` is the cause, in two or three ways (below). That is the first thing to repair, before any work on the allocator.
- Returning empty memory from the middle of the heap can be done, but it is the most dangerous of all options. Count first what it would bring.

### What to record on the tour

**Built** (addons/perf/tour.h, 2026-12-29): all of A, B and C but `gap_low_mb`, with `heap_empty_mb` worked out by the formula below. Names and meanings: [perf-addon.md](../perf-addon.md). `once` is counted by a hook on the call at 0xAC71C4, so it also works without `store`. In the test on the client's own allocator the holes agree with a count by hand, the lock was held at most 24 microseconds, and a heap with 5% mixed survivors in 200 MB could return half of what is free.

Everything can be read without calling the client. `kinds` are three tables of 128 numbers which the client itself keeps, in the version we play, with locked additions (0x8E97A0 take, 0x8E9800 give back; installed by 0x8E9850): bytes now `[0x2154D4C]`, blocks taken ever `[0x2154D48]`, blocks given back ever `[0x2154D44]`. The names are at 0x19BD5A8, 32 bytes each. We read only the sum of the first until now.

**When:** every 30 s as now, and one line more at each change of zone, 15 s and 60 s after it. Today's lines fall anywhere from 1 to 30 s after a change, so peaks are missed and visits cannot be compared.

**A. New columns of `perf.csv`** (each a few reads)

| column | from | decides |
|---|---|---|
| `why` | `time`, `zone`, `zone15`, `zone60` | which lines may be compared |
| `visit` | how many times this zone was entered since the start | what a second visit adds |
| `used_peak_mb`, `heap_peak_mb`, `gap_low_mb` | highest sum of `kinds` and highest `[heap+0x1AC]`, looked at 4 times a second (`where()` runs then anyway); the gap can only be had as often as it is counted now | whether both zones are in memory together: the whole question of the peak |
| `blocks` | sum of `[0x2154D48]` minus sum of `[0x2154D44]` | cost of the headers; a leak of small things |
| `pools_used_mb`, `pools_empty` | places in use times size; pools with free = places (the table is walked already) | whether pools are worth anything (finding 3) |
| `io_mb`, `io_used_mb` | "IOBuffer Pool": list at 0x355FA4C + 8, in each pool `+0` next, `+8` free, `+0xC` size, `+0x10` places; under its lock (0x8B3160) | corrects `heap_used_mb` |
| `single_mb` | `[heap+0x1AC]` minus the sum of the entries' sizes | what returns by itself |
| `top_mb` | `[heap+0xC]` | what the client's own trim could reach |
| `things`, `unused` | the store's tree, number at `[0x2561758]+0x20` (the field behind the head at `+0x1C`; check before use), and `n` in our round | what the store really holds |
| `rounds`, `round_ms` | our round: how often, longest time | cost of the repair |
| `once` | how many rounds followed the last order to tidy at once (0xAC71B0) | proves or refutes the first cause below; today it should say 1 |
| `went`, `went_mb` | what our round let go of since the last line | the same |

**B. Holes, only at `zone`, `zone60` and `/perf`.** Under the heap's lock, from the lists of free blocks: tree bins 16 to 31 at `heap+0x12C` (blocks of 64 KB and more, `+0x10` and `+0x14` children, `+8` the next of the same size), plus top and dv. Copy address and size out, unlock, then ask VirtualQuery. Few blocks, so estimated well under 1 ms under the lock; the time should be written as well.

| column | |
|---|---|
| `hole64_mb`, `hole1m_mb` | MB in free blocks of at least 64 KB and at least 1 MB |
| `hole_back_mb` | MB in areas (one VirtualAlloc each, `AllocationBase`) that lie **wholly** inside a free block. This and nothing else is what splitting could return |
| `hole_n` | how many such stretches: each is one cut in the heap's lists |

**C. A file of its own, `memory.csv`:** at `zone`, `zone60` and `/perf`, one line for each of the 128 kinds that is not 0: time, zone, visit, number, name, bytes, blocks now, blocks taken ever. About 50 lines each time. It names the owner of whatever grows, and shows which kinds take and free much while loading (option e).

**If there is time for a part only:** `why`, `visit`, `used_peak_mb`, `heap_peak_mb`, `once`, `went_mb`, `hole_back_mb` and `memory.csv`. The rest is good to have.

**The tour:** 5060 for a minute, five other zones, 5060 for two minutes, `/perf`. Then restart and the same tour with `/perf config` without `store`. Without the second tour the peak cannot be blamed on anybody. Same settings otherwise, `shaderroom` on from the start in both.

### What the columns mean

| | |
|---|---|
| `heap_mb` | all the client's allocator has from Windows, **with** the single blocks from 256 KB (0x8B4B7E adds, 0x8B6EA9 subtracts them), without pools and without the IO buffers |
| `heap_used_mb` | what was asked for, of all kinds, minus the pools' share. So it contains the IO buffers, which are **not** in `heap_mb`, and lacks the headers |
| `heap_back_mb` | only what the client's own trim would return: entries that are wholly empty, and the top |

- That is why `heap_used_mb` can be larger than `heap_mb` (1,425 of 1,398 at 17:55:22).
- **Right formula:** empty inside = `heap_mb` - (`heap_used_mb` - `io_used_mb`) - 32 bytes x blocks outside the pools. A block above 256 bytes costs about 32 bytes more than asked for (0x8AD7F0: 0x14 in front, alignment, 4 of the allocator).
- "Not in use" and "can be returned" are not the same. At 18:45 the first was about 700 MB, the second 39.

### What a change of zone costs

MB, from the line before the change to the highest within the visit. The time between lines is 30 s, so the real peaks are higher.

| | `store` | heap before | highest | grew | in use before, highest |
|---|---|---|---|---|---|
| 15:12 3030 to 5060 | off | 850 | 827 | 0 | |
| 15:35 5060 to 3030 | off | 822 | 879 | 57 | |
| 15:41 to 5060 | off | 867 | 846 | 0 | |
| 16:03 to 3030 | off | 844 | 868 | 24 | |
| 16:06 to 5060 | off | 868 | 849 | 0 | |
| 16:31 to 3030 | off | 851 | 873 | 22 | |
| 16:57 to 3030 | on | 796 | 987 | 191, of it 127 store | |
| 17:53 to 5060 | on | 1,009 | 1,080 | 71 | 953, 1,054 |
| 17:55 to 3070, new | on | 1,080 | 1,398 | 318 | 1,054, 1,425 |
| 18:02 to 5060 to 3100, new | on | 929 | 1,162 | 233 | 939, 1,191 |
| 18:07 to 3030 | on | 1,162 | 1,401 | 239 | 1,141, 1,381 |
| 18:25 to 5060 | on, but empty | 1,238 | 1,217 | 0 | 757, 731 |
| 19:07 to 3030, fresh start | off | 583 | 688 | 105, first visit | 544, 594 |

- **Nothing in the heap is held for ever (LIKELY).** In use at 5060: 476 to 487 MB after the tour with everything of ours emptied, 456 to 480 after a fresh start. At 3030 about 500 to 545 in all sessions.
- **What a second visit adds** without `store`: 15:12 to 16:46, six changes between two zones: heap +24, pools +49, `areas` 14,559 to 15,742. So it is not nothing, but small. The rest of that is for the review of the other addresses.
- **What a new zone adds** cannot be told: all first visits but one were made with `store` on.
- Not explained: 118 MB less in use at 18:57:48, when all switches went off while `store_mb` said 10.

### Why both zones are in memory together

The client's own way (PROVEN):

1. When the old playfield has been deleted (n3engine.cpp, 0x517866, and 0x518BF3 for all at once) a signal goes out (0x25AF724).
2. Connected to it (0xAC9CF0) is the order to tidy at once, 0xAC71B0. It calls the round 0x94D8B0 up to 8 times, and stops after the first that let go of nothing (0xAC71C9).
3. More than one round is needed. A round takes only what nobody but the store uses (0x94D98C). What such a thing uses itself is free only afterwards, so it goes a round later. And the first round only finishes the walk that is under way (`+0x12C`, 0x94D90A): what it had passed before the change is not looked at again.

With `store` on:

| | | |
|---|---|---|
| a | We let go of the things before the client's own loop, which counts only its own (0x94DC58). It returns 0 and **one round runs instead of up to 8**. The rest waits for the timer, 12.7 to 15.5 s a round, while the new zone loads | mechanism PROVEN, size LIKELY |
| b | Since 18:22 (`slowly`) a round lets go of only an eighth of what does not stay, unless there is hurry. With a gap of 384 or more there is none, unless the change itself had cut the store. The order at once is not told apart, so **it lets go of an eighth, once** | PROVEN in our code; newer than the recordings, so worse than they show |
| c | **`store_mb` counts too little.** What a kept thing uses is not "unused", so it is in no list and no sum, but it is held all the same | PROVEN; how much: see below |

**Repaired** (addons/perf/t_store.h, 2026-12-29): the round is told by its own argument (`[ebp+8]`, 1 for at once), and what we let go of is added to its count (`[esp+0x14]`, 0x94D8CD). At once nothing waits, and of what stays there are 32 MB at most, all of it used by several zones. The first of these rounds counts as one that let go of something, as it may only have ended the walk under way. In play nothing changes: 200 or an eighth a round (443d577). In the test with the client's own 0x94D8B0 and 0xAC71B0, things used three deep all went in 3 or 4 rounds, 1,200 of one zone at once, and an order in the middle of a walk went on after its end. If nothing at all without a user has been collected in the walk under way, the client ends after the first round (0x94DB12, it does not even sort then); with `store` on something nearly always is. (c) stays: a kept thing still holds what it uses, but over a change at most 32 MB of such things are left. Not yet tried in the game; to compare with: four trips on 2026-12-29 with the old `store` left 552, 726, 786, 823 and 831 MB of heap held, 584 and 564 in use at the last two.

**(c) measured and repaired** (2026-12-29). In Agartha, standing still, the memory in use grew 4 to 5 MB a minute with the new `store` too, while `store_mb` stood at 16. When `store` was switched off it fell from 668 to 495 MB within a minute: about 170 MB had been held, ten times what was counted. By owner: files as read (0x12) 114.6 to 4.9 MB, meshes 141.4 to 101.2, animations 21.0 to 12.0, lists of meshes 21.3 to 13.8, the manager itself 83.9 to 75.7. Three causes, PROVEN in the machine code; that people walking by bring them is LIKELY.

| kind | what the client says of its size (method +0x40) | what it holds |
|---|---|---|
| texture (`RDBTexture_t`, 1010004 and others; 0xCA5340) | 240 bytes + what was unpacked in main memory (+0x9C) + 0 | asked for as mere data (+0xC0 is 0, set by 0xCAC1C0) it only keeps the file as read, at +0x90 (0xCABDF6), about 40 KB. Asked for as a texture it makes the picture at once and keeps no file; in use there are only 53 such blocks |
| list of meshes (`RDBModelIDX_t`, 1010030, 1010516; 0xDEA390) | the file as read at +0x90, which it no longer has: 0 | its meshes, materials and their textures, by counted pointers (0xCA6500). They have a user, so they are in no list |
| mesh (`RDBMesh_t`; 0xCA59B0) | its points and triangles once | once in main memory, once in a buffer of the card: with `store` off both were 101 MB |

So the file as read is not a second copy beside something finished: it is all such a texture has, and whoever asked for it as data would find nothing without it. It must go as a whole, and the client lets it go as soon as it was used; only our store kept it. Who asks for textures that way was not looked for (OPEN; clothes put together are a guess).

Built: files as read are not kept; nor is whatever lets go of counted things in its destructor (lists of meshes, effects 1010207, movements 1010200 and 1010511, grass 1010220). What such a thing held stays by itself and is counted. The sizes come from the thing itself: the picture's width, height and format, a mesh twice with 0x820 bytes for each part, for the rest the length of the file (+0x80). They are estimates from the code, not yet compared with the game. **To check in the game:** `store` off for a minute should let `heap_used_mb` and `buffers_mb` fall by about what `store_mb` said.

What speaks for it: at 18:08:50 the memory in use fell by 439 MB while `store_mb` went from 161 to 154. From 18:05 to 18:07, back in 5060 for up to two minutes, 1,141 MB were in use: the zone's 480, 213 of shaders, 140 of store, and 308 more that nobody had counted. The buffers on the card stayed at about 380 instead of 100 to 130 in all that time. That is too long for (a) alone and fits (c).

What speaks against it: at 17:53 the sum is right to a few MB, so (c) is not always large. And 3070 and 3100 were never visited without `store`, so something of the client that holds on to things of these two zones is not excluded. `memory.csv` and the second tour decide that.

**Smallest repair (our code):**

- Add what we let go of to the client's count. It is a number on its stack: `[esp+0x14]` in the round, so `+0x28` from esp at the entry of our `onSort` (0x10 for the four words pushed, 4 for the return address). Then its own loop goes on, 8 rounds at most as ever.
- Know the order at once by its argument (`[ebp+8]` = 1, ebp is still the round's), and let everything go there without `slowly`.
- For (c): at a change of zone keep little, whatever `store_mb` says, and judge the store by `heap_used_mb` instead of its own sum. Counting what hangs below would need each type's own lists; not worth it. (Done otherwise since: who holds others is not kept, see below.)

What can go wrong: a longer pause in the loading screen, as the client has without `store`. A thing that comes back is read again: about a quarter of the returns were lost in the made-up test above. If our count were wrong the loop ends at 8. No list of the client is touched.

### Ways to give empty memory back

| | gives back addresses | danger | verdict |
|---|---|---|---|
| f. lower peak while loading | does not take them in the first place | low: only our own store | **first** |
| a. splitting entries | yes, the most of all: `hole_back_mb` | **high** | only if the count says 200 MB or more after (f) |
| c. pieces kept apart from the start | some | medium | fallback for (a) |
| e. a heap of its own for what lives short | yes, all of it, if nothing in it survives | medium to high | wait for `memory.csv` |
| d. own blocks from 64 KB | some | low | no: slow |
| b. giving back pages, keeping addresses | **none** | medium | no |

**a. Splitting.** An area wholly inside a free block is cut out: the free block becomes two, the entry becomes two with a hole between, the area goes to Windows.

- The two halves need what the allocator puts at the end of an entry (0x8B4F00): a closing mark, and room for the record of the entry, 16 bytes. The record of the new entry must lie in memory that stays.
- Only whole areas can be returned (MEM_RELEASE). An entry consists of many, so their borders have to be asked for with VirtualQuery. The first 100 MB are one area and never go.
- Not touched may be: the top, the block kept ready (`dv`), the first record inside `heap+0x1BC`.
- The free block has to leave its tree and the rests have to go into the right ones: some 150 lines that must do exactly what the client's inlined code does. A mistake shows minutes later, somewhere else.
- A read of freed memory which does no harm today would crash. That holds for (c), (d) and (e) too, but here for the largest amounts.
- It would run only at a change of zone, under the lock.
- If built, then with a check of all lists before and after (as `do_check_malloc_state` does), and nothing is done if the first check fails. Test: `test/findtrim.h` has the client's allocator on made-up blocks; millions of random takes and frees with cuts between, full check after each.

**b. Giving back pages (MEM_DECOMMIT).** Addresses are what is short, and they stay taken: `open_mb` and `gap_mb` do not move by one MB. It saves only real memory. And the allocator would write into such a page the next time it splits the block, and crash. Not worth it.

**c. Keeping pieces apart.** Two tests join a new piece with its neighbour (0x8B52A2 at the end, 0x8B5321 in front). Without them each piece is an entry of its own and the client's trim (`trim`, there already) can return it. From the table in finding 1: 80 to 86% if what stays lies together, 10% if 5% is mixed in. Price: some 100 bytes for each piece, no free block longer than a piece, so more waste and more single areas, and a list of thousands of entries that is walked at each trim. Growing in steps of 1 MB instead would lower that price but return less. It has to be on from the start of the game. Changes the layout for good, but uses only the client's own code: safer than (a), worth less.

**d. Limit for own blocks from 256 to 64 KB** (0x2154B24). Safe, as each block knows how it was made. Three times as slow per block, and these pieces go to the top end, where the large gap is, and would cut it up. That second point is new and speaks against it more than the time does.

**e. A heap of its own.** The kind is known at each take (0x8E97A0 finds the innermost owner of the thread), so files being read (0x12 Resource manager-RDBSource) or textures being unpacked (0x4F Texture Loader) could be sent elsewhere. Frees reach the allocator through one method (vtable 0x19BAEB4, slot 4), so the heap of a block could be told there by its address. But one block that outlives the change of zone keeps its piece, and one free that goes past that method corrupts both heaps. About a hundred places have the count written out inline and then call that method; whether all do was not checked. Only if `memory.csv` shows a kind that takes 100 MB or more while loading and falls to about 0.

**f. Not growing so high.** The three repairs above. And `shaderroom` early: the 213 MB of shaders leave a hole that the next zone fills if they go before it loads. At 18:39 they went after the heap had grown, and `heap_mb` stayed at 1,184. After the start at 18:50, with the switches on from the beginning, it was 530 to 583 instead of 929 (another zone, so only the 213 are certain).

### In this order

| | gain | basis | risk | effort | switch | test outside | measure inside |
|---|---|---|---|---|---|---|---|
| 1. counters A, B, C and the two tours | none, but decides the rest | | very low, reads only; B holds a lock briefly | half a day | always on | `findtrim.h`: `hole_back_mb` against a count by hand | |
| 2. (built) `store` tells its count, lets all go at the order at once, keeps little over a change | 200 to 300 MB of heap that is not taken | 71 to 318 MB growth at a change with `store`, 0 to 105 without; an upper limit, since two of those zones were new | low | small | in `store` | the client's own 0x94D8B0 and 0xAC71B0 on made-up things that use each other, three deep: rounds, and what is left | `once`, `used_peak_mb`, `heap_peak_mb` |
| 3. `shaderroom` before the first change of zone | up to 213 MB of heap | 700 to 487 in use at 18:39 | none new | none, if it is on from the start | `shaderroom` | is tested | `heap_mb` |
| 4. splitting | `hole_back_mb`, up to some hundred MB | OPEN; about 65% of what is free in the made-up test | high | several days | new, off | above | `open_mb`, `gap_mb` before and after a change |
| 5. pieces apart | less than 4 | table in finding 1 | medium | small | new, from the start only | `findtrim.h` | `heap_back_mb` |

After 2 and 3 a tour should end near 700 MB of heap instead of 1,184 (estimate: the largest zone, 3070, needs about 710). If it does, 4 and 5 are not needed.

**Not worth it:** b and d; more trims (3 to 13 MB each); returning pools, before `pools_empty` shows more than 50 MB; a search for a leak in the client, unless `memory.csv` of the tour without `store` shows a kind that does not come back.

### Still open

- How much of the 700 MB could be split off at all.
- What 3070 and 3100 leave behind without `store`.
- Settled since: **the old zone goes first.** On leaving (`StartTeleport`, 0x51EAE0) the old playfield is told to end and counts two more turns of the engine (0x527150 sets 2, 0x5269F2 counts down), then the engine deletes it and gives the signal in the same turn (0x51786D). The new one is made only when the server names it (0x7338B8). PROVEN is the count of two; that the server's word takes longer than two frames is LIKELY.
- Found on the way: with more than 2 GB in the computer and less than 2.5 GB in use (0xA0000000, 0x51ED11 and 0x51EE13) the client skips a much more thorough tidying on leaving: delete the old playfield at once and empty the whole store (0x94D1D0). Only above 2.5 GB does it do that. Not needed if the order to tidy at once works as meant, but it is the client's own way and could be had for 4 bytes each.
- The stores that CollectGarbage empties (0xC45630, 0x989E70, 0x723950, 0x724770, 0x7A4880), sound and Flash were not read. Their kinds are in `memory.csv`: 0x3D and 0x3E sound, 0x75 and 0x76 Scaleform, 0x4E and 0x4F textures.

## Looked at and dropped

- **Handles.** The column climbs to 3,675, but it shows the lowest free number and falls back to about 590 again and again, also after 100 minutes. No leak.
- **Threads:** 90 all the time.
- **Our recordings of samples** as the cause of finding 2: they ran at other times.
- **Working areas for textures and the like** (0xD10DB0): three of 2 MB, made once.
- **Scaleform with a heap of its own:** no, it uses the client's allocator.
- **A larger step** than 64 KB (0x2154B20) for fewer areas: the same number rounds up the single large blocks (0x8B4B1E), so it would cost addresses.
- **Another allocator:** the time is too small, and it would not know which blocks are the old one's.

## Not reached

- Which objects hold on to blocks over a change of zone, if any do. With the count there is no sign of it in the heap (section 7); the client's own table of owners would name them.
- The heaps of PhysX, of the browser (Awesomium) and of the graphics driver, which also take part in `mapped_mb`.
- What the 1,000 MB set aside consist of. One look at the list of areas of the running game would tell; that was not allowed here.
