# The client's housekeeping and timing

Review of 2026-12-29: everything in `SecretWorldLegendsDX11.exe` (base 0x400000) that happens after a time, at an interval or up to a limit. From the machine code and from 170 seconds of stack samples of one scene (one sample = 0.5 ms; 310,784 of the drawing thread, 173,952 of the main thread, about 22,800 frames). **Nothing here is built or measured in the game.** Samples do not see a thread that sleeps, and they show one scene, not a change of zone.

The pattern looked for is the store of unused files (0x94D8B0, see "Keeping files" in [performance.md](../performance.md)), whose limit in time mixes up its units. **No second mistake of that weight was found.** What was found:

| | What | Where | State | Cost | At most to gain |
|---|---|---|---|---|---|
| 1 | The UI is asked three times a frame what is under the pointer, also when it rests | 0xB1B78E, 0xB1B823, 0xB1E317 | PROVEN | 7.5% of the main thread, 0.29 ms a frame | 3.4% of the main thread, 0.13 ms a frame; no frames while the drawing thread sets the pace |
| 2 | The time limit for finishing loaded files is 10 seconds a frame | 0x94A9D3 | PROVEN that it never limits; that 10 ms was meant is LIKELY | 0.04 s in 170 s | nothing in this scene; loading not measured |
| 3 | Each call to NVIDIA's library looks up `nvapi.dll` by name again | 0x14F78F0 | PROVEN | 0.11% of the drawing thread, 0.008 ms a frame | the same; too little for a switch of its own |

## The clocks

| Clock | Unit |
|---|---|
| 0x119670E (`time64`) | seconds. ResourceManager subtracts its start, 0x256178C |
| `timeGetTime` (0x1780940), `GetTickCount` (0x1780204) | milliseconds |
| 0x355D698 (double), 0x355D6B0 (float) | seconds in all, seconds of this frame. Set by 0x9ACC70 from `timeGetTime`, so frames are counted in whole milliseconds and never shorter than one |
| 0x416220 | the same clock x 1,000,000: microseconds |
| timers: 0x9AB7E0 (interval), 0x9AB880 (every frame), 0x9AB910 (stop), 0x9AB9A0 (runs what is due, once a frame) | microseconds |
| 0x9B6BE0, 0x8BE490 | pairs of seconds and microseconds |
| 0x2155528 | milliseconds per tick of `rdtsc`, for statistics |
| 0x2564748 | frames drawn |

## 1. Three times a frame: what is under the pointer?

0xB63B20 calls `CustomHitTest` in Flash (string pushed at 0xB63B84; `GUIFramework.as`: `Mouse.getTopMostEntity(x, y, false) != undefined`). That walks through the elements of the UI. 0xB16900 asks each registered movie in turn, until one says yes. Every frame:

1. A timer without interval (started at 0xB1974E) calls 0xB1E850, that calls 0xB1B6D0 with the stored position and "forced" = 1. There `call 0xB16900` at 0xB1B78E.
2. A few lines on in the same function, 0xB1B823 calls 0xB1AFD0, which at 0xB1B0B7 calls 0xB16900 again with the stored position.
3. The shape of the pointer, 0xB1E260 (called at 0x4213C1), asks at 0xB1E317. It should do so only after a change:

```
b1e276: cmp BYTE PTR [ebx+0x224],0x0     nothing changed: leave
b1e27d: je  0xb1e4c0
b1e283: mov BYTE PTR [ebx+0x224],0x0
...
b1b7e7: cmp BYTE PTR [ebp+0xc],0x0       forced: skip "has the position changed?"
b1b7eb: jne 0xb1b800
b1b81c: mov BYTE PTR [esi+0x224],0x1     "changed"
```

The forced call sets the flag every frame, so the check at 0xB1E276 never holds anything back. Each mouse message (0xB22240, from 0x8D930A) adds steps 1 and 2 once more.

| Samples of the main thread | every frame | mouse messages |
|---|---|---|
| 1. first question | 5,216 | 1,815 |
| 2. asked again | 2,290 | 1,004 |
| 3. shape of the pointer | 2,693 | - |

13,018 in all. Questions 2 and 3 are 5,987 = 3.4% of the main thread. Why the first costs about twice as much as the others is not explained. The cost grows with the number of elements in the UI, ours included.

**Tried to refute.** Asking anew each frame has a reason: windows open and move under a resting pointer. So question 1 must stay, only its repetitions can go. It is not one of our switches. It does not set the frame rate here, the drawing thread does; it counts where the main thread is the slower one.

**Smallest repair.** Lead the two calls at 0xB1B0B7 and 0xB1E317 through a function of ours that hands back the last answer for the same movie and the same position, if it was given in the same turn of the main loop. The first call at 0xB1B78E always asks and fills in the answers. The eight other callers of 0xB16900 and 0xB63B20 stay as they are.

