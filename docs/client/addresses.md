# The 4 GB of addresses: who holds what

Study of 2026-12-29, nothing changed and nothing tried in the game. Basis: one snapshot of the running game's list of areas (`/proc/<pid>/smaps`, zone 3030, 45 minutes after the start, `perf.csv` the same as at 19:16 give or take 2 MB), the client's machine code (base 0x400000), the source of the Wine and DXVK in use (Proton Experimental 11.0-20261221, DXVK 104cf5c7), and the machine code of the installed Wine where it matters. One snapshot, one computer. [memory.md](memory.md) is about the client's heap and is not repeated here.

## In short

| | what | MB | | repair |
|---|---|---|---|---|
| 1 | Reading symbols for crash reports: at its first allocation the client has Windows' debugging library read every DLL and keep them all | about 100 | PROVEN, held in the game | cannot be let go of: a report on any thread needs them |
| 2 | Wine gives each thread a third stack that nothing in a 32-bit game runs on | 88 of 94 | PROVEN, touched 4 KB each | give back the lower part |
| 3 | The sound has a heap of 100 MB from the start, about 64 of it never used | 36 to 52 | size PROVEN, which area it is LIKELY | built: `soundroom` |
| 4 | The stacks of the job workers are 2 MB, used up to 132 KB | 23 | PROVEN | built: `jobstacks` |
| 5 | Threads of the graphics driver and of Steam: 8 MB of stack each | about 56 | LIKELY | a launch option, not a switch |
| 6 | Every text of the game is in memory twice, the second time cut into pieces for display (section 8) | about 68 | PROVEN | built: `texts` |
| 7 | 2,560 shaders `shaderroom` should give back and does not (section 10) | 25.6 | PROVEN, not built | a small correction in `shipped` |
| 8 | Half-empty pools for small blocks (section 9) | about 40, a guess | the cause PROVEN | first look with `/perf heaps`, then smaller numbers in one table |

1 to 4 together about 250 MB; two hours without `store` cost 293 of `open_mb` (memory.md).

## Is our measuring right?

- **`mapped_mb` is right**, for what it counts: what Windows programs hold and have committed.
- **`open_mb` is about 106 MB too low.** Above 0x68000000 it counts only free pieces of 16 MB, measured from the start of each hole. Really free were 1,029 MB. The missing 106: 27 are the ends of the three large holes, 79 are 261 holes under 16 MB. The client's heap can use nearly all of them (it grows by 64 KB), the driver those of 1 MB and more.
- **`gap_mb` is right to 16 MB:** 592, in truth 611 at 0x80000000. The second hole is 164 MB at 0x68000000.
- **Two kinds of free.** Up to 0x68000000 Wine keeps all addresses for Windows programs (its `preloader.c`); the driver, Steam and Linux's malloc cannot have them. 155 MB of the free ones are there or at 0x7F000000. So the driver sees 874 at most.
- **About 811 MB are not counted at all:** what belongs to Linux (driver, Steam, malloc). Wine reports it as reserved.
- **Correction to memory.md, section 6:** the stacks *are* in `mapped_mb`. Wine makes them committed (`virtual_alloc_thread_stack`), and there are 308 MB, not 267.

## The table

"Measured": counted in the list of areas or by `perf`. "Code": size read in the code. "Rest": what is left over.

| part | MB | |
|---|---|---|
| **Committed by Windows programs** | **2,175** | measured |
| client's heap, with the store (328 by its own count) | 850 | measured, 842 in use |
| pools for small blocks | 255 | measured, how full not known |
| heap of the sound | 100 | code; about 36 touched |
| stacks, three for each of 94 or 95 threads | 308 | measured, about 13 touched |
| symbols: 58 of files, 17 of lists | 75 | measured |
| the client's EXE | 54 | measured |
| DLLs in their places (33 of it Awesomium) | 136 | measured |
| tables of languages, a theme | 14 | measured |
| everything else: heaps of DXVK and of Windows' own DLLs, PhysX, browser, our addons | 383 | rest |
| **Reserved only** | **81** | rest, of that 27 for the symbols and 31 in one piece that looks like the browser's JavaScript (guess, by its shape) |
| **Linux' side** | **811** | rest, parts measured |
| libraries of the graphics driver (150 of it the shader compiler) | 197 | measured |
| memory shared with the graphics card | 166 | measured: 67 on the card, 99 in main memory |
| `steamclient.so` | 54 | measured |
| other libraries, 49; shared with Steam and others, 26; Linux' first heap, 22 | 97 | measured |
| stacks of threads that are not Windows' | about 70 | measured, nothing touched |
| malloc's areas of 1 MB, 98 of them | 105 | measured, 91 used |
| other pieces of malloc and of libraries | 122 | rest |
| **Free** | **1,029** | measured |
| counted by us | 923 | |
| ends of large holes, 27; holes under 16 MB, 79 | 106 | |
| **Together** | **4,096** | |

Which piece belongs to Windows and which to Linux cannot be seen for every area above 2 GB. The sums are fixed by `mapped_mb`; an error would only move MB between the two "rest" lines.

## 1. Symbols for crash reports, about 100 MB. PROVEN

The start of the client's allocator (0x8AF490) calls 0x468990:

