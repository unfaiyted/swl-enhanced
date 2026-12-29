# The drawing thread in ordinary frames

Study of 2026-12-29, by reading the DX11 client and from one recording of the drawing thread. Nothing here is built, and nothing was tried in the game. Addresses with base 0x400000. PROVEN means read in the machine code and seen in the samples; LIKELY means one named doubt is left; OPEN means not settled. Gains are always estimates.

## Why the busy stretch is slow

The recording has about 1,830 samples a second, so one sample stands for about half a millisecond. Compared are 1,317 frames between 15 and 33 s (without hitches) and 2,600 frames between 85 and 100 s. About a third of the call chains are broken, mostly inside Umbra, so parts named by their caller are lower limits.

| ms a frame | busy | quiet |
|---|---|---|
| whole frame | 12.5 | 5.4 |
| of it seen in samples | 11.7 | 4.9 |
| the client's own code | 8.71 | 3.69 |
| DXVK (both parts) | 2.33 | 0.74 |
| colour pass | 2.36 | 0.35 |
| particles | 1.65 | 1.46 |
| walk over all groups (0xDA5170) | 0.92 | 0.68 |
| depth draws made from inside Umbra | 0.91 | 0.08 |
| collecting visible things (0xDA1184) | 0.66 | 0.05 |
| Flash | 0.67 | 0.48 |
| lamps | 0.22 | 0.06 |
| shadows | 0.20 | 0.04 |

The same by function, with everything called from it (these overlap with each other and with the table above):

| ms a frame | busy | quiet |
|---|---|---|
| drawing a batch in colour (0xE32480) | 1.38 | 0.18 |
| drawing a batch in depth (0xD9B0E0) | 0.91 | 0.12 |
| the draw call with its state (0xD3B2C0) | 0.85 | 0.13 |
| check values and sorting of a list (0xD9D670) | 0.74 | 0.09 |
| **building a part's block of constants (0xD0B540)** | **0.57** | **0.06** |
| uploading constants (0xDCCB00) | 0.52 | 0.09 |
| finding the shader (0xDBF2F0) | 0.34 | 0.10 |

- **It is the number of things.** In `perf.csv` the drawing time rises by 2.2 to 2.6 microseconds per draw: 5.65 ms at 474 draws, 10.3 at 2,063, 11.3 at 2,637. The wait for the graphics card is 0.02 to 0.23 ms. Particles hardly grow.
- **It is spread out.** The 60 costliest single instructions carry 2.15 ms of the growth, the first 150 carry 2.99. Most are the first read of an object that is not in the cache: group, object, part, material, vertex buffer.
- **Why no switch helped.** Those that were on work on things that do not grow with the draws, or on a small part of each draw. The switches that go for the draws themselves were off: `ahead`, `consts`, `twice`, `instance`.

## Findings

| | What | State | Cost, busy | Gain at most |
|---|---|---|---|---|
| 1 | the block of constants is built a second time at the colour draw | PROVEN | 0.175 ms | 1.4% |
| 2 | the block is declared out of date for every visible part in every frame | LIKELY | 0.41 to 0.45 ms | 3.3 to 3.6%, on top of 1 |
| 3 | lists are walked without fetching ahead | OPEN | part of about 2 ms | not known |
| 4 | shader looked up anew for every batch | OPEN | 0.34 ms | not known |

### 1. Built twice for the same draw: PROVEN

Every part of a model has a block with its constants, textures and samplers (part +0x730) and a byte that says it is up to date (+0x734). 0xD0B540 builds the block and sets the byte (at 0xD0B55B). Nearly everyone asks the byte first. The colour draw clears it instead:

```
E324EB  cmp byte [256471A], 0
E324F2  je  E32541
E324F4  mov byte [eax+734], 0      C6 80 34 07 00 00 00
E3250F  cmp byte [eax+734], 0
E3251A  call D0B540
```

