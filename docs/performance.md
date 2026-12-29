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

So far this does not add up to 30%, unless `instance` turns out to help a lot.

A warning before the 32-bit address space runs out would not make it faster, but might save a crash: 3.7 of 4 GB were used at the highest.

## Would not help

The "4 GB patch" (already set), another allocator, timer resolution, thread priorities, less logging, filtering repeated render states (the client does), async shader patches (the pipeline library does it), moving drawing to other threads (the client forbids it all over).

## Not known

How it is in fights and crowded places, what loading a zone costs, which render passes cost most, anything on Windows, and why the frame rate falls over time.
