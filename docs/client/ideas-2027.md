# New ideas for speed, 2027

A look at places nobody had looked at, after everything in [performance.md](../performance.md), [trials.md](../trials.md) and this folder. Client v2.4, base 0x400000. Only the client's file was read; the game was not started. PROVEN: read in the code. RECKONED: from numbers measured earlier. OPEN: not known.

Nearly all work so far was measured on one fast computer with an SSD under Linux. Three of the ideas here are about the others: real Windows, a hard disk or a memory card, and somebody who does something else beside the game.

## In short

| | Idea | For whom | Gain | Risk | State |
|---|---|---|---|---|---|
| 1 | Loaders read side by side | Windows | OPEN; shorter loading if loaders meet at one file often | small | built: `beside`, off |
| 2 | Read what a zone needed last time beforehand | hard disk, memory card, first visit after a start | OPEN; nothing if the files are in memory | small | built: `foresee`, off |
| 3 | Fewer frames behind another window | everybody who switches windows | cooler and quieter, other programs get the card; no fps in the game | none known | built: `resting`, off |
| 4 | The newer way to hand a frame to Windows ("flip") | Windows, in a window | up to a frame less delay | a black picture | advice for players, below |
| 5 | Count what the main thread writes to the disk | everybody | OPEN, for single hitches | none, it only counts | not built |
| 6 | Tiny numbers near zero count as zero | older Intel processors | OPEN | breaks the rule about who is seen, see below | not built |
| 7 | More loaders on 4 cores | 2 to 4 cores | OPEN | they take time from the two main threads | not built |

## 1. Loaders read side by side: `beside`

**PROVEN.** Each of the 34 files `NN.rdbdata` is opened once (0x96AAEF, 0x968D8D, through 0x872B70 with 0x2B00): read and write, random access, and **without** `FILE_FLAG_OVERLAPPED`. Every read (0xF9A040, and in it 0x8732A0) gives its place in an `OVERLAPPED`, but that does not change the kind of handle. On such a handle Windows lets one read through at a time and holds the others until the disk has answered. Up to 12 loaders read, and sometimes the main thread; whoever wants something of a file in use waits for somebody else's disk time first. Wine does not hold them up. This was the open question in [data.md](data.md), "Reading".

**Built** in `addons/perf/t_disk.h`, at the one call 0xF9A080. Who finds the file in use reads with a handle of ours, at most 7 for each file, opened when first needed and checked to be the same file. If anything is odd or the read comes back short, the client's own function does it.

**OPEN:** how often two meet at one file. `/perf` says it, also under Wine: "wanted a file that somebody was reading". Few of them: no gain. OPEN as well: a virus scanner may look at a file of 1 GB when our handle is opened, and one loader waits for that; "the longest" in the line would show it. On Windows, compare the ms of "read it at the same time" with the switch on against "the client's way" with `foresee` alone on.

## 2. Read beforehand: `foresee`

**PROVEN.** The client asks for each entry by itself, in the order in which the scene wants it, with up to 12 loaders. For a hard disk that is a jump for each entry, about 10 ms. The same bytes in order of their place are mostly one long read.

**Built** in `addons/perf/t_disk.h`, the thinking in `foresee.h`. For each zone it writes down number of the file, place and length of what was read (`files_<zone>.bin`, up to 40,000 entries, 640 KB; numbers only). When the zone loads again, a thread of ours with low priority reads the same places forwards through the files, and throws the bytes away; the client then finds them in the system's memory. What was wanted while loading comes first, the rest after it at half speed, and as soon as the world is there everything at half speed. At most 1 GB and half of the free memory, and not twice within 20 minutes.

Which zone is coming is known from the client's number, or sooner from its first reads: 12 different entries that only one known zone wants while it loads.

**What it cannot do:** the first visit gains nothing. With the files in memory, or on a fast SSD, it is work for nothing; its reads and the client's then compete for a short time.

**How to measure:** start the computer anew, or drop the system's cache; load the same zone with and without. `/perf` compares the game's own reads of what was there with the others.

## 3. Fewer frames behind another window: `resting`

**PROVEN.** Minimised, the client works only every 500 ms (0x421071). Behind another window it draws at full speed. `resting` holds the frames there to `RestFps` (30), with the exact wait of `limit`. Not if the player left during a fight or a loading screen; what begins while he is away is not noticed, as the core reads the UI's words only while the game is in front. When the game is in front again, the next frame is a normal one.

## 4. How a frame is handed to Windows

**PROVEN.** The swap chain (0xC74020 to 0xC740BE) has two buffers, no multisampling and `SwapEffect` 0, the old way: in a window Windows copies each frame, and shows it with its own picture of the desktop.

Changing it to the newer way in `src/loader.cpp` looks like one number, but with that way each `Present` takes the back buffer out of the context. The client keeps its own notes of what is bound (0xD43170) and would not bind it again: LIKELY a black picture. It would need the binding done anew after every `Present`, and a format that allows it, which was not looked up.

**Windows 11 can do this without us:** Settings, System, Display, Graphics, "Optimizations for windowed games". It is made for exactly these games. That is worth a line in the advice for players, once somebody has tried it with this game. Under Wine, DXVK does it its own way.

## 5. What the main thread writes

`reads` counts what the main thread reads. What it **writes** was never counted: each line of the log is one `WriteFile`. A virus scanner or a busy disk can turn one write into many ms, and it does: 384, 231 and 40 ms seen on 2026-12-31. **Built: `logwait`**, see [mainthread.md](mainthread.md#the-log), which also counts these waits. (`OutputDebugStringA` at 0x46093D, named here before, is only called with `Win32Debug` in the client's settings, and then instead of the file: nothing to save.)

## 6. Tiny numbers

Processors work out numbers below about 1e-38 in a slow way, 100 to 150 cycles each on older Intel ones. The client never switches that off (only 0xE4EDD5 touches the setting). [math.md](math.md) dropped it because the processor measured there hardly minds. A setting only for the drawing thread would leave movement alone, but the search for what is visible (Umbra) runs on that thread, and a number that becomes zero could turn an answer. That is against [the rule about who is seen](../performance.md#the-rule-about-who-is-seen-read-this-before-you-build). It could only be done for parts that have nothing to do with the search, such as particles. First somebody with an old Intel processor would have to show that such numbers occur.

## 7. Loaders on small processors

The client takes half as many loaders as there are processors: 2 of 4. Loaders mostly wait for the disk, so 4 could be better there, and with `beside` they would also get to read. But unpacking needs a core, and the two main threads want theirs. Only worth it if `starts` on such a computer shows loaders busy all the time while files wait.

## Looked at and fell

- **Delay in the network:** the client sends small packets at once already (`TCP_NODELAY` at 0x569593, 0x8BD0E0, 0x8BD162, 0x95CBB1).
- **Longer or shorter waiting in a loop at locks:** the two main threads hardly ever wait for each other at a short lock, and the lock for drawing is held for a whole picture.
- **The large files put into the order in which zones need them:** it would write into the game's files, and the next update would undo it. `foresee` gets most of the same without that.

## What to try first

1. `beside` for one evening with a few changes of zone, also under Linux: the line of `/perf` says whether loaders meet at all.
2. `foresee` on a computer with a hard disk or a handheld with a memory card.
3. `resting` whenever wanted; there is nothing to measure but the fan.
