# Performance: where the time goes, and what we could do

Analysis of 2026-12-28, by reading the DX11 client and by measuring one scene from outside on one computer (Linux, Proton Experimental, DXVK, a CPU with fast and slow cores). Nothing here is built. Addresses with base 0x400000.

## What limits it

One thread. The client's render thread was at 92% of a core at about 60 to 65 fps (worked out from thread wakeups, not read), the main thread (which runs Flash) at about 46%, the graphics card at 12 to 27%. The job workers, about 1.5% each, have almost nothing to do. So whatever only relieves the graphics card (upscaling, smaller shadow maps, lower resolution) gains next to nothing here; fewer objects, particles and shadows drawn does.

The profile of that thread is flat, its largest function 3.6%: no single fix makes the game fast. Drawing batches about 26%, deciding what is visible (Umbra) 18%, particles 17%, inside DXVK 23% (upper bounds, they overlap).

Separately, the addon `watch` showed frame rates falling within 10 to 20 minutes in some sessions, for example from 97 to 32. Reloading the UI did not bring it back. Memory does not grow with it, so it is no plain leak. The cause is not known; places and fights were not kept the same. The recording of "Perf" is made to find it.

## What came of it (first round)

Everything is a switch of the addon "Perf", off at first ([perf-addon.md](perf-addon.md)). **Nothing here is measured in the game yet.** The shares are samples of the render thread and upper limits; several overlap, so they must not be added up.

| Switch | What | At most | Reviewed |
|---|---|---|---|
| `instance` | the client's own drawing of equal things in one call, complete but switched off by its makers. Single until the shaders are ready | unknown, the largest lead: draws and uploads for models are 18.5% | twice |
| `cores` | render thread on the fast cores (it spent 26% of its time on slow ones) | 9% of its time, only with two kinds of cores | yes |
| `texlod` | textures of resting things are not sorted anew | 4 to 4.5% | yes |
| `latent` | visibility answers a frame later | 4.4% | yes |
| `views` | the check "is this texture being drawn into" keeps its answers | 3.6% | yes |
| `hash` | quicker check values of render states, kept while they come again | 5% (its loops); less, by how much comes again | yes |
| `checks` | no question which thread this is at every step of drawing | 1.9% | yes |
| `box` | where things lie on the screen, in a tenth of the time | 1.5% | yes |
| `consts` | the numbers of each draw in one large buffer | 2 to 4%, estimated for roughly 3,500 writes a frame | yes, repaired since |
| looks | hidden steps of the game's own detail settings, one switch each | unknown | yes |
| `loadwait`, `scratch`, `smallcache` | against stutter, not for more frames | | yes |
| `query` | **does nothing**: DXVK flushes either way for these queries. Kept as a control for the comparison | 0 | yes |

