# Taking memory, strings, copies and locks: what they cost in time

Study of 2026-12-29, nothing built. From the client's machine code (base 0x400000), 170 s of samples of the drawing and the main thread (older than most switches), `memory.csv` and `perf.csv` of one evening, and two small benchmarks. What memory is *held* is in [memory.md](memory.md).

## In short

- **Taking and giving back memory is not worth a new allocator.** All of it, with locks and the noting of owners, is 0.73% of the drawing thread and 1.83% of the main thread. In long frames its share is no larger.
- **The 3.27 million blocks of "Platform-Process frame" are harmless:** about 120 a frame, spread over many places, and the name only means "main thread, nobody more exact".
- **The surprise is "Resource manager-RDBSource".** While a file is being downloaded, the client asks for it again and again without any pause, up to hundreds of thousands of times a second, on several threads.

| | what | where | state | cost | gain | helps |
|---|---|---|---|---|---|---|
| 1 | A file still being downloaded is asked for again at once, without a pause | 0x976810 to 0x976849 | loop PROVEN; effect on frames OPEN | up to 18 million blocks in a minute; worker threads busy for nothing | processor time on other cores; for frames 1% at most by way of the allocator, the rest unknown | first visits to a zone, while files are downloaded |
| 2 | Windows is asked for the memory of the process in every frame, for a debugging graph | 0xC93340 to 0xC9338F | PROVEN | about 0.017 ms of the drawing thread, 0.2 to 0.26% | the same | steady frames; perhaps a rare hitch |

## 1. Asking for a file that is on its way

A request for a file of the game goes through a job, 0x9763F0. `LocalRDBSource_c` answers (entry 0x14 of its table 0x19C774C, 0x968FF0). If the file is not on the disk, it starts the download and says 3, "later":

```
9694a7  push 0 / push 0x400 / push edi / push ebx
9694b0  call 0x94e9d0          ; "Requesting download for resource %u:%u"; already under way: yes, at once
9694b5  test al,al
9694c2  mov  eax,3
```

The job then does this (table of jumps at 0x97691C, entry 3 is 0x976547):

```
976577  call eax               ; how much is in the buffer?
976579  or   eax,edx
97657b  je   0x976810          ; nothing yet
976810  mov  DWORD PTR [edi+0x68],0
976842  mov  eax,[edx+0x2c]    ; 8B 42 2C
976845  mov  ecx,ebx           ; 8B CB
976847  call eax               ; FF D0: 0x96BDC0, "add a request": the same one, again
```

0x96BDC0 looks the file up, sees that it is being downloaded, and 0x976220 makes a new job of it (8 bytes under the name "Resource manager-RDBSource", taken at 0x976287) for the first job thread (0x97630E to 0x97631A). That thread passes its jobs on to workers (0x465890, tasks at 0x465C22), at most half as many as the processor has (0x4667E1). The job asks, hears 3, and so on until the file is there. Between two turns there is no `Sleep`, no event and no counter. The counter at `[request+0x6C]`, which gives up after 5, belongs to answer 2 (0x9764BE), not to this one.

**The numbers agree.** Differences between two lines of `memory.csv`, blocks taken:

| from | to | "HTTP manager" | "RDBSource" | "Trace system" |
|---|---|---|---|---|
| 20:27:42 | 20:28:41 | 336 | 932,128 | 169,290 |
| 20:30:52 | 20:31:51 | 12 | 8,995 | 189,567 |
| 20:31:51 | 20:33:27 | 19 | 6,907 | 233,980 |
| 20:34:14 | 20:35:14 | **13,004** | **18,274,747** | **10,633,468** |
| 20:35:14 | 20:36:19 | 26 | 6,971 | 151,063 |
| 20:36:53 | 20:37:53 | **15,443** | **10,242,578** | 2,747,357 |
| 20:38:50 | 20:39:49 | 22 | 3,209 | 63,298 |
| 20:39:49 | 20:39:59 | 4 | 1 | 5,083 |
| 21:06:11 | 21:09:29 | 76 | 148,768 | 96,311 |
| 21:09:29 | 21:12:51 | 289 | 913,982 | 109,561 |

