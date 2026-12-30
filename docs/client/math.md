# Slow arithmetic in the client

Study of 2026-12-29: 170 seconds of samples of both main threads (310,784 of the drawing thread, 173,952 of the main thread), the client's machine code, and a program that ran the client's own functions against faster ones, for time and for equal results. Since then the switches `distances` and `math` were built from it, see "What was built"; nothing is tried in the game. Addresses with base 0x400000. PROVEN: read in the code, seen in the samples and measured outside the game; LIKELY: one named doubt is left.

**In short: arithmetic is not what holds the client back, waiting for memory is.** Everything here together is an estimated 2 to 2.8% of the drawing thread, no single part above 0.7%. One part costs two bytes. A comparison in the game cannot show gains of this size one by one (its noise is about 3%), only all together, if at all.

## Arithmetic or memory?

Own time only: the instruction a sample stands at, by kind.

| | drawing thread | main thread |
|---|---|---|
| in the client's code | 75% | 86% |
| at floating point arithmetic, conversions, roots | 11% | 7% |
| the rest | plain loads, compares and jumps | the same |

The 11 and 7% are upper limits, as many of these instructions read memory themselves and wait for it. The hottest functions, by what they really do:

| Function | drawing | main | Kind |
|---|---|---|---|
| 0xDA5170 all groups | 11.5% | | memory, `ahead` |
| 0xD99160, 0xD98E40, 0xD99010 detail by distance | 3.9% | | memory: 2.9% stands behind five first reads, see "Beside the subject" |
| 0xD0B540 block of a part | 2.4% | | memory, `keepblocks` |
| 0xD21DA0, 0xCD9B30, 0xCC3120, 0xDEE070 particles | 4.9% | | memory, `sparks` |
| 0xD05280 last step of a skeleton | 1.4% | 1.25% | **arithmetic**, finding 2 |
| 0xCE69C0, 0xCE6F30, 0xCE6680 a bone at a time | 1.9% | 3.9% | both, finding 3 |
| 0xC78FC0 waiting for the graphics card | 0.9% | | its x87 code is a clock in a waiting loop, `latent` |
| 0x5DD1B0 matrix times matrix | 0.74% | 0.1% | **arithmetic**, finding 4 |
| 0x16B31DA and what it calls: `fmod` | 0.51% | 0.05% | **arithmetic**, finding 1 |
| 0x14CCD40, 0x14CD8A0, 0x14CA5A0, 0x14C64B0, 0x14C51C0 Umbra | 2.6% | | memory: 82 to 99% of each at one read |
| 0x139A7D0, 0x124A5D0, 0x123CE70, 0x1336090 Flash | | 9.4% | memory and the script engine |
| 0x123F5F0, 0x123DDE0 Flash, a point through an inverse matrix | | 2.3% | **arithmetic**, finding 5 |

## Findings

1% of the drawing thread is about 0.07 ms a frame here. "Faster" is the client's own function against the replacement in the same program, warm memory unless it says cold.

| | What | State | Own time | Faster | Gain, estimate | Result |
|---|---|---|---|---|---|---|
| 1 | `fmod` through the C library's slow wrapper | PROVEN | drawing 0.51% | 22 times | **0.47% drawing** | same bits, but for -0 |
| 2 | last step of a skeleton | PROVEN | drawing 1.41%, main 1.25% | 1.4 to 1.8 | 0.4 to 0.6% drawing, 0.35% main | same bits |
| 3 | key of a bone: search and mixing | LIKELY | drawing 1.67%, main 3.54% | 1.55 to 1.75 cold, 1.3 warm | 0.4 to 0.7% drawing, 1 to 1.5% main | same bits |
| 4 | matrix times matrix | PROVEN, gain LIKELY | drawing 0.74% | 3 with AVX, 1.0 with SSE | 0.2 to 0.4% drawing | same bits |
| 5 | Flash: point through an inverse matrix | PROVEN | main 2.2% | 1.8 | 1% main, none for the frame rate | same bits |
| 6 | cube root through `pow` for a turn | PROVEN | drawing 0.33% | 2.2 to 2.9 | 0.2% drawing | same bits |
| 7 | searching, filling, copying a few bytes | PROVEN, sizes OPEN | drawing 0.82% | 2 to 4 for 32 to 100 bytes | 0.3 to 0.45% drawing | same bits |

