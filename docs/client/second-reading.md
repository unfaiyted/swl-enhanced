# Second reading of lists.md, allocations.md and data.md

2026-12-29. Attempt to refute the findings of the three studies, from the machine code (base 0x400000), the same samples, `memory.csv`, and a small program of my own that calls the client's functions at their own addresses. Nothing is built, nothing was tried in the game. "Not measured" means just that.

| | Finding | Verdict | Worth a patch? |
|---|---|---|---|
| A1 | lists 1, sort and lengthening | STANDS WITH A CHANGE: own sort only up to 32 entries, else the client's | small, 0.4%; cheap and safe |
| A2 | lists 2, search for a destroyed model | STANDS WITH A CHANGE: from the front everywhere, four or eight at once | small, 0.4%; perhaps long frames |
| B3 | lists 3, fetching parts ahead | FALLS for now: the numbers speak against main memory | no, not before a new recording |
| B4 | lists 4, map of layouts | FALLS as a patch of its own | no |
| C | alloc 1, download asked for again | loop STANDS; the repair is REPLACED by a simpler one | yes, first; gain in frames not measured |
| D | alloc 2, GetProcessMemoryInfo | STANDS, more strongly than claimed; other bytes | yes, as part of `checks` |
| E1 | data 1, `bonefx:` | STANDS WITH A CHANGE: `&` and bytes from 0x80 must go to the client too | yes |
| E2 | data 2, libdeflate | feasible, but FALLS on its worth | no |

## A1. Sort and lengthening

- **Same result:** 0xDE66E0 is a stable sort by the whole key as an unsigned 64 bit number, and after eight rounds the result lies in the first area. Own test against the client's function: 300,000 lists of 0 to 40 entries (all equal, in order, backwards, two values, random), none different, nothing written behind the end. The study's test left out the empty list; the client's function does nothing with it.
- **Keys nobody wrote:** if an entry has nothing at +0x64, the jump at 0xD9D745 leaves its key as it was in the work area. The sort sees the same bytes either way, so this changes nothing. It would with a work area of our own, so leave out that third part of the repair.
- **Registers:** behind 0xD9D7FE eax, ecx and edx are written before they are read. ebx, esi, edi, ebp must stay.
- **Lengthening:** one caller, answer not looked at. Filling with the byte handed over and then setting the length gives the same, the three unused bytes of each group included. If it does not fit the room, or gets shorter: the client's.
- **Two threads:** the function writes 0x2564720 and 0x1BDF99C without a lock, so it cannot run twice at once in the client either; no sample of it on the main thread. Still, the study's own sort keeps its counters in a `static` table. That must not be copied.
- **Change:** insertion up to 32 entries, everything longer to the client's function. By the study's own table the long way wins only a fifth to a quarter there. This needs no table and a dozen lines.

## A2. Search for a destroyed model

- **Empty, twice, missing:** own test of 0x61DF40 against four at once from the front: 500,000 lists of 0 to 69 entries, with doubles, missing values, and the wanted value right behind the end: none different. Missing means the end of the list as the answer.
- **From the end falls.** The study wants it for the first list as no entry is there twice. But four places call 0xD87760 and two 0xD876E0 (also 0xDE8AE9), and 0xD87090's answer is entered without a look whether it is 0. With doubles another one goes, and the order changes. From the front, eight at once, has seven eighths of the gain and no such question.
- **"Stands near the end" holds for two lists only.** The third (0xD99730) puts the last entry into the gap, so its order is mixed. For the repair this does not matter.
- **Overlooked:** 0xDA9A70 goes on through a further list at 0x1BDF9A8 (0xDA9B27). 7 samples, leave it.
- **Threads:** the first two run under the lock 0x26C2408. 0x61DF40 takes none, and has 6 samples on the main thread too. Ours may keep nothing in memory of its own, and must read first and last once from the stack, as the client does.
- 0x61DF40 has 13 callers. Lead only 0xD996F0 and 0xD99764.

## B3. Parts fetched ahead