```
468a0c  loads dbghelp.dll, looks up ten functions
468b39  push 0x212 / call SymSetOptions
468b49  push 1                       invade the process: read every DLL now
468b76  call [0x1F3D7E4]             SymInitialize
468b80  mov [0x25614F4],1            done
```

Wine's `dbghelp` maps the whole file of each DLL and makes a heap for it, reserved at 1 MB for the larger ones, and keeps both until `SymCleanup`. In the list of areas they lie between 0x068D0000 and 0x0E690000, in the order of loading, each file followed by its heap: 58 MB of files (shell32 10, d3d11 7.5, dxgi 5.3, lsteamclient 4.5, kernelbase 3.4 ...), 17 of lists, 27 reserved. The proof that they are never let go: there is still the file of a version of our Perf addon that was replaced long ago, and four other of our DLLs.

It is used only by the text of the call stack (0x468CC0) and the dump (0x468F50). **Both call 0x468990 first**, which does everything again if [0x25614F4] is 0.

**The lock does not help.** CORRECTED 2026-12-29: the client's lock (0x468C80, kept at [0x270CBE8]) is held only while the symbols are read. Both users work in the library without it, and it allows one thread at a time. So a clean-up under this lock alone can still pull the memory away from a thread that writes a call stack.

**Built as the switch `symbols`, and TAKEN OUT again on 2026-12-30.** It let go of the names once, some seconds after the start. That was wrong: a report is no rare thing and does not only come with a crash. The client writes one at the first change of character of each session, on its drawing thread, with the drawing lock held, and then has to read all names again there. Five of five first changes with the switch on stood still for good, five of five without it went well: [loading.md](loading.md), "The freeze at changing characters". The 100 MB stay taken. They would have come back at the first report in any case.

**Tried to refute:** needed while playing? No other place reads the ten addresses. (This was the mistake: it asked only who reads the addresses, not how often a report is written.) Does it only happen in a crash? No, the allocator's start calls it without a condition, and the game had not crashed. Does the memory lie elsewhere? The range was counted without the 7 stacks and four other blocks in it.

**What could go wrong:** a crash report must read the symbols again, needs about 100 MB for that, and takes longer; if the crash was for want of addresses, it may have no names of functions. Another program in the process that uses the library under the same handle (none known) would have to start it again. **On Windows** the library maps less, so the gain is not known there.

**Not possible to leave out from the start?** Our DLLs are in the list, so in this start they were loaded before. That is a race and need not be so each time; the clean-up afterwards is safer and enough.

## 2. The third stack of each thread, 88 MB. PROVEN

In Wine a thread of a 32-bit game gets (`init_thread_stack`):

| | asked for | gets | touched |
|---|---|---|---|
| for Wine's own side | 1 MB | 1 MB | 28 to 84 KB |
| for 64-bit code | 256 KB | **1 MB** | **4 KB, in all 85 that could be counted alone** |
| the program's own | what it asks | at least 1 MB | 64 to 140 KB |

`virtual_alloc_thread_stack` raises everything to 1 MB ("Xlib needs a large stack"). In the list of areas: 95 of the first kind, each followed by the others. The second is for 64-bit code of a 32-bit program, which this Wine does not have in the process at all; only a record at its upper end is used.

- **`WINE_KERNEL_STACK_SIZE` does not help.** Proton has this setting for the first kind, but the same function raises it to 1 MB again. Checked in the installed file (`cmp` with 0x100000, `cmovb`). Do not try it.
- **Repair:** give back all but the upper 64 KB of the second. Its address is in the thread's 64-bit block (`DeallocationStack`), next to the 32-bit one. `NtFreeVirtualMemory` with a size, as Wine allows that at the start of a piece (`free_pages`), while `VirtualFree` refuses it. Then write the new start into `DeallocationStack`, or the 64 KB stay when the thread ends.
- **Who does it:** each new thread for itself when it tells our DLL that it has begun (`DLL_THREAD_ATTACH`), so there is no race with its end. For those already there once, only for threads that live as long as the game.
- **What could go wrong:** it is Wine's own memory, and another version may lay it out differently. So only if everything is as expected: running under Wine, 1 MB, second page a guard, everything below the last page still zero (reading them does not cost memory). Otherwise leave it alone. Valve may use this stack one day: then the check for zero says no.

**Built as `stacks` (START, `addons/perf/t_stacks.h`, `test/stacks.sh`), as designed here; not tried in the game yet.** For one thread, from inside this thread:

1. Running under Wine (`wine_get_version` in ntdll), and as a 32-bit program of the old kind (the thread has a 64-bit block: `WowTebOffset` in the 32-bit one is not 0). Otherwise nothing.
2. In the 64-bit block: `DeallocationStack` D, below 4 GB and a multiple of 64 KB. `StackBase` is not the end of the piece here, but the record of step 4, just below it; the end is B = D + 1 MB. And neither the piece of our own `esp` nor `DeallocationStack` of the 32-bit block.
3. `VirtualQuery(D)`: `AllocationBase` is D, and all pages belong to it up to exactly B. The first is without access, the second guarded, the rest committed.
4. The record at the top is there: `TlsSlots[1]` of the 64-bit block points into the last 4 KB, `Machine` is 0x14C. Every page below the last one is zero, without the first two, which are not read.
5. `DeallocationStack` = D + 960 KB, `StackLimit` = the same; then `NtFreeVirtualMemory(D, 960 KB, MEM_RELEASE)`, and both back if it says no. (First planned the other way round: a thread ended by somebody else in between would have left the old start, and Wine would later have freed what begins there.) In between nothing may fail or call out: this thread cannot end meanwhile, as it is the one running.
6. The end of the thread: Wine frees `DeallocationStack` with size 0, which must be the exact start of the piece (`STATUS_FREE_VM_NOT_AT_BASE` otherwise). After 5 the piece begins there (`free_pages`, "shrink from the start"). If only 5's second half were left out, 64 KB would stay for each thread that ends.

The guard page goes with the lower part, so this stack can no longer grow. It never does: nothing runs on it.

**Who calls it:** the Perf DLL in `DLL_THREAD_ATTACH` (our loader switches these calls off for itself, `DisableThreadLibraryCalls`; Perf must not). That runs under the lock of the loader: no log, no waiting, about ten system calls. For threads that are there already: not from outside. Another thread could end between check and release, and its stack be somebody else's by then. An APC (`QueueUserAPC`) runs only if the thread waits alertably. So loaded early, as a START switch, it gets nearly all; count those it missed.

**Tests before it goes into the game** (a small 32-bit program under the installed Proton):

| what | expected |
|---|---|
| 100 threads begin, wait and end, ten rounds | addresses after each round as before the first, to 64 KB |
| the same with half of them ended by `TerminateThread` and by `ExitThread` | the same |
| exceptions caught in such a thread, also a stack that overflows on purpose with a handler | caught as without |
| `GetThreadContext`, `SetThreadContext`, `SuspendThread` from another thread, also with SSE and AVX state | the same answers: this is what the record at the top is for |
| `CreateRemoteThread`, `RtlCreateUserThread`, thread pool, fibers | begin and end |
| something written into the lower part first | left alone, and counted |
| 1 MB replaced by 256 KB (another Wine) | left alone |
| native Windows | left alone, no error |
| the game: `mapped_mb` at the login with and without | 1 MB less for each thread |

**When to give up:** a different Wine or Proton build fails 2 to 4 by itself if it looks different; one that looks the same but uses this stack later would not. So the build is compared as well: FNV-1a (64 bit) over the executable part of the 32-bit `ntdll.so`, found in memory through `__wine_syscall_dispatcher`; the same sum comes out of the file. And Proton has a second way to run 32-bit programs, `WINEARCH=wow64`, with the same `ntdll.dll` but without the 32-bit `ntdll.so`; there this stack is in real use. It is told by `__wine_syscall_dispatcher` and `Wow64Transition` leading to the same place. The way, the list and the shape of each stack all have to be right; in that way each of the three refuses alone (tested). `test/stacks.sh` prints the line for a new one.

- The first and third kind could be shortened in the same way, about 0.5 MB each. **Not recommended:** the driver may compile shaders on the first, and how deep that goes is not known.

## 3. The heap of the sound, 36 to 52 MB

```
97d790  fmul [0x1A7ED18]          0.025 x the computer's memory
97d7a6  cmp eax,0x1400000         at least 20 MB
97d7b4  mov ecx,0x6400000         at most 100 MB
97d7db  call 0x9A30C0             9a2eaf VirtualAlloc(0, size, 0x103000, ...): committed, from the top
```

So 100 MB on every computer with 4 GB or more. From it the client makes a heap of its own, with the same allocator as its large one, and hands it to FMOD (0x9A3199).

- **Which area:** one piece of 174 MB at 0xC4410000 holds 64 MB that were never touched, and no other area of the client has nearly as much. LIKELY, not proven: areas side by side appear as one.
- **How much is needed:** about 36 MB after 45 minutes. The limit for loaded sounds is 90% of the size ([+0x194], looked at in 0x989940), so it may become more in a long session. Above it, sounds nobody plays are let go, the rest stay.
- **A setting overrides the limit, not the size.** SETTLED 2026-12-29: the constructor offers the limit as the setting `AudioCacheSize` (0x97D4B9, value at 0x97D805) and has 0x988F60 called when it changes (0x97DB34): 10 to 200 MB. The settings saved on this computer hold 90, the client's own number for 100.
- **If it is too small** it grows: 0x8B6B80 goes to 0x8B5170, which takes more from Windows. So too small a number costs no sound. Tested with the client's code: a heap of 64 MB took 150 and held 151.

**Repair, built as `soundroom` (`addons/perf/t_soundroom.h`):** the two numbers 0x6400000 at 0x97D7B5 and 0x97D7BA become 0x4000000 (64 MB, saves 36, limit 57), and the upper end of the setting, 0xC800000 at 0x988F89 and 0x988F90, becomes 57 MB, or the saved 90 would let the heap grow back. **Risk:** more sounds are let go and read again. It must be there before the sound starts, so it is a switch of the kind START; the log of one start has our addon at 0 s and the client's "Audio" about 3 s later. [0x1B98E68] is the size it was really made with, so `tell` knows.

It is a good place to save: at the upper end, where the driver gets its memory.