What only the main thread saves shows in about 8% of the frames ([mainthread.md](mainthread.md)).

### 1. fmod: two bytes

0x16B31DA is `fmod` (its table at 0x18C3D80 begins with the name). 85% of it is asked at 0xDEE132 and 0xDEE147: how far a particle's model is in its looping movement, for each such particle in each frame.

```
16B31DA  mov  edx, 18C3D80      BA 80 3D 8C 01
16B31DF  jmp  16B7D30           ; saves and changes the x87 control word, sorts the numbers into kinds
16B31E4  fxch st(1)             ; what it gets to in the end
16B31E6  fprem                  ; the remainder, exact by definition
16B31E8  fstsw ax / fwait / sahf / jp 16B31E6
16B31EF  fstp st(1) / ret
```

Nearly all the time goes to the wrapper: 524 and 518 of 1,581 samples stand right behind its two `fldcw` (0x11B2D6F, 0x16B7E51), only 81 in the five lines that calculate.

- **Repair:** `EB 08` at 0x16B31DA, a jump to 0x16B31E4. The arguments lie as the loop wants them, and eax is changed as before.
- **Same result?** 1,000,000 pairs (either sign, float and double, within and far beyond the length) and 60 special ones: all the same bits except `fmod(-0, y)`, which gives -0 instead of 0. An age cannot be -0 there: 0xDEE0A6 adds the frame's time to it. Left out of the test: a length of 0, infinity, NaN. There the library reports an error and gives NaN; `fprem` gives NaN too, from the code, without the report.
- **Against it:** does anybody ask for the error afterwards? The four places in the samples (also 0xDB5898, 0xDB5DC8) do not. There are 60 calls in all, not all read. To be careful, change only the two calls of the particles (`call` to 0x16B31E4 instead): 85% of the gain.
- **Cost:** about 0.036 ms a frame.

### 2. The last step of a skeleton

0xD05280 puts each bone behind its parent and keeps the box around all bones. It keeps that box in memory: written as 4 + 8 bytes (0xD05603, 0xD05607), read again for the next bone as 8 bytes across both writes (0xD055B9, 0xD055EC). The processor cannot pass that on from its write buffer and waits. 2,010 of 4,381 samples of the drawing thread stand behind these reads (0xD055C0, 0xD05623).

- Known before ([performance.md](../performance.md), "Left over", 0.03 to 0.06 ms, not built). New is the measurement: the whole function in SSE2 with the box in registers takes 13.0 to 15.0 instead of 19.0 to 25.0 ticks a bone.
- **Same result:** 17,250 made-up skeletons of 4, 20 and 80 bones; places, turns, box and size all the same bits. It keeps the client's order of additions and of `minps`/`maxps`.
- **Risk:** bones carry what the game asks about, so bit-equal is a condition, not a wish. The skeleton must be one of the kind tested: parents before children.

### 3. The key of a bone

For every bone, 0xCE6F30 finds the key before the present time by halving (called at 0xCE6A4C and 0xCE6724), then 0xCE69C0 unpacks two turns of four 16 bit numbers each, mixes them and brings them to length 1. It does so with single numbers through the stack, a root and a division.

- **Most of it is memory, not arithmetic:** on the main thread 87% of the search stands at the read of the time (0xCE6F9C), and 42% of the mixing at the first read of the key (0xCE6C4D).
- **Replacement:** the same halving without jumps, the keys unpacked four at a time. Cold it takes 230 to 510 ticks instead of 380 to 790. The result is the same bits in 1,984,000 cases, with even and uneven keys, before the first, after the last and exactly on one. Keys 0.2 s or more apart go to the client's own way (0xCDE880).
- **Tried and not better:** guessing the place from first and last time. Warm it is twice as fast, cold mostly slower than plain halving, as it reads one more place.
- **Why only LIKELY:** how long the client's lists are and how cold they lie in the game is assumed. The places (0xCE6680) were not tested, only the turns.

