# The client's main thread: what it does for nothing (study, 2026-12-29)

From the client's machine code and 170 seconds of samples of both threads (2,000 a second), 584 lines of `perf.csv`. Nothing is built or tried in the game. One run, one computer, a route through several places. Milliseconds are means over 22,225 frames (7.64 ms each) unless it says otherwise; one sample is 0.5 ms.

## What counts, and what does not

A frame of the main thread is 3.85 ms of work and then waiting. Frames told apart by the steps of the loop, with "limits" meaning that it paused for less than 1 ms in all:

| length of the frame | frames | main thread works | it limits |
|---|---|---|---|
| below 7 ms | 12,404 | 3.2 ms | 10% |
| 7 to 10 | 6,021 | 4.7 | 7% |
| 10 to 14 | 2,955 | 5.8 | 2% |
| 14 to 20 | 758 | 7.3 | 3% |
| 20 to 30 | 76 | 9.2 | 0% |
| above 30 | 9 | 15.4 | 0% |

So what is saved on the main thread alone shows in about 8% of the frames. **There is one exception: the handing over (0xC601A0, called at 0x421408).** The main thread waits for the drawing thread, then carries out orders and copies the state of everything drawn, and only then lets the drawing thread go on. In all pieces of it longer than 0.5 ms there is not one sample of the drawing thread. Every microsecond there is a microsecond of the frame, in every frame.

| part of the handing over | ms a frame |
|---|---|
| Present and what goes with it (0xC5FC50) | 0.04 |
| orders put off until now (0xC92960) | 0.10 |
| copying, 0xCBAA20 (`Thread Sync Time`, `c_sync_ms`) | 0.28 |

`c_sync_ms` in `perf.csv`: median 0.38, a tenth of the lines above 0.85, up to 1.46 ms; 3.7% of the frame in the middle, and about that in empty and full places alike.

## Findings

| | what | where | state | cost | gain | helps |
|---|---|---|---|---|---|---|
| 1 | "Are all textures there?" asked for each mesh of each model in every frame, also long after the answer was yes | 0xCBC03F, 0xCDB720 | PROVEN (gain: estimate) | 0.11 ms, both threads stand | about 0.09 ms, 1.2% more frames | **steady frames** |
| 2 | The rest of the copying waits for the memory, one place after the other | 0xCBAA58, 0xCBB300, 0xCBC060 to 0xCBC269 | cost PROVEN, gain LIKELY | 0.17 ms, both stand | 0.05 to 0.09 ms, about 1% | **steady frames** |
| 3 | Where is the mouse over Flash: worked out up to five times a frame for the same place | 0xB63B20 | PROVEN | 0.29 ms, main | 0.13 to 0.17 ms, main only | processor time |
| 4 | New looks of characters are put on while both threads stand | 0xD1A630 | cost PROVEN, repair OPEN | up to 10.5 ms in one frame, 13 frames of 2 ms or more in 170 s | not known | long frames |
| 5 | Characters nobody sees are animated in full up to 100 m away | 0x8F97DE to 0x8F994A | rule PROVEN, share OPEN | at most 0.26 ms, main | not known | processor time |
| 6 | For each character: does the camera stand inside it? With the place of a bone, at any distance | 0x9C35C0, 0x4E2980 | LIKELY | 0.054 ms, main | up to 0.05 ms, main only | processor time |

### 1. The question about textures

For each model on the list of things to copy (`DeferredModelInstance::Sync`, 0xCBC020, also used by static models and CAT models):

```
cbc03a push eax                       ; the model
cbc03f call 0xcdb720                  ; are all meshes ready?
cbc044 mov  BYTE PTR [edi+0xd8],al    ; the answer, kept in the copy
```

0xCDB720 goes through all meshes (`[model+0x254]`, `[model+0x258]` of them), reads the material (`[mesh+0x7C4]`) and calls its function 5. For `FMEMaterial_c` that is 0xD938B0: through 16 places for textures, is the texture (type 0xF698D) still the stand-in at `[0x21554D8]+0xA0`?

