# The ground under the client: memory pages, swap, DXVK, frames, processors

Study of 2026-12-29, no setting of the system changed. Proton Experimental 11.0-20261221, its DXVK 3.2.1-11-g104cf5c7, Linux 7.3.1, Hyprland 0.57. The game was only looked at from outside (`/proc`, and once its processor's counters, with the user's yes). Built from it: the switches `gather` and `steps` (section 1). Programs are in [platform/](platform/). The computer was busy (load 7 to 67), so times scatter. Samples are the old recording `sr_now.txt`, from before most switches.

## In short

| | what | state | gain | risk | also Windows |
|---|---|---|---|---|---|
| 1 | The client's memory lies almost wholly in small pages (7 to 13% in large ones), and we can change that from inside | cause and both cures PROVEN outside the game; the loss measured in it; the gain not yet | at most 4 to 13% of the drawing thread. Built: `gather` | small to middle | no |
| 2 | The drawing thread changes its processor 114 times a second, and the other half of its core is busy 25 to 42% of the time | seen, on a busy computer; effect OPEN | unknown | small | perhaps |
| 3 | At 100 fps on a fixed 120 Hz screen every fifth picture stands twice as long; above 120, pictures are dropped | arithmetic | evenness, not speed | small | yes |
| 4 | Swap: 280 to 440 MB of the game were swapped out | costs little: about 0.04 s of the drawing thread since the start of the game | nearly none for frames | - | - |
| 5 | Another build of DXVK, its options, flags for our own DLLs, ntsync, scheduler | looked at | about nothing | - | - |

## 1. Large pages

### What is there

| the client's writable memory below 4 GB | resident | in 2 MB pages | swapped out |
|---|---|---|---|
| login, computer under heavy load | 151 MB | 34 | not noted |
| half a minute in the world | 986 | 130 (13%) | 360 |
| after three more changes of zone | 1,209 | 84 (7%) | 280 |

The heap's largest area (246 MB) has none. The share **falls** while playing. 1,040 of the 1,209 MB lie in areas large enough to have them.

### Why

- Linux gives a large page at the first touch only if the whole aligned 2 MB belong to one area by then and none of it was touched. The heap takes 64 KB at a time (0x8B51A4 to 0x8B51C4) and uses it at once, so this never holds.
- Areas do get joined afterwards (that is why one is 246 MB), but then only `khugepaged` can gather them. It looks at 4,096 pages (16 MB) every 10 s, over all programs: over ten minutes for the game alone.
- With `defrag` at `defer+madvise` Linux does not tidy up for ordinary requests: if no free 2 MB piece is at hand, small pages it is. Since boot that was 113,000 of 1.33 million requests.
- What was swapped out was seen to come back in small pages.
- Wine is not in the way. It switches large pages off only for memory with "write watch" (`virtual.c`, `kernel_writewatch_register_range`). Setting aside first and committing by 64 KB gives none either.

### What brings them (tried in a program of our own under the same Proton)

64 MB, resident part in large pages, two or more runs:

| way | large | time to take and fill |
|---|---|---|
| 64 KB steps, as the client | 4 to 6 of 73 (neighbours included) | 15 to 18 ms |
| set aside, committed by 64 KB | 0 | 15 to 18 |
| 2 MB steps, wherever they fall | 0 | 15 to 32 |
| 16 MB steps, wherever they fall | 16 and 40 | 10 to 14 |
| **2 MB steps at multiples of 2 MB** | 10 and 32 while memory was in pieces, 64 and 64 a few minutes later | **3** if all large |
| the same with the hint MADV_HUGEPAGE | 64, four times of four, but only while memory was good | 3 |
| **gathering afterwards**, `madvise(MADV_COLLAPSE)` | from 6 to **68 of 73** (48 in the bad run) | 0.5 to 1 ms for 2 MB, longest 4.6 and 9 ms |