### 4. Matrix times matrix

0x5DD1B0 is in SSE already, called from 192 places. Better SSE brings nothing (1.0 to 1.08), two rows at a time with AVX a factor of 2.6 to 3.3. No joined multiply and add, as that rounds differently. 200,000 products: the same bits.

- **Gain with a doubt:** many of its inputs were written just before in small pieces, and that waiting stays. So 0.2 to 0.4% instead of 0.5.
- **Watch out:** the client's compiler may count on ecx and edx being as before, as this function leaves them alone. A replacement must too. Ask for AVX at run time, else leave the client's.

### 5. Flash: a point through the inverse of a matrix

0x123F5F0 copies the matrix twice, inverts the copy (0x123DDE0) and puts one point through it, all in x87. 84% of it is the question what is under the mouse (below 0xB63B20). Finding 3 of [mainthread.md](mainthread.md) avoids whole questions, and is worth more than making each quicker.

**Not built** (reckoned again on 2026-12-30): 3,940 samples, 0.089 ms a frame, 3,300 of them below the question about the mouse. With `pointer` on about half of those are left, so 0.052 ms in all; 1.8 times as fast saves 0.023 ms of the main thread.

- **Same result:** 3,000,000 cases, a third of them small and many without an inverse. That needs the client's steps to be copied exactly: 53 bits in between, 24 bits where it stores. It holds only if the x87 word asks for 53 bits (0x27F, what Windows and Wine give a new thread). A switch has to check that.

### 6. A cube root by pow

0x746280 makes a turn out of a matrix. For that it takes the determinant to the power of 0.33333334 with the C library's `pow` (0x74630A). Nearly all come from 0x8ABD2A, where the three axes have just been made length 1, so the determinant is 1 but for rounding, unless the matrix is skewed or mirrored.

- **Replacement:** a short series between 0.99 and 1.01, the client's function outside. All 251,658 floats of that range give the same float; 1,000,000 matrices the same turn.

### 7. A few bytes at a time

- `memchr` (0x1195B00, 0.30%): 0xDC24D0 looks for a zero byte in 84, 56 and 40 bytes, for each state. SSE2 is 2 to 6 times faster. Built as part of `odds` (`addons/perf/t_odds.h`), five of the six searches; not tried in the game yet.
- `memset` (0x1197740, 0.27%) and `memcpy` (0x1196EA0, 0.25%): up to 127 and more bytes go through `rep stos` and `rep movs`, which need long to start. 32 to 100 bytes: 2 to 4 times faster with SSE2. From 200 bytes on the client's way is as good or better, so only small ones should change.
- **OPEN:** which sizes the game asks for. That decides about the last two.

## Beside the subject: detail by distance waits for memory

[performance.md](../performance.md) calls 0xD99160 "computation, half of it waiting"; [loading.md](loading.md) "real work". By own time about three quarters are waiting: 1.35% at the thing itself (0xD991CE), 0.83% at its model (0xD98E99), 0.51% at its list of distances (0xD98F6D), 0.16% and 0.14% at two more. It goes through a plain list of pointers (`[0x21554CC]+0x14`, up to 5,000 a frame), the easiest shape there is for fetching ahead. If that saves half to two thirds, as `ahead` did on made-up trees, it is **1.4 to 1.9% of the drawing thread**, more than any arithmetic here. LIKELY, not measured. The things two and more steps ahead may be read only as far as the client reads them itself; the list can lose entries on the way (0xD9929B).

## Looked at and dropped

