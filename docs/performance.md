# Performance: where the time goes, and what we could do

Analysis of 2026-12-28, by reading the DX11 client and by measuring one scene from outside on one computer (Linux, Proton Experimental, DXVK, a CPU with fast and slow cores). Nothing here is built. Addresses with base 0x400000.

## What limits it

One thread. The client's render thread was at 92% of a core at about 60 to 65 fps (worked out from thread wakeups, not read), the main thread (which runs Flash) at about 46%, the graphics card at 12 to 27%. The job workers, about 1.5% each, have almost nothing to do. So whatever only relieves the graphics card (upscaling, smaller shadow maps, lower resolution) gains next to nothing here; fewer objects, particles and shadows drawn does.

The profile of that thread is flat, its largest function 3.6%: no single fix makes the game fast. Drawing batches about 26%, deciding what is visible (Umbra) 18%, particles 17%, inside DXVK 23% (upper bounds, they overlap).

Separately, the addon `watch` showed frame rates falling within 10 to 20 minutes in some sessions, for example from 97 to 32. Reloading the UI did not bring it back. The cause is not known; places and fights were not kept the same.

## Worth trying, in this order

| | What | Expected | Risk |
|---|---|---|---|
| 0 | **A measuring addon**: frame times (average, 1% low, longest), processor time of both threads, A/B switching in blocks of 20 s. Everything below needs it | | none |
| 1 | **A preset "Faster"** in our settings: view distance, vegetation, lighting, effects, details, advanced graphics from 4 to about 2, texture filtering as it is. `PrefsMap.xml` says what each step sets; hidden ones (`NPCRange`, `GrassRange`, `LODQuality`, `NumLocalShadowMaps` ...) may allow finer steps | probably the largest | looks |
| 2 | **Keep the render thread on fast cores** (it spent 26% of its time on slow ones), and undo the client's own pin of the main thread to processor 0 on AMD (0xC71890, 0xC71923) | up to 9% less time for the render thread, only on processors with two kinds of cores | low, reversible |
| 3 | **The wait for visibility queries** (0xDA13DC, `GetData` without flushing): let it flush | up to 4%, above all fewer spikes | low |
| 4 | **A frame limiter** in our Present hook: the game has none in its menu and runs unsynchronised | steadier, cooler, not faster | low |
| 5 | **A leak in the game's ability bar**: each dodge leaves a timer behind, 50 calls a second for as long as the bar is loaded, also while it is hidden (`AbilityBar.as` stores it in one variable and clears another) | nothing at first, some after a hundred dodges | low |
| 6 | **Our own side**: `gone()` and `IsInReticuleMode()` once a frame instead of in seven and six clocks, one XML object for `state.xml`, no render target view a frame when nothing is drawn | small | low |
| 7 | Faster hash of render states (0xDC3010) | 2 to 3% | medium |
| 8 | Stopping the game's displays that we hide (`noAdvance`) | small, unknown | medium |

A warning before the 32-bit address space runs out would not make it faster, but might save a crash: 3.7 of 4 GB were used at the highest.

## Would not help

The "4 GB patch" (already set), another allocator, timer resolution, thread priorities, less logging, filtering repeated render states (the client does), async shader patches (the pipeline library does it), moving drawing to other threads (the client forbids it all over).

## Not known

How it is in fights and crowded places, what loading a zone costs, which render passes cost most, anything on Windows, and why the frame rate falls over time.
