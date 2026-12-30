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

## Looked at and dropped

- **Handles.** The column climbs to 3,675, but it shows the lowest free number and falls back to about 590 again and again, also after 100 minutes. No leak.
- **Threads:** 90 all the time.
- **Our recordings of samples** as the cause of finding 2: they ran at other times.
- **Working areas for textures and the like** (0xD10DB0): three of 2 MB, made once.
- **Scaleform with a heap of its own:** no, it uses the client's allocator.
- **A larger step** than 64 KB (0x2154B20) for fewer areas: the same number rounds up the single large blocks (0x8B4B1E), so it would cost addresses.
- **Another allocator:** the time is too small, and it would not know which blocks are the old one's.

## Not reached

- Which objects hold on to blocks over a change of zone, if any do. Without the count of finding 1 there is no telling whether to look.
- The heaps of PhysX, of the browser (Awesomium) and of the graphics driver, which also take part in `mapped_mb`.
- What the 1,000 MB set aside consist of. One look at the list of areas of the running game would tell; that was not allowed here.