- The content was kept. Refused were pieces not wholly in one area (EINVAL), and in one run ten for which no memory was free (ENOMEM).
- **A Windows DLL can make the call.** Wine offers no function for it, but `int 0x80` works from 32-bit code (madvise is 219, the advice 25). The byte by which Proton catches foreign system calls (`+0x340` in the 64-bit TEB) was 0; if it is 1 the call must not be made. Never on Windows, and only with Wine's version and Linux confirmed.
- `VirtualAlloc` with MEM_LARGE_PAGES is refused by this Proton (error 87).

### What it could bring

Zen 5 keeps 4,096 translations: 16 MB in small pages, 8 GB in large ones. Loads that each wait for the one before, random order, on a slow core (`tlbstat bench`, two runs):

| memory | objects a page | small pages | large pages | less |
|---|---|---|---|---|
| 128 MB | 1 | 540 and 563 cycles | 476 and 434 | 12 and 23% |
| 128 | 8 | 555, 529 | 476, 473 | 14, 11% |
| 256 | 1 | 631, 585 | 438, 482 | 31, 18% |
| 256 | 8 | 587, 572 | 485, 444 | 17, 22% |

So a miss of the TLB costs 60 to 190 cycles **on top of** a miss of the cache, which stays. **The answer to "TLB or cache": mostly the cache;** 11 to 31% of the waiting is the TLB in this worst case, where nothing overlaps. If half of the drawing thread's time is such waiting (not measured), the ceiling is 5 to 15%, and 3 to 8% is a guess.

Elsewhere: Google's allocator made for large pages gave +7.7% requests in eight programs ([Hunter et al., OSDI 2021](https://www.usenix.org/system/files/osdi21-hunter.pdf)); FoundationDB saw 12 to 14% on reads ([forum](https://forums.foundationdb.org/t/transparent-huge-pages-performance-impact/1398)); an astrophysics program lost many misses and won no time ([arXiv 2309.04652](https://arxiv.org/pdf/2309.04652)). No numbers for games were found.

### Measured in the game