**Who reads the answer:** only 0x923237 (`VisualMesh_t::IsFinishedLoading`) and 0x8FBFD5 (`VisualCATMesh_c::IsFinishedLoading`); the log texts beside them give the names. Both want to know whether something new is ready to be shown. All other places that read a byte at +0xD8 were gone through by what is around them; none has this object.

**Cost:** 4,998 of the 12,634 samples in the copying, 40% of it, 0.112 ms a frame and 0.09 to 0.14 in every tenth of the run. Nearly all of it waits for memory: 2,169 samples at the read of the material, 1,069 at its class table, about 1,250 at the textures.

**Attempts to refute it.** Does the question do something besides? No: 0xD938B0 only reads, and 0xCD9580, called on a no, only returns a pointer that nobody takes. Would the waiting only move to the next step? In part: the reads of the number and the list of meshes (442 samples) are needed right after, so 4,556 are left. The next loop reads the mesh at +0x2C, another line of the cache, and pays for that already now. Can a yes become a no? Yes, when a character that is already there gets other meshes. Do our switches cover it? No.

**Repair:** the call at 0xCBC03F (`E8 DC F6 01 00`) leads to a few instructions of ours: if `[edi+0xD8]` is 1 and `(frame number at 0x2564748 + (edi >> 4)) & 7` is not 0, return 1 (`ret 4`); else jump to 0xCDB720. A no is asked again in every frame as before. The original may change eax, ecx and edx, so ours may as well. New copies begin with 0 (0xCBB548), so anything new is asked at once and in each frame until it is ready.

**Built as `asked`** (`addons/perf/t_asked.h`), with these differences. The copy still has the list of meshes of last time at +0xE0, with a hold on each, so another mesh is seen by comparing and asked about at once; that reads only what the client reads right after. The number of the frame a copy was last seen in is kept in the two unused bytes behind the answer (+0xDA); a copy that was not in the last frame is asked at once. The turn comes from the address times a large odd number, as `edi >> 4` might fall on the same few frames. What is left to the 8 frames: the same mesh with another material or texture.

**What a yes that is too old does.** The two functions are entry 0x28 of the tables of the visuals. Found callers: a character's own question (`n3VisualDynel`, entry 0x7C, 0x52F6D0), effects that wait for their figure (0x6A8F76, 0x6A909E, 0x6AA675), the show of a character that says "Loaded" (0x5C87FB), something that goes on once a thing is ready (0x93B898), the ground of a zone (0x7364B9). They were found by the shape of the call, so there may be more. All of them wait for a yes, so an old one can only let something begin up to 7 frames early, never late. A visual that is new has a new copy, which begins with no. Fixed models that are ready leave the list for good, and the client itself never asks about those again.

**With `spread` and `texkeep`.** `spread` lets the real texture come later: the answer stays no that much longer and is asked in every frame, as without `asked`. `texkeep` lets it come earlier. A texture can also go back to the stand-in, when the client gives up its full version (0xD6CCB0, at 0xD6CDC5), with or without these switches; then the small one is put in right after, as far as the code shows. Only if there were none would the yes be wrong, for up to 7 frames.

**What could go wrong (as first planned, without the comparing):** a character that changes clothes may count as ready up to 7 frames (0.1 s) too early and be seen with the stand-in texture for that long. Every fourth frame instead of every eighth halves that and saves 0.077 instead of 0.09 ms.

**Test outside:** the piece of code alone, with made-up models: a no is always asked, a yes once in 8 numbers, each model in another frame, registers and stack as they were. `findperf` for the place. **In the game:** `/perf ab`, frames per second, and `c_sync_ms`, which has to fall by about a third; the second is the clearer proof, as 1.2% is within the noise of a short comparison.

### 2. The rest of the copying

A tree (`std::set`, `[0x2564434]+0x18`) holds what is copied: animated models, particle systems, lights, trails, and static ones until they are ready. For each: the tree's node, the copy, its class table, then five or more places of the original, then the list of meshes. Of the 7,600 samples left after 1, the largest are all at instructions behind a read of a new place: 0xCBB312 1,016, 0xCBAA5D 777, 0xCBC209 762, 0xCBC32D 568, 0xCC2743 406, 0xCBAA78 304.