## 4. Threads

94 of Windows' kind. By name: 23 workers and 3 masters of the client's job system, 14 of DXVK (8 for shaders, 6 others), 7 "Main Thread", sound, network, browser, Steam and about 40 without a name of their own, among them ours. 6 or 7 more are the driver's and Steam's.

- **Workers: 4 MB each, 92 together.** The client asks for 2 MB of stack: `push 0x200000` at 0x465B42, 0x465D9F and 0xE4729B, whichever comes first. Used by the 18 that could be counted alone: 64 to 132 KB.
  **Repair, built as `jobstacks` (`addons/perf/t_jobstacks.h`):** 0x200000 to 0x100000 at all three places, 23 MB. Less has no effect under Wine. The size in effect is at +0x10 of TBB's market ([0x2560B18]).
  **Is 1 MB enough?** LIKELY, checked 2026-12-29:
  - Jobs are handed over at 10 places through 0x465510, at one through 0x468330 (a loop in pieces, 0x961B20), at three through 0x466A40 and 0x466AF0, and by the network (0x8CB5A0). Followed from each through all direct calls: 34 KB at most (0xDBE6B0, making shaders), with a failed assert about 120 (its window has a buffer of 48 KB, 0x45E870). The functions with the largest arrays of the client (0x98B770 with 153 KB, 0xD73830 with 128) are not among them.
  - Functions that call themselves: walks that take down a tree, a sort with a depth limit, and 0xDBD3A0, which tries again after it has made room on the graphics card, about 0.8 KB each time.
  - TBB takes no more jobs on top of others when half of the stack is used (0xE4A3D2 and 0xE4A50C), so 512 KB are left for the last one. For the threads that are not workers nothing changes: they use 512 KB from a size of 1 MB on.
  - 0 to 64 KB of what was seen in use is a gap that TBB leaves at the top of each worker's stack on purpose (0xE4E499).
  - Not followed: about 1,000 calls through tables. So the switch says how deep the workers really went.
- **Fewer workers:** each one less saves 4 MB (2 after 2 and the smaller stack). 7 instead of 23 would be 64 MB now and about 33 then. The number is [0x2560B10], see memory.md. How often more than 7 have work at once is not known: count before building.
- **All other threads of the client** ask for 0, so the EXE's 1 MB, which is the least Wine gives (17 other callers of `_beginthreadex`, 2 of `CreateThread` besides it).
- **DXVK's shader threads:** 8 on 32-bit, `dxvk.numCompilerThreads` in `dxvk.conf` changes it. 4 saves 12 MB and makes compiling slower, which is just what we do not want.
- **Ours:** each thread of our addons costs 3 MB, also one that only waits. Those that look at something once a second could share one: some 10 to 20 MB, estimated.
- **Not Windows' threads:** 8 pieces of 8 MB and more, not one page touched. 8 MB is Linux' usual limit (`ulimit -s`). With `ulimit -S -s 1024` before the start they would get 1 MB: about 56 MB, all where the driver needs them. That is set before the game starts, so it would be a launch option, not a switch: `sh -c 'ulimit -S -s 1024; exec "$@"' _ %command%`. LIKELY, not tried. **Risk:** a thread of the driver that needs more crashes the game; try 2048 first (48 MB).

## 5. The rest, and what is not worth it

- **Pools, 255 MB.** `perf` works out how much of them is in use (`pools` in t_trim.h) but does not write it. An estimate: a new pool is made only when all of its size are full, so at the highest moment at most the newest pool of each size was partly empty, 107 MB together, probably about half. 230 of the 255 are there before anything is loaded. Places cost 12 bytes more than their size. **First write the column**, then decide.
- **Textures and buffers twice?** DXVK shares only 166 MB with the card, in pieces of at most 16 MB on 32-bit (`determineMaxChunkSize`), and lets go of empty ones. The 216 MB of textures and 135 of buffers are on the card. Whether the client keeps the files of finished textures in its heap was not followed: OPEN.
- **Libraries of the driver, 197 MB:** needed. The compiler (150) is loaded for the first new shader; it cannot be taken out while running.
- **`steamclient.so`, 54 MB:** Steam's, needed for the login.
- **The browser (Awesomium):** 33 MB of program, probably 31 reserved, some threads. It is loaded with the EXE. Without it the shop and the windows with web pages do not work. Not worth it.
- **Our addons:** programs about 4 MB, `scratch` 8, threads see above.
- **A second copy of DLLs:** none besides 1.

## 6. Scraps

261 holes under 16 MB above 0x68000000, 79 MB. They lie mostly between 0xA6000000 and 0xC4000000, where three things alternate: single blocks of the client from 256 KB (from the top, 0x8B4B2D), malloc's areas of 1 MB, which must begin at a full MB, and the driver's pieces. Between a block of 440 KB and the next full MB something always stays.

**Placed elsewhere?** Without MEM_TOP_DOWN (0x103000 to 0x3000 at 0x8B4B2E) the client's single blocks would go to the lowest free place, as its heap does, and leave the upper end to the driver. That does not free addresses, it would only sort them, and as long as nothing is free below, they would come out of the gap from its other end. **After 1 and 2** there would be 190 MB free below: then it may be worth a try, gain at most part of the 79 MB. Not before.

