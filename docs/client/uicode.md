# The UI's engine and our own code (study, 2026-12-29)

From our sources, the client's machine code and 170 seconds of samples of both threads (2,000 a second; one sample is 0.5 ms). 173,952 samples of the main thread, 310,784 of the drawing thread, 22,225 game frames of 7.64 ms. One run, one computer, one character with one set of settings. Nothing was built or tried in the game, and no code was changed.

PROVEN: seen in the code and in the samples. LIKELY: one of the two is missing. OPEN: a question. Every gain is an estimate until it is measured in the game.

**The main thread limits only about 8% of the frames** (`mainthread.md`). So what is saved in scripts shows little in the mean fps. It helps frames that are long because of the main thread. Only P1 and P2 are on the drawing thread, which does limit.

## How ours was told from the client's

**The scripts run 60 times a second, not once a game frame.** The samples of scripts (0x135344D below 0x124AFC0, 0xB1699E, 0x4211CF: 38,566) lie in 10,168 steps. A step costs 1.90 ms and falls into fewer than half of the frames; 0.87 ms a game frame is the mean over all of them. Everything below is given for a step; times 0.4575 it is for a game frame.

Our UI counts its steps (`SwlPadBar.tick`) and does some work only at every 8th, 15th or 20th. These calls leave marks in the samples, and with them each step could be given its number:

| call | expected at | found there |
|---|---|---|
| GetAllActiveQuests (0xA83FBD) | tick % 20 = 7 | 774 of 774 samples |
| GetQuest (0xFFEAED) | tick % 8 = 3 or tick % 20 = 7 | 1,692 of 1,693 |
| our look at the bags (0xB7A2B6, 0xB7A176) | tick % 15 = 0 | 280 of 282 |

Steps with and without our work were then compared. Work we do in every step cannot be found that way; for it the nesting of the calls was compared with the sources (U2, U3).

| ours, found so far | ms a step | ms a game frame |
|---|---|---|
| periodic work (U1) | 0.31 | 0.14 |
| is the character gone? (U2) | 0.15 | 0.07 |
| looking for subtitles (U3) | 0.10 | 0.05 |
| reading state.xml (U4), not part of the 0.87 | 0.12 | 0.055 |
| **together** | **0.68** | **0.31** |

So at least 0.56 of the 1.90 ms, 29% of the scripts' time, is ours. It is a lower bound: about 20 clocks of ours and the rest of `frame()` run in every step and are not in it. The remaining 1.34 ms are ours and the client's together.

**To settle the rest, two minutes for the user, nothing to build.** Switch Record on, stand still in a quiet place for 60 s, type `/setoption SwlPadBar false`, wait 60 s, type `/setoption SwlPadBar true`. Then compare `main_ms` in the lines of `perf.csv` before and after (leave out the line in which it changed). The difference is all of ours, with drawing and reading of files. `/perf` does not answer while our UI is off.

**Or a counter:** at the call of a clip's handler (0x1352AB2, 0x1347472; the clip in `esi`, its parent at +0x20) add up the time for each topmost clip. Where a clip has its name was not looked up.

# Part 1: our own code

| | what | where | state | cost | estimated gain | risk |
|---|---|---|---|---|---|---|
| U1 | quests and zone asked again and again, only to find nothing new | `SwlPadData.as`, `SwlPadTrack.as`, `refresh()` | PROVEN | 0.31 ms a step; one step in 40 takes 3 ms longer | 0.25 ms a step; steps of 4.6 ms become about 1.7 | low |
| U2 | seven clocks ask in every step whether the character is gone, and each goes through a list | `SwlPadBar.as` `gone()` | PROVEN | 0.15 ms a step | 0.13 | very low |
| U3 | every name in `_root` is compared in every step, to find a new subtitle | `SwlPadMoved.as` `subtitles()` | PROVEN | 0.10 ms a step, only if subtitles were moved | 0.09 | low |
| U4 | state.xml is loaded and taken apart in every step | `SwlPadBar.as` `poll()`, `onState()` | PROVEN | 0.12 ms a step | 0.05 to 0.08 | low |
| P1 | `texlod` waits for memory four times for each texture | `t_texlod.h` `rest()` | PROVEN, known | 0.168 ms a game frame, drawing thread | OPEN, at most 0.1 | medium |
| P2 | `views` reads four numbers at once that it has just written singly | `t_views.h` `swlpad_drawViews` | PROVEN | 0.026 ms a game frame, drawing thread | 0.02 | very low |

