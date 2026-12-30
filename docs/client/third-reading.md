# Third reading: what was built from the studies

2026-12-29, by the one who wrote [second-reading.md](second-reading.md), on `creator` 6d7d83c. Read: `checks` (the 4 bytes at 0xC93349), the changes U1 to U4 and P2 ([uicode.md](uicode.md)), `gather`, `downloads`, `lists`, `bones`, and the counters `cold`, `news`, `starts`. **Nothing was tried in the game, nor under real Windows or another Wine;** what is said about those comes from reading.

Run again here, all passed: the scene `asks`, and `ONLY=<name> test/wine.sh findchat` for `downloads`, `gather`, `lists` (with `cold`), `bones`, `starts`, `news`. `together` and `backwards` were not run.

**Nothing has to be repaired before it goes to users.** One thing should be before the next comparison with `starts` on.

## To repair, not urgent

1. **`starts` keeps other switches from being taken out while files load.** `onWork` counts itself in `patch::g_in`, which all switches share, for as long as a loader works on a file. `quiet()` needs that count at 0 at two looks 20 ms apart, and gives up after about a second. While several loaders are busy it hardly ever is 0. Then the other switch counts as stuck: `/perf ab` ends and asks for a restart of the game, and the DLL can no longer be swapped. Tried with the real `src/quiet.h` and made-up loaders (files of 2 to 9 ms), ten tries each:

   | loaders | pause up to 2 ms | pause up to 10 ms |
   |---|---|---|
   | 1 | 0 failed | 0 |
   | 2 | 8 | 0 |
   | 4 | 10 | 7 |
   | 8 | 10 | 10 |

   How busy the real loaders are was not measured. A single file that takes over a second would do the same to `starts` itself. **Cure:** a count of its own for `onWork`, as `downloads` has with `swlpad_dlIn`. Until then: no `/perf ab` with `starts` on while files load.
2. **`gather`: the limit of 128 MB is for the whole session.** `g_did.added` only grows, also when the client has given the memory back. Once it is reached, only pieces that are wholly in memory are gathered, so after many zones it may do less. Safe, but the numbers of a long session would look worse than the idea is. `/perf` shows it as "pieces by our limit".
3. **`turn()` in `tweaks.h`:** if switching *on* fails and our code cannot be left cleanly either, `g_stuck` is not set, and the DLL could be unloaded with a thread inside. Needs a failing `VirtualProtect` and a thread that stays over a second. By reading only.
4. **U1:** `mark()` leaves out `m_Timeout`. If the game changed only the time limit of a tier and gave no signal, the old timer would stay. Whether it ever does is not known.
5. **U1:** `around()` asks the kept `host.character` for the zone, not a new one. It matters only if a character is replaced without `frame()` seeing it gone. Not proven; the zone's name for the addons is asked anew. Asking for the character anew costs next to nothing there: about 0.02 ms (U2 counted 0.15 ms for eight), three times a second.
6. **`starts` and `news`:** the 4 bytes at 0x95049D, 0x9504AD and 0xDA401F cross a border of 16 bytes (none crosses 64). The write is one, but a processor may fetch the instruction in two parts. No case is known; both are off by default.

## Looked for and not found

- **`checks`:** three arguments are taken off, 0 leads to 0xC93391, where eax, ecx, edx and esi are loaded anew; the 4 bytes lie within 8. If the second place is missing, the whole switch is off.
- **U2:** `frame()` always asks for itself. No path was found on which a clock takes an answer from an earlier game frame. The stand-in cannot prove a real change of server.
- **U3:** if the game's list were in another order, a subtitle would stand in its old place for half a second at most. A cutscene still has to be looked at.
- **U4:** half-written files, a new core and an old DLL are covered; the longest text fits its 400 bytes.
- **P2:** the comparison is the same, only one by one.
- **`downloads`:** the way in is one entry of a table, its counter is its own, requests are passed on once. Turns here: 917,708 became 5,327 (10 files), 1,371,721 became 33,947 (60); the helpers' 5.5 and 5.9 s became 0.8 and 1.0. The documents say much the same. Under Windows `Sleep(1)` is about 1 ms only as long as the client's `timeBeginPeriod` holds; otherwise up to 16.
- **`lists`:** stack and registers are right at all five places, and the two callers of the sort and the table keep nothing in xmm registers across them. The client's own order of locks is kept.
- **`bones`:** `:`, `&` and bytes from 0x80 go to the client. 103,073 texts of 1,062 skeletons and a million made-up names: the same answer.
- **`gather`:** says no under Windows and before Linux 6.1, and tries itself in a second process. It holds the client's locks only while it lists the areas, not while Linux copies. Here 50 pieces in 17 ms, the longest 0.9, and 2.6 ms with three threads at work. The game's own loading screens have not been measured.
- **`cold`, `news`:** fixed tables, nothing grows. `news` looks under the client's own lock.

# `told` and `tide`

Same day, `study-less` at 257be4f, with its changes to `t_news.h` and `t_ahead.h`. The tests `news` (with `told`) and `tide` were run again on a copy: passed. Neither has been in the game.

**Nothing found that breaks the client.** Both are off by default. Before `told` is tried: 1 and 2 below.

## The three risks its builder named

- **Groups taken singly out of the tree: right.** Compared step by step with 0xDA5205 to 0xDA526B: the same calls with the same registers, the same count, the same way of giving back the node. The pool of the groups (0x1BDF9B4) is named at two places in the whole program, where one is made (0xDA4B44) and where one is given free (0xDA5210), so a group in the list is alive.
- **The lamp function 0xE18130: harmless, though the test has a stand-in.** Read whole, with 0xE179E0, the only thing it calls besides the client's complaints. It gives back one of the places for lamps' shadows: clears a bit and the place, counts down, sets `[group+0x48]` to -1. It takes no lock, does not touch the tree, sets no mark, and nothing in it depends on which group comes first.
- **A missed report: 64 frames is too long.** That is 0.73 s at 88 fps and 2.1 s at 30, and fights are where it is slow. A frame with the net costs one look and the client's own way, at most some 0.6 ms (estimate from 0.39 by the clock and the 0.2 that `ahead` leaves), so every 64th is 0.01 ms a frame and every 16th 0.04, a tenth of what can be won.

## To change

1. **The net: every 16th frame, and at the latest 200 ms after the last.** The clock is read there anyway. `tell` works with the fixed 64 and must then count. It stays an error, not a price: the first miss still ends it. `news` must say 0 for long first, as its card says; it alone can find a writer that nobody found by reading.
2. **When `told` has given up, `ahead` stays off too.** `g_needless` is only cleared in `set(false)`, so until the next start the client asks all without either. `news` is silent then as well, as `work()` returns before it looks. Cure: clear `g_needless` and call `judge()` when `g_dead` is set.
3. **`tide` can stop helping, not urgent.** A water that goes away for good while its answer is open keeps one of 16 places. After 16 such the client waits as without us. Tried: the 17th waits. Never wrong, only without use. Cure: free places not asked about for some seconds.