Besides, for each model all meshes it held are let go and the same ones taken again (0xCBC08E and 0xCBC218, `lock xadd` on each mesh): about 0.02 ms of 0.034 would go if the list were compared first. Built as `held` (`addons/perf/t_asked.h`); not tried in the game yet.

**Repair:** at 0xCBAA58, under the lock that is held there anyway, first go through the tree and note the entries, then call function 2 of each as the client does, with the places of the entries ahead fetched beforehand, as in `ahead` and `walk`. The drawing thread stands, and nothing is added or taken out in between: both happen through orders (0xCBAB70, 0xCBABD0), carried out before. The client still copies everything itself, in the same order.

**What could go wrong:** pointers to follow for the hint must be read, not only named, so only what the client reads as well; a wrong offset would read a bad address. **Why only LIKELY:** the gain, a third to a half of 0.17 ms, is taken from what such hints brought elsewhere, not measured. A test with a tree of the same shape in memory would tell before the game does. Build after 1, as 1 takes away the longest chain.

**Built as `copies`** (`addons/perf/t_copies.h`), more simply: at the call of the whole part (0xC602B5), under the same lock, one way through the tree that only asks for the places, and then the client goes as always. On a made-up tree with the client's own way through it and a copying like the client's (400 things with 4 meshes, all over the memory, `test/findcopies.h`): 0.046 to 0.081 ms became 0.031 to 0.040 in seven runs, the hint included, so half to two thirds of the time. How cold the memory is differs from run to run on a busy computer; in one run, compared by the mean instead of the middle, there was no gain (0.086 and 0.097). That was the test: often the memory was only half cold. Measured anew on 2026-12-30, with every line thrown out of the caches before each time, in 400 pairs and on one processor: 33 to 36% of the time in seven runs, also on a busy computer. With everything in the cache it takes 0.002 to 0.007 ms more. The game lies in between: 0.483 to 0.437 ms. In a simpler model outside the client it was 0.40 to 0.47 of the time for 100 to 400 things and 0.75 to 0.88 for 1,000, as not all of that fits into the near cache. If everything is in the cache anyway it costs a fifth more, about 0.003 ms for 400 things. So in the game 0.05 to 0.08 ms are to be expected at best, and where little has left the cache nothing. Telling a few steps ahead from inside the loop was a little better (0.33 to 0.46) and stayed so for 1,000, but would need a second place in the client's code. How many things there are in the game is not known; the log of the switch says it.

### 3. The mouse over Flash

0xB63B20 calls the script function `CustomHitTest` (in `GUIFramework.swf`) for a window of the UI and a place of the mouse; that goes through the tree of everything shown (0x126F420 and 0x128B5C0, six levels deep). It is reached from

| from | samples | share of frames with a sample |
|---|---|---|
| each frame, 0x421204 > 0xB1E850 > 0xB1B78E | 5,172 | 24% |
| the same call, a moment later, 0xB1B823 > 0xB1B0B7 | 2,271 | 10% |
| each frame, 0x4213C1 > 0xB1E317 | 2,693 | 12% |
| input, 0xB222A6 > 0xB1B78E | 1,802 | 8% |
| input, > 0xB1B0B7 | 994 | 4% |

0xB1E850 hands the last known place of the mouse on in every frame as if it had moved, with a 1 that switches off the client's own check "has it moved?" at 0xB1B7B6. That is on purpose (a window can move below the mouse), but once a frame would do. The first two calls lie in one function, with the same place and nothing of Flash in between. In all 12,932 samples, 0.29 ms, 7.6% of the main thread.

**Repair:** at the start of 0xB63B20 (ecx: place, edx: window, answer in al, nothing on the stack) keep the last answers: same window, same two numbers, and no step of Flash (0xB16950, called at 0x4211CA) and no input handed to it since: return the answer again. It saves the second and third row for certain (4,964 samples, 0.11 ms), with the input's second call 0.134, and 0.175 if the mouse did not move.

**What could go wrong:** a window opened by a signal between two questions takes the mouse one frame later. **Refuted in part:** it brings nothing for the frame rate except in the 8% of frames that the main thread limits. How much of the tree is ours cannot be told from samples.