Dropped after a close look: threading particles, visibility or batches (shared lists that cannot be proven safe), a lower rate of particles (could delay markings of attacks on the ground), skipping the advance of the hidden ability bar (it could come back half set up), one XML object for `state.xml` (broke buying), skipping equal constants (some code writes past the client's copy).

### Second round

Where the time of the render thread goes, from one recorded scene (inclusive, the parts overlap): particles 19.6%, visibility 13.5% (with its queries and depth passes about 22%), colour pass about 23%, depth 8.9%, lamp shadows 6.5%, sun shadows 3.3%, Flash 4%. No single function takes more than 3.6%.

| Switch | What | At most | Reviewed |
|---|---|---|---|
| `consts` | numbers for drawing go into one large buffer instead of new memory for each draw | 2 to 4% (estimate) | twice |
| `hash` | now remembers what comes again, and rests where little does | 2 to 3%, depends on the scene | twice |
| `checks` | 733 questions "is this the right thread?" are jumped over | 1.9% | yes |
| `box` | the box of a thing on the screen, same result in a ninth of the time | 1.5% | yes |
| `twice` | large fixed models are drawn into the depth once; the client does it twice in a row | 2 to 3% | yes |
| `shade` | no lamp shadows of figures whose shadow cannot reach the picture | below 6.5%, only near lamps | yes |
| `lampfar` | no lamp shadows of figures beyond 30 m | looks | yes |
| `first` | the two main threads go first on a busy computer | 0 to 10%, nothing on an idle one | yes |
| `passes` | changes nothing, times the parts of a frame | | twice |

Closed in this round: another allocator (0.2% of the render thread), locks (no contention seen), a deeper queue between the threads (needs a second copy of everything to draw), effects hidden by walls (the client's data does not tell smoke from a marking that warns of an attack), sun shadows in turns (distant ones are kept already), lamps in turns (they share one texture), anything in Proton or DXVK's options.

**Is 30% possible?** Not known until it is measured. The gains overlap and must not be added up: `instance` removes draws that `consts` and `hash` make cheaper. Without `instance` it is unlikely. What to build next should follow from measurements (`passes`), as the obvious places are used up.

A warning before the 32-bit address space runs out would not make it faster, but might save a crash: 3.7 of 4 GB were used at the highest.

## Would not help

The "4 GB patch" (already set), another allocator, timer resolution, thread priorities, less logging, filtering repeated render states (the client does), async shader patches (the pipeline library does it), moving drawing to other threads (the client forbids it all over).

## Not known

How it is in fights and crowded places, what loading a zone costs, which render passes cost most, anything on Windows, and why the frame rate falls over time.

## Measured in the game, 2026-12-29

Agartha, standing still, Ryzen AI 9 HX 370 and RTX 5070 Ti Laptop under Proton, one evening on one computer:

| | without | with | |
|---|---|---|---|
| `query` (control) | 74 fps | 74 fps | no clear difference (-2.1 to +2.7%), as it should be |
| `all` | 76 fps | 90 fps | **+18.4%** (+16.0 to +20.9) |
| `cores` | 74 fps | 74 fps | no clear difference (-2.7 to +4.9%) |

The graphics card was about 30% busy, so the drawing thread sets the pace.

**The stutter once a second was the Flash engine's garbage collector.** While a story scene had unloaded all windows the long frames stopped; with only our UI unloaded (`/setoption SwlPadBar false`) they went from 72 in 30 seconds to 0, the slowest 1% from 19 to about 60 fps, and the main thread from 5.2 to 2.0 ms a frame. Samples of the main thread (4,000 a second, 25 seconds, 28 long frames of 58 to 71 ms) had 76% of these frames in the collector at 0x11BE7A0, called from 0x1334C30, which decides once a frame. It counts objects that may belong to a ring (`+0xC`), and cleans up above a limit (`+0x3C`, here about 1,550, never below `+0x58`, 1000). That was reached every 0.7 to 1 second; each time it walked through our whole UI and freed 280 to 480 objects.

Two changes: `SwlPadBar.poll` and `SwlPadLogin.poll` made a new `XML` for each question whose `onLoad` held it in turn, a ring each time, and now use one object for all; and `src/sweep.h` lets the collector run only in a quiet moment.

Also seen: the first visit to an area compiles shaders (22 in half a minute, frames of 90 to 130 ms); a change of zone ends with about 2 seconds in which the windows are loaded, ours among them; open addresses fall with new areas (1,177 to about 640 MB in 50 minutes) and then stay about there, also with our UI unloaded.

**Every element of a window costs time, also while the window is closed.** The Flash engine keeps a short list of what moves; each time a script anywhere sets or deletes an `onEnterFrame`, it goes through all elements (0x123E5A0) to make that list anew: 4 to 5 ms with our UI, up to 13, and 1 ms without it, 85 times in 50 seconds of running. It also walks a list in every frame that had about 4,700 entries with our UI and 40 without, most likely the text fields. Standing in the hub the main thread needed 6.6 ms a frame with our UI and 4.1 without. So a window has a constructor for what must be there from the start (state, signals, its clock) and `make()` for its parts, called by the first `show(true)`. New windows are to do the same; the scene `elements` counts and has a limit. `ui/SwlPadIdle.as` takes away what has been closed for five minutes (one minute while more than four are built) and puts a new, empty window in its place, so what a window has to remember for longer belongs in the settings or a static; its `stop()` must leave nothing behind. A new window goes into its list, unless it keeps track of something while it is closed.