The seven places named have 1,921 samples without the `rep movs`, 0.047 ms a frame. With the study's own estimate of 1,000 entries a frame that is about **47 ns a part for seven lines**. The study's model has 245 to 440 ns of waiting a part when the parts come from main memory. So on average at most a fifth of the parts can be cold; the others are in a cache, where its own table shows no gain and a small loss. The estimate of 1,000 is soft, so this is an argument, not a proof.

Switches: `ahead` fetches the groups, not these parts. `instance` and `views` come after the sort. `asked` is the main thread's look at meshes and textures. None takes it away; `keepblocks` reads the same places first. Decide by a new recording: only if 0xD0F3A8 and the others together still have more than 0.1 ms of a busy frame. Then a trial with fetching on and off in turns, as `ahead` does.

## B4. Layouts of vertices

The cost is there (1,359 samples), but it is three reads of memory, and a table of ours is a read as well. `instance` more than halves the draws since. And the doubt is real: 0xDC1B50 (from 0xDC1736 only) frees every entry (0xDC1BA9, 0xDC1BB1), the client starts its shaders over for some options, and a table by address would then hand out a dead layout. At most 0.02 ms against a possible crash. Only together with the table proposed in shaders.md, if that is ever built.

## C. A file on its way is asked for again

**Really without a pause: yes.** The way round, each step read:

1. 0x9763F0 hears 3, nothing is in the buffer, 0x976847 (or 0x976859) calls 0x96BDC0.
2. That sees flag 8, calls 0x94E9D0, which returns at once for flag 0x80 (0x94EAD6, 0x94ECC3, 0x94EE2F), and 0x976220 puts a job into the queue of the first job thread and wakes it (0x4662D0).
3. The job thread (0x465A30) empties the queue, makes a task of each job, **waits for all of them (0x466001 to 0x466004)** and begins anew. Its only wait for work (0x46605C, up to 5 s) is left out if anything was queued meanwhile (+0x194), and here something always was.

`memory.csv`, counted again: 18,274,747 blocks in 60 s, 305,000 a second, so 270,000 turns at one block and an eighth each. This is still worked out from blocks.

**How many at once:** up to half of the processor's threads (12 here) and the job thread, which helps. How many files are on their way at a time is not known; a counter must say.

**The simplest safe repair: one sleeper.** Step 3 is a barrier, so it is enough if **one** task of each batch waits; nobody can begin the next turn before it.

- Both places, 0x976842 and 0x976854, hold the same seven bytes `8B 42 2C 8B CB FF D0`. The study names only the first; the second is for requests that count their holders elsewhere, or none. They become a call of ours and two `nop`.
- Ours: if nobody else is waiting here (one `InterlockedCompareExchange`), `Sleep(1)`, then give the place free. Whoever finds it taken goes on without waiting. Then in every case `mov eax,[edx+2C]; mov ecx,ebx; jmp eax`. The request is on the stack where the client's function expects it.
- **The file still always arrives:** no request is ever kept by us. Each stays in the client's own hands and is passed on exactly once, by the thread that has it. Switched off: put back the bytes, `quiet()` waits a millisecond or two for the one inside, nothing has to be emptied. End of the game: the same millisecond, no thread of ours. This is why the list with a thread of our own (study) falls: it has to be emptied right in three cases, and one mistake is a thing that never appears.
- **Failed download:** decided in 0x94E9D0 and 0x9763F0 at the next turn, as now (0x94E9D0 says no, answer 2, given up after 5). The places for answer 2 (0x97653B) and 0x9768AA are not touched. A download that never ends is asked for forever, as now, only slower.
- **Other work:** exactly one thread stands still, never more. Tasks for the rest of the game (all ten calls of 0x465510 pass -1) go to another group with its own root (0x1EEA9D4), so nobody there waits for ours. What does wait is the **next batch of real files**, by about 1 ms, and only while something is being downloaded. One worker less is in the common pool for that time.
- **Not** a plain `Sleep(1)` in every task: with 100 files on their way and 12 workers it would be 9 ms a batch, and all loaders asleep.
- **How much it saves:** files on their way times about 900 a second. With 10 that is 9,000 instead of 270,000; with 100 it is 90,000, only a third. So count first how many there are. Sleeping longer helps in proportion and delays real files in proportion; not above 2 ms.
- What a thread holds while it sleeps: its request, its buffer, no lock seen.

