# The client's code: from the file to the finished thing

Study of 2026-12-29, nothing tried in the game; what was built of it afterwards says "Built". Basis: the client's machine code (base 0x400000), its index and data files (only read), 170 seconds of samples of both threads (one sample 0.5 ms; older than most of our switches), `perf.csv`. **The loaders' threads were never sampled, and there is no recording of a loading screen.** What runs there was measured outside the game: the client's own functions, taken from its file, in a 32-bit program, each against the new one in turns, 15 rounds, one thread, lowest priority, on a very busy computer (load 40 to 58). Times are the middle of the rounds; the spread is given.

**In short.** The way of a file is in good order: a sorted index, up to half as many loaders as the processor has threads, each reading whole files in one go. The unpackers are old, and new ones take 40% of the time or a little more, but none of this runs on the two threads that make a frame. One real mistake was found, in what is done with a skeleton after loading: up to 4 ms of a long frame.

| | What | Where | State | Costs | Gain | Serves | Risk |
|---|---|---|---|---|---|---|---|
| 1 | For each new character the name of every bone is searched for `bonefx:` letter by letter, with a call for capital letters for each | 0x8F2D55 calls 0x9A83A0 | PROVEN | 33 ms of the main thread in 170 s, but 4.0 ms of the frame's 14.5 and 11 ms for messages | nearly all of it | long frames | very low |
| 2 | zlib 1.2.5 unpacks the ground, effects and Flash files | 0x15770C0, five places | speed PROVEN, use in a frame OPEN | 0.25 ms for a piece of the ground, 43 ms for the skill window | 60% of the ground's, 35 to 40% of the window's | loading, opening windows | low to middle |
| 3 | At most about 100 files are started in one turn of the main thread | 0x95046C, 0x94A9B3 | the limit PROVEN, that it holds anything up OPEN | loaders may have nothing to do while the main thread is in one long frame | unknown, at most some tenths of a second at a change of zone | loading screens | middle |
| 4 | Each file read is checked with MD5 | 0x96EB40 | PROVEN | 0.3 ms for a mesh of 180 KB, on the loaders | not worth the loss | loading | - |

## 1. The bones of a new character

0x8F29B0 finishes the model of a character when its files are there (RDBAsyncLoader, 0x530FE0). It goes through all bones and looks for names like `bonefx:environ_oil_lamp`, which put an effect on a bone:

```
8f2c99: push 0x19bef0c            ; "bonefx:"
...                               ; for each bone: its name (+0x85) copied into a string
8f2d50: lea  eax,[esp+0x74]
8f2d54: push eax                  ; the name
8f2d55: call 0x9a83a0             ; where is it, capital or small?
8f2d5a: cmp  eax,0xffffffff
8f2d5d: je   0x8f2f16             ; not there: next bone
```

0x9A83A0 goes through the name letter by letter. For each it takes the letter out of UTF-8 and calls the C library's `towupper` twice (0x9A848E, 0x9A849E, both 0x119E621), once for the name and once again for the same first letter of `bonefx:`. Each of these calls fetches the language settings of the thread (0x1197C6F) and asks for the kind of the letter.

**How often it is for nothing.** Of the 1,062 skeletons on the disk (type 1010002) 40 have such a name. The names are like `rig_bone_L_leg_twist_J01`; there are up to about 200 in a file.

**Cost.** 67 samples = 33.5 ms, all on the main thread, all from this one call, in 87 passes of 0x8F29B0 (0.4 ms for each). They come together with the messages of the server that make characters (0x43B990), the heaviest single thing the main thread does (performance.md):

| messages in one go, ms | of it this search |
|---|---|
| 14.5 (at 56.6 s, part of a frame of 26 ms in loading.md) | 4.0 |
| 11.5 | 2.5 |
| 11.5 | 1.5 |
| 11.0 | 4.0 |
| 11.0 | 1.5 |
| 10.5 | 2.0 |
| 10.5 | 0 |

Of all samples in `towupper` none comes from anywhere else. None of our switches touches it.

**Repair.** The call at 0x8F2D55 (`E8 46 56 0B 00`) leads to a few instructions of ours: has the name (first argument, a `std::string`: text at +0, or a pointer to it if +0x14 is 16 or more; length at +0x10) a `:` in it? If not, return -1 and take five arguments off the stack (`ret 0x14`), else jump to 0x9A83A0. The client's function has many other callers, they stay as they are.