## Also looked at

- `told`: the three questions are asked anew of each group, so one that told and is empty no longer, or has been done already, is handled rightly. On, off, and with `news` in either order: under the client's lock, tested with three threads.
- `tide`: water in view was drawn in every frame of the test, with answers 0 to 4 frames late. With 3 or more it mostly waits again, so there it wins little. An answer for a question never put is refused by Direct3D and changes nothing. The function that puts the question has one more caller (0xC91982), and the one that waits three (0xC90DC6, 0xC91013, 0xC91AA0); these are not led through us. Whether they ever use the same water was not read.

# `steps`

Same day, `study-platform` at 3518051. The client's functions at 0x8B5170 (growing), 0x8B55E0 (trimming), 0x8B4930 (giving back) and 0x8B4BB0 (setting the end) read whole. The test `steps` was run again on a copy, with a part added: passed. Not in the game.

**Nothing found that breaks the client.** One thing to change before it is tried.

## To change

1. **The heap can give a piece back at once and take it again.** The client trims by itself when more than 2 MB (0x2154B28) are unused at its end. With steps of 64 KB that is rare. With pieces of 2 MB it happens as soon as the block for which the heap grew is freed. Then `g_next` still points behind the piece that went, so the next one lies 2 MB further on and does not join: a hole of 2 MB stays, which others can use. That hole is also what ends the going back and forth. **So do not put `g_next` right alone.** Tried, one block of 40,000 bytes taken and given back 2,000 times:

   | | grew | gave back | all, ms |
   |---|---|---|---|
   | the client | 1 | 0 | 1.3 |
   | `steps` as built | 2 | 1 | 1.4 |
   | only the place put right | 2,000 | 2,000 | 74 |
   | place put right, one piece kept at the end | 1 | 0 | 0.8 |

   Cure, both together: the place of the next piece is where the area with the end stops (`[heap+0x18] + [heap+0xC] + 0x28`), and `swlpad_stepsEnd` leaves one piece. `look()` in `t_trim.h` must then reckon the same way, or `heap_back_mb` says 2 MB too much.
2. **`/perf` cannot say what took long.** `longest` holds finding the place and the first touch together. Two numbers, and how many were over 1 ms.

## The questions

- **Size and place written down: right.** The client goes on with `edi` everywhere, for the sum, the area and the end, and `edi` is what was really taken. Pieces that join one area stay allocations of their own.
- **Giving back with both steps mixed: right.** 0x8B4930 goes from allocation to allocation, and since ours begins at the beginning of one and the area ends where one ends, it never stops half way. If nothing fits it gets "no", and the client does not ask again until the heap has grown.
- **Out of addresses: right.** Nothing is refused that the client would have got. A round 2 MB hole in a free piece under 4 MB is not found; then 64 KB are taken.
- **Hitches from emptying a page under the lock: not to be expected.** 200 pieces at the lowest priority: place found in 0.005 ms, first touch 0.003 to 0.06 in the middle in two runs, 0.08 to 0.11 at 95%, once 1.9. The setting of Linux here (`defrag` = `defer+madvise`) does not tidy memory during the touch; with `always` it may. The 12 ms are probably our test being put aside, not proven. A change of zone with 71 to 318 MB of growth is 36 to 159 pieces, some 4 to 16 ms spread over the loading.
- **Taking the next piece beforehand on a thread of ours: not now.** It would add a thread, a handover and 2 MB more, against 0.1 ms. Worth it only if the count over 1 ms from the game says so.
- **After a DLL swap** `steps` is off until the next start. Pieces already taken stay valid, but the unused end then hardly ever goes back.

# `Watch`

`addons/perf/watch.h` at ad7cb6c. Its test passed on a copy. **It may be switched on:** in the compiled code only GetThreadContext is called while a thread stands, and every way from there leads to ResumeThread. Before a recording:

1. **The limit of 10 ms counts the wrong time.** It holds the wait until the thread stands, and a thread inside the kernel stands only when it comes out. 1,500 looks each: a thread that writes to the disk 0.5 ms in the middle, up to 269, three over 10; one that takes and gives back 256 MB up to 14, 18 over 10. From GetThreadContext to ResumeThread it was 0.007 to 0.008 in the middle, 1.4 at most. So the frames made of files and memory are cut off, and after five nothing is looked at. Count only that second part.
2. **`list()` has no limit.** Once a minute it stops every thread of the process up to four times, also right after a frame that was cut off.

The limit cannot shorten a stop, it is looked at afterwards. If our thread loses its processor just then, that is a hitch, not a hang.

# The repairs

Read at 1d3aabb (`starts`, `shipped`, `gather`, `turn()`) and 19f298b (`told`, `tide`). Tests `turn`, `starts`, `gather`, `shipped`, `news` and `tide` run again on copies: passed. All points above are settled, nothing new to repair.

- **`gather`, a rest:** a page we added that the client uses later still counts as ours. The limit can still fill up over a long session, but slower, and it is safe.

# `/perf heaps`, `points`, `lockwait`, `groups`, `Watch` again

`creator` at f476769. Tests `points`, `visible`, `space` and `findwatch` run again on a copy: passed. Nothing of this in the game.

## To repair

1. **`/perf heaps`: everybody who wants memory of the process's heap stands for the whole round, not for one heap.** `take()` holds that heap's lock with each heap, gives it back and has it again within microseconds, so nobody who waits gets in between. Tried apart from the game, 20 heaps of 60,000 blocks: another thread stood for **78 ms**, though the longest single heap took 4.3. With a pause of 2 ms after each heap it was 4.1. `/perf` says the longest single one, so it says too little. By the code the worst is 25 ms for each heap, up to 512 of them. Cure: `Sleep(2)` after each heap, outside of both locks.
2. **`/perf heaps`: a freeze for good cannot be ruled out, but needs a rare meeting.** We hold the heap of the process and wait for heap X. Whoever holds X by `HeapLock` and then wants the process's heap waits for us. The client has such a place: its memory report (0x8EA8B0) locks a heap at 0x8EB01E and writes to a stream while it holds it (0x8EB079 to 0x8EB0B7). It is called for a bug report or a failed check (0x41B2B9), for its own chat command that dumps memory (0xF63D91) and from 0x10DCFA6, not while playing. Whether the stream ever takes from the process's heap was not followed. The same happens if a thread was ended by force while it held X. `HeapLock` has no "only if free". **So: out for users**, only with a line in `addon.ini`.
3. **`lockwait` and `points` count as inside (`patch::g_in`) while they wait for the drawing lock**, up to a whole picture. That is what `starts` was repaired for. Tried in the test of `points`, with pictures of 12 ms and four loaders without much pause: another switch's `quiet()` failed 8 of 8 times, after 1.5 to 2 s, with either of the two on. Then that switch counts as not put back and the DLL must stay. The game is calmer than this, but a loading screen comes near. Cure: a count of its own for each, as `starts` has now. In `points` also count the second place itself (`onMake`).
4. **`lockwait`: its page still leads to us after it is off.** The page is never given back, as somebody may be on it, but its `je` goes into the DLL. The client keeps the address of EnterCriticalSection in a register at 47 places, at 17 of these for this very lock, once across much work (0xC703CB to 0xC704DF). Who took the address before and calls after the DLL has gone jumps into nothing. Only at a DLL swap with `lockwait` on. Cure: when it goes off, write 0 in the place of the lock's address in the page (4 bytes at +4, in one go), and the address again when it goes on.