### 4. New looks, while both stand

Orders with the class `0xC92960` handles are carried out in the handing over. Mostly small (0.05 ms of changed places of models, 0xD4EA00). But 0xD1A630, which gives a model its meshes, takes up to 10.5 ms in one frame; in frames above 14 ms orders are 0.35 ms instead of 0.10. Of the 85 frames above 20 ms only 12 had the main thread busy for more than 70%, and in those the messages of the server that make new characters (0x43BA3C) are 5.5 ms and this 1.6 ms.

**Repair, not worked out:** at most so many of these orders in one frame. The orders stand in one list and are carried out in turn; later ones may need the model with its meshes, so putting one off needs all later ones of the same model put off as well. Not shown to be possible. Loading is spread in the drawing thread by `spread` already, this is another part.

### 5. Animation without anybody looking

0x8F9620 moves a character's looks on. At 0x8F97F2 it asks whether the drawing thread saw the model in the last two frames (0x2564748 less `[copy+0x8C]`). If not, it still animates everything within 100 m (`comiss` with 10,000, the square, at 0x8F9921; `ja` at 0x8F992E). So the rule works, but only beyond 100 m, where hardly anybody is.

**Not a mistake for certain:** bones carry sounds, effects and what is held, and an effect can be seen when its owner is not. How many of the characters were out of sight cannot be read from samples. To learn it: count both ways of the jump at 0x8F992E for a minute. **Repair:** another address in `F3 0F 10 05 AC 31 8D 01` at 0x8F9921 (the number itself is used in 41 places) for a smaller distance. Seen characters are not touched. Risk: a boss behind the camera whose effects warn; so not below some 40 m, and not without the count. Main thread only.

### 6. The camera inside a character

At 0x9C35C0, for every character and frame, 0x4E2980 works out the place of a bone and the distance from the camera to see how far to fade the character out. 2,404 samples. Characters a few times their size away from the camera could be answered with "not at all" before the bone. Not worth a switch by itself.

Looked at again on 2026-12-30: 1,894 of the 2,404 samples (0.043 ms) lie in the one call for others than the player (0x4D6174); about 0.035 can go. In none of them was a skeleton worked out, only the mark read that it had been (66 samples), so nobody waits for that. It was built as a switch `camera`, tested and taken out again: [open-finds.md](open-finds.md), "Not to be built".

## The log

Added 2026-12-31. PROVEN by reading the code, unless it says otherwise. The switch is `logwait` (`addons/perf/t_logwait.h`).

**Who writes.** One function, 0x4607F0, for all lines of `ClientLog.txt`: errors and warnings of the client (0x460AF0, 0x460A90) and everything Flash says (0xB07665). Any thread can come here. It takes the lock 0x3582634, makes the text, writes it, lets go: while one line waits for the disk, every other thread with a line waits too. A line that comes again is only counted, and "(Previous message was logged ... times in a row)" is written before the next other one.

**How.** One `WriteFile` a line (0x4609F2 > 0x875460 > 0x873380), no buffer, no flush to the disk. The file (0x1F3D814, open: 0x25614FC) is opened for appending, others may read and write it. **The flush after it.** `PrintFlush=true` in the game's own `dbDebug.conf` (0x256B3B8) has each of the three that log (0x460AC5, 0x460B25, 0xB07678) call `fflush(0)` after the line. That is for the C library's files and does nothing for this one. But it takes the lock of every such file, also of those that are only read, and holds the lock for opening and closing files meanwhile. On 2026-12-31 at 14:14:33 the main thread stood there in 3 of 3 looks (25 to 108 ms of a frame of 135), after a line of our own interface. Which file it was is not known. Files the client opens for writing are nearly all closed again in the same function. Two are not: a log of its measurements (0xD3F901) and another list of numbers (0xD8FF6B); nobody saw them open in normal play. What its Lua library and its C++ streams open was not gone through. So the flush is not left out but done by a thread of ours. `OutputDebugStringA` (0x46093D) is called only with `Win32Debug`, which is off, and then instead of the file: it costs nothing.