In all 17 pairs of lines: with fewer than 30 blocks of HTTP at most 11,503 of RDBSource, with more than 70 at least 148,768 (rank correlation 0.91). So the 149,000 of the player who "stood still" are a few downloads as well. A turn is one block and an eighth (the queue takes a page for 8 jobs), so 18.3 million blocks are some 16 million turns in 60 s, 270,000 a second. That last step is worked out, not counted.

"Trace system" is no log. A thread without an owner's name gets its list of names anew at each job and loses it after (0x8B1620, 0x8B14A0, 0x8B1710); while that is taken, the name is number 5. So it counts jobs that began on a worker with nothing else to do, which is why it rises too. The log itself had 431 lines in its busiest minute.

**What it costs.**
- *Workers:* each turn is two lookups in the index, the name of the file written out twice in hexadecimal, a dozen locked instructions, two blocks, a task. How many cores that fills was **not measured**; a guess from the code is 3 to 6 microseconds a turn, so about one to one and a half cores in such a minute.
- *Frames, by way of the allocator:* its locks are shared. Benchmark, the client's own code, give and take of one block of 8 to 255 bytes in a thread that has others spinning beside it: 0.10 to 0.11 microseconds alone, 0.20 to 0.23 with 1 to 4 others, 0.25 to 0.32 with 6 (two runs, middle of 9 rounds each). The spinners made 0.8 to 1.6 million turns a second, more than the game. So at worst the 0.73% of the drawing thread double: **1% of a frame at most, in those minutes only.**
- *Frames, in other ways:* OPEN. In the busy minute (zone 3090) there were 71 to 99 frames a second, in the minute after 110 to 123, but scenery was being loaded too, so this proves nothing.

**Attempts to refute it.** *Is there a wait elsewhere?* The thread that fetches requests waits up to 1,000 ms at 0x976A4A, but the request does not come past it: 0x96BDC0 makes the job itself. *Does it hold up real loading?* LIKELY little: real requests are in the same queue and take their turn, but share the workers. *Does the main thread do it?* No, there bit 3 is set in the request and the download is waited for (0x969325); the assert at 0x976557 says so. *Do our switches cover it?* No; `loadwait` is about the waiting of the main thread. *Too rare?* For somebody whose files are all there it never happens. Here it did in eight of 17 stretches, in Agartha too.

**Repair, built as `downloads`.** The first plan, a list and a thread of our own, fell in a [second reading](second-reading.md): such a list must be emptied right when the switch goes off, the DLL is swapped and the game ends. The job thread waits for all tasks of a round before it begins the next (0x466001), so it is enough that one of them sleeps 1 ms; whoever finds somebody asleep goes straight on. No request is ever kept by us. The same seven bytes stand twice, at 0x976842 and 0x976854 (for requests that count their holders elsewhere), and both cross a border of 8 bytes, so another thread could run into half a change. Therefore not they are changed but entry 0x2C of the table of `LocalRDBSource_c`, one pointer; the two calls are known by where they come back to, 0x976849 and 0x97685B, and everybody else goes straight on.

**What it costs.** One worker stands, never more; the workers do all jobs of the client's, but those that are not about files belong to another group, for which nobody waits here. The next round of files that are there already waits with it. The client also has a list of jobs that are due later (0x466A40, its second job thread): with that nobody would stand at all, but a request would lie there for the time. Not built.

**What could go wrong.** On Windows itself `Sleep(1)` is as long as the system's clock allows, up to 15 ms if nobody has asked for a finer one; the client asks for 1 ms (`timeBeginPeriod`) at its start and keeps it to the end, and so does our core ([loading.md](loading.md#what-differs-on-real-windows-2026-12-31)). Nothing sent to the server changes: the download is ordered once (flag 0x80 in the index, set at 0x94EB3D).