**`loadwait`** does not touch this path and does not make it worse. Its two places are waits of the main thread, 0xBC2492 (looks at a state) and 0x94B3F3 (hands on what has arrived through 0x94A810). Neither asks for a file again. With both on, such a file is noticed up to about 1 ms later. The third wait, for files wanted at once and not on the disk, has bit 3 set and does not come here.

**Worth:** certain is processor time on other cores, not frames. How much was never measured, by the study or by me. This processor is a laptop's, with one budget of heat and power for all cores, so a gain in frames is possible, not shown. It serves only while files are being downloaded.

## D. Memory of the process, asked for in every frame

**No other use of the answer.** Stronger than the study: the statistic at 0x1BC93C0 is **not even in the table** at 0x1B96858 (all 51 entries read; neighbours are, this one is not), and its address stands nowhere else in the file. +4 is only added to at 0xC9337B to 0xC93389 and set to 0 at the start (0x174B014). So no graph shows it. The study's "what could go wrong: the graph shows 0" is void. The buffer on the stack is not read again. The other seven places that use the same import are not affected.

**Cost:** the 250 samples and the holes behind them make 296 ms in 170 s, 0.013 ms a frame; fits the study's 0.017.

**Change:** the study's six bytes begin at 0xC93347 and cross a border of 8 bytes, so another thread may see half of them. Better only the four bytes at 0xC93349, which lie within 8: let them name a pointer of ours to a function `xor eax,eax; ret 12`. It must live as long as the client, or be put back with `quiet()`.

## E1. `bonefx:`

- **Capital letters:** no problem, `BONEFX:x` and `BoneFx:` have a `:` and go to the client. **Other signs before it:** also (`xx bonefx:`, umlaut and euro sign before it: found at the same place).
- **The study is wrong that only `:` can match `:`.** 0x9A8448 calls 0x9A52F0 for every letter, which understands **`&#58;`** (and names like `&amp;`, from a table). Tried with the client's own function: `bonefx&#58;lamp` is found at 0, and so is `&#65594;`, as only 16 bits are compared. The first hint came from a build for this finding that was already running beside mine; I checked it myself. In UTF-8 with more bytes than needed `:` matches too (tried with 2 and 4 bytes).
- **Change:** only if the name has no `:`, no `&` and no byte from 0x80 up: -1 and `ret 0x14`. All else to 0x9A83A0. My 30 names then all agree with the client.
- The pattern is never empty and the start is 0, so the client's ways out for these do not matter. eax is the only thing used afterwards. Only the call at 0x8F2D55; the function has 51 callers.
- Cost counted again: 68 samples, 36 ms in 170 s. For long frames only, up to 4 ms.

## E2. libdeflate

Both places (0xCA8E15, 0xCD2E37) have the whole input and a buffer for the whole output, one call with 4, so nothing comes in pieces. They ask only whether the answer is 1; the ground also wants +4 (what is left of the input) to be 0. That can be kept: ask libdeflate for the lengths read and written, and on anything but success give the untouched stream to the client's own function, which then fails as it always did. A result that is shorter than expected is a success for the client, so the length written must be asked for, or libdeflate calls it an error. For the window (0x12A335C, pieces of 4 KB) it does not fit.

**But:** 0 ms of a frame, 0.15 ms a piece of ground on a loader. A foreign library in our DLL for that is not worth it. What is free is to write our own `SwlPadBar.swf` unpacked.

## Order

1. **C** with one sleeper. First counters only: turns a second, most files in one batch, processor time of the workers. Then the switch.
2. **E1**, the only one with a proven share in long frames.
3. **D**, within `checks`.
4. **A2**, then **A1**, as one switch, with counters (longest list, searches in one frame, lists by size). Each is far below what `/perf ab` can show.
5. New recording before anything of B3. B4 and E2 not.

A1, A2 and D together are about 1% by arithmetic. That is honest work for small change: right if the switches are cheap to look after, no loss if they are left.