- **Denormal numbers.** The client's own code sets MXCSR in one place only (0xE4EDD5), where a worker takes over the state of the thread that made it; the other places are in the C library. So nothing was found that switches flush-to-zero on. But on this processor (Zen 5) denormals make additions and multiplications only 1.2 to 1.4 times slower, not a hundred times. Switching it on would change results, also of movement. Older Intel processors pay far more; not measured.
- **Umbra counts a list to its end, only to ask "16 or more?"** (0x14CCEE8 to 0x14CCEF5, 0.62%). Stopping at 16 looks like a gift, but the question itself keeps the lists from growing much beyond 16. The time is the memory.
- **The client fetches keys ahead in steps of 128 bytes** (0xCE6A2A), though lines have 64. With 64 it was up to 10% faster cold in most runs, with no fetching at all between 10% faster and a third slower: too close to the scatter for a switch.
- **Comparing strings byte by byte in Flash** (0x119B4CB, 0.4% main): a third is the first read, the strings are short.
- **FNV byte by byte** at 0xE31591: about 0.03%.
- **Sorting, the allocator:** not noticed among the hottest functions; not searched for further. **Conversions between whole numbers and fractions:** all together 0.13% and 0.07%.
- **Libraries called from 0x8DF000 to 0x8E1FFF** (6% of the main thread, by all signs the physics): not ours to touch.

## Repair as a whole, and how to measure

One switch, "math", with findings 1, 2, 3, 4 and 6; 7 when the sizes are known. Each replaced function compares itself with the client's in the test, as here. In the game: `/perf ab` in a place with many effects and people. 2% is below what one comparison can show, so several rounds, or samples before and after: the shares of the functions above must fall, which is the clearer proof.

What was run: the client's file mapped with its addresses adjusted, x87 word 0x27F, best of 15 rounds, for cold memory the middle of 9, on a computer in use. Times scatter by up to 1.5 between runs, the ratios much less.

## What was built

Tests only (`test/findmath.h`, `test/finddistances.h`), not measured in the game. "Faster" as the client calls it, with our gate before it, on a computer in use.

| Switch | What | Faster | Same result |
|---|---|---|---|
| `distances` | things 64 and their models 32 ahead, asked for at the call at 0xD991E8 | cold 1.7 to 3.7 (about 150 ticks a thing before, as in the game), all in the cache 0.7 to 0.8 | same steps for 1 to 12,000 things, with `lumps` too |
| `math` 1 | the two calls of the particles go to 0x16B31E4 | 18 | 3,000,000 pairs |
| `math` 2 | last step of a skeleton | 1.24 to 1.55 | 100,000 skeletons |
| `math` 3 | turn of a bone, not the place | 1.3 to 1.5 cold, 1.65 warm | 3,000,000 |
| `math` 4 | rows times rows, 148 of 192 calls | 1.4 to 1.6, not the 3 of the study: there it was called without the gate and in a loop of its own | 3,000,000, also written over one of the two |
| `math` 6 | turn out of a matrix, the call at 0x8ABD2A | 2.8 | 3,000,000, and every size from .989 to 1.011 |

- **Only the drawing thread.** The main thread moves and aims with bones and turns, so it always gets the client's own. That gives up 1.4 to 1.9% of the main thread, which shows in about 8% of the frames.
- **Handed to the client's own:** for the remainder everything but plain numbers above zero (so -0 too), results that are no number, bones before their parent, keys 0.2 s or more apart, matrices whose size is not close to 1.
- **Not built:** 5 decides what the mouse is over and gives no frames; 7 needs the sizes first; the places in 3 were never compared.
- **Expected:** `distances` 1.5% of the drawing thread; `math` 0.4 + 0.35 + 0.4 + 0.2 + 0.2, so 1 to 1.5%.

## Not looked at

Worker threads; the code in DXVK (12% of the drawing thread) and in our own DLL; the 0xD05680 step that adds a bone to its pose (0.9%, half of it one cold read); Umbra's test of a box against the view (0x14E5920, 0.5%).