## Built

Calls to the client for one step, counted in the UI test while nothing happens (scene `asks`, stand-in with 6 quests, subtitles moved, data for the addons switched on). What they save in milliseconds has not been measured in the game yet.

| | call | before | after |
|---|---|---|---|
| U1 | `GetAllActiveQuests` | 0.049 | 0.004 |
| U1 | `GetQuest` | 0.419 | 0.028 |
| U1 | `LDBGetText` (name of the zone) | 0.123 | 0 |
| U2 | `GetClientCharacter` | 8.64 | 2.66 |
| U3 | `substr` (mostly names in `_root`; 8 of them are for something else) | 72.5 | 10.6 |
| U4 | `parseInt` (taking state.xml apart) | 14 | 0.5 |
| U4 | loading state.xml | 1 | 1 |

**U1 as it is now** (`SwlPadTrack.look`, `SwlPadData.quest`): 16 signals of `QuestsBase` mark the list as out of date; it is then made anew at the next look, at most a third of a second later as before, and at every look for 2.5 s after that, because a signal may come before the client's own list is right. The same when the tracked quest, the zone, the character, a window of ours, a setting or a row that is not a quest changes. Without a signal: every 4 s first only the list of quests, then the goals of one quest at each look. So a goal that changes without any signal shows after up to 4 s plus a third of a second for each quest in front of it. Distance and time go on three times a second. `refresh()` was left alone.

**U2 as it is now** (`SwlPadBar.gone`): the first clock that asks in a step works the answer out, the others take it. `frame()`, which runs after the clocks, always asks for itself and then forgets the answer, and none is used for more than 8 ms. So no clock works with an older answer than its own step's.

**U3 as it is now** (`SwlPadMoved.fresh`): the client keeps its clips in `GUIFramework.SFClipLoader.s_TopLevelClips`, sorted by layer, modal ones last, and `Show2DText` puts subtitles into the topmost layer. So only the last few are looked at, in every step as before; a new subtitle is moved in the same step as before. All names are still gone through twice a second, and in every step where the list is missing. The log says once which way is used: "moved: subtitles are found by the game's list".

**U4 as it is now** (`SwlPadState`, `numbered()` in `src/settings.h`): the DLL writes a number in front (`s`) that goes up with every writing. While it stays the same, the UI only does what must go on in every step: mouse, typing, the waiting chat. A new number is taken in full three times, because a file can be read while it is being written, and twice a second everything is. A DLL without a number: as before. **A press takes as long as before:** the file is still loaded in every step, so it is seen at the next one, 0 to 17 ms after the DLL has written it. The client still parses the file in every step (about a quarter of the cost); that was not changed.

## U1: periodic work

Cost of a step by what it does (10,168 steps):

| step | ms | more than a plain one |
|---|---|---|
| plain | 1.59 | |
| tracker, every 20th | 3.95 | 2.35 |
| data for the addons, every 8th | 2.49 | 0.90 |
| both, every 40th | 4.56 | 2.97 |
| `refresh()`, every 15th | 2.13 | 0.53 |

- **Data:** `SwlPadData.frame` calls `QuestsBase.GetQuest(tracked, false, false)` and uses only the name of the mission. That call alone is about 0.55 ms. The zone's name is looked up anew as well. Then a text is put together, and only then compared with the last one.
- **Tracker:** `redraw()` asks for all quests (about 0.76 ms), then for each quest (0.30 ms), builds one long text and compares it. It has listened to the client's signals about quests since `wake()` was written, so it need not ask this often.

**Repair.** Ask for the mission's name when the tracked number changes, and otherwise every 2 s; for the zone's name when the zone changes. Tracker: rebuild when a signal has come, and otherwise once a second; the distance to the goal stays as often as now. Move the data to a remainder that never meets the tracker: 8 and 20 share the factor 4, and 3 and 7 leave the same remainder by 4, so they meet every 40 steps. With `tick % 8 == 2` they never do.
**What could go wrong.** A goal that changes without a signal shows up to a second late instead of a third. **Test.** Outside: a stand-in for `QuestsBase` that counts the calls. In the game: 0xFFEAED and 0xA83FBD in a new recording.
**Tried against it.** Is it the client's own tracker? No: its calls would not keep to our tick, and 2,466 of 2,467 samples do.