**Test outside** (`ONLY=downloads test/findchat.sh`): the client's own job system, job function and way to take a request in, with 10 and 60 files that come late, never, or with an error, and 1,000 that are there. Each came or failed exactly once and nobody held a request afterwards; as many orders and failures with it as without; the same when switched on and off in the middle, when the DLL goes, when the client works off all its jobs (0x466BB0), and when its job system ends. **In the game:** no `/perf ab`, as a file is downloaded only once. With `Record` on, the `dl_` columns and `helpers_s` of `perf.csv` in the first minute in a zone never visited, once without and once with it.

## 2. The memory of the process, asked for in every frame

At the end of each frame the drawing thread puts the client's statistics into their history of 300 frames (0xC931C0, called once, unconditionally, at 0xC619C1). One of them is asked of Windows:

```
c93346  push eax
c93347  call DWORD PTR ds:0x17805a8   ; GetProcessMemoryInfo    FF 15 A8 05 78 01
c9334d  test eax,eax
c9334f  je   0xc93391                 ; no answer: go on
c93389  fstp DWORD PTR ds:0x1bc93c4   ; the only use: a statistic
```

**Cost.** Under Proton this reads and takes apart a text file of the system. Measured in a small program: 17 to 18 microseconds in the middle, 19 to 26 on average. With a frame of 6.5 to 7.6 ms that is 0.22 to 0.26%. The samples show it in 250 places (0.08%), but this thread's samples come late there: 0.92 ms to the next one instead of 0.5, 56 times more than 1.1 ms and 12 times more than 3 ms, up to 10.0. Those may be real waits of the thread or the sampler stopping at a call of the system; that is OPEN, so no gain for long frames is claimed.

**Who reads the number?** Nobody. The number at 0x1BC93C4 is only added to here and set to 0 at the start; its address stands nowhere else, and the table of the graphs (0x1B96858) does not have it. Our own `mapped_mb` asks for itself.

**Attempts to refute it.** *Only while the graph is shown?* No condition stands before the call, and 370 passes were seen all over the recording. *Is it as dear on Windows itself?* Not measured; the numbers here hold for Proton only.

**Repair, built as a part of `checks`.** Six bytes from 0xC93347 would cross a border of 8. So only the four at 0xC93349 change, which name the place where the address of the function stands: they name one of ours that answers 0. The client's own way for "no answer" follows.

**What could go wrong.** Nothing found. The second reading showed that the statistic does not even stand in the table 0x1B96858, so no graph shows it. **Test outside:** the client's own lines, with the stack right and the answer no; off again, it is answered. **In the game:** too small for `/perf ab`; `/perf` writes into the log how many questions were spared and what one takes.

## Would a modern allocator help?

No.

| | client | with a store for each thread, no lock |
|---|---|---|
| one take and give, everything in the cache | 0.103 to 0.111 microseconds | 0.005 |
| in the game, from samples | drawing 0.051 ms a frame, main 0.072 ms | - |

- **The most that can be won** is most of 0.73%, so perhaps 0.5% of the drawing thread; a part of what is left is the first touch of a cold block, which any allocator has. The figure 0.005 flatters: that store is told the size when a block is given back.
- **Not even long frames.** Share and time of the allocator in the drawing thread, by length of the frame:

| frame | frames | share | ms a frame |
|---|---|---|---|
| below 8 ms | 15,670 | 0.77% | 0.044 |
| 8 to 14 | 5,744 | 0.74% | 0.070 |
| 14 to 20 | 762 | 0.69% | 0.098 |
| 20 to 33 | 86 | 0.81% | 0.151 |
| above 33 | 3 | 0.63% | 0.167 |

  The most in one frame was 1.5 ms. On the main thread it was 6 ms in one frame of 19 ms, else 4.5 and less.
