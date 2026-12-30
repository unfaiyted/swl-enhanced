# The 4 GB of addresses: who holds what

Study of 2026-12-29, nothing changed and nothing tried in the game. Basis: one snapshot of the running game's list of areas (`/proc/<pid>/smaps`, zone 3030, 45 minutes after the start, `perf.csv` the same as at 19:16 give or take 2 MB), the client's machine code (base 0x400000), the source of the Wine and DXVK in use (Proton Experimental 11.0-20261221, DXVK 104cf5c7), and the machine code of the installed Wine where it matters. One snapshot, one computer. [memory.md](memory.md) is about the client's heap and is not repeated here.

## In short

| | what | MB | | repair |
|---|---|---|---|---|
| 1 | Reading symbols for crash reports: at its first allocation the client has Windows' debugging library read every DLL and keep them all | about 100 | PROVEN, held in the game | built: `symbols` |
| 2 | Wine gives each thread a third stack that nothing in a 32-bit game runs on | 88 of 94 | PROVEN, touched 4 KB each | give back the lower part |
| 3 | The sound has a heap of 100 MB from the start, about 64 of it never used | 36 to 52 | size PROVEN, which area it is LIKELY | built: `soundroom` |
| 4 | The stacks of the job workers are 2 MB, used up to 132 KB | 23 | PROVEN | built: `jobstacks` |
| 5 | Threads of the graphics driver and of Steam: 8 MB of stack each | about 56 | LIKELY | a launch option, not a switch |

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

**Repair, built as `symbols` (`addons/perf/t_symbols.h`):** the client has a clean-up, 0x468C00, called only at the end of the program (0x8AF6CE). We do its steps (`SymCleanup`, `FreeLibrary`, [0x25614F0] and [0x25614F4] to 0) ourselves instead of calling it, because it also deletes the lock and leaves [0x270CBEC] at 1, so that no new one is ever made. For some seconds all 20 calls of the two users go through us and are counted; the symbols go when nobody is inside, and who comes at that moment waits. On our own thread. Tested with the client's own code and Wine's library: 66 MB read, all returned in 3 to 4 ms, and read again for the next report in 120 to 270 ms.

**Tried to refute:** needed while playing? No other place reads the ten addresses. Does it only happen in a crash? No, the allocator's start calls it without a condition, and the game had not crashed. Does the memory lie elsewhere? The range was counted without the 7 stacks and four other blocks in it.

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

**Design for a switch `stacks` (HOLD, NOT built).** For one thread, from inside this thread:

1. Running under Wine (`wine_get_version` in ntdll), and as a 32-bit program of the old kind (the thread has a 64-bit block: `WowTebOffset` in the 32-bit one is not 0). Otherwise nothing.
2. In the 64-bit block: `DeallocationStack` D, below 4 GB and a multiple of 64 KB. `StackBase` is not the end of the piece here, but the record of step 4, just below it; the end is B = D + 1 MB. And neither the piece of our own `esp` nor `DeallocationStack` of the 32-bit block.
3. `VirtualQuery(D)`: `AllocationBase` is D, and all pages belong to it up to exactly B. The first is without access, the second guarded, the rest committed.
4. The record at the top is there: `TlsSlots[1]` of the 64-bit block points into the last 4 KB, `Machine` is 0x14C. Every page below the last one is zero, without the first two, which are not read.
5. `NtFreeVirtualMemory(D, 960 KB, MEM_RELEASE)`. Only if it says yes: `DeallocationStack` = D + 960 KB, `StackLimit` = the same. In between nothing may fail or call out: this thread cannot end meanwhile, as it is the one running.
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

**When to give up:** a different Wine or Proton build fails 2 to 4 by itself. The version is not compared; the shape is.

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
- **The region below 0x68000000 is full.** Only Windows' side can use it, and it takes the lowest free place first. From now on each MB of heap comes out of the large hole. So what `symbols` and `stacks` free there counts in full.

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
3. **Holes, about 100.** Count them: a column with the free addresses to 64 KB beside `open_mb`, and one with the largest hole. Otherwise a session looks worse than it is. After `symbols` and `stacks`: the client's single blocks to the lower end (section 6).
4. **Pools, +50**, never returned. First the column with their use (section 5).

Not measured: a list of areas after each trip of the same session. With one at the start and one after each trip the 187 could be divided exactly.

## Recommended, in this order

| | switch | MB | basis | risk | effort |
|---|---|---|---|---|---|
| 0 | none: columns `pools_used_mb`, and free addresses counted to 64 KB from the areas | 0 | | none | small |
| 1 | `symbols`, built: let go of them once after the start | 100 | measured | small: crash reports slower, perhaps without names | small |
| 2 | `stacks`, designed in section 2, not built: the third stack | 88 | measured | middle: Wine's memory; checks needed | middle |
| 3 | `soundroom`, START, built: 100 to 64 MB | 36 | code, and touched pages | small: sounds read again | small |
| 4 | `jobstacks`, START, built: 2 to 1 MB | 23 | measured | small | small |
| 5 | launch option `ulimit` | 48 to 56 | Linux' rule, not tried | middle, but gone when the option is removed | none |

**Outside the game:** 1: a small 32-bit program under the same Wine that loads 60 DLLs, calls `SymInitialize` with 1 and `SymCleanup`, and counts its addresses before and after. 2: the same with 100 threads that begin, wait and end, each checked; ending them all must leave no address behind, and exceptions and `GetThreadContext` must work as before. 3 and 4: that the bytes are found once each, as for the other switches.

**In the game:** `mapped_mb` and `open_mb` at the login and at the same place, with and without, each after a restart. Expected in `mapped_mb`: 1 about -75 (and 27 reserved ones besides), 2 -88, 3 -36, 4 -23. `/perf ab` cannot show it. For 3 also a walk through a town, listening. For 1 the time of the call goes into the log.

## Not known

- What the 383 MB "everything else" consist of. The list of areas has no names for it; a count of Windows' own heaps from inside (`HeapWalk` holds them up, so once and not while playing) would tell.
- How full the pools are.
- Whether the client keeps files of finished textures.
- How much sound a long session holds.
- How many workers have something to do at the same time.
- What "else" in section 7 consists of.