## U2: is the character gone?

`gone()` calls `Character.GetClientCharacter()`. In the client's sources that is `GetDynel`, then `FindDynel`, which goes through a list of all characters and things the UI holds, with three calls for each until it finds the right one.

It is asked in `frame()` and in the clocks of Bank, Shop, Craft, Claim, Trade, Inspect and Wardrobe, all of which run while hidden: eight times a step. In the samples 2,665 have the nesting of a clock and 307 that of `frame()`, 8.7 to 1; 7 to 1 is expected. The client's own scripts that run in every step do not call it (they keep the character they got at the start), as far as the sources of waypoints, compass, name plates, crosshair and interaction show.

**Repair.** `frame()` keeps its answer, and the clocks read that. The clocks run before `frame()` in a step, so they would see an answer one step old. If that is not wanted, the first to ask in a step works it out: compare `getTimer()`.
**What could go wrong.** One step in which a clock works with a character that has just gone. The clocks must bear that already, as it can go between two of them.

## U3: subtitles

If subtitles are moved or resized (they are on this computer), `subtitles()` goes through all of `_root` in every step and cuts the first 12 letters off every name. 2,091 samples, right at the start of the step, as the clock with the newest place runs first.

**Repair.** Look for new ones only when the client makes one: wrap `ProjectUtils.Show2DText`, which all of these come from, as `SwlPadMoved` changes other parts of the client already. Or look at every third step.
**What could go wrong.** With every third step a subtitle can stand at its old place for up to 50 ms. A wrapped function must be put back when our UI goes.

## U4: state.xml

The DLL writes the file only when something has changed (`sendState` in `src/core.cpp`, at most 400 bytes, on our own thread). The UI cannot know that, so it loads it in every step: 2,431 samples (0x123E3DB, 0x134BE4A), of these 678 for taking the text apart and 1,491 or more for our `onState`, which turns a dozen texts into numbers and calls on although all is as before.

**Repair.** A number in the file that goes up with every write; `onState` returns at once if it is the last one. Presses are counts already, so nothing is lost. The loading itself stays. Loading at every second step would save more, but adds up to 17 ms to every press: not recommended.
**What could go wrong.** Code in `onState` that relies on being called in every step, such as counting down. Each line must be looked at first.

## P1 and P2: the Perf addon on the drawing thread

Our addon was found in the samples by laying the places hit over the code of the DLL. The build recorded is not the one installed, so single functions were matched by the distances between their hit places (46 places for `texlod`, 76 for `views`; only one position in the whole DLL fits each).

**All of our addon is 14,456 samples or 0.325 ms a frame on the drawing thread (4.7% of its samples), and 834 or 0.019 ms on the main thread.** This is its cost, not its balance: it stands in for work of the client that took longer.

- **P1, `texlod`:** 7,458 samples, 0.168 ms, more than half of all. 6,873 of them stand right after four reads: the number of the entry, its address, the entry, its row of places. It is waiting for memory, not computing. `performance.md` knows this (2.8%), and `sparks` asks for some of it early. What could be tried: ask for the entries of the next texture early, or keep place and radius of the last "at rest" beside the object. The second needs to hear when an entry goes, so it is not free of risk. Measure outside first; the client reads the same memory when we are off.
- **P2, `views`:** 2,573 samples, 0.058 ms. 1,142 of them stand at one instruction, after `movdqu xmm0,[esp+0x3c]`, which reads the four targets that were just written one by one. The processor has to wait until the writes are done: the very thing `box` was made to avoid in the client. The compiler did it by itself. **Repair:** keep it from joining the four comparisons, and check in the machine code that the read is gone. 743 more are the first look into the table of 4,096 places (32 KB); that is needed.

## Looked at in our code and found in order