- **Where the value comes from:** 0x256471A is the client's option `MaterialTints`, registered near 0xC56F00 and set by 0xD988E0. It was on: inside 0xD0B540 the branch for tints has 17 samples, the other none.
- **Same inputs:** 0xC63D1E sorts the list and 0xC634D0 draws it right after. The check value for sorting (0xE31560) has already built the block, at 0xE315B5. In between the client changes only a colour in the list entry (+0x50), and the number of the pass from 0x10 to 0. Of the pass numbers the build asks only for 0xD, 0xE, 0xF, 0x29 and 0x2C.
- **How often:** once for every batch in colour. 0.175 ms a frame busy, 0.015 quiet (samples with return address 0xE3251F).
- **The same code** is in 0xE33A90 (clears at 0xE33AFE). It has no samples here.

**Do not simply blank out the clearing.** This looked like the repair and is wrong. Parts of material types 0x1A and 0x1B leave the list building before the place that clears the byte (0xDB99BA, 0xDB99C3), and so do some parts with bones (0xCE1247). For type 0x1B the build reads the time (0xD0B686). For such parts the clearing at the draw may be all that keeps them moving; without it they could stand still.

**Smallest safe repair:** skip the clearing only if the block was built for this very list. Each build takes a running number (0xDC23A0: from 0x270E028 into +0x48 of the inner block, which is `*(part+0x730)+0x10`). Remember 0x270E028 when 0xD9D670 begins. At 0xE324F4, if the block exists and its number is not smaller (compare as a signed difference), leave the byte alone. That is two hooks, and everything after stays as it is.

- **Every way in (looked at since):** 0xE32480 is reached through the table of its class only, from 0xC62D60, and that from 0xC634D0. Three of its four calls (0xC63DB2, 0xC63DEC, 0xC63E07) come right after the sort at 0xC63D1E. The fourth, 0xC632DA, draws the list at 0x27082C8 once more without sorting, so there the client has to build as before. In about 3,000 functions that can be reached from the drawing by direct calls nothing else clears the byte or writes an input of the build; virtual calls were not followed, so parts with an object at +0x330 (called at 0xE324D3) are left out.
- **The number runs round** after 2^32 builds, which takes hours. "Not smaller" alone would then take a block from long ago for a new one. It has to lie between the number at the start of the sort and the present one.
- **"Same inputs" is not quite true:** the build changes the part. It sets bit 7 of +0xE0 when +0x2B8 is above 0.5 (0xD0F4CA), after having used the old one, so the second build can differ from the first. The passes 0xD, 0xE and 0x2C also ask for textures that may be loading. Both have to be built as before.
- **Built** as the switch `onceonly`, with these exceptions ([performance.md](../performance.md)).
- **Test outside the game:** the stub with made-up blocks: built before the list, after it, no block, the number wrapping round.
- **In the game:** the client counts all builds at 0x21556DC (raised at 0xD10205, read and cleared once a frame near 0xC9331B). Reading it before it is cleared shows directly how many builds are saved. Then frame time on the same spot, switch on and off.

### 2. Out of date in every frame, without looking: LIKELY

While collecting, 0xDB9790 clears the byte for every ordinary part it lists:

```
DB9B60  mov   byte [ebx+734], 0    C6 83 34 07 00 00 00
DB9B67  movss [ebx+7E0], xmm0
```

The same is at 0xCE13BC for parts with bones. The value at +0x7E0 is the height at which water cuts the part off. Without such water it is always the same constant, -1000 (0x1A7DE00). A few lines earlier the same function does it properly for another value (0xDB9987 to 0xDB99AA): compare, and clear only on a change. The setters of a part's values clear the byte themselves, so the block was meant to live longer than a frame.

- **Cost:** the builds at sorting time are 0.41 to 0.45 ms a frame busy and 0.05 quiet (return address 0xE315BA). Making the block ready and its check value come on top, but are small.
- **Smallest repair:** at both places clear the byte only if the new +0x7E0 differs from the old one.

