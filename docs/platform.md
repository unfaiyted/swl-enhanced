# The ground under the client: memory pages, swap, DXVK, frames, processors

Study of 2026-12-29, nothing built into Perf, no setting of the system changed. Proton Experimental 11.0-20261221, its DXVK 3.2.1-11-g104cf5c7, Linux 7.3.1, Hyprland 0.57. The game was only looked at from outside (`/proc`). Programs are in [platform/](platform/). The computer was busy (load 7 to 67), so times scatter. Samples are the old recording `sr_now.txt`, from before most switches.

## In short

| | what | state | gain | risk | also Windows |
|---|---|---|---|---|---|
| 1 | The client's memory lies almost wholly in small pages (7 to 13% in large ones), and we can change that from inside | cause and both cures PROVEN outside the game; gain OPEN | a guess of 3 to 8% of the drawing thread; measure first, ten seconds | small to middle | no |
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

### Measure first

`perf` is not installed, but its counters are open to us: `perf_event_paranoid` 2 allows one's own programs, user code only. `platform/tlbstat.c` needs no root. It was tried on itself only, never on the game, because that means attaching to it:

    clang -O2 -o tlbstat docs/platform/tlbstat.c
    ./tlbstat <number of the drawing thread> 10

(`Cheetah - Rende` in `ps -L`; standing still, windows closed, computer quiet.) Share of time = walks x 60 to 190 / cycles. **Below 2% at 190: drop all this. Above 5% at 60: build it.**

### How to build it

1. **`gather`** first, as it also reaches what is there already and what came back from swap. A thread of ours goes through the client's private writable areas of 2 MB and more, one aligned piece at a time with a pause between, after a change of zone and then slowly. `/perf ab` can compare it only if there is a way to split the pages again, which was not looked for. Otherwise compare before and after gathering at one spot, after several starts.
2. **`steps`**, kind START: the heap grows by 2 MB at multiples of 2 MB. The four bytes at 0x8B51A5 (address of the step, read only for this) point to a number of ours, and the call at 0x8B51C4 goes to a function that finds an aligned place. The number at 0x2154B20 itself must stay: single blocks from 256 KB use it too (0x8B4B13) and would each be rounded up to 2 MB. Each piece stays a VirtualAlloc of its own, as 0x8B4930 gives them back singly.

**What it costs.** Addresses: for `gather` none, for `steps` up to 2 MB at the end and holes others can use. Real memory: pages never touched get filled, at most the 100 MB or so between resident plus swapped and what could be large. Trimming returns less, as a piece of 2 MB is rarely empty; it returned only 3 to 13 MB anyway.

**What could go wrong.** While a piece is gathered, any thread that touches it, or needs new memory, waits. Usually under 1 ms, but 9 ms were seen on the busy computer: that would be a long frame, so few at a time and none in a fight. If memory is short, the call makes Linux tidy up; stop at the first ENOMEM. DXVK's memory for the graphics card must be left out (only areas without a file, read and write, private).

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

- **LTO: nothing.** Each addon is already a single unit.
- **PGO:** Perf had 4.7% in the old recording; perhaps a tenth of that, for a recording step in each build. No.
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
- **To try, by hand, before any switch:** one core for the drawing thread alone. In quiet, `python3 -I docs/platform/smt.py 15`; only if the other half is still busy over 10%, `taskset -cp 3,15 <drawing thread>` against `1-3,13-15`. Numbers are for this processor (n and n+12 are one core). If it helps, `cores` could do it, and Windows has the same call.

## Looked at and dropped

Large pages by MEM_LARGE_PAGES (refused under Proton, needs a right on Windows); large pages for program code; hint MADV_HUGEPAGE alone on the present heap (what is touched already stays small until `khugepaged` comes); `process_madvise` from a helper outside (needs a capability); another DXVK build; LTO and PGO for ours; keeping memory with mlock or memory.low.

## What to do, in order

1. `tlbstat` on the drawing thread, 10 s, in quiet. Decides about section 1.
2. If it says yes: `gather`, some 1 to 2 days with tests; then `steps`, one day.
3. `smt.py` in quiet; then perhaps `taskset`, 15 minutes.
4. Variable refresh, five minutes of the user's eyes.

To check in the new recording: 0xDCCB47 (3.0% in DXVK), 0xC79065 (1.9%), 0xD4290B (1.0%), 0xDE5ECE (0.6%).

## The programs

| | |
|---|---|
| `tlbstat.c` | misses of the TLB of a thread, or `bench` |
| `faults.py`, `smt.py` | faults and waiting by thread; where the drawing thread runs. Read `/proc` only |
| `swapin.c` | price of a page from swap |
| `pages.cpp`, `steps.cpp` | large pages under Wine; `-O2 -static -D_WIN32_WINNT=0x0A00`, 32-bit toolchain, own prefix |