- **The shared count of threads in our code (`PATCH_IN`, `lock inc`).** It was the main suspect for two threads fighting over the same memory. After it stand 86 samples in `texlod` (a count of its own) and about 180 in `views`: 0.006 ms together. Not worth a change.
- **`hash`:** its memories have a fixed size, are asked by one thread only, and rest by themselves when they find too little.
- **Tables that could grow:** `consts` 1,024 buffers in 4,096 places, then it takes no more; `texkeep` learns at most 8,192 times and then starts anew; `store` has a limit in things and bytes; `blocks` is emptied at 4,000; `ahead` remembers 32,768; `instance` 4,096. In the last a full table would be searched from end to end, but its entries are kinds of shaders, of which there are fewer.
- **`onceonly` and `keepblocks`** stand at the same build. One is asked first and the other only if it says no; nothing is done twice.
- **Files on the client's threads:** none of ours. state.xml, say.xml, the log and the settings are read and written on our own thread.
- **`corePresent`:** a few calls and comparisons while nothing of ours is drawn.
- **`SwlPadCfg`:** settings are kept after the first look.

# Part 2: the engine

| | what | where | state | cost | estimated gain | risk |
|---|---|---|---|---|---|---|
| E1 | after a long frame up to three steps of the UI run in one | 0xB16992, 0x124B023 | PROVEN | up to 3.8 ms on top of a frame that is late already | at most that, in frames above 33 ms | medium |
| E2 | where the mouse is, is looked for in every advance | 0x124ACF6, 0x12491B7, 0x12434DD | cost PROVEN, waste OPEN | 0.09 ms a game frame | OPEN | medium |

## E1: catching up

```
b1698f  mov eax,[edx+5C]  ; Advance
b16992  push 1
b16994  push 2            ; how many steps may be made up for

124b023 mov eax,[ebp+C]   ; that number
124b028 dec eax
124b02e je  124b049       ; used up: done
124b030 fld [ebx+200]     ; time not played yet
124b036 fld [ebx+204]     ; length of a step
124b043 jnp 124ad30       ; another step

124ad30 cmp byte [ebp+B],0 ; 1 if that number was not 0
124ad3c fsub [ebx+204]    ; 1: one step less is owed, the rest stays owed
124ad4a call 16b31da      ; 0: remainder (fprem), whole steps still owed are thrown away
```

With 60 steps a second, every game frame longer than 16.7 ms owes more than one. 545 advances had eight or more samples of scripts, so 4 ms or more. A step can be 4.6 ms (U1), so three can be over 8 ms. **Helps long frames, not the mean.**

**Repair.** `6A 02` at 0xB16994 becomes `6A 01`: at most two steps in a frame. What is still owed stays in +0x200 and is played in the next frames, so nothing is lost; the work is spread out. **What could go wrong.** Below 30 fps for longer (now: below 20) more is owed than is ever played, and the UI falls behind. Whether the time handed in is limited before (0x124ACE1 chooses between two values) was not followed; it must be before this is built. `6A 00` would throw the rest away: then everything that counts steps, our `tick` and the client's animations, runs slower below 60 fps. Not recommended. **U1 first:** it makes the same steps cheaper without any such question.

## Looked at and dropped

- **Looking up names (0x1336090):** good as it is. Names are kept once and compared by address; the number for the table is in the name. Going on along a chain is 246 of about 2,500 samples, so chains are short. The rest is waiting for memory at the first look (0x13360A1). No upper and lower case is compared there.
- **Keeping names once (0x125E8C0):** 2.8% of the scripts. It comes from texts that scripts put together, partly ours (U1, U3). Fewer texts are the repair, not a faster table.
- **Taking and giving back memory in the engine:** about 10% of the scripts, spread over many places. Belongs to the study of the allocator.
- **Texts laid out again without a change:** no place with a noticeable share was found.
- **The list of text fields (0x124B136):** 0.07 ms a game frame; `walk` stands there already.

## Not looked at

- **The client's Lua** (5.1.4 is in it): which scripts run and how often is not known.
- **Collecting garbage:** not measured anew; `performance.md` has the pauses of 60 ms.
- **Hidden windows of the client that go on running,** and signals with many listeners. From the sources waypoints, compass, name plates and the interaction bubble work in every step; their cost was not told apart.
- **E2:** whether the answer can change while mouse and windows rest.
- **Our addons other than Perf,** apart from what the UI sends them (U1).

## For a new recording

0x135344D (scripts), 0xFFEAED and 0xA83FBD (U1), 0xB8DD05 and 0xB5F6E6 (U2), 0x1363713 (U3), 0x134BE4A (U4), 0x124AFC0 (steps in one frame, E1), 0xCD9FB7 (P1), 0xD43207 (P2). With the recording the place of each DLL should be written down: here it had to be worked out.