What 1 and 2 free lies below 2 GB. That is good: the client takes the lowest free place, so its next 190 MB no longer come out of the gap.

## 7. Four trips from Agartha: where the addresses go

Session of 2026-12-29 from 19:51, zones 3040, 3030, 3090, 3120, back in 5060 after each. From `perf.csv`; "else" is `mapped_mb` minus heap, pools, stacks and the fixed 379 (EXE, DLLs, symbols, sound, tables).

| back in Agartha | `open_mb` | `mapped_mb` | heap | pools | else | `mapped` + `open` |
|---|---|---|---|---|---|---|
| start 19:53 | 1,398 | 1,725 | 552 | 232 | 280 | 3,123 |
| trip 1, 19:55 | 1,001 | 1,980 | 726 | 252 | 338 | 2,981 |
| trip 2, 19:57 | 960 | 2,071 | 786 | 258 | 366 | 3,031 |
| trip 3, 20:00 | 756 | 2,187 | 823 | 281 | 422 | 2,943 |
| trip 4, 20:02 | 740 | 2,196 | 815 | 282 | 438 | 2,936 |
| **all four** | **-658** | **+471** | **+263** | **+50** | **+158** | **-187** |

So 263 are the heap, 50 the pools, 158 something else of Windows' side, and 187 are not in `mapped_mb`.

**The 187: mostly holes, not memory. LIKELY.** Two lists of areas, of two sessions, compared like with like (measured from outside, read only):

| MB | 19:35, 44 min after the start | 20:02, 11 min and four trips |
|---|---|---|
| `open_mb` | 923 | 740 |
| all of Linux' and Windows' areas together | 3,222 | 3,204 |
| free above 0x68000000 | 874 | 892 |
| ... of that in pieces `open_mb` counts (16 MB) | 784 | 704 |
| ... in holes under 16 MB | 79 in 260 | 153 in 269 |
| ... in holes from 1 to 16 MB | 45 | 105 |
| largest hole | 611 | 493 |
| free below 0x68000000 (worked out from `open_mb`) | about 140 | about 36 |
| **shared with the graphics card** | **166** | **202** |
| programs of the driver | 197 | 197 |
| malloc's areas | 91 | 97 |

- `open_mb` says 183 less, really about 85 less are free. The rest lies in more holes between 0x9FB00000 and 0xAE9D0000, where blocks of the client, malloc and chunks of the driver alternate. The client's heap can use them all, the driver those of 1 MB and more.
- **The 416 MB seen at 20:02 are not all memory shared with the card.** The name `nvidia` also matches the driver's own programs, 197 MB. Counted as before it is 202, 36 more than at 19:35: two more pieces of 16 MB and some small ones.
- **The region below 0x68000000 is full.** Only Windows' side can use it, and it takes the lowest free place first. From now on each MB of heap comes out of the large hole. So what `stacks` frees there counts in full.

**DXVK does not keep what nobody uses. PROVEN in the source** of the version installed (3.2.1, commit 104cf5c, `dxvk_memory.cpp`):

- Memory of the card itself is not mapped and costs no addresses. Only what the program writes to is mapped.
- On 32-bit those chunks are 4 to 16 MB (`determineMaxChunkSize`: 256 / 16), and for memory on the card that the program can write to up to 64 MB. The latter is one group of 67 MB here, the same in both lists.
- Uploads of textures: 12 MB at a time, 48 on the way at most (`d3d11_initializer.h`), in chunks of 16 MB from the start. That is the loading of a zone.
- An empty chunk goes after 20 seconds without use, one for each kind and time, so four take over a minute; up to 64 MB may be empty until then (`freeEmptyChunksInPool`). A chunk in which a single small thing lives stays: DXVK can move things only in memory that is not mapped.
- It would fit that `mapped` + `open` was 142 lower a minute after trip 1, and 50 of that were back after trip 2. LIKELY, not followed.

**Can it be lower?**

| | gain | |
|---|---|---|
| `dxvk.conf`: size of the chunks | - | there is no such option |
| `dxvk.maxMemoryBudget` | none | limits the memory of the card, whose addresses are not used; would make textures move out and in |
| `d3d11.cachedDynamicResources` | none | moves buffers from the card to main memory; they stay mapped, and the drawing gets slower |
| `dxvk.numCompilerThreads = 4` | 12 | section 4, more hitches. No |
| a trim after a change of zone (`IDXGIDevice3::Trim`) | - | does nothing in DXVK ("Stub"), and it cleans up by itself |
| a DXVK of our own with chunks of 4 MB | at most some 30 | to be rebuilt with each Proton. No |

So nothing to do at DXVK or the driver. What is left is on our side:

1. **The heap, +263.** At the end it holds 815 and uses 493: 322 MB lie free inside it, and its own clean-up could return 28. That is the largest single item, see [memory.md](memory.md).
2. **"Else", +158. Not known what it is: OPEN.** In four sessions followed from the start it was 263 to 297 at first and 428 to 496 at the end. In a fifth, longer one it rose more slowly, 361 to 448 in 97 minutes with six changes of zone. That looks more like filling up than like a steady leak, but no session was long enough to be sure. Candidates: the heaps of Windows' DLLs (DXVK keeps its shaders and objects there), PhysX, the browser, a sound heap that grows. **Next step:** a command `/perf heaps` that goes once through `GetProcessHeaps` with `HeapWalk` and writes size and use of each, at the start and after each trip. It holds the heaps up for a moment, so by command only.
3. **Holes, about 100.** Count them: a column with the free addresses to 64 KB beside `open_mb`, and one with the largest hole. Otherwise a session looks worse than it is. After `stacks`: the client's single blocks to the lower end (section 6).
4. **Pools, +50**, never returned. First the column with their use (section 5).

Not measured: a list of areas after each trip of the same session. With one at the start and one after each trip the 187 could be divided exactly.

## 8. The texts: 131 MB for 13 MB. PROVEN

`memory.csv` of the tour, the same in every line: "LDB-Load buffer" 72.4 million bytes in 3,260 blocks, "LDB-Init inplace" 62.0 million in 1,032,963 blocks.

- **Only one language is loaded**, the one that is set. The object is at [0x2561588], its language at +0x54. 0x56A980 loads *every* category of that language at once (0x5672C0 for each: one record of type 1030002, "TDC2", read by 0x5678C0). It is called when the language is set (0x56A720), or at the first text asked for.
- **English:** 177 categories, 395,025 texts, 13.4 MB (French 16.9, German 16.4). The largest: descriptions of items 1.68 MB (50201), stock phrases 1.52 (50000), changing descriptions of items 1.42 (50202), names of items 1.17 (50200).
- **"Load buffer"** is these 13.4 MB and, for each text, a node of 148 bytes in a tree (0x56CBE0, chunks of 128): 55.7 MB. Counted from the files this way: 72.5 million bytes in 3,264 blocks, against 72.4 and 3,260.
- **"Init inplace" is the second copy.** While loading, 0x567F4F calls 0x5609A0 for each text. That cuts it into pieces for display (text, colour, link ...), 60 bytes each and a copy of the words. Nearly all of these texts are never shown in a session.
- **Neither buffer can be released after loading:** the nodes point into the first, and the display reads the second.

**Repair, built as `texts` (`addons/perf/t_texts.h`, START, off by default):**

1. The call at 0x567F4F marks the text instead of cutting it, in two bytes of its entry the client leaves unused (+0x7A). A text that is replaced later, or whose entry does not hold the same three values the cutter gets, is cut at once as before.
2. All 15 places that want a text go through 0x568980. At its end, 0x568EAF, it calls 0x56B1C0, which makes texts ready that were encrypted: the client does "only when wanted" there already. Right after that a marked text is cut, by the client's cutter 0x5609A0.
3. The mark is taken away last. Whoever sees none takes no lock.

**Is our addon there before the texts? PROVEN for the start of 2026-12-29, 20:49, and by the order in the code.** Start of the program 0x41F120: it opens the game's files (0x41F8A5; the client's log says "RDB files in use" at :40 and "Unused space" at :41), then loads the texts (0x420010), then the tables (0x4200A4, "Reloading all" at :43). Our START switches were on at :39.88. So at least 1.1 s, at most about 4. It is no guarantee, as our core has a thread of its own. Too late is harmless: then nothing is changed and the log says so. Nothing is needed in the loader or the core.

**One lock is enough.** It is held for one text at a time, 0.002 ms on average, and only the first time somebody asks for it. Which threads ask in the game cannot be read from the code; `/perf` counts them.

**It must stay until the game ends:** texts that wait need the second place. So its code lies in a piece of memory of its own, 64 KB of addresses, not in our DLL. Perf can be switched off, replaced or loaded anew; the next copy finds it.

**Tested outside the game** (test/findtexts.h) with the client's own functions and all 395,025 English texts of the installed game, 20,000 lines of made-up nonsense and texts of 1 MB:

| | without | with |
|---|---|---|
| blocks | 1,039,161 | 3,086 |
| MB asked for | 111.4 | 55.8 |
| MB with what the blocks cost besides | 123.7 | 55.9 |
| memory taken, times | 2,253,411 | 3,086 |
| loading them | 0.41 s | 0.07 s |

The left column fits the recording from the game (1,032,963 blocks of the second copy, taken 2,262,364 times). Eight threads asking for all of them at once, two and two in the same order, got the same as without, to the byte.

**The first look** (the computer was busy, the test had the lowest priority): 0.002 ms on average, 0.095 for the longest text of the game (1,945 letters). A window with 1,000 ordinary new texts in one frame: 1.7 ms. The worst that can be made up from the game's files, the 1,000 longest in one frame: 20 to 31 ms, once; no window shows that.

**Risk:** a text could be missing if some place read the entries past 0x568980; none was found. One way past it exists, for a tool of the makers that sends texts from a server ([+0x14C] of the object); it needs that server. Only the English texts were tried.

**A second step** would be loading rare categories only when wanted, at most the other 56 MB. The first look at an item would then read some 46,000 texts at once, a hitch. Not recommended.

## 9. The pools again

From the tour: 228 MB held at the start, 245 to 250 later, 274 to 280 at the end; 118 to 150 in use.