**What speaks against it.** The build also reads things whose change does not clear the byte:

- 0xCD8D30 writes the surroundings' reflection (+0x340, +0x350) into every part and does not clear. It is passed on as a function pointer at 0x923F62. A repair has to clear there too.
- Flags of the parent object (through 0xDA3F50, read at 0xD0D96A).
- The options 0x1B96AE4 and 0x256450D, the render target 0x21554E0, and the surroundings through 0x256470C.
- The number of the pass, for 0xD, 0xE, 0xF, 0x29 and 0x2C. These have to go on building every time.

Followed and harmless: 0xD09EE0, which sets the material, does not clear, but both its callers do (0xCDAA10 itself, 0xD20604 through 0xD09E70). Not followed: 0xD01120.

**Before anything is skipped, let it watch:** build as today, compare the block's check value (0xDC3010) with the one before, and count for how many parts it changed although +0x7E0 and all known inputs did not. Only zero, over several zones, a change of the time of day and of the options, makes this finding PROVEN. The danger is a wrong look that stays: old light, old tint, old reflection.

**Built:** the switch `keepblocks`, another way than above: it leaves the clearing alone and compares everything the build reads. `blocks` watches whether that is right. In the game 97% of the builds brought nothing new, and 351 of 4.3 million came out differently though nobody had cleared, so the smallest repair above would have been wrong. The build also reads two numbers of the parent that were missing above: +0x258 in pass 0x29 and the byte at +0x229 in pass 0xF; and the width and height of the picture drawn into. All in [performance.md](../performance.md), "Blocks built for nothing".

**Together with 1:** the guard of finding 1 would build again every block that is older than its list, and with that undo the gain here. `keepblocks` therefore gives a kept block a new running number.

### 3. Fetching ahead over the lists: OPEN

About 2 ms of the growth in the client's own code are first reads. `ahead` does this for the walk over the groups. The same could be done where parts are collected (0xDBA1A0, 0xDB9790, 0xCE1560; the chain part, material, type at 0xDBAA4B to 0xDBAA5B alone costs 0.15 ms) and over the list before check values and drawing. It changes no result, only when memory is asked. How much of the 2 ms can be reached is not known: many reads hang on one another. First see what `ahead` brings.

### 4. The shader is looked up for every batch: OPEN

0xDBF2F0 puts together a key, masks it for up to six shader stages, and searches for each. 0.34 ms busy, 0.10 quiet. Keeping the last answer for the same key would be possible in principle. How often a key repeats, and when shaders are exchanged behind it, was not studied.

## Earlier verdicts, seen from this stretch

- `ahead`: the walk is 0.92 ms here, 7.3% of the frame. That is the upper limit; the switch saves a part of it. It was not on.
- `consts`: uploads are 0.52 ms here, about 4%, the upper end of the earlier estimate.
- `twice`: the depth draws are 0.91 ms here against 0.08. It touches only the large fixed models among them.
- `instance`: it goes for the largest part (1.38 and 0.91 ms), but not all of that can go away.
- "The profile is flat" still holds. Finding 1 and 2 are the only clear repeated work found that grows with the draws.

These four can be measured now, without building anything. They overlap, so their gains must not be added up.

## Looked at and dropped

- **Textures and samplers uploaded twice for parts drawn "per instance":** no, 0xDD5240 replays only the constants of the vertex shader.
- **Check values and sorting left out, since instancing is off:** no, the order also saves changes of state between batches.
- **Groups marked as changed in every frame by 0xDBA1A0:** no, only on a real change; the follow-up work has hardly any samples.
- **State set twice at the draw call:** no, 0xD43170 compares with what was set last and passes on only differences.
- **Waiting for the graphics card for each draw:** no, 0.02 to 0.23 ms for the whole frame.

## Not reached

The many small batches inside Umbra, each with its own sorting; what the shadow passes leave out and what not; things too small to see that are drawn all the same.