## Looked for and not found

- **`points`:** the way in and out compared with 0xCE7E90: nothing between the two places leaves the function, no register is expected that we change, and the lock, its count and its owner are set as the client does. What it calls in between has a lock of its own (0x270928C) or works on its own data. 120 meshes the same to the byte.
- **`lockwait`, the entry for the whole client:** all other locks cost three instructions more. The numbers are written with the lock held.
- **`groups`:** only reads. The list is where it says (`[ebp-0x30]`), also with `onceonly` on. No other switch uses that place. The looked-at frame, one in 16, is itself a little longer; `/perf` gives the average.
- **Counters of the visible:** the places in the row agree with the client's own table of names (0x1B68180, 129 names): 11, 72, 74, 76, 77, 124, 125, 127 and 128 are what the code calls them. Reading only.
- **`Watch`:** both points repaired. `list()` asks where a thread starts without stopping it, and stops only new ones of the client, once. The client makes its threads with its own `CreateThread`. A file with the old columns is put aside, `tools/frames` knows `stop_ms`. One rest: if our thread loses its processor before GetThreadContext comes back, the other stands already, but that counts as `stop_ms`. On a computer that is full the limit therefore sees less than there is.

# `steps`, `margin`, `copies` early, the rule about who is seen, `ready`, and `stacks`, `held`, `pointer`, `odds`

`creator` at a41033b, the last four at 429659a. Tests `steps`, `lumps`, `copies`, `ready`, `seen`, `held`, `pointer`, `odds` and `test/stacks.sh` run on copies: passed. Nothing of this in the game or under Windows.

## To repair

1. **`ready` can keep wrong shaders for good.** `groups()` empties `g_mask` and `g_same` before it fills them. If reading the client's list fails, or the list is empty, they stay empty until the next survey (2 to 15 s), and `tend()` goes on giving out work. The compiler is then told none of the options, and the result is kept under the right key. Shown in a test: before "A=1 B=1 DX10=1", after a failed `groups()` only "DX10=1". Not known: how often the list fails in the game. Repair: fill local lists and swap them in when all was read; an empty list counts as failed; `tend()` gives out nothing for a group whose `g_same` is 0.
2. **`ready`: one wrong bit throws away the rest of the file.** `scan()` stops at the first record that is not whole and the file is cut there. 1000 records in `shaders.bin`, one bit wrong in the 11th: 92,000 bytes before, 920 after. `variants.bin` has the same code (read, not run). A read that fails for a moment does the same. Repair: never cut after a failed read; cut only if no whole record follows, else go on at the next whole one or put the file aside.
3. **`stacks`: the order of two steps.** `give()` frees first and then writes the new start of the stack. A thread ended by another in between leaves the old start; Wine later frees whatever begins there, which may be somebody else's by then. Very rare. The other way round (write, free, write back if refused) only 1 MB would stay behind.

## Smaller

- **`ready`, a second game** does not use `variants.bin`: `maker()` leaves its loop's round at `!can` before `openEvery()`. `shaders.bin` is used.
- **`ready`, `refuse()`** notes a shader as impossible until its source changes, whatever the reason: a source that could not be read, or no memory in the compiler, count too. Better only if the compiler itself said no.
- **`ready`, disk:** the 2 GB are asked for only when the list is made, not while it is worked off.
- **`stacks`:** a thread that begins and ends takes 261 microseconds instead of 141, under the lock of the loader. Proton has one 32-bit `ntdll.dll` for both of its ways to run 32-bit programs, so a check of that file cannot tell them apart. In the other one (`WINEARCH=wow64`) the second stack is in real use. There the switch refused, tried here; which of its checks did it was not looked at. These checks must stay beside the new one.
- **`odds`:** hold the library for good (`GET_MODULE_HANDLE_EX_FLAG_PIN`) and leave out the 50 ms and `FreeLibrary`. Simpler, and nobody can be left with a handle that is gone. While it is on it is held anyway.
- **`held`** says itself what it is worth in the test: 0.002 ms a frame with 120 models, all in the cache.

## Answers

- **`steps`:** the place behind the unused end, the one kept piece, short addresses and other heaps are right.
- **`margin`:** the second question changes only HAD, and that is put right on every way out. Size is squared (0xD99138), distance is not, as the code has it. Counting the users works in every order. But it holds things that would go altogether, and treasures and other things to click on come this way. Whether such a thing counts as seen for longer was not tried. If the rule is to hold for things as well: hold only changes from one step to another, not to nothing.
- **`copies` early:** each signal is taken once, by us or by the client. The client's wait (0xC5FB20) does nothing else once its semaphore is there. If the drawing thread never signals, the client waits as without us. Noted addresses are only asked for, never read; those that are read come from the client's list right after its own copying, under its lock.
- **Who is seen:** all switches that could go on in the test were switched on one by one and every changed place of the client noted. None but the known ones changes the search, the number or those who ask. `tree` and `told` are in the list. `ahead` (0xC5FA58) and `asked` (0xCBC040) stand outside and do not touch the number. What the test does not look at: the call of `margin` and `lumps` (0xD99149), and the values for distances that `far`, `small`, `detail` and `range` change (0x1B96296, 0x1B964D2, 0x1B964DC). They decide whether a thing is there at all; they belong into the list.
- **`ready`, order:** as described. A file cut off in the middle of a record is taken up again correctly.
- **`stacks`:** by Valve's source of Wine (branch bleeding-edge, not surely the installed one) that stack is used in this way of running only for the record at its end, which stays, and for its start when the thread ends. Signals, exceptions and calls into Wine use other stacks.
- **`held`:** no. The copy keeps its hold on each mesh, so none can go and another take its address.
- **`pointer`:** clicks and drags go by the first question, asked anew for each message. Between the first and the second there is no call at all. The third sets only the shape. Our own mouse code asks none of the three.