**Tried to refute it.** Can something other than `:` match a `:`? Yes, as building it showed: 0x9A52F0, called for every letter, also reads `&#58;` as `:` (and names like `&amp;` from a table). Two more: a `:` written in UTF-8 with more bytes than needed, and a letter above 0xFFFF whose lower half is 0x3A, as only 16 bits are compared. So a name with `&` or any byte from 0x80 up has to go to the client, too. `towupper` leaves `:` alone and turns nothing else into it. Names of bones are made by the publisher's tools, and those seen are plain ASCII. Does the search do anything besides? It only reads. Is it compiler noise? No, the calls are in the samples. Does it matter for frames per second? No: 0.02% of the main thread. Only for the long frames in which people appear, and there it is a quarter to a third in the worst ones, nothing in others.

**Test outside.** All names in all skeletons through both ways, the same answer each time; names with 15 and 16 letters, as the text moves elsewhere there; empty ones; the stack as it was. `towupper` needs the client's C library running, so either a stand-in for 0x119E621 or the function in our own words. **In the game:** a counter: names asked and passed on, and the time of 0x43B990 for the longest one; a place with many people, by teleport.

**Built: `bones`** (`addons/perf/t_bones.h`). Only this one call. Passed over is a name without `:`, `&` and bytes from 0x80 up, and only if the question is exactly this one (`bonefx:`, from the start, the whole text, the whole pattern). Test with the client's own function (`test/findbones.h`; its questions to the C library for a large letter and a number are filled in): all 103,073 texts in the 1,062 skeletons, among them 17,482 names of which 308 have a `:`, 324 odd ways to write the mark, a million made-up names, four threads: always the client's answer. A name takes 34 instead of 290 ns, and in the game the C library's part comes on top. Not tried in the game.

**Beside it, not a finding.** The rest of 0x8F29B0 is the script that belongs to a character (0x778260, 55 ms in all, once 8.5 ms in one go): formulas and commands made anew each time. A single place that stands out was not seen.

## 2. The unpackers

**A correction.** performance.md says "nothing to unpack". That holds for the outer wrapping (`IOz1`, `IOz2`). Inside some kinds of files there is zlib data all the same. From samples of each of the kinds on the disk:

| Kind | On the disk | Inside | Who unpacks | Thread |
|---|---|---|---|---|
| ground, shape (1066602) | 18,955 files, 557 MB | zlib, twice as large unpacked, 70 to 80 KB | 0xCD2E37 | loaders: no sample on either thread on a route that loaded ground |
| ground, layers (1066603) | 14,144 | PNG | d3dx11 | `unpack` |
| particle effects (1010207) | 10,396, 21 MB | zlib, 3.5 times | 0xCA8E15 | loaders, the same way |
| Flash (1000624) and `Data/Gui` | 14,340 files, 704 MB; 160 of 2,059 loose ones | mostly zlib | 0x12A335C, in bites of 4 KB | OPEN: no sample of it |
| pictures, probably maps and icons (1000636, 1010042, 1010008) | 1,418, 168, 1,161 | PNG, some JPEG | the client's libpng and libjpeg | not followed |
| textures, meshes, animations (1010004, 1010001, 1010003) | 21 GB of 35 | as they are used | - | - |
| music and speech (1020002, 1020005) | 2.4 GB | Ogg Vorbis | FMOD, which has threads of its own; not followed | - |

LZMA (0x8871E0) and the two other zlib places (0x886E10) are for what comes over the network. LZ4 was not found in the client.

**The client's zlib 1.2.5 against libdeflate 1.25** (MIT; both 32 bit, both with their check sum, results the same to the byte):

| Real files | client | libdeflate | rounds from - to |
|---|---|---|---|
| 120 pieces of the ground | 0.23 to 0.31 ms each | 0.10 to 0.13 | 26 to 55 / 10 to 34 ms for all |
| 400 particle effects | 0.017 to 0.024 | 0.007 to 0.009 | 6 to 18 / 3 to 5 |
| 292 small Flash files | 0.079 | 0.047 | 21 to 38 / 13 to 22 |
| `AbilityBar.swf` | 2.4 | 1.3 | 2.3 to 3.5 / 1.3 to 1.9 |
| `SwlPadBar.swf` (ours) | 4.2 to 5.5 | 2.0 to 2.8 | 4.2 to 6.2 / 2.0 to 2.8 |
| `SkillHiveSimple.swf`, 17 MB | 42 to 45 | 27 to 28 | 41 to 68 / 26 to 37 |
| `LoginCharacterSelection.swf`, 19 MB | 45 to 49 | 27 to 28 | 41 to 64 / 26 to 50 |