- **Returning empty pools brings nothing.** `pools_empty` was 0 or 1 nearly always, 5 at most. So the danger with the sorted table (memory.md, finding 3) need not be solved.
- **Where the rest is:**
  - Every place costs 12 bytes more than its size: 4 for the mark and 8 behind all places, where the client notes who took the block (written at 0x8B2380 and 0x8B238A, read at 0x8B2CC0 when it is given back). With about 2.95 million blocks that is some 34 MB. **It looks like a mistake in 0x8B1E70 and is not:** the places are laid out without the 8 bytes. Taking them out of the sum would make the client write behind its pool.
  - Pools that are not full. 80 MB are free right after the start: the last pool of each of the 64 sizes. The largest have 65,536 places (156 bytes: 10.6 MB).
- **Which sizes are empty** no recording says yet. `/perf heaps` writes it, a line for each size.
- **Repair, if that confirms it:** smaller numbers in the table 0x191AE8C, a quarter for instance. It is read only when a pool is made (0x8AF88E), so it is data and works for all pools made later. Guess: 40 MB. More pools (some 165 now, then about 500) make the search in each free one or two steps longer. As a switch of the kind START.
- Section 8 comes first: it takes a million blocks out of the pools, and the numbers change with it.

## 10. "Cheetah-Shaders", 52 to 58 MB