# The repairs of `/perf heaps`, `stacks` and `odds`; `camera` and `halves.h` new

Read at 3b8cb5c, 8f2011e, 9ff4bbd and cbd8f84. Tests `space`, `odds`, `camera`, `halves` and `test/stacks.sh` (both ways of running) on copies: passed. Nothing of this in the game or under Windows. Nothing that must be repaired first.

- **`/perf heaps`:** both points of the reading before are settled. While it holds a heap it only tries the next one, and waits with nothing held. In the test another thread stood for 7.0 ms at most, with 20 heaps of 5 ms. A small thing: if another thread queues for the process's heap just while `lockAt()` looks, it takes the lock for not found and keeps that answer until the addon starts anew. The page then says "only under Wine". Better: look again next time.
- **`stacks`:** order and all three checks are right, and in the 64-bit way each of them alone refuses. "Given back now" can be too high: threads that others end are never taken off, and `ended()` counts nothing after `set(true)` has emptied the counters, until the first new thread. Only a number.
- **`odds`:** settled.
- **`camera`:** it does not touch the number of the frame nor who reads it. The answer only sets how far a character is faded out (+0x52C, written at 0x9C3628), and the choice of the target (0xAB0880 to 0xAB2420) does not name that place. What can differ: somebody whose upper part reaches the camera while the feet are more than 15 m away, a giant, fades up to 15 turns later. Not looked at: whether the client stops drawing somebody wholly faded. If it does, such a giant would count as seen for up to 15 turns longer, which the rule forbids. To be sure without an answer: ask in every turn whoever was found taller than some metres when last asked, or leave the switch by name.
- **`halves.h`:** thread safe: the drawing thread alone writes the places, whole numbers of 32 bit, and all else is on our own thread. It changes nothing in the game. Its cost under the installed Proton, measured apart from the game: 90 ns a frame on the drawing thread for the number of the processor, and 0.09 ms a second on our own thread for the sums of 24 processors, once 0.7. While Record is on, the place between two frames is now always led through us. The numbers are an estimate, as it says; in the test the computer was 87 to 94% busy, so the test says little about how exact it is.

# `lumps` and `margin` against the rule about who is seen; `points` and `lockwait` repaired

Read at c72a52e. Addresses are from the client's file. Nothing of this was seen in the game.

## To repair first

**The outline by which a thing is found does change with its step of detail, and things to click on and to aim at come this way. So `lumps` and `margin` can shift who or what counts as seen, and also where the crosshair hits.**

1. **The box is made of the meshes the thing holds at that moment. PROVEN.** 0xCDAA10 puts a mesh in and unites the box of the thing (+0x100) with that of the new mesh (mesh +0x7A4). 0xCDB200 takes the old meshes out, and 0xCDB3A0 works the box out anew from what is left. Both then call 0xD884F0 (at 0xCDAF42 and 0xCDB6EE), which makes a new box for Umbra (0x14B5A70) and gives it to the thing's object there (0x14B4B40). While one step fades into the next it is the box of both. How far the boxes of two steps of the same model lie apart is OPEN: not measured.
2. **Who comes this way. PROVEN.** A thing of the game keeps a figure at +0xA0 and a `VisualMesh` at +0xAC (0x52D7D0). 0x52C360 hands out +0xAC first. The crosshair takes what it gets there (0xAB0FFC), calls its vtable +0x20, and asks the answer for its number (0xAB1016). `VisualMesh` has an answer of its own (0x9230F0), so the question works for such things too. `DestructibleManager` makes them as well (0x6603F8). Whether one that can be attacked is among them: LIKELY, not seen. Figures have nobody to order meshes from and are never held up; what they hold is asked for by nobody, as the figure answers for itself.
3. **The crosshair's ray meets the same box. PROVEN.** 0x52CED0, 0x9207C0, 0xCBC850: the copy of +0x100 on the game's side, at +0x5C. So where such a thing is hit follows its step, whether or not it counts as seen.
4. **Figures, by what stands before them.** Umbra compares with the depth that was drawn, so scenery hides by the shape of the step in the picture. Scenery that keeps its old step hides somebody behind it by the old shape. Leaving out the things of the game alone would not help here.

How much: the client changes a step only when a loader has brought the meshes, so the frame is not fixed without us either, and the difference has no direction anybody could use. But the rule says not by one frame, and `lumps` adds some: 600 changes at once are spread over 4 frames, 5,000 over 9 (share 100, half as large again each time, a quarter kept for full detail), more if there are over 5,000 things, as each is then looked at only every few frames. `margin` has no end in time: who stands still keeps the other step.

**Repair, for both:** leave alone whatever has its near edge within 60 m of the camera, by the client's own sum in 0xD98E40: distance less radius (+0x24) x scale (+0x20) x 0.5. The crosshair looks 20 m far (`TWK_Selection_Radius` in the game's data) and 5 m, plus a value of the character (0x5C0, its size is OPEN), plus how far the camera is behind (0xAB09B7 to 0xAB0A5A). What is farther away than a target can neither be it nor hide it. It costs little: the lumps are mostly far things. The quarter for full detail loses its use where full detail begins at 50 m or less, as such things then pass anyway.

**What that leaves:** names (0xA891C4), `IsRendered` (0xB8BD79) and places for Flash (0xB9401F) have no such limit that I found. For them the rule is then still not kept to the letter, only for things over 60 m away. To keep it to the letter both switches have to stay off. No sure mark of plain scenery was found: the scenery of a playfield (0x736AB0) and the things of the game make the same object with the same values.

**The tests do not see this.** `seen` lists switches that change code between the search and those who ask; these two change neither, they change what the search is given. `margin` and `lumps` compare which step a thing has, not its box. The sentence in t_lumps.h that nothing to click on may appear later is kept; that its box may differ is not said there.

## Smaller

- In the test of `margin` the runs with `lumps` too order exactly as much as `margin` alone (7,111 and 3,092), so the share was never reached there. The two together are tried only for order of switching, not for a lump while things are held.

## Answers

- **`points`:** its count is its own. One for the way, one for the second place itself, so the count is above 0 until the last step of ours; the wait at switching off asks only this count, and the way in is closed first. Nothing found.
- **`lockwait`:** its count is its own. The address lies on a border of 4 bytes inside the page, one write, so nobody sees half of it. With 0 there nobody is led to us, as no lock has that address.
- **The circle, when somebody has put himself on top:** repaired. Gone through: he stays while it goes off and on; he goes while it is off, back to us or to Windows; somebody takes his place. In each either our bytes only lead on, or are armed again without taking him for the way on. One way is left: he goes away, `lockwait` goes off and gives Windows back, and he then comes again with the address he had kept from the first time instead of reading it anew. Then he leads to us and we would take him for the way on. No such program is known to me; not worth a change.
- **`margin` holds steps only:** yes. `less` wants a step on both sides and `keep` a step at the nearer distance as well, `onOne` asks besides that something is in the picture. A thing that goes is passed on in the same look.