**Who reads it.** The client itself, the last 10,000 letters, for reports of failed checks and crashes (0x41B0FF) and for an old report by the player (0x569217). Our DLL, all the time: what our interface says to it goes through this file (`src/core.cpp`). The addon `watch`. Both of ours wait for the end of a line before they use it.

**What goes past it.** One place writes into the same file without the function and the lock (0x766031, a group with too many commands).

**The end.** A normal end calls 0x45E790 at 0x403CEA and then `ExitProcess`. A crash comes to 0x45F070, which calls the same function first (0x45F0AB) and reads the log later. A failed check that ends the game: 0x45EFCB, then `TerminateProcess`. Three other places call `TerminateProcess` or its like (0xAC95EB, 0x1197FB5, 0x11A3232): there, as when the game is killed from outside, the store is lost. That is normally less than a few ms of lines; if the disk stands still just then, all since it does.

**An ordinary end always comes with `WM_QUIT`.** The loop of the program (0x423710) runs until the byte +0x8C of its object is set, and only the function that fetches messages does that (0x423690, the one `PeekMessageA` of the client), for `WM_QUIT` (0x4236F7). The one `PostQuitMessage` (0x423D60) is in what the window does when it is destroyed. So Exit, Alt+F4, the X and Steam's wish to close all pass there. The other ways to `ExitProcess`: 0x403CF0 after the loop, or at once if the start of the program failed (0x403B6E goes past the loop); 0x403B52 when it was started without the launcher, which it then opens; 0x41E301 after an error it reports; 0x8AF6F0 and the C library's own exit. Read in the file of the client, 2027-01-01.

**The switch** changes the two calls that write a line, the three calls of `fflush(0)`, and the seven places above where the file must be whole. The flush comes at most once a second, on a second thread of ours, so that a file somebody holds does not keep our lines back either; at a normal end it is done at once. Outside the game a line takes the thread 0.3 to 0.5 µs instead of 1 to 2 µs, and is in the file about 1 ms later at most. If the end comes in the middle of a write, that piece can be there twice rather than not at all.

**Our own share** (one session of 22 minutes with the addons Perf, Rumble and Watch on, 2026-12-31): 3,672 of 5,031 lines were ours, about 165 a minute, nearly all for the DLL, and no other line of Flash was among them: a stop below 0xBDC9F7 is one of our lines. See [ui/SwlPadData.as](../../ui/SwlPadData.as): the target's health 26 a minute, the delay to the server 14, your health 9, a cast 8, and all values again every 20 seconds, as the DLL may have missed some.

## Looked at and dropped

- **Forcing the skeleton through the camera question.** 0x8F6A9A works the skeleton out for whoever asks for a bone, also out of sight. But the mark at `[skeleton+0x50]` is only taken away in frames where the character is animated anyway, so later questions are cheap.
- **Matrices with a limit of 1e-10** (0xD4EC26): so small that any rounding counts as movement. But things at rest are handed the same numbers, and the whole of it is 0.03 ms.
- **The list of characters** (0x526A30): an index that goes up, no search. Taking one out moves the list, which is rare.
- **Text for the log** in the loops of the world: only behind checks that are off.
- **The player's movement worked out twice** (0x9C3355, 0x9C381D): known, stays as it is (`docs/performance.md`).
- **The handing over itself** costs little: the drawing thread is idle 0.46 ms around the 0.41 ms seen there.
- **Statistics and thread checks** inside the copying: a few samples each; `checks` has the second.

## Not looked at

- Scripts of the UI (0x124AFC0 > 0x135344D, 0.87 ms) are the largest single part. Samples hold addresses of the engine, not of scripts, so ours and the client's cannot be told apart, nor whether a hidden window works. Needs a count by clip.
- Text laid out anew without a change: no large place in the samples, not searched for in the code.
- The effects that hang on characters (0x4295A0, 0.063 ms) and the conditions and signals below 0x9E8FCA (0.036 ms): costs known, code not read.
- How many static models never leave the list of 2. 0x923240 keeps those without the mark at +0x13A on it for good, and only 0x736F48 sets that mark. The client counts the list itself (`Thread Sync Size`, 0x1BCB124); a column in `perf.csv` would answer it.