**Built** as `pointer` (`addons/perf/t_pointer.h`, `test/findpointer.h`); not tried in the game yet. In one turn of 32 everything is asked all the same, which says what it is worth and whether an answer would have been another one.

**What could go wrong.** Between 1 and 3 other timers and handlers run, and can open or close a window: the pointer would have the wrong shape for one frame. If an answer were kept over a frame, clicks could go to the world instead of a window, so it must be dropped at the start of each turn, when a movie is added or removed, and on each button message. Movies advance before (0x4211CF), not between.

**Not known yet:** whether a script reaches the UI between 1 and 3 in normal play. A first version should do both, ask and compare, and count the differences.

**Tests outside the game:** the function with a made-up list of movies: same and other position, next turn, list changed, a "no" as well as a "yes". The bytes at both calls checked before changing them. **In the game:** `main_ms`, standing still in the same place, off and on; expected about 0.1 ms, which may be lost in the noise.

## 2. A limit of ten seconds a frame

0x94A810 finishes loaded files on the main thread (called at 0x420F8C, every turn):

```
94a9cb: call timeGetTime
94a9d3: add  eax,0x2710                  now + 10,000 ms
...
94ab85: call timeGetTime                 past it? then leave
94aba3: cmp  DWORD PTR [esp+0x24],0x64   or more than 100 finished
```

10,000 fits 10 ms in microseconds, the unit of the timers; the clock here counts milliseconds. What limits is only the count of 100.

**Tried to refute.** It could be meant as a safeguard against hanging; nothing in the code decides that. In the recorded scene it costs 77 to 80 samples (0.04 s of 170 s) with no cluster: there is nothing to limit.

**Smallest repair:** the four bytes at 0x94A9D4, 0x2710 to 10. **What could go wrong:** files are finished later, changes of zone take longer, things appear later. **Test:** the bytes only. **Measure first:** the longest time inside 0x94A810 during a change of zone. Without a figure clearly above 10 ms it is not worth building.

## 3. Looking up a library by its name

Each of the wrappers for NVIDIA's library first calls 0x14F7890, and that calls `GetModuleHandleA("nvapi.dll")` (0x14F78F0) each time, although the handle does not change. The drawing thread uses them for the depth bounds of lights (0x150F1F0) and one more question per draw (0x1509080, from 0xE0E77F). 345 samples of 310,784 are in 0x14F7890, 310 of them below `GetModuleHandleA`; the calls into the driver themselves take 148.

**Tried to refute.** The lookup is deliberate: it notices when the library was unloaded and loaded anew. That does not happen here. Only computers on which `nvapi.dll` is there pay for it.

**Smallest repair:** the import used at 0x14F78F0 through a function that keeps the first handle that is not zero. **Risk:** small. **Gain:** 0.11% at most, not measurable. Only worth adding to another change of these places. **Built** together with the search of [math.md](math.md), 7, as `odds` (`addons/perf/t_odds.h`); not tried in the game yet.

## Looked at and fine, or fallen

- Shadow maps let go after 300,000 ms (0xD800B0), answers about lamps' shadows after 500 ms (0xE18220, 0xE1CFD0), 0xC87930 every 10 s: units right.
- "Resource takes more than 120 seconds" (0x94C6E0) and the interval of 61 s near 0x94A8xx: seconds on both sides.
- Adjustment to brightness (0xD36B6F, 0xDB05DB): 0.98 to the power of ms x 0.06, right.
- Time for jobs (0x466D10): 5 ms, does limit. Turning of timers (0x9AB9A0): catches up by a few intervals at most.
- All 153 starts of timers: intervals plausible in microseconds. Eight windows have 10 ms, so every frame, among them 0x10E44F2 and 0x11159A0; none appears in the samples.
- Seven places that ask "drawn within the last 2 frames?" with 0x2564748: compare frames with frames.
- The cache of curves for meshes (0xCE824F, 0xCEB270) is emptied above 5 MB when nobody uses it: right, no samples.
- 0x6180D8: a clearing "3 s after the last command" goes on every frame afterwards, as its counter is not set back. No samples, and it belongs to commands in fights: leave alone.
- 0x4364A3: microseconds against the setting 0x25655C0 x 1000. Right if that is in milliseconds, which was not traced. OPEN, no samples.
- Fixed waits: `Sleep(20)` and `Sleep(50)` while loading are what `loadwait` handles; `Sleep(10)` at 0xC607BC and `Sleep(0)` at 0x8DF471 never appear on a stack of the samples, but a sleeping thread would not. Waits with 500 to 10,000 ms (0x97E1CD, 0x976A4C, 0x958023, 0x463E6D, 0x465784) are upper limits for an event, not pauses; read only at the call.

## Not reached

The insides of Scaleform, FMOD, PhysX, Umbra, Awesomium and of the libraries for the network; caches without a clock or a frame number at their side; hit rates of the caches for shaders and glyphs, which need counting in the running game.