# Even camera turn

Read at 5d35146: `src/look.h`, `src/mouse.h`, `src/core.cpp`. The arithmetic was run by itself; the game was not.

**Nothing to repair first. A camera that does not stop was looked for and not found.**

## Does it stop?

**There is a limit in time:** `flow` counts a speed for no longer than 50 ms (`MOST`) after the stick was last read. Run at 30, 60, 144, 240 and 500 frames a second with the reading thread dead while the stick is held: the last movement comes 50 to 67 ms later, 56 to 63 steps at a speed of 1,100 a second, then nothing. After letting go: no step.

`settle()` stands in the third part of the `for`, so every `continue` passes it too, and only a round that called `turn()` with the pointer ours counts as spoken for. Gone through:

| way out | what ends the turn |
|---|---|
| a window of ours opens (or one is asked for), zoom, a pointer is up | the round leaves or passes by before `turn()`, `settle` says 0, within 4 ms |
| focus lost, and the 300 ms after it is back | the same |
| controller unplugged | the same, and `step` takes the client's pointer away from us in the next round |
| the game's own controls | the same |
| HUD mode, a window of the game | `cursor::state()` is asked every 15 ms; then the pointer is no longer ours, `turn()` refuses, `settle` clears. `frame()` is not reached either |
| login, loading screen | front: before `turn()`. Else see "Smaller", 1 |
| switched off while the stick is held | the change clears, the old way goes on. `FreeMouse` off: refused and cleared |
| core swapped | the last round may leave a speed: it ends by the 50 ms, and `stop()` puts the client's own function back |
| the thread hangs or is slow | the 50 ms. If it hangs over 3 s at a swap the old core stays loaded; no turn from it |
| controller asleep or out of reach, still open | **not ended, with the setting or without**: `HidPad::poll` hands out the last report for as long as Windows reports no error. As before; see 4 |

## Smaller

1. **Turning while the client does not take it.** 0xFC71D0 asks for the pointer in every frame, but 0x4A66E0 returns at once if +0x28 or +0x29 of the camera's object is 0, and then neither turns nor moves the pointer back. Both are switched by signals (0x4A66C0, 0x4A66D0, 0x4A6AD0, 0x4A6B20, connected at 0x4A56FF to 0x4A590E). PROVEN. When they come was not found; a cutscene is LIKELY. If the stick is held meanwhile, our share is added to a pointer nobody brings back, up to the edge of the window, and the first frame afterwards turns by all of it. The old way does the same, so nothing gets worse, but the promise that nothing whips the camera round does not hold there. Repair: keep the place from before our share; if no `SetCursorPos` has come by the next question, go back to that place before adding the new share.
2. **`g_frames` stays 1 for good** once the client has asked. If another program later puts itself over the client's entry for `GetCursorPos`, the return address is its own, `frame()` is never reached again, and the stick no longer turns the camera at all until the setting is off. Repair: note the time of the last question and take the old way if it is more than 250 ms ago.
3. **Off is not free.** `frame()` asks for the window's place (two calls of Windows) and takes the lock in every frame with the setting off as well, only for the counting. `room()` is needed only if there is something to add.
4. A limit for a silent controller would be new for both ways: no report for 250 ms counts as let go. It needs to be known first whether every pad reports while nothing changes, so not now.
5. After a long time without a question (asked by nobody for 15 s, stick held for 10, let go 5 s ago) the first frame still turned by 36 steps. At most 50 ms of turning, once.

## Answers

- **Who asks:** ours stands only in the client's own table of imports, so Steam's overlay and our DLLs ask Windows and get the true place. The client asks at four places (0xB1A0BC, 0xC5DEE9, 0xC96D5A, 0xFC7211). While aiming all four get the pretended place, as they did before this setting; only the return to 0xFC7215 adds a share. The pattern for that place fits once in the file.
- **Shared memory:** speed, times, parts of steps and the pointer are written and read under one lock, by both threads, and the time is taken after the lock is held, so it cannot run backwards. `g_fed` belongs to one thread. No half speed.
- **Off:** the same movements. `rate` gives the same numbers as the old line, by its test; `turn` says no and the old line goes on; `frame` adds nothing. What differs: the cost in 3, up to 60 lines in the log, and that a window whose place cannot be asked now moves the real pointer instead of taking 0,0.
- **Two monitors, a window away from 0,0:** the pretended place and the borders are both on the whole desktop, also left of 0. Nothing found.
- **Over 200 frames a second:** parts of a step are carried over, frames of no length divide by nothing. A slow turn gives frames with 0 and 1 steps; whole numbers allow no better.

**Tests** on a copy: `mapper_test`, `look` and `mouse` pass. `look` lets go of the stick and has one frame of 200 ms; it does not try a hanging thread, nor a client that asks without taking the turn (1).

# Tenth round: the repairs of `ready` (23cd95d)

Read: `ready.h`, `t_ready.h`, `variants.h`, `work.h`, `shipped.h`, `t_shipped.h`. Tried on a copy with checks of my own in `faults` and `depths`, and with 3,000 damaged files.

## To be repaired first
1. **`ready` reads freed memory after every survey, and most variants are not made.** `groups()` ends with `g_mask.swap(mask)`, every 15 s, also when nothing has changed; the old buffer is freed. `every::Way::count` and `every::Adds::count` point into it and are renewed only when the list is made anew. Before, `assign` kept the buffer. From then on `pull()` leaves out or changes keys and `write()` stores marks that no start finds again. Shown: one more `groups()` changes the mark from cf315d04 to cda68a92. `depths` with such a swap every 0.4 s: 595 variants instead of 9,663, 22 of 606 rows with a wrong mark, not all found at the next start; without the swap it passes. In the game the swap comes every 15 s; how many are lost there is not measured. No wrong picture: the compiler is told from the living list and the key itself. Repair: swap only the first time, afterwards both are equal anyway. No test calls `groups()` after `openEvery()`.
2. **A missing source can be noted as refused for good.** `work::make` returns for a source it cannot read before it sets `refused` to 0. A slot that held a refusal keeps its 1. Shown. Repair: the first line of `make`.

