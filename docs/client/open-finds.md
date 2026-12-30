# What was found and is not built yet

Gone through on 2026-12-29: all studies in this folder, `visibility.md` of its branch, and [performance.md](../performance.md), against the switches there are (`addons/perf/tweaks.h`, 60 at that time; there is room for 128 now). Listed is what is PROVEN or LIKELY and was neither built nor dropped for a good reason. Costs are those of the studies: ms a frame of 7.6 ms, from samples older than most switches. "Both" means that both main threads stand meanwhile, so it counts in every frame; "main" shows in the frame rate only in about 8% of the frames ([mainthread.md](mainthread.md)).

**In short: nothing large is left that is certain.** What is left on the threads that make a frame is 0.01 to 0.13 ms each. The largest single gain is not speed but addresses: 88 MB of stacks nobody uses, only under Wine. "Built" means: a switch of Perf, off by default, with tests against the client's code, not measured in the game yet.

## To build, in this order

| | what | where | from | state | gain, estimate | risk |
|---|---|---|---|---|---|---|
| 1 | What is under the pointer is worked out three times a frame, and twice more for each message of the mouse, for the same place | 0xB1B0B7, 0xB1E317 | [mainthread](mainthread.md) 3, [housekeeping](housekeeping.md) 1 | PROVEN, **built: `pointer`** | 0.11 to 0.13 ms, main | low: the shape of the pointer one frame late |
| 2 | Copying for the drawing thread lets go of all meshes of a model and takes the same ones again | 0xCBC08E, 0xCBC218 | mainthread 2 | PROVEN, **built: `held`** | about 0.02 ms, both | low, if the list is compared first |
| 3 | A zero byte is looked for with the C library's slow way, for each state of drawing | 0xDC24D0 | [math](math.md) 7 | PROVEN, **built: `odds`** | 0.010 to 0.015 ms, drawing | very low |
| 4 | `nvapi.dll` is looked up by name at every call | 0x14F78F0 | housekeeping 3 | PROVEN, **built: `odds`** | 0.008 ms, drawing; only with an NVIDIA card | very low |
| 5 | Wine gives each thread a third stack of 1 MB that nothing runs on | our own `DLL_THREAD_ATTACH` | [addresses](addresses.md) 2 | PROVEN, **built: `stacks`** | about 88 MB of addresses; nothing under Windows | middle: Wine's memory |
| 6 | When memory runs out the client tidies Windows' heap, not its own | 0x403308 | [memory](memory.md) 4 | PROVEN, a note only | perhaps a crash less, no speed | low to middle: runs when things are bad already |
| 7 | Pools for small blocks are made too large | table 0x191AE8C | addresses 9 | cause PROVEN, size a guess; a note only | about 40 MB | low, but `/perf heaps` has to say first which sizes |
| 8 | Flash: a point through the inverse of a matrix | 0x123F5F0 | math 5 | PROVEN, **not built** | 0.04 ms, main; 0.023 with `pointer` on | low, same bits |
| 9 | Does the camera stand inside this character? Asked with the place of a bone at any distance | 0x9C35C0, 0x4E2980 | mainthread 6 | PROVEN, **built: `camera`** | about 0.035 ms, main | low: it never worked out bones in the samples |

3 and 4 are too small for a switch each, and only four places are left: they go together.

## Needs a count or a recording first

| what | from | why not now |
|---|---|---|
| Characters nobody sees are animated in full up to 100 m | mainthread 5 | bones carry effects, and one of them may warn of an attack. Nobody knows how many are out of sight. At most 0.26 ms, main |
| Keep the picture of the UI while it does not change | [less](less.md) B | 0.2 ms, drawing, above 100 frames a second only. Ends if the client's own UI blends in one of five ways all the time; a cast bar could stand still. Days of work |
| Which tiles of the sun's shadow, chosen anew in each frame | less, "Small or doubtful" | under 0.1 ms, and only while the camera rests completely |
| `memset` and `memcpy` of 32 to 100 bytes | math 7 | which sizes the game asks for is not known; no caller above 0.1% |
| Parts of a draw list fetched beforehand | [lists](lists.md) 3 | `cold` counts it |
| More than 100 files a turn | [data](data.md) 3 | `starts` counts it |
| No margin between loading a step of detail and letting go | [loading](loading.md) 3 | whether things flip is not known |
| Fewer workers of the job system | addresses 4 | up to 64 MB, but how often more than 7 have work is not known |
| Cutting empty pieces out of the client's heap | memory, "Ways to give empty memory back" | the most of all, and the most dangerous: a mistake shows up later as a crash somewhere else |

## With somebody else

| what | where |
|---|---|
| groups that tell their news ([less](less.md) A), the water's answer (D) | branch `study-less` |
| order of drawing, Umbra's counters and questions | `study-visible2` |
| large pages | `study-platform` |
| 25.6 MB of shaders `shaderroom` leaves (addresses 10), the lookup for each batch ([shaders](shaders.md) 4), the save every six minutes (5) | `review-shaders` |
| new looks taken in while both threads stand (mainthread 4) | `review-loading`, `study-models` |

## Not to be built, for a reason that stands

- **The limit of ten seconds a frame** (housekeeping 2): 0.04 s in 170 s, nothing to limit.
- **The buffer for rain that is never freed** (memory 5): an older mask may still read it.
- **Skeletons in effects at 60 a second** (less C): a growing marking could come a frame late.
- **Bones of the main thread with our quicker sums** (math 2 and 3): 0.05 to 0.07 ms, main. The result is the same to the bit in the test, but these bones move and aim, so the client's own stay.
- **libdeflate, the map of layouts, a work area of our own** ([second-reading](second-reading.md)): too little, or unsafe.
- **MD5 of each file** (data 4): it repairs a damaged installation.
- **A launch option with `ulimit`** (addresses 4): 48 to 56 MB, but a driver's thread that needs more crashes the game. Not a switch; for the user to decide.