- **The records are only about 11 MB:** 188 bytes for each of 40,183 shaders (0xE20720, 0xE1EA50, 0xE1F630) are 7.2, the rest are tables. The other 40 to 46 MB are code.
- **25.6 MB of it is a gap in our `shaderroom`.** All 2,560 pixel shaders of ColorControl are never given back. `hashOf` in `addons/perf/t_shipped.h` refuses names of included files with a `/`, and `colorcontrol.psh` includes `PostProcess/PPF_Common.fxh`. So it cannot tell that they fit, and leaves them alone, which is the safe side. The log agrees: 36,603 shaders, 33,931 given back, 57 left alone on purpose; 190.5 of 216 MB. With the folder allowed the sum over the source is 0xF42EB82, as in the client's file.
  **Repair:** allow `/` inside a name, still not `\`, `:`, `..` or a `/` in front. **Risk:** as for the other 33,931: when one is needed it comes from the file. Seven more files of effects (hdr, lut, dof, camera blur ...) include the same way.
- 13.8 MB are 2,283 shaders made on this computer. They stay because the client saves them. Those not used could come back from our own store, at most some 10 MB; not now.

## 11. `/perf heaps`: what Windows' side holds

Section 7 leaves 158 MB that grew in "else", and section "The table" 383 as a rest. Built (`addons/perf/heaps.h`), it only reads. It writes `heaps.csv`:

| `what` | |
|---|---|
| `client` | the client's allocator, its single blocks, pools, buffers for files |
| `pool` | a line for each size of the pools: how many, places in use and free, empty ones. These are parts of `client`, do not add them |
| `heap` | each heap of Windows, with the module that holds its address: so the heap of DXVK, of a browser, of one of our addons can be told apart |
| `stacks`, `files`, `reserved` | the own stack of each thread (the two that Wine adds, section 2, turn up as `unknown` with 1024 KB), programs and mapped files, not in use |
| `unknown` | everything else, by size and kind, with a module that holds its address, if one does. Not proof, a hint |
| `largest` | the 25 largest of these, with their first 16 bytes. Parts of `unknown` |

`client`, `heap`, `stacks`, `files` and `unknown` together are `mapped_mb`.

- **How to use it:** right after the login, and again at the same place after the trips. What grew is the difference.
- **Only for developers, and off:** it answers with one sentence unless `Heaps=1` stands under `[Settings]` in `addon.ini` of Perf. No card, setting or list of commands offers it. At 2 MB `heaps.csv` becomes `heaps.old.csv`. **The risk:** the game stands for moments, and what is left of the dangers is below. Not in the middle of a fight.
- **What it costs:** outside the game 160 to 400 ms on our own thread while the computer was busy. While a heap is locked, whoever wants memory of it or of the heap of the process waits, about 25 ms at most, then we let go and say so. After each heap there is a rest of 2 ms without any lock: without it nobody who waited got a turn before the last heap (78 ms instead of 4.1 with 20 heaps, tried apart from the game). The answer in the chat says the longest that another thread can have stood, over several heaps if somebody still held or wanted the heap of the process after the rest, so rather too much than too little. Not measured in the game.
- **What it cannot see:** Linux' side; under Wine the number of small blocks in a heap (it shows them in bundles). On real Windows also what is inside the heaps other than the one of the process: `not looked into`.
- **A heap that is taken away meanwhile** (`HeapDestroy` by another thread, between the list and our lock) made `/perf heaps` read memory that was gone, or wait for ever for a lock in it: a crash or a frozen game, rare but real, seen once in the test under load and at will with a pause put in between. Now we also hold the lock of the process's own heap. Wine's `HeapDestroy` needs it to take a heap out of the list, before it gives any memory back, so a heap that is still listed cannot go while we are in it. While we hold it, others also wait for the heap of the process. One small gap is left: just before that step `HeapDestroy` may already give back emptied parts of a heap without its lock. That was never seen, also not with four threads that fill and end heaps all the time
- **Two that wait for each other:** we held the heap of the process and waited for another heap; whoever holds that one and wants memory of the first would have stood for ever, and we too. `HeapLock` has no limit of time. Under Wine the lock is a CRITICAL_SECTION inside the heap; `lockAt` finds its place in the heap of the process while we hold it once and twice, and then we only try it. If it is taken we let go of everything, wait 1 ms and try again, 30 times, then the heap is left out (`somebody else held it all the time`). So we never wait for one while we hold another. If the place is not found, only the heap of the process is gone through. For that one `HeapLock` waits without limit, but we hold nothing then. Heaps made without a lock (HEAP_NO_SERIALIZE) are left out too, as their owner may change them while we read.
- **The client's own memory report** (0x8EA8B0) could not have met ours in that way, by its code: it locks each heap twice, at 0x8EB565 to count (only HeapWalk is called there) and at 0x8EB01E to write each block. It writes through the table 0x19B6DD4 with 0x8757B0 and 0x873380, which call `WriteFile` directly, without a buffer and without taking memory. It is called from 0x41B2B9 (bug report, failed check), 0xF63D91 (chat command that dumps memory) and 0x10DCFA6, which belongs to the button `DumpAllocationsButton` of the client's debug window for memory (0x10DCF90, "Memory scan saved in: ").
- **What cannot be ruled out:** a thread ended by force while it held the heap of the process; then the game stands anyway.

## Recommended, in this order

| | switch | MB | basis | risk | effort |
|---|---|---|---|---|---|
| 0 | none: columns `pools_used_mb`, and free addresses counted to 64 KB from the areas | 0 | | none | small |
| 1 | `symbols`: let go of them once after the start. Taken out on 2026-12-30, the game froze at changing characters | 0 | measured | too high | |
| 2 | `stacks`, START, built: the third stack | 88 | measured | middle: Wine's memory; checks needed | middle |
| 3 | `soundroom`, START, built: 100 to 64 MB | 36 | code, and touched pages | small: sounds read again | small |
| 4 | `jobstacks`, START, built: 2 to 1 MB | 23 | measured | small | small |
| 5 | `shaderroom` corrected: a subfolder allowed in `hashOf` (section 10), not built | 25.6 | code, file and log | small: as `shaderroom` now | small |
| 6 | `texts`, START, built: cut a text only when it is shown (section 8) | about 68 | all English texts through the client's own code | small to middle: code that must stay until the game ends | middle |
| 7 | smaller pools, START, not built (section 9): first `/perf heaps` | about 40 | a guess | small | small |
| 8 | launch option `ulimit` | 48 to 56 | Linux' rule, not tried | middle, but gone when the option is removed | none |

**Outside the game:** 1: a small 32-bit program under the same Wine that loads 60 DLLs, calls `SymInitialize` with 1 and `SymCleanup`, and counts its addresses before and after. 2: the same with 100 threads that begin, wait and end, each checked; ending them all must leave no address behind, and exceptions and `GetThreadContext` must work as before. 3 and 4: that the bytes are found once each, as for the other switches.

**In the game:** `mapped_mb` and `open_mb` at the login and at the same place, with and without, each after a restart. Expected in `mapped_mb`: 1 about -75 (and 27 reserved ones besides), 2 -88, 3 -36, 4 -23. `/perf ab` cannot show it. For 3 also a walk through a town, listening. For 1 the time of the call goes into the log.

## Not known

- What the 383 MB "everything else" consist of. `/perf heaps` (section 11) is there to tell, and has not run in the game yet.
- Which sizes of pools are half empty: `/perf heaps`.
- Which threads ask for texts in the game: `/perf` says it while `texts` is on.
- Whether the client keeps files of finished textures.
- How much sound a long session holds.
- How many workers have something to do at the same time.
- What "else" in section 7 consists of: `/perf heaps` before and after the trips.

## Who is under the pointer (`src/classic.h`, [classic.md](../classic.md))

Read in the program; the ones led through us are checked by their bytes, and run in `test/findchat.cpp`.

| Address | What |
|---|---|
| 0x532950 | who or what is under the pointer. In: eax, the object at 0x3589EA8. Called at 0xAAF0FF (button down) and 0xAB600D (button up) |
| 0x532840 | the same twice a second (0x5409E9), for pointer, glow and tooltip |
| 0x532A00 | the same for the reticle; while aiming it does not need the next one |
| 0x532750 | the question before it: no picture over the screen, a ray, the usual camera (0x270CEE8 and 0x270C9B4), you, and your stat 0xD7 not 0 |
| 0xFCBE51 | where the client gives the stat 0xD7 its name, `e_GmLevel` |
| 0x532B80 | the search itself; who was near the ray is in the list at +0x10 and +0x14 of 0x3589EA8, in pairs of somebody and a distance |
| 0x532620, 0x533790 | the ray, in every frame, at +0x34 of 0x3589EA8, from the pointer of [0x26C2084], the picture's size at 0x26C47C0 and the camera at 0x270CEF0 |
| 0x6223F0 | makes somebody the target. stdcall: who chooses ([you + 0x438]), 1, the body, the reference, of which it gives one count back. Called at 0xAAF325, when the button goes down; we call it when a click ends |