## Answers
- **Made with one set, stored or given out under another?** Not on the way through the helper: work is told and stored with the same list, the shop is closed before a new one is read, and what is under way is thrown away. A crash loses only that. `shipped` takes what the client itself would take. Two gaps are left, both only if the client changes its list while it runs (whether it ever does I have not looked up). Until the next survey, up to 15 s and longer in a fight, `more` still gives out the old ones, and `notes()` stores what the client has made with the new options under the old number. Cheap to close: `notes()` has read the group already, its mask is at +0x38; compare it with `g_mask` before storing. The same 32 bytes in `more`.
- **The number.** `keep()` is the only writer and the number is never 0, so a new record cannot lose it. But what has none is taken under any options, and the options come from `shaders.xml`, which neither `source` nor `layout` covers. So after a change of that file old records are wrong and are taken; the same for what an old version of the addon writes later, also with an empty list. An old version reads new files, ignores the number, and still cuts at the first damage. Repair: take records without a number only if the number of the group today is the one of the installed `shaders.xml` as we know it (a small table).
- **A false whole record.** None in 3,000 files with wrong lengths, 4 KB of zeros or noise; no whole one lost, no whole end cut. The length is under the check value. Only a wrong length with a right check value would swallow its neighbours, and that takes a fault in our own writing.
- **Cutting while another writes.** Not within one Wine: only who holds the only handle for writing cuts, and takes the size after that. `second` passes. Two games in two prefixes on one folder do not see each other's handles, as far as I know; not tried.

## Smaller
- **A whole head with broken code stays for good.** After a power failure the code can be zeros; `scan` takes it (shown), the reader refuses it each time, and as it is in `g_have` nobody makes it again. So the game makes this one while playing, in every session. Repair: what the reader refuses from our files is taken out of the list and made again; in `variants.bin` the later of two rows must then win, `std::sort` does not promise that.
- Names of 31 letters and more no longer fit into a record. The longest in the client's file has 27.

**Tests:** `ready` in all parts but my two checks, `second`, `shipped`, and `depths` without the swap pass.

# Eleventh round: `lumps` after its repair (95a5045)

Nothing that must be repaired first. The test `lumps` passes on a copy; not tried in the game.

- **The value 0x5C0, asked once more:** free of side effects. Both classes of figures, `CoreCharacter` and `SimpleChar_t`, have 0x5FC870 at +0xB4: a binary search in the figure's sorted list (+0x148; 0x5F56D0, 0x60E640, 0x6D1CD0), 0 if it is not there. No lock, no memory, no cache, no counting; it would only complain about a null pointer in the list. The second argument 0 leaves out the one branch that asks another object. The crosshair asks with the same arguments on the same object.
- **No figure:** 0x4D6192 is reached only if the figure handed over is the one we play. With none at all the client itself reads through the null pointer in the function we stand in front of (0x4E2980, 0x4E2D80), so that way cannot be a usual one. A figure without a place (+0x20 empty) is checked: not known, nothing waits. While it is being destroyed we use it no longer than the client does right behind us.
- **The limit:** right. Crosshair: radius + 5 + value, the camera's distance on top, at least 45 for our targeting (40, and 5 to let go), 15 in reserve. In the crosshair's other branch it looks 10 m, less than that. Values that are no numbers make nothing wait. A turn count that has gone on meanwhile only makes the value older, never falsely fresh.
- **Two turns old:** harmless for what is near now, as the client's own distance must be beyond the limit, too, and that is of this look.
- **The leap:** in its first frame nothing near is put off, even if the leap is noticed a look late, by the same reason. But what was put off before the leap and is near after it has the old step until its meshes are read: in the test up to 13 frames, 222 of 259,249 looks (694 of 778,628 with the camera far out). Only with a leap within a few frames after a lump. It is said in performance.md, and it is still an exception to the rule "not by one frame". 30 looks are the one of the leap and 29 more; enough.
- **Left over from `margin`:** `Past`, `g_past`, `remember()`, `g_back`, `g_again` in t_lumps.h: 256 KB (cleared when it is switched on) and a look into the table at each change, only to judge whether a margin would pay. models.md still names that as an open question, so either measure it once and take it out, or take it out now. Nothing else: the shared place 0x4D6192 has `lumps` as its only user, and an old `margin` in somebody's addon.ini is not read.

# Twelfth round: the repairs of `ready` (f16172d) and of the even camera turn (a8db637)

Nothing that must be repaired first in either. On copies only, not in the game.

## `ready`
The checks of the tenth round pass now: with the options set anew every 0.4 s (48 times, each time the old memory given back and filled with nonsense) `depths` makes 9,663 variants, all with the right mark, and the next start finds them all; a missing source after a refusal is not noted. `ready`, `shipped`, `second` pass.

- **Copies:** `Way`, `Mask`, `Place` and `Adds` hold everything themselves. No pointer into a list that may move is left in them.
- **One place:** `learn()` alone sets mask, number and "is it known", and only while `more` is not led to us. A survey with the same options touches nothing.
- **The mask in the moment:** in `more` it is read from the entry's own group, under the lock. In `notes()` it is compared up to a third of a second and more after the client made the shader. If the client changes its options just in between, nothing wrong is kept: what is known is then the old, and the comparison fails.
- **Without a number:** only the five groups of models, and only with the numbers of the known `shaders.xml`.

Smaller, none of it gives a wrong shader:
1. **A read that fails counts as a broken shader in `shaders.bin`.** `mend()` goes on only if the read worked and the shader is whole; otherwise it wipes the head, also of a good one. `broken()` for the other file makes the difference for the head of a row, not for what follows it (`fetch` says no to both). It costs making the shader again. Repair: leave it alone if it could not be read.
2. **The number has another meaning than in 23cd95d** (names of the options instead of the bits). What a copy of that state has written is not taken but made again once.
3. **The line "were made with other options ... and are made anew" comes at every start**, as the old records stay in the file and are counted again though newer ones are there. It also counts records without a number of all other groups, for which it is not true. Count only what is missing at the end.

## The even camera turn
`./build.sh test`, `look` (78 checks) and `mouse` pass on a copy of a8db637.

- **Back to the old place:** what was offered is subtracted exactly, also at the edge of the window, as the movement that really came about is what is counted. `SetCursorPos` and every place set by somebody else clear it.
- **Is there a turn without `SetCursorPos`, which would now be taken back?** Read in the client: 0x4A66E0 puts the pointer back only if the main mode says so (+0x3C). Yes for aiming, turning the camera and turning the figure. No for the usual mode, for the circle on the ground, and in the making of a character while nothing is dragged. The usual mode does nothing with the movement. The circle goes by the place of the pointer itself, so it would spring back if it were the main mode with a hidden pointer. But it is laid over aiming (+0x1C), and then aiming is asked, which says yes. And the way in of the usual mode and of the circle does not call what hides the pointer for the others, so the pointer is not ours there. To be tried in the game once: place a circle with the right stick.
- **After 250 ms without a question:** pushes of the old way are dropped at the next question if the client has not taken them, and if it has, `SetCursorPos` has cleared them and begun the share anew. So neither twice nor a jump. In the test at most 14 steps in a frame at both changes, a pause of 246 ms.
- **A frame longer than 250 ms:** the old way sets in and is dropped again; the limit of 50 ms holds.
- **With the setting off** no question to Windows about the window any more. The one thing that differs from before is that an offered turn that is not taken goes back. That is meant, and said in movement.md.