2026-12-29, 22:37, Agartha, standing, the drawing thread for 10 s, load about 5, with `platform/tlbstat.c` (no root needed: `perf_event_paranoid` 2 allows one's own programs, user code only):

| | |
|---|---|
| cycles, instructions | 43,396,782,921 and 35,868,221,557 |
| missed the small table, found in the large one | 171,455,872 |
| looked up in memory: 4 KB, 16 KB, 2 MB pages | 29,903,960, 776,974, 80,182 |
| in large pages at that moment | 66 of 1,216 MB (5%) |

One look-up for 1,400 cycles. At 60 to 190 cycles each that is **4.3 to 13.5% of the thread's time**. This is the ceiling: the look-ups of memory outside the client's heap stay, and a processor that works ahead hides a part.

    clang -O2 -o tlbstat docs/platform/tlbstat.c
    ./tlbstat <number of the thread "Cheetah - Rende" in ps -L> 10

### Built: `gather`

`addons/perf/t_gather.h` and `pages.h`, off by default, **not tried in the game**. A thread of ours has the client's heap and its pools gathered, whole pieces of 2 MB one after another. Tested outside with the client's own allocator (`test/findgather.h`, alone with `ONLY=gather`): four runs: 50 pieces became large in 29 to 60 ms, every byte as before, also with three threads taking and giving back 8 to 13 million times meanwhile. With those threads at work, at the lowest priority, the longest single call took 8, 9, 16 and 40 ms.

**Does anybody else stand meanwhile? Yes, so not while playing.** `platform/stall.cpp`, 128 MB, 63 pieces with 5 ms between them, everything at the lowest priority on a busy computer, two runs:

| another thread | nothing gathered: over 0.3 ms, longest | gathering |
|---|---|---|
| reads and writes anywhere in the heap | 10 and 10 times, 5.1 and 5.3 ms | 50 and 81 times, 1.3 and 8.0 ms |
| in the piece itself | 10 and 12, 2.0 and 1.4 | 53 and 68, 1.3 and 8.1 |
| touches new pages elsewhere | 8 and 9, 3.0 and 2.6 | 8 and 7, 2.9 and 1.7 |
| VirtualAlloc and VirtualFree | 25 and 16, 3.4 and 3.7 | 84 and 102, 2.1 and 8.5 |

- About once for each piece everybody who uses the heap stands for more than 0.3 ms. The rare 8 ms may be Linux putting the gathering thread itself aside while others wait for it; hence ours has the ordinary priority. That is a long frame, so **play is out altogether**: only the login, the choice of characters and loading screens. The some 500 pieces of the game take about a second there.
- One exception: what we split ourselves is gathered again at once when the switch goes on again, about a second of such short stops. `/perf ab` leaves out the first 2 s of each stretch.
- What the client takes while playing stays in small pages until the next loading screen.

**Real memory.** Only pieces of which three quarters are in memory already. The rest is counted, 128 MB at most at a time: at each loading screen what the client has given back meanwhile is taken off, for each piece as much as is missing in it, and all of it when the piece is gone (an estimate, as nobody can tell our pages from those the client uses). Nothing while the computer has less than 2 GB to spare; when Linux finds no room, the round ends.

**When the client gives memory back.** 64 KB out of the middle: Linux splits that one piece, the neighbours stay valid, and it is refused until it is whole again (seen in the test). `store` and the client's "free" give nothing back to Windows, they only change the client's own lists, so they tear up nothing. Trimming does, but it returned 3 to 13 MB for a change of zone, a handful of pieces.

**`/perf ab gather` is possible.** Switched off, each piece is split again by a hint on one small page inside, taken back at once (63 pieces in 0.7 ms; content and access rights never change). The first time it says "too soon", as it needs one loading screen with the switch on. The comparison is a little unfair **against** it: split pieces still lie side by side in real memory, and this processor can hold four such neighbours as one entry. The free way: a start of the game with and one without, same place.

**The call of Linux from a Windows DLL, and what protects it**

1. Wine must be there and say that it runs on Linux, 6.1 or newer, in the known processor mode. Real Windows stops here: no call is made.
2. `swlpad_shaders.exe`, a process of its own, makes the calls on memory of its own and compares the content. If it breaks down, does not answer within 5 s, or Linux refuses, the switch says so in one line and does nothing until the game starts again.
3. In the game the byte is looked at by which Proton catches foreign calls of Linux (`+0x340` in the thread's 64-bit block). Anything but 0 is a no.

*If Wine changes:* should it catch these calls by default, it would take our number for one of Windows' functions. The second process meets that first and the game does nothing. Should the byte move, step 3 may look at the wrong place: a wrong no costs the gain, a wrong yes needs a Wine that also treats the second process differently from the game. That is the risk left. Today Proton switches the catching off for the whole process once a certain kind of its own libraries is loaded, and a call caught after that is simply let through. An older Wine that is 32-bit throughout has no such byte.

**Look at in the game:** `/perf` after a loading screen (MB in large pages at first and now, pieces, refusals with their reasons, longest and total time), whether the loading screen takes noticeably longer, then `/perf ab long gather`, and `tlbstat` once more: the 30 million look-ups must fall.

Any setting of Perf that is changed starts the addon anew; the pieces are split then, and wait for the next loading screen.

### Built: `steps`

The other cure, kind START: the heap grows by 2 MB at multiples of 2 MB, so Linux can give a large page at the first touch, also while playing. Not run in the game yet. Two places of the client:

| Place | What |
|---|---|
| 0x8B51C4, the call of VirtualAlloc when the heap grows | Leads to `steps`. The size is in `edi`, and the client goes on with whatever is in it afterwards, so it can be made larger there. The step at 0x2154B20 stays: single blocks from 256 KB on, new heaps and trimming use it too |
| 0x8B567B, the call that gives back the unused end | The client counts the end in 64 KB and may only give back from the beginning of an allocation, so with pieces of 2 MB it would nearly always be refused. The part is made smaller until it begins where a piece does. `trim` and `heap_back_mb` know about it |

- **Where:** first right behind the area with the unused end, so that both join, else a place is found by reserving 2 MB more than needed. Each piece stays an allocation of its own.
- **Which heap:** only the large one. The sound's heap uses the same function and keeps its steps.
- **One piece of the unused end stays.** The client gives its end back by itself when more than 2 MB (0x2154B28) of it are unused. With pieces of 2 MB that would be each time the block goes for which the heap grew: one block of 40,000 bytes, taken and given back 2,000 times, made 2,000 growths and returns, 89 ms in the test; with one piece kept it is one growth, as with the client (found by the second reader). While addresses are short nothing is kept. If there is not more than that, the client gets "no" and does not ask again until the heap has grown; `trim` does ask, after each change of zone.
- **What it costs in the 4 GB:** up to 4 MB at the end of the heap; and up to 2 MB below each piece that did not fit after the last one, which others can use. `/perf` says both.
- **When addresses get short:** the largest free piece under 256 MB: the client's own steps, until it is over 384. The addon counts it every 30 to 240 s, as for `store`. No place for a single piece: 64 KB, that one time. So nothing is refused that the client would have got.
- **Not reached:** the first 100 MB, which the client takes at once, the pools for small blocks (175 to 280 MB) and single blocks. For the first two there is `gather`.
- **Tested** with the client's own allocator (`test/findsteps.h`, on a computer busy with other tests): every block keeps its content, what trimming says it will return is what returns, also with both kinds of steps mixed and with three threads at work while it goes on and off 200 times. How many of 50 pieces came as large pages differs widely, in runs of one evening 0, 1, 6, 30 and all 50: Linux needs whole free 2 MB for it, and after other programs have been at work there may be none. With none, `steps` gains next to nothing. `/perf` counts them by how long the first touch takes; that agreed with Linux's own number to 2 MB.
- **What a piece costs when it is taken:** a large page is emptied at once, about 0.1 ms, longest 12 ms seen, on that busy computer, most likely the test itself being put aside. `/perf` gives the longest search for a place and the longest first touch, and how many were over 1 ms: only if that happens in the game would it be worth taking the next piece beforehand.
- **Windows:** gives no large pages for this. It is asked 32 times less often, nothing else changes.

**Without us:** root can raise `khugepaged/pages_to_scan`. That is the player's system, so at most a line in the help.

**Program code is no case.** 256 pages of code hold 95% of the thread's samples, 945 all of them; the processor keeps 2,048.

**Windows** has no automatic large pages. MEM_LARGE_PAGES needs the right "Lock pages in memory", which an administrator has to grant, cannot be swapped out, and is hard to get on a system that has run for long ([Microsoft](https://learn.microsoft.com/en-us/windows/win32/memory/large-page-support)). Not worth offering.

## 2. Swap

**Here:** zram, 30.5 GB, compressed with zstd: 17.7 GB held in 6.1 GB of real memory. Behind it a file of 32 GB, unused. `swappiness` 150, so Linux swaps early on purpose. Nothing came from a disk.

**What a page costs to come back** (`swapin.c`, own memory, slow core, two runs): 5.2 and 5.5 microseconds in the middle, 8 to 9 for one in a hundred, 0.12 ms the longest. Fetched beforehand (MADV_WILLNEED) 1.1 to 1.2 at the touch.

**In the game** (`faults.py`; "major" is a page that had to be fetched):

| | drawing thread | main thread |
|---|---|---|
| all since the start, half a minute into the world | 5,847 | 29,496 |
| worked out from that | 0.03 s | 0.16 s |
| standing | 0.1 a second | 0.1 |
| highest seen while travelling | 26 a second: 0.14 ms | 63 a second: 0.35 ms |

- A frame made 33 ms long by this alone would need some 6,000 pages, 24 MB. In zone 3070, with more than 300 MB still out, two lines of 30 s had no frame over 33 ms. **So swap is not what makes the long frames**, as far as this session shows. OPEN: single frames, and the loaders, whose files may come later.
- Linux's own account for the game's group (`memory.pressure`) says 3.8 ms of waiting in all.
- The harm is indirect: what comes back is in small pages, and real shortage would look quite different from this evening.

**Keeping the game out of it, without root**

| way | works? |
|---|---|
| `memory.low` | **no.** It counts only as far as all groups above allow it, and they stand at 0 (`user.slice`, `user-1000.slice`, `user@1000.service`). Root would have to set those |
| `memory.swap.max` = 0 | should: the group belongs to the user and the controller is there. Launch options `systemd-run --user --scope -p MemorySwapMax=0 %command%`. Not tried. Keeps pages from going out, brings none back |
| `mlock` from inside (`VirtualLock`) | **no.** 8 MB are allowed; 78 MB were refused in the test (error 5) |
| `PrefetchVirtualMemory` from inside | yes, Wine makes MADV_WILLNEED of it. No tricks needed; gathering (section 1) fetches as well |

**Advice to a player:** nothing by default. With `MemorySwapMax=0` some 2 to 4 GB can no longer give way, and when memory runs out Linux ends a program instead, perhaps the game. For this computer the cure is at the other end: put our tests in a group of their own (`systemd-run --user --scope -p MemoryHigh=4G -p CPUWeight=20 ...`) and run fewer at once.

## 3. DXVK

**How much.** 14.8% of the drawing thread's samples in the old recording are inside `d3d11.dll` itself. The base was found by matching return addresses (289 of 291). The "23%" elsewhere counted more than DXVK: Perf's own code was 4.7%, the rest Wine and system.

**What the time is**

| the sample lies | share of DXVK's |
|---|---|
| just after a load from an object | 50% |
| at or just after a locked instruction (counting references) | 32% |
| stack | 9% |
| other | 9% |

So 82% is waiting for memory or for locked instructions, which no compiler takes away.

**Our calls and the client's.** The dearest single place, 2.9% of the thread, is one instruction: DXVK takes the next free piece from its list for a buffer that is thrown away and written anew (Map with DISCARD), and that piece is not in the cache. 3.0% enter from 0xDCCB47, the upload of constants. That is what `consts` replaces, so most of it should be gone; check in the new recording. Next: binding buffers and textures (about 1.5%), a counter of references for each thing bound.

**The build.** Proton's is `-O2 -march=nocona -mtune=core-avx2 -fno-omit-frame-pointer`, without LTO and without NDEBUG, so checks of array bounds stay in. DXVK's own releases use O3 with neither. The 32-bit build pays with a `lock cmpxchg8b` loop where 64-bit has one instruction, and with few registers. A build for this processor could work on the other 9% and part of the stack traffic. Even 5% of DXVK would be 0.7% of the thread, below what `/perf ab` can tell. **Not worth a build**, nor one to look after with each Proton. This is worked out, not measured.

**Options** (from `dxvk.conf` and source of this version)

| option | here |
|---|---|
| `dxgi.maxFrameLatency` | nothing for speed: the wait for the graphics card is 0.01 to 0.12 ms a frame |
| `d3d11.cachedDynamicResources` | worse for the graphics card, only for games that read back |
| `dxvk.numCompilerThreads` | default |
| `dxvk.enableNvLowLatency2` | off for 32 bits on purpose, "massive frame pacing issues" |
| `dxvk.enablePresentTiming` | only with variable refresh |
| `dxvk.tearFree` | `True` takes mailbox instead of immediate when vsync is off; no speed |
| `dxgi.syncInterval` = 1 | forces vsync, see section 5 |

DXVK has a profile for `SecretWorldLegends.exe` (Direct3D 9) and none for the DX11 program. Nothing here contradicts "nothing in DXVK's options" in [performance.md](performance.md).

## 4. Our own DLLs

`-O2`, clang, processor `pentium4`, no frame pointer, one file for each DLL.

Tried on 2026-12-29: the program `test/findperf.cpp`, which holds the same code as Perf, built in several ways and run six times each on one fast core, on a computer that was not quiet. Ticks of ours, best and middle run; the last two rows against the client's time (1.00).

| | `-O2`, as now | `-O3` | PGO, recorded with the same test |
|---|---|---|---|
| `math`: skeleton of 80 | 833, 849 | 833, 846 | 826, 841 |
| rows times rows | 5.5, 5.6 | 5.7, 5.9 | 5.8, 5.9 |
| turn out of a matrix | 26.0, 26.5 | 26.2, 26.4 | 26.3, 26.8 |
| turn of a bone, warm | 18.4, 18.9 | 18.1, 18.6 | **28.4, 29.3** |
| `hash`, parts from 40 | 0.36, 0.41 | 0.37, 0.38 | 0.34, 0.36 |
| `hash`, nothing kept | 0.60, 0.67 | 0.66, 0.73 | 0.55, 0.68 |

- **PGO: not built.** Recorded with the very thing it is measured by, so this is the best case, and no gain stands out from the noise; one function gets half as slow again. Perf had 4.7% of the drawing thread in the old recording, so even a tenth of our time would be under half a percent. For that each build would need a recording made with the client's file, which the build at GitHub does not have, or one kept beside the source that grows old with every change.
- **`-O3`: not built.** No gain, and `addon.dll` was 1,809 KB instead of 1,767.
- **LTO: not built.** Each addon is a single unit already, so there is nothing to join. It does not link either: our pieces of assembly name functions and variables (`_swlpad_textsTake`, `_swlpad_peekAt` and others) that LTO does not see being used.
- **`-mtune=znver4`:** only a rough look, in runs that moved between fast and slow cores: not faster anywhere. Not followed up.
- **Newer instructions:** `-march` for everything would crash on older processors. Where it pays, a single function with a check at the start; most of our hot loops fetch from memory and gain nothing. Look again only if the new recording shows one of ours above 1%.

## 5. Even frames

The game runs through Xwayland, full screen, vsync off (up to 290 fps in the table), drawn by the NVIDIA card and shown by the AMD one. The screen runs at a fixed 120 Hz; it can do variable refresh, but Hyprland has it switched off (`misc:vrr` 0). Tearing is allowed there but was not in use.

Perfectly regular pictures on 120 Hz:

| fps | shown once, twice (a second) | never shown |
|---|---|---|
| 60 | 0, 60 | 0 |
| 90 | 60, 30 | 0 |
| **100** | 80, **20** | 0 |
| 110 | 100, 10 | 0 |
| 120 | 120, 0 | 0 |
| 133 | 120, 0 | 13 |
| 166 | 120, 0 | 46 |

So a steady 100 fps **must** look uneven: 20 times a second a picture stands 16.7 instead of 8.3 ms. Above 120 none stands longer, but the steps of movement between shown pictures vary. No work on the client changes this.

In order of what to try:
1. **Variable refresh for full screen** (`misc:vrr` 2) with `limit` a little under 120, about 115. The only cure between 60 and 120. Some OLED screens flicker in dark scenes with it. A choice of the user, not tried.
2. **`limit` 60** in crowds where 120 cannot be held: even, but slower.
3. **Vsync** where 120 is held safely; costs delay, and each miss is a whole refresh.
4. `limit` 120 without vsync is not enough: two clocks drift past each other.

Also seen: the window is 1800 x 1125 on a screen of 2880 x 1800, enlarged by Hyprland. That is one of the reasons it gives for not handing pictures to the screen directly. Drawing at full size would be sharper; whether the card has room was not measured.

Not measured: when pictures really reach the screen.

## 6. Wine, kernel, cores

- **ntsync is in use:** Proton says so, and the game held 396 of its objects. Nothing to gain.
- **Scheduler:** full preemption, 1000 Hz, no sched_ext program. The drawing thread stood ready without a processor for 0.4 to 0.8% of the time, on a busy computer, at nice -5. `first` has nothing left to win there.
- **Core choice works:** all looks found the drawing thread on a fast core. **Left over:** within `cores`' six processors it changed place 114 times a second (counted over 10 s, zone changing or just changed), and the other half of its core was busy 25, 29 and 42% of the time. Of the game's own large threads only `dxvk-cs` and `dxvk-submit` were met there, 1 to 2%; who the rest was is not known, our tests were running.
- **Counted by Perf itself:** `/perf` has a line, and `perf.csv` the column `half_pct`: about how much of the time the other half of the drawing thread's core is at work, how often the thread changes its processor, how busy all processors are and how many the rest of the game keeps busy (`addons/perf/halves.h`). The thread notes once a frame where it is; Windows' own sums say how busy each processor was, over a second at a time. It needs no rights and uses only calls Windows has as well; tried under Wine only. Tested with threads of ours on known processors: 2 to 3, 51 to 53 and 100% where 0, 50 and 100% were set. An estimate all the same: what falls together within a second is not seen.
- **What a busy other half costs** (`pair.c`, fast core, three runs, the thread's time beside each kind of neighbour): work that waits for memory at every step -1 to +3%, so nothing we could tell; a chain of arithmetic up to 3%, small data 9 to 14%, sums side by side that fill the core 33 to 104%. A neighbour on another core: -3 to +2%. The drawing thread does 0.83 instructions a cycle, so it should be nearer to the first ones. **To be measured again on a quiet computer.**
- **No option for `cores` yet: the numbers do not support one.** The 25 to 42% are from an evening full of our tests. We could only move the game's own threads away; other programs go where the system puts them, and of the game's large threads only two were met there, 1 to 2% of the time. Its small helpers were not looked at.
- **What would change that:** `/perf` on a quiet computer, standing in a busy place. Under 10%: nothing to do. Over it with other programs quiet, it is likely the game's own helpers: then `taskset -cp 3,15 <drawing thread>` against `1-3,13-15` by hand, and if that helps, `cores` could keep the half free. Numbers are for this processor (n and n+12 are one core).

## Looked at and dropped

Large pages by MEM_LARGE_PAGES (refused under Proton, needs a right on Windows); large pages for program code; hint MADV_HUGEPAGE alone on the present heap (what is touched already stays small until `khugepaged` comes); `process_madvise` from a helper outside (needs a capability); another DXVK build; LTO and PGO for ours; keeping memory with mlock or memory.low.

## What to do, in order

1. `gather` in the game: `/perf`, then `/perf ab long gather`.
2. If it gains: `steps` as well, from the next start of the game on. `/perf` says how many pieces came as large pages.
3. `/perf` in quiet: the line about the other half of the core; only over 10% then `taskset`, 15 minutes.
4. Variable refresh, five minutes of the user's eyes.

To check in the new recording: 0xDCCB47 (3.0% in DXVK), 0xC79065 (1.9%), 0xD4290B (1.0%), 0xDE5ECE (0.6%).

## The programs

| | |
|---|---|
| `tlbstat.c` | misses of the TLB of a thread, or `bench` |
| `pair.c` | what a thread loses when the other half of its core works. Own memory only; `clang -O2 -fno-vectorize -fno-slp-vectorize -pthread` |
| `faults.py`, `smt.py` | faults and waiting by thread; where the drawing thread runs. Read `/proc` only |
| `stall.cpp` | who waits while pages are gathered, and splitting |
| `swapin.c` | price of a page from swap |
| `pages.cpp`, `steps.cpp`, `stall.cpp` | under Wine; `-O2 -static -D_WIN32_WINNT=0x0A00`, 32-bit toolchain, own prefix |