**What it is worth.** In running: 0 ms of a frame; a piece of the ground is there 0.15 ms sooner. At a change of zone: 200 pieces would save 30 ms of processor time, shared by several loaders. That is nothing one can feel. The only case with a size is a large window: 43 ms once, when it is opened. If that is on the main thread it is a long frame by itself.

**Repair, if a recording shows it.** For ground and effects all data is there at once and the call is a single one with 4 (`Z_FINISH`), so libdeflate fits at 0xCD2E37 and 0xCA8E15. It cannot work in bites, so not at 0x12A335C; there the way is to have the file unpacked beforehand. **For our own windows it is free:** a SWF may lie on the disk unpacked (`FWS`); 1,899 of the 2,059 do. The client's own files stay as they are.

**Built: our own three files unpacked.** `SwlPadBar.swf` 1.8 MB instead of 0.8, the two small ones 0.15 and 0.12 instead of 0.07 each. That spares the client 4 to 6 ms for the large one at each start and `/reloadui`, by the table above; not measured in the game. Written so by `ui/compile.sh` and by everything that adds to them (`addfonts.py`, `addicons.py`, `addmapicons.py`, `addgame.cs`). Content the same as before, from the Python files and from the C# one, with the installed game (`test/release/same.py`). Our DLL only looks at the time of the file, never into it.

**Left out: libdeflate.** It fits at 0xCD2E37 and 0xCA8E15, but brings 0 ms to a frame, and that is not worth somebody else's library in our DLL.

**Tried to refute it.** Is the client's code slow only because it runs outside? It is the same machine code, and with the memory of the C library, not the client's, so rather too fast here. Would a new zlib do? Its gain lies mostly in 64 bit; not measured.

## 3. About 100 files a turn

The manager of files counts in +0x8C what was started since the last turn of the main thread (0x94A872 sets it back to 0, in 0x94A810). Who asks for more than that is put into a second queue (0x950510), of which the next turn takes 100:

```
950466: mov edx,[esi+0x8c]
95046c: cmp edx,0x64
95046f: jle 0x9504b3        ; else into the second queue. Files wanted at once (bit 3 of +0x50) go past this
...
94a9b3: cmp eax,0x64        ; from the second queue, until 100
```

In the same turn at most 101 finished ones are handed on (0x94ABA3).

**Why it could matter.** `things` in `perf.csv` rises by 1,700 to 2,700 at a change of zone, so 17 to 27 turns at least. The first turn of a new zone is the long one: 260 to 390 ms, in most of these changes. In it the loaders get 100 files, a few milliseconds of work for a dozen of them, and more only while the main thread itself waits for a file, as it then goes through 0x94A810 too.

**Tried to refute it, in good part with success.** The limit has a sense: all wait in one queue, and a file the main thread waits for would stand behind 2,000 others, 50 to 100 ms by the numbers above. In the recorded scene one of 41 samples of starting files comes from the second queue, so in running it hardly ever counts. How much of the 260 to 390 ms is spent waiting anyway is in `c_load_ms`: from less than 1 up to 396 ms in the lines with such a change. So it may be that nothing is lost.

**First a counter, no repair:** the largest number started in a turn, how many went into the second queue, and the time from the first to the last. Places: 0x950510 (into it) and 0x94A9A8 (out of it). Only if thousands wait there for more than about 0.2 s is a change worth trying: more turns while the zone loads, better than a higher limit. As a number in the code the limit cannot go above 127.

**Built: `starts`** (`addons/perf/t_starts.h`), only the counter: how many files went into the second queue, how often it filled, the most in it, how long some waited, how many loaders were at work meanwhile and for how long none was. The largest number started in one turn is left out: it is the limit whenever something waits. How many wait is read from the queue itself (tail less head, +0x80 and +0 of what +0xD4 points to). Tested outside with the client's own way into the queue and its loaders' job (`test/findstarts.h`), not in the game. **What to look for:** loaders without work for more than about 100 ms at a change of zone, while files wait. Otherwise this finding is closed.

## 4. The check of each file

After reading, 0x96EB40 works out the MD5 of the file (0x8689C0) and compares it with the index. If it differs the file is fetched from the publisher again. Not for textures (type 0xF6954) and what is marked with 4 in the index. Of six kinds 30 files each were checked: all fit, but only 8 of 30 textures, so textures are left out for a reason.