# Thirteenth round: `ready` tidies up its files (d0fdcc8)

No way found in which a good shader that is needed today is lost, and nothing that must be repaired first. On copies only; not under Windows.

Tried: the game's process ended by itself at 120 moments while 24.7 MB became 12.4 MB: each time the file was the old or the new one, whole to the byte. A copy of a real `shaders.bin` (56.7 MB, 10,742 records): all 9,242 shaders the same after copying; only 4.5 KB are of no use, so it would be left alone. 9,663 variants for depth: all the same after copying, also with one of the groups alone (9,573 rows), and with 40 damaged places nothing lost that was not broken before. `./build.sh test`, `faults`, `depths`, `shipped` pass.

## Answers
1. **Lost at a bad moment?**
   - *Killed or no power:* the new file is flushed (`FlushFileBuffers`) before it takes the place of the old one, in one step. What is left of a stop is `.new`, deleted at the next start. No power was only read, not tried.
   - *Disk full, swap refused:* the old file stays; tests for both are there.
   - *A second game:* while copying we hold the only handle for writing. Between letting go and the swap another may take the file; then the swap is refused, as it is open.
   - *A virus scanner:* holding either file it stops the swap, no harm. But a fresh file is what a scanner looks at, and we open it for writing right after the swap, once. If that is refused, the session goes on as if a second game had the file, and nothing is made until the next start. **Repair:** try again for a second or two when it is a sharing violation. The same for `variants.bin`.
   - *Too large:* over 4 GB it is not opened, over 1 GB nothing is added. The lists take 24 bytes a row and more while they grow, in the game's memory; harmless at 66,000 rows, not at some millions. A limit of a million rows, above which nothing is tidied up, costs nothing.
2. **Judged of no use although needed?**
   - *shaders.bin:* no. One copy of each key stays, also of a group that is not known now; usable before others, the later before the earlier. Gone for good is only what has another layout.
   - *variants.bin:* what a row needs is kept with it, also from a group that is gone, and gets its new place. Nothing is done unless all five groups are known. But then everything made with other options or another source goes at once. If the options are others for one session only (somebody tries another `shaders.xml`, an update that is taken back), all variants are gone and are made again: 22 minutes of one processor. Nothing wrong comes of it. A half-read list is not the danger: the client has read `shaders.xml` before it sets +0x3C (0xDBEEAA to 0xDC1637), and we wait for that, except when `ready` is switched on again later. If it is to be spared: tidy up only when the marks were the same at the start before.
   - *Copying* `shaders.bin` does not look at the heads again, `variants.bin` does (`good`). If the file were another one than at the look, the copy would be rubbish of the right size. It takes a second game that comes and goes within microseconds. **Repair, one line:** `whole()` for each record before it is written.
3. **When:** only at the first look into the files after a start, only without a world to look at. Asked at each record and once more before the swap; a stop leaves the old file, and that session does not try again. What cannot be stopped is the flush: on a slow disk it can take longer than the 7 s for which switching off waits, and then "it does not end" is said. Rare, and harmless.
4. **`mend()` after a failed read** leaves the shader alone in both files, also when it is the one behind that cannot be read. **The count** is right: only what has no newer one, once, when it is put on the list.

# Fourteenth round: `ready` (22cdcc7) and `/perf config load` (f92328f)

One thing should be repaired first: (1) of `config load`. The native tests, `faults`, `ready` and `shipped` pass on a copy.

## `ready`
- **Opening again, `whole()`, the limit, the flush:** right. It waits only after a swap of ours, two seconds at most, and not when switched off. If the swap was refused because of a second game it waits those two seconds as well; nobody stands behind it. In pieces of 2 MB there is little left for the last flush, and between two pieces it is asked whether to stop.
- **An old thread:** `set(true)` first ends the one before, as switching off does, and says no if that does not end. By reading only.
- **Wrong layout given out?** No. Only what has the layout of today gets into `g_have` and into the list of what was used; the key with the layout in it is only for tidying up.
- **Growing without end?** No. Going to and fro between two layouts keeps one copy of each key for each layout. Two starts in a row with the same ones drop all others. Only a new layout at every single start would go on growing, up to the 1 GB at which nothing is added.
- **What is not covered by the rule:** other options with the same layout. As soon as a shader has been made anew with them, the old copy goes at the next tidying, also when `ready` is switched off and on in the same session. It costs making them again if the options go back; the variants are spared by `marks.bin`.

## `/perf config load`
1. **Settings can be lost if somebody is writing `addon.ini` in that moment.** `settings()` opens it with `FILE_SHARE_WRITE`, so it also reads a file that another program has just cut to nothing and is filling again. What it read then takes the place of the whole. With 35 of 55 bytes read `LimitFps` was gone, with none everything but the switches (tried with `withKeys`, not with two programs). A file that is not there for a moment, as some editors save, counts as an empty one, too. **Repair:** open without `FILE_SHARE_WRITE`, then somebody who writes is waited for like any other; and take "not found" as "not now". The addon cannot run without the file, so it was there.
2. **No flush before the swap.** After a power failure the new file can be empty. `FlushFileBuffers`, as in `ready`.
3. **Does the core hang?** No, but the picture can stand still: the command runs with `g_lock` held, which drawing takes in every frame, for up to 20 times 25 ms, half a second and a little, if the file is held all that time. It ends always, and says so. Shorter: 5 tries.
4. `hSave`: 5 tries of 5 ms and a line in the log; Perf calls it only at commands, a comparison and a start. A click in the settings menu (`setOption`) is not tried again, and the log says it was set even if it was not.
- Two of our own at once do not happen: commands and menu are read on the same thread, one after the other.

# Fifteenth round: src/inifile.h (7b1c09a)

Read: `src/inifile.h`, `setOption` in `src/addons.h`, `settings()` in `addons/perf/addon.cpp`. Run on a copy: `findini` passes, and own checks against the same header (Wine, no game).

**First to be repaired: a good `addon.ini.bak` is overwritten by a bad file.** `keep()` replaces the copy of an earlier session at the first change, whatever the file looks like by then.