- **Where the time goes.** Drawing thread: 46% loading and letting go of things, 25% lists for drawing, 7% Flash. Main thread: 46% Flash, 22% characters and the world, 7% what is under the mouse, 7% network. No single caller has more than 0.1% of the drawing thread.
- **What is slow about the client's:** noting the owner (a list for each thread, two or three locked additions, 0x8E97A0), a search for the pool among some 170 when a block is given back (0x8AFAC0, under one lock for all), checking the free block word by word for writes after it was freed (0x8B2350), and up to four entries into locks for one pair. A cure would have to replace all of 0x8AD7F0 and 0x8ADB50 and know old blocks from new. For half a percent, no.

## Locks

- **The two threads do not wait for each other at a lock.** Of 986 samples in EnterCriticalSection on the drawing thread one lies outside its quick way (the few instructions that take a free lock); on the main thread 15 of 1,207. Samples are rare while a thread waits, so the holes between them were looked at too: none of the larger groups of holes follows a lock. The exception is the handing over, see [mainthread.md](mainthread.md).
- Entering and leaving costs 0.70% of the drawing thread and 1.1% of the main thread in all. The largest single places: the lock at 0x26C2408 (0xD87190 and 0xD871A0, 0.28%, from `DeferredCommandBuffer.cpp` and five other places; the main thread takes it too, so it cannot simply go), and Flash's own lock (0x123D150, 0.35% of the main thread; belongs to the review of Flash).
- Counting holds with locked instructions: 0.09% of the drawing thread, 1.6% of the main thread, a third of it at 0x402C60 from UI code. Main thread only, and those counts must stay right between threads.

## Looked at and dropped

- **Text for the log that nobody writes:** the question "is this written?" (0x469A00) comes before the text is made. It compares the name of the module with up to 128 names, but only two are set: 0.13% of the main thread, under 0.001% of the drawing thread. No samples of texts being made and thrown away.
- **Strings on the drawing thread:** building and copying them 0.005%. On the main thread 0.08%, memory for them not counted.
- **The names for "RDB Server Source" and the like:** once for each thread.
- **"Lua" with 303,000 blocks in 200 s:** 1,500 a second, 12 a frame. "Gamecode-n3Dynel" 5 a frame. At about half a microsecond each (time from the samples by blocks taken) nothing to see.
- **Vector copied for each question about the mouse** (0xB02850 from 0xB6E3F0): 0.40% of the main thread with everything around it, about 0.016 ms, main thread only. Finding 3 of mainthread.md asks less often and takes part of it away.
- **Effects of characters** (0x5F2F50, 0.92% of the main thread): a hold taken and let go for each effect. The time is the effects, not the holds.
- **Small memcpy and memset:** finding 7 of [math.md](math.md). Together 0.5% of the drawing thread, no caller above 0.1%. A caution for whoever goes on: they keep no frame of their own, so the samples leave out their direct caller; the address shown is one step too far up.
- **The clock** (`timeGetTime`): 0.53% of the main thread, half of it Flash (0x123E5A0).

## To check in a new recording

0xC9334D (finding 2), 0x8AD7F0 to 0x8B7300 and 0x8E97A0 to 0x8E9850 (allocator, 0.73%), 0xD87190 and 0xD871A0 (0.28%). Finding 1 needs the worker threads, which no recording has yet, in a zone not visited before.

## Not reached

- Processor time of the workers during downloads, and whether they keep the drawing thread from its fast core.
- What exactly the lock at 0x26C2408 protects, and whether it could be taken once for many entries.
- Worker threads in general: only the two main threads were recorded.

How it was measured: the client's file mapped under Proton with its imports from kernel32 filled in, 500,000 blocks held as a background (472 pools, more than in the game), the computer in use; two runs, values above are the range of both. The sizes were spread evenly from 8 to 255 bytes, not taken from the game.