The client's MD5 does 560 to 610 MB a second: 150 meshes, 26.8 MB, 44 to 48 ms (42 to 93). For a mesh of the usual 58 KB 0.1 ms, against 0.01 ms for reading it when Linux still has it and 0.6 ms when not. So when a place is visited again the check is most of the reading. But it is on the loaders, shared by a dozen, and it is what repairs a damaged installation. **Leave it.** MD5 cannot be split up, so a new one would be only a little faster. Whoever wants files to come back faster keeps them (`store`), then neither is needed.

## The way of a file, for whoever looks next

- **Index** (`le.idx`, 60 MB, 760,000 entries): in memory as a sorted list of kind and number (+0xCC), 28 bytes of place beside it (+0xDC). Search by halves, 20 steps (0x96E550), under a lock that many may hold for reading. 10 samples on both threads together in 170 s. A hash would save nothing.
- **Reading** (0xF9A040): the whole file in one `ReadFile` at its place (0x8732A0), one open handle for each `.rdbdata`, no lock of the client's. On Windows a handle opened this way lets one reader through at a time; Wine reads side by side. Built as `beside`, off: [ideas-2027.md](ideas-2027.md). OPEN how often two meet at one file.
- **Loaders** (0x466760): half of what the job library takes as the number of threads, so 12 on this computer if it sees all 24. Job 0x976B00, work 0x9763F0. What a kind does with its data runs there as well.
- **Handing on** to the main thread: 0x94A810, 80 samples in 170 s.
- **244,421 of the 760,000 entries are not on the disk** and come from the publisher when first needed, for example 15,000 of 37,000 textures and 32,000 of 69,000 meshes. Such a thing appears late, by as much as the network takes. How many of them the game still uses is not known.

**The whole index is not written in play.** loading.md names that as a possible reason for a freeze. In the running game of this evening the file was changed several times (21:42:01, 21:49:47, each time together with `32.rdbdata`), but it was still the file made at the start, 20:49:39; the client writes the whole of it as a new file. So only single entries were written, and around the one at 21:49:47 no long frame was recorded. One evening, a weak "no" for candidate 2 there.

## The frame of 40 ms with 33 on the main thread

Not explained. In the samples no reading or unpacking of files is seen on the main thread at all, and its part in handing them on (0x94A810) never takes 2 ms in one go, so it is not that, unless it was a window being opened (43 ms for the skill window, thread not known). What does get long there in this recording:

| | longest | where |
|---|---|---|
| messages of the server, characters appear | 14.5 ms | 0x43B990 (finding 1 is up to 4 of it) |
| the Flash engine tidies up | 13 | 0x1336440, `src/sweep.h` |
| models taken in | 10 | 0xD1A630, `lumps` |
| the Flash engine goes through everything | 7 | 0x133BA10 |

None reaches 33 alone; two or three in one frame do, and they go together: running into a place with people brings models, characters and name plates at once. LIKELY, no more. **What a new recording should be asked:** in each frame above 30 ms the time below 0x43B990, 0x1336440, 0xD1A630, 0x133BA10, and of 0x12A3310 and 0x15770C0 at all. It should also hold the loaders' threads and one change of zone.

## Looked at and dropped

- **Reading one number at a time.** Each number of a file goes through a call by table (0x8794E0). Long lists are mostly read as blocks: heights of the ground (0xCA5390), textures (0xCA0F60). The one that is not is the mask for rain (0xCAB670, type 1066611): a call and a conversion to 16 bit for each of 262,144 to 2.4 million numbers. 0.8 to 7.5 ms, against 0.02 to 0.36 with `vcvtps2ph`, set to cut off, the same to the bit. Once for a zone, 60 zones have one, on the loaders.
- **33 walks through all 760,000 entries at the start** (0x968B50, once for each data file). Looks bad; rebuilt outside it takes 16 to 35 ms, once.
- **All of one kind** (0x969830): search by halves, then a walk over just those.
- **Making room for 10 seconds a frame** (0x94A9D3): housekeeping.md, 2.
- **Loading screens' pictures** (JPEG, 0xC23490): unpacked in a job, not on the main thread.
- **0x90EE40** (animations, 337 samples of the main thread): not loading, only the wait for memory at the counter of an animation in use.
- **0xDE53B0** (formats of corners, 278 samples of the drawing thread): one lookup by number, waits for memory. Not a matter of data files.

## Not reached

The conversion of meshes after reading (0xCE89E0) in detail and of animations; the client's libpng for maps; which thread unpacks Flash files; Substance textures (0xE1D250, no samples). For a loading screen as a whole only a recording can say what counts.