| addon.ini at the first change | good .bak, 454 bytes, becomes |
|---|---|
| cut to a third, closed; a click | 151 bytes |
| the same; `config load` with `least` taken at Perf's start from the cut file | 151 bytes, and the load says it is done |
| no settings at all in it; a click | 7 bytes |
| empty; two clicks | 21 bytes |

So the copy is lost exactly when it is needed. It is also written in place, not flushed. Tried: no copy of a text without `[Settings]` or of less than half the length of the copy that is there; else `.bak.new`, flushed, then the swap. All four cases then keep 454 bytes and `findini` still passes. The price: whoever shortens the file by more than half keeps the older copy.

```cpp
std::string was, n = b + ".new";
if (withKeys(t, "Settings", {}) != t || (read(b.c_str(), &was) != NONE && t.size() * 2 < was.size())) return;
if (!write(n.c_str(), t, true) || !MoveFileExA(n.c_str(), b.c_str(), MOVEFILE_REPLACE_EXISTING)) DeleteFileA(n.c_str());
```

**Small, can wait**

- `config load` runs on Perf's own thread (the third-reading note of round 14 had it under the lock of drawing: wrong, `command()` only leaves a note), a click on the core's. A click between the reading and the swap of `set` is lost, though the log says it was set: 399 of 400 when started together, 2 of 400 one ms later, 0 of 400 from 2 ms on. By hand hardly to be met. A mutex named after the process around both would close it.
- A read-only file: untouched, `.new` removed, but the reason given is "another program holds it".
- An addon.ini that was already cut when Perf started passes the check of half the length. Nothing more is lost by it, only the copy, see above.

**In order**

- 150 swaps with a reader beside them: never short, never missing. 1,500 clicks with a reader that never lets go: 1,413 refused and said so, none halved.
- A new start of the addon waits up to 8 s for Perf's thread; the tries take half a second.
- `.new` left by a kill: overwritten and gone after the next load; nobody reads it.
- Folder without writing: load refused, file the same; a click still works, without a copy.
- Somebody new: every addon ships with `[Settings]`. A file shortened on purpose starts Perf anew, which takes the new length.

# Sixteenth round: onesweep, outside, splash, the late windows, the wait at the login (c6cf0c9)

Can go. Repaired here, all small:

- **The wait on the character list** (`SwlPadLogin`): the numbers also vanish when the client leaves the state of the list, as when the connection goes. The held press would then have gone through at once, also behind the options or a question. Now none must be left for 0.4 s, with nothing of the game above the list. Enter held down no longer counts as the second Enter: it has to be let go first.
- `outside`: the device is read once, not twice; its share in the three common places is counted once however often it is switched on (the addon itself never did it twice).
- `test/unpack.cpp`, never run before, failed for faults of its own: a loader did not give back its hold on a file, the picture of one point is left to the client, and two textures the client itself leaves behind with broken files were counted as ours.

Read, nothing found:

- **onesweep.** After the place that is left out the client uses only its frame, no register. The hold on the movie and its release are both left out. The look goes only to the movie that is current. A round left by an exception: the next window that closes more than two seconds after its start is swept for at once; until then the memory waits, it is not lost.
- **outside.** The file is held by the thread that calls, for the whole call. The list of textures and what is in it are changed only under the manager's own lock, which is held for the look before; after the unpacking everything is compared again under both locks. No lock is held while waiting for a turn.
- **splash.** Larger factor at least 1, so never smaller. Only a window made smaller while the picture stands would show it without its smaller sizes, for that moment.
- **Late windows.** Every function that others call before `make()` touches plain values only, or parts that are not there, which Flash passes over; `show()` makes them first and sets them all. No `stop()` of the eight needs a part.
- **odds, pointer, Points=1.** Unknown keys in addon.ini are not read, unknown names in a saved configuration are passed over.

Nobody is seen or can be targeted earlier or later by any of these. Not seen in the game.

# Seventeenth round: "Only you tilt the camera" (4d50fc4)

Can go with what is repaired here; without it, not.

**Repaired: the view could tilt by itself, by us.** The cut of what the stick did not do (`given()`) compares the client's turn with the answer to its last question for the pointer, and that answer stayed valid for ever. Two ways to meet an old one:

- Another program puts itself over the client's question (an overlay; `test/look.sh` knows the case). Then no question reaches us any more, and every frame was cut to what the stick did in the last one that did: after letting go the view went on tilting, in the stand-in 5 to 8 degrees in 0.4 s, up to the limit. Now it stands still.
- When the client begins to look round with a button of the mouse held (`ActionModeCharacterLook_c`, 0xAB6423) it turns the camera by 0, 0. That became the stick's last share once more.

Now an answer is done with once the pointer has been put back, and a turn by nothing stays one. In doubt nothing is cut. `test/tilt.sh` has both cases and fails without the repair. Its stand-in put the pointer back before it turned; the client turns first (0x4A676F, then 0x4A67E8), and now it does too.

**Read in the program, in order**

- *Who writes the tilt.* The four places of the table; the two with a fixed address and those in 0x4D4B00 to 0x4D7A00 were looked through again. Changing to another camera (0x4D15D0) only sets which one is current. So no zone change, death, scene or login gives this camera a tilt that would be put back. While another camera is current its place is not computed, and a turn by the mouse changes nothing (0x4D5754).
- *Limits.* The client cuts first, then we learn: at the limit nothing piles up.
- *Inverted axis, sensitivity.* Both come after our comparison (0x4D57B3, 0x4D57C0); it sees whole steps. The middle is rounded down to whole points (0xAB00C3), so half a step cannot stay over.
- *A hitch or few frames a second.* With `EvenCamera=1` a frame gets one share, and exactly that is compared; what runs into the edge of the window is counted as cut. With 0, or after a hitch of over 0.25 s, what the thread of the controller pushes during the turn is counted for the next one. No real turn of the stick is eaten.
- *The real mouse.* When the pointer is the real one nothing is cut, and its turn is learned like the stick's.
- *Turning to a target, FreeCamera, autorun, follow:* they change the turn (+0x5C), never the tilt.
- *Threads, reload.* `g_out` and `g_dead` are only for the log. The drop flag is set before the calls are led to us. Registers and SSE are kept at the call that needs it; the other two follow the rules of the client's compiler. After the calls are put back, `quiet()` waits.

**Not repaired**

- It works while a controller is *connected*, not while it is used. Who plays with mouse and keyboard and leaves one plugged in loses the levelling too, also with `CameraFollow=1`, where they have asked for it. Suggestion: off while `CameraFollow=1`, or say so in the menu.
- With `EvenCamera=0`, if a question is not followed by a turn, up to a few steps pushed during the turn before are lost or cut, once.

Nobody is seen or can be targeted earlier or later by it. Not seen in the game.
