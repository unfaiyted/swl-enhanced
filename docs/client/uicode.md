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
| P1 | `texlod` waits for memory four times for each texture | `t_texlod.h` `rest()` | PROVEN, known | 0.168 ms a game frame, drawing thread | none found | not built |
| P2 | `views` reads four numbers at once that it has just written singly | `t_views.h` `swlpad_drawViews` | PROVEN | 0.026 ms a game frame, drawing thread | 0.02 | very low, built |

## Built

Calls to the client for one step, counted in the UI test while nothing happens (scene `asks`, stand-in with 6 quests, subtitles moved, data for the addons switched on). What they save in milliseconds has not been measured in the game yet. U1 is also tested with another character, a window over the list and the UI loaded again; **a cutscene has to be looked at in the game**.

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

## Lighter (2026-12-30)

Measured in the game that day by the user, zone 3120, four slow cores, tests beside it, one round (`perf.csv`, 30 s each): our UI off 100.9 fps, `main_ms` 7.38, `render_ms` 7.83, `c_flash_ms` 0.43; on 95.1 fps, 8.45, 8.79, 1.83. That is ours against the game's own displays, which ours replace. **What follows was built after that and has not run in the game.** The numbers are from the UI tests, a step of the scripts each time.

| | before | after | seen with |
|---|---|---|---|
| elements after the start | 6,542 | 1,401 | scene `elements` |
| after eight windows were opened | 10,516 | 5,788 | scene `elements` |
| calls of our functions, nothing happens | 187.7 | 87.8 | `WRITES=1 test/ui.sh work` |
| the same in a fight | 202.9 | 102.4 | " |
| places, colours and so on set, nothing happens | 4.21 | 0.27 | " |
| the same in a fight | 10.68 | 6.17 | " |
| texts set in a fight | 4.81 | 4.39 | " |
| handlers set or deleted in 27 s of fight | 4 | 0 | " |
| steps until a press is seen (open, close, held side; 40 each) | 1, in 13 of 120 cases 2 | 1, in 2 of 120 cases 2 | a scene made for it, not kept |

A handler (`onEnterFrame`) that is set or deleted makes the client go through all its elements, 4 to 13 ms ([performance.md](../performance.md)). It happened at every goal of a quest, at loot, and when a window opened. In 26 long frames of fights that day 13% of the main thread's 106 samples were such a pass, ours and the client's together; 28% were not Flash at all.

What was changed:

1. **Settings, Controller and the hotbar window are made when they are opened**, not ahead after every load, and go again a while after they were closed (`SwlPadLater`, `SwlPadIdle`). They were 4,324 of the 6,542 elements.
2. **No handler of its own** for the news of the quest list, the loot list and the fading in of windows; `SwlPadBar.frame` calls them while there is something to do (the fading: also `SwlPadSmall` and `SwlPadLogin`, which run without it).
3. **The dark edge of a text is made with its first letter** (`SwlPadEdge`). It is eight more fields for each text, and most of these texts, like the seconds on 16 slots, are empty most of the time.
4. **One handler for all clocks of closed windows**, with a turn for each (`SwlPadRota`), see below.
5. Dodge bar and popups no longer set again what is already so.

### How often what runs

| tier | what | in a fight |
|---|---|---|
| **every step** (60 a second) | presses and `state.xml`, hotbar while something moves on it, held side, pages; casts; dodge bar; target and aiming; health, shields and effects (a signal only marks them, they are read once a step however many came); pointer, scrolling, tooltip; the open window; key pictures at the crosshair; loot window; map while it is open; rumble; hiding the game's displays; stage; fading of loot, quest news and windows while it goes on | the same |
| **some times a second** | party 5 (16 when one of them is chosen); facts for addons 7; contents of the hotbar 4, one or two slots in each step, a cooldown in the next step; the energy of the weapons at a signal, else 4; things in the bags for the hotbar 24 places a step once something changed; quest list 3, and at once at a signal; quest list, facts, bags and group never in the same step, and the first two not in the step after a long frame (they wait four steps at most); effects' seconds 10; other prompts of the game 10; messages moved by the player every step, else 4; camera setting 1; experience and money for the loot list 6 | prompts 5 |
| **asleep until called** (`SwlPadRota`) | bank, shop, crafting, auctions, claims, inspect, dressing room, cabal, daily, lore, talk, group finder and trade, a player's menu, things in the world (keypads, computers), moved messages | see below |
| **not there** | every window until it is opened, except main menu, target menu and keyboard (about 520 elements, one a frame after the start); any window half a minute after it was closed, five if it was opened three times within five minutes; all closed ones after a teleport that keeps our UI | none is taken away in a fight, while you move, or while a window is open |

Those at rest are not gone through: in a step only the one or two whose turn it is are touched. A clock that sleeps still looks 4 times a second, in a fight twice, each at a step of its own. It is woken for a second, together with the others, when the client loads a window (its count `SFClipLoader.m_NextClipID` or the length of its list), when one of eleven variables changes with which the game opens its windows, when a screen of ours comes or goes, and by the signals for shop, talk, questions, inspect and a player's menu. While it has something to do it looks in every step, as before. So a window of the game is seen in the step after its signal, as before. **What can be later than before:** a trade that another player begins, 0.25 s at most, 0.5 in a fight; the game's prompts, 0.1 and 0.2 s. If the client's list is not there, every third step instead.

### The windows

Made in the tests' player, before they show anything. The game itself: 72 ms for the ten windows made ahead until now, 20 the longest (`swlpad.log`), so about 15 ms for each thousand elements. That gives the last column, an estimate: what the frame in which it is opened for the first time is longer. **Too low:** in the first `/pad cost` of the game (2026-12-30) the slowest step was 48 ms, most likely the bags (552 elements here, 974 there with everything in them), so reckon with about three times the last column. The new meter names the windows that were opened.

How much memory a closed window holds is **not measured**. `memory.csv` has no number that shows it. The client's own list of movies has one for each (function 0xF38110: views at `[0x26C2068]` +0x4C, movie at +0x10, its heap by vtable +0xBC, used space by the heap's vtable +0x58); reading it needs a small reader in Perf that runs on the main thread. Not built.

| window | elements | made ahead | about, at the first opening |
|---|---|---|---|
| character | 1,213 | no | 18 ms |
| hotbar window | 1,124 | no longer | 17 ms |
| auctions | 878 | no | 13 ms |
| settings | 824 | no longer | 12 ms |
| controller | 824 | no longer | 12 ms |
| bank | 692 | no | 10 ms |
| cabal | 691 | no | 10 ms |
| daily | 608 | no | 9 ms |
| bags | 552 | no | 8 ms |
| agents | 490 | no | 7 ms |
| mounts and pets | 483 | no | 7 ms |
| abilities | 461 | no | 7 ms |
| lore | 405 | no | 6 ms |
| quests | 400 | no | 6 ms |
| group finder | 359 | no | 5 ms |
| addons | 306 | no | 5 ms |
| dressing room | 224, now made over several frames | no | see lore.md |
| teleport | 206 | no | 3 ms |
| shop | 146 | no | 2 ms |
| claims | 115 | no | 2 ms |
| keyboard, main menu, target menu | 236, 144, 143 | yes | 2 to 4 ms each |

The large ones are opened a few times in an hour, so they are made at the opening and let go. The three that stay are opened in play with a press and are small. Making them ahead gains 2 to 3 ms at the first press each, no more. What a thousand elements take in memory is not known: Flash has no memory of its own in the client.

### In a fight (after the first `/pad cost 60`)

**The chat was missing in that measurement.** Its lines come in through the loading of `chat.xml`, outside our step, so the meter did not see them. The client's own chat window is native code, ours is Flash: `SwlPadLog.take()` removed and rebuilt every visible line (two texts each, several formats) whenever any line came, also for a tab nobody looked at. Now a line for another tab draws nothing, and the open tab is drawn at most every 200 ms (`CALM`). The meter has two new parts, "chat: lines coming in" and "chat: lines drawn". Test: scene `chatflood`. What it cost in the game is not known yet.

**Measured again in the game with 0.1.0-pre.7 (2026-12-31), one minute, 49% of it a fight:** 1.39 ms a step instead of 3.21, 82 ms of each second; the slowest step 14 ms instead of 31. In a fight with no window open 1.33, so no more than at rest. The measuring itself is 0.07 of it. **The chat is not what costs in a fight:** 140 lines came in, 18 times something was drawn, together 0.05 ms a step (0.035 its clock, 0.008 taking lines in, 0.007 drawing). A native chat window would win nothing here. What is left: `state.xml`, asking and reading, 0.27; what lies between the parts, 0.19; the clocks' own turn, 0.12; `movedclock` 0.10; keys 0.09; health and effects 0.08. The slowest step was the quest list (10 ms), rare.

Before: one minute, half of it a fight, measured in the game with the first version of the meter: 3.21 ms a step, of which up to 0.57 were the measuring; the slowest step 31 ms. What was changed after it:

| part | ms a step, longest | what it did | now |
|---|---|---|---|
| quest list | 0.06, 30 | every news made all lines anew, nine fields each, and the area for the mouse with its handlers, for which the client goes through all elements | lines, pictures and area stay; only what differs is written, moved, made or removed. After news the whole list is asked for at once and then every 0.8 s, not at each look |
| facts for addons | 0.14, 23 | asked for the tracked quest at every goal of any quest, and went through all windows of the client 7 times a second for `watch` | the name when another quest is tracked and every 15 s; the windows when the client's list has changed, else once a second |
| key pictures | 0.34, 6 | looked for the button of a key in all settings and slots each time, and placed each picture in every step | the button is remembered until a setting changes; a picture that has its place follows every third step. The game's own label is hidden in every step, as before |
| moved messages | 0.30, 7 | read 21 settings 6 times a second, looked for subtitles in every step | when the settings have changed; when the client has a new window, else twice a second |
| rumble | 0.22, 7 | eight questions to the game in every step | dodge and casts in every step, health every second one, the rest every sixth |
| hotbar | 0.12, 6 | wrote each running cooldown in every step (nothing else was written, but all 16 slots are looked at) | writes when it has moved by half a percent |
| `state.xml` | 0.37 + 0.13, 13 | loads the file in every step | **as before**: every press comes this way, and loading less often would make it later |

In the tests (`WRITES=1 test/ui.sh work`, the fight, a step): elements made or taken away 1.25 before, 0.15 now; texts set 9.32 and 8.31; calls of our functions 115.0 and 102.9. Steps until a press is seen (open, close, held side, slot; 40 each): the same before and after, 1, in 6 of 160 cases 2.

### A quest handed in, and settings being changed

Records of 2026-12-30: the frame in which a report is handed in took 102 and 119 ms, 89 and 110 of them in Flash scripts on the main thread; with later builds of the same evening 55 to 86. **Whose scripts is OPEN:** the samples do not name them, and the client's own windows work in the same frame. So here is only what we found in ours, counted with the scene `questburst` (in one frame; before, now):

| what | before | now |
|---|---|---|
| texts made when a report with four things comes back | 63 | 36: at most two new lines of the quest list and two never used ones of the loot list a frame, the others in the next frames |
| drawings of the loot list for four things | 4 | 1, and a line that shows the same is left alone |
| looks at all quests for six "a step was added" | 6 | 2 (each took the client about 2 ms) |
| texts made when any setting changes, the quest list on the screen | 126 | 0, unless it is a setting the list depends on |

Also, a goal that belongs to none of the quests we may see made us ask for all quests and all goals at each of its steps; now once, until there is a new step of a quest. `/pad cost` has new parts: "quest list: all of it", "quest list: lines", "loot list: drawing", "windows made". **To settle whose the rest is:** `/pad cost 120`, hand in a quest, and compare "the slowest step" with the frame in `spikes.csv`.

Closed windows go half a minute after they were closed (before: one minute); the five minutes for one opened three times stay.

### A find reads everything

A frame of 154 ms in a fight (2026-12-31, 16:43:24), all of it on the main thread; an enemy fell and two finds came. **Whose script it was: the game's.** PROVEN from 31 samples in scripts and the client's code:

- When a tag is added (an achievement, a step of one, lore) the client calls `Lore.ClearCache` (0x1031850, as do 0x1031740, 0x10317C0, 0x1031960 and 0x10319C0) and then tells everybody. The game's notice (`GetEffectsController`) asks `Lore.ShouldShowGetAnimation`, and that reads the whole tree of achievements, or of lore, anew: type, name, picture, locked, new, faction and children of thousands of entries. All it wants is whether the entry is in it, and afterwards its picture.
- The samples have `GetTagName` (0x1031BC0), `GetTagChildrenIdArray` (0x1030B70), `GetTagType` (0x1031A10), in others also `GetIcon`, `IsLocked` and `HasPlayerFaction`: exactly what that walk asks for. Nothing of ours asks for these in play. About 30 frames of 35 to 166 ms between 13:51 and 16:43 of that day show them.
- The tree is a ring (each entry knows the one above it), so only the clean-up can free it. LIKELY 18,000 to 20,000 objects a walk, from the steps in the log. The clean-up in the same frame was no accident: the walk itself brought the count over the limit.

**Built: `Notices`** (Perf, off; `ui/SwlPadFinds.as`). `ShouldShowGetAnimation` is answered by going from the entry up to the heading of its kind: each has to be among the children the client names for the one above, and of the player's faction for achievements; the picture is the first one on the way up. The two functions that build the notice get an empty tree while they run. Everybody else gets what they got, the achievement window too. Scene `finds`: the same answer and the same picture for all 1,100 entries of the stand-in, 1,119 entries read before and 0 now for two finds. The one assumption: an entry hangs in one place only, as the client has one number for the one above. Not tried in the game.

### Three fall at once

What our own part of such a second does (scene `killburst`: three enemies, six things, a step of a quest, two finds, the end of the fight), at most in one frame:

| | before | now |
|---|---|---|
| texts made | 72 | 36: a line of the quest list that only changes its look counts for the two new lines a frame as well |
| pictures of things loaded | 5 | 1 |
| the same, with an older list still on the screen, in all | 5 | 5, and none again for lines that only move up |

What we make by place (`MAKES=1 test/ui.sh makes`), a step: 3.9 objects and lists in a quiet moment, 6.4 in a fight, 22.8 in such a second, now 3.1, 4.5 and 13.9, and no functions, which would each be a ring. (**That was not true of a real fight:** the scene never sent the four signals of the hotbars, cooldown, energy, range and use, and each of them made a function, some 33 a second in the scenes `raid` and `raiddesk`. None since 2027-01-01, see [performance.md](../performance.md#our-interface-in-a-raid-2027-01-01).) In a fight the most were the nine lists of the kinds of quests, made for each quest and goal (1.1 a step, 8.8 in such a second), kept now, and one of `SwlPadFeel` while the rumble is off (1.0), gone. All these are let go at once and are no work for the clean-up as far as we know; so the 75 to 100 objects a second that it finds in play besides the trees are LIKELY not ours. Whose they are is OPEN.

### The clean-up of the UI's memory

17 clean-ups of one evening: 7 to 9 ms for the way through everything and 0.5 to 0.8 ms for each 1,000 objects found; 42 ms at 45,667. So more of them means a longer one, and it matters when. `src/sweep.h`: outside a fight the limit is 40,000; nothing puts it off beyond 90,000 (some 25 MB, RECKONED, not measured). Reaching the limit it waits up to 3 seconds for a frame that is not slow already: no long frame just before, and not one in which the count has jumped by 1,500. With 8,000 or more it comes as soon as you stand still for 1.5 seconds (before: once a minute at the most), and 12 seconds after a fight even while you run.

**In a fight** the limit was 70,000 for a day. The only fight that reached it had one of 72 ms (70,013 objects, 61,849 freed, 353 s after the last), against 27 ms at 40,072 and 23 at 24,000 to 31,000. 8 of 10 between 8,000 and 12,000 took 10 to 18 ms, two 28 and 29; the two at 16,000 and 17,000 took 22 and 41. So now the limit in a fight, and for 12 seconds after it, is 12,000, or 10,000 more than there were at its beginning, never above 40,000. At the 400 objects a second of the raid that is one of mostly 10 to 20 ms every 30 s, so more of them than before and 1.5 times the work in all, but none large; at the 175 of an ordinary fight none in the first minute. The rule is tested (`test/mapper_test.cpp`); what it does for the frames in the game is not measured. The line in the log now says why: "you stood still", "after a fight", "it could not wait", and "in a fight".

### A window of the game for a fifth of a second

16:43:52, 125 ms: the log had the game's journal loaded and unloaded, but **the long frame is another window.** Its samples are in `OptionSlider_c`, `OptionCheckBox_c` and the texts of the client's own options window, which is not Flash; the pointer was on for the next 6 seconds. The journal came and went about 0.7 seconds before, with a frame of 35 ms. Nothing in our interface or DLL opens or closes either: `mission_journal_window` is only read, in `SwlPadTheirs`. LIKELY both were keys of the player (J, Escape or F10). So there is nothing to prevent; the client builds the options anew each time.

### On a Steam Deck (2027-01-01)

Battery, 1280x800, alone against up to six enemies, `/perf record` for 107 s: all scripts of the interface 4.8 ms a step, ours 2.1 of that, so 126 ms of each second. **The list of parts in that report was too low:** they are added up once a minute, so it held the first 60 s only but was divided by 107 (repaired in `rec.h` and `tools/recording`). Divided rightly the parts give 131.6 ms a second. Nothing is missing. In ms of each second:

| part | ms | part | ms |
|---|---|---|---|
| the step itself | 30.5 | hotbar: contents | 5.3, up to 5 at once |
| `state.xml`, asking and reading | 24.9, up to 10 at once | facts for addons | 4.1 |
| all clocks | 15.9 | chat | 4.0 |
| key pictures | 10.5 | target, moved messages | 3.3 each |
| health and effects | 6.4 | sprint | 2.3 |
| hotbar: drawing | 5.5 | quest list: looking | 1.9, up to 3 at once |
| popups | 5.3 | | |

What was changed after it, and what it does in the tests: [performance.md](../performance.md#our-interface-on-a-steam-deck-2027-01-01).

### What the game's own displays do while we hide them

Read in the game's sources and `Modules.xml`, 2027-01-01; **only the first of them is built, as a trial that is off, and none of it was timed.** Two ways of hiding differ much. A variable that stands in the `criteria` of a module unloads it: nothing is left. Made invisible, a clip goes on with all its timers, signals and texts.

| display | how we hide it | what goes on unseen | could it rest |
|---|---|---|---|
| energy strips, shading behind the bars, cast bars, experience bar | unloaded, or never loaded, if switched off by the variable. With our own line for experience on, `xpbar` is only made invisible | nothing; the experience bar works only when a number changes | no need |
| **your health and your target** (`playerinfo`, `targetinfo`) | only `_visible`, by `SwlPadFrames`. The modules are `GMF_PRELOAD` | **Every effect with an end** has a timer of its own, every 1/60 ms, which means in every step (`BuffComponent.as` 151): the clock asked, a text put together and set, the last 4 s also the strength changed. With ten effects on you and the enemy together 600 such calls a second. Each new target takes all of them down and makes them anew, with pictures. Health: a text, and a movement of half a second, for each change | **yes, the largest of them.** `m_Buffs.SetCharacter(undefined)` is the display's own way to end them: timers and signals go. For the target it must be done again after each change of target, or `m_Buffs` be taken out while ours is on. To give them back: `SetCharacter(character)`. Risk: small to middle; it must be given back whenever ours is switched off or our UI goes, also through a reload. The player's settings "show effects on me / on the target" do the same, but are saved, and taking the display down that way does not stop timers that run |
| **the ability bar** | `ability_bar_visibility`, which is only `_visible` | each ability that cools down: a timer every 20 ms, so in about every step, with a text in hundredths of a second and a mask (`AbilityCooldown.as`); a dodge: one every 20 ms that is never ended (ours ends it, `SwlPadDodgeBar.tidy`); the light for a fight | the variable `ability_bar` would unload it with everything. Risk: **middle**. Dragging abilities, the labels for keys, the sign for the death penalty and the sprint button are in it, and ours reads a few things from there; it would have to be tried in the game |
| the mission tracker | `mission_tracker_visibility`, only the bar inside is made invisible | works at signals of quests, builds its lines anew then; moving numbers when a goal counts up | the module has no variable of its own. Ending its signals: risk **high**, as reports and the reward at the end hang on the same script |
| the team window | only `_visible`, only with our list on | in a group: a health bar and effects for each member, with the timers above | like health and target, if it turns out to matter in a dungeon. Alone: nothing |
| compass | shown, or unloaded with the top menu | draws all its lines anew in each step while the camera turns | is seen, so leave it |
| weapon gauges | shown (`WeaponGauges=1`) | | is seen, so leave it |

Not hidden by us but at work in every step of a fight: each name over a head asks for its distance, and all are sorted (`NametagController.as`). That is seen, and not ours to stop.

**Built, off until it is measured: the effects of `playerinfo` and `targetinfo`** (`HUD.RestHidden`, "Let hidden displays rest", `SwlPadFrames.lie`). While ours stand there, the list of each is empty: no timers, no signals, no pictures with a new target. The display fills its list through one call only, `SetCharacter`, for another target, after a death and when the game's setting for effects is switched. That call is covered on the clip itself with another of its own functions, one that only counts, so nothing of our UI is left behind in the client. Given back it is filled with whoever the display shows by then. That happens in the same step in which ours is switched off or our UI stops (a reload, a cutscene, another way to play), and in the next one when the displays are being arranged. Health, name and lock of the game's displays are not touched. Who else reads the list: in the client's sources nobody. Its size counts in two places only, both in `HUDController.Layout` and both only for a display that has no place yet: the standard place of the health display, and of the cast bar after it, is worked out from its width, effects included. Tested with a stand-in (scene `hidden`), never in the game.

If that helps on the Deck, `ability_bar` would be next.

### The small interface

For somebody with mouse and keyboard (`SwlPadSmall`). At rest it has the button and nothing else, looks at `state.xml` five times a second and sleeps otherwise. Changed: the names of the quest and of the zone, for addons, are asked for when the number changes and the quest again after 5 s, no longer seven times a second; and the windows for settings and for the first question go with all their parts a minute after they were closed, not in a fight: 8 elements at rest, 350 with the settings, which used to stay (scene `native`).

### At a change of place

`keepui` and `keepscene` of Perf keep windows alive ([loading.md](loading.md)); this is what it means for ours, from reading the code.

- **Could stay as it is:** every clip and text, positions, settings, fonts, pictures, the hotbar's drawing, all windows, the chat's lines, the link to the DLL.
- **Has to be read anew:** the character and its signals, bags and worn things, cooldowns, target, party, effects, the quest list (what counts in this zone), map and its marks, whether a daily window waits. `SwlPadRest.up` does this for a cutscene, without making anything.
- **If it has to be made anew**, only this must stand in the first picture: hotbar (369 elements), health and target with casts and dodge (about 72), and the clocks. Quest list (158), minimap's marks and map (134), party and chat could follow one a frame, as the windows do. That would be about 440 instead of 800 elements in the longest frame. Not built: the start belongs to `keepscene` at the moment.

### Can the client keep one of our parts as a picture?

No. PROVEN in the machine code: `cacheAsBitmap` is number 0x18 of the names a clip knows; setting it (0x1351E10, table at 0x1352524) and reading it (0x137A000, table at 0x137A7D8) both end at "not known", so it is stored as any other variable and nothing is drawn differently. And `BitmapData.draw` is one of the functions the client says are not implemented. What helps the drawing is fewer things on the screen.

**Worth a trial:** the engine can draw the edge of a text itself (`shadowStyle`, `shadowColor`; the names are in the client, and the game switches such extensions on). One field instead of nine for each text on the hotbar, the quest list, health and party, in every frame and for every change of a number. Whether it looks the same can only be seen in the game.

Also left: a mask on each of the 16 slots (rounded corners), which probably costs the drawing thread several calls each, without them the look changes.

### Measuring in the game

`/pad cost` in the chat measures each part for 30 seconds, `/pad cost 60` for 60 (`SwlPadMeter`). Until then nothing of it is there. A small function then stands before each part and is taken away at the end. Each part counts only its own time, not that of the parts it calls, so they add up to the whole; how much of that is the measuring itself is weighed at the start and said, and the steps without an open window are counted apart, those in a fight too. The answer comes in the chat, the whole list in `swlpad.log` (lines with `cost:`): milliseconds a step for each part and its longest call, the slowest step and what it was, how often the game's signals came and how many in one step at most, and how many elements and texts there are and are seen. The clock knows only whole milliseconds, but over 1,800 steps the mean is good to about 0.01 ms. Not in it: what the client does by itself with our elements, and the drawing. For that compare `main_ms`, `render_ms` and `c_flash_ms` in `perf.csv` with `/setoption SwlPadBar false`, as above.

**Over a whole run:** `/perf record` starts the same measuring and lets it go on for up to two hours (`SwlPadRecord`, for the small interface `SwlPadSmallRecord`). It keeps no lists: once a second it says one line of sums, once a minute the sums of each part, and Perf writes them on one clock with the frames. While it runs, `/pad cost` only says so. After a reload of the interface Perf asks for it again; without a word from Perf for two minutes it ends by itself.

**Scripts and drawing are two things.** What the client calls "Scaleform Time" (`c_flash_ms`, `flash_ms` in our tables) is only the drawing of the interface, on the drawing thread. The scripts of all windows, the game's and ours, run inside the main thread's time, and no column of the client has them. In the raid of 2026-12-31 (zone 7720) 41% of the looks at the main thread in long frames were in scripts, while the column said 3 to 4 ms. `/perf record` measures them by themselves (`addons/perf/scripts.h`): the call at 0x4211CA to 0xB16950, once for each turn of the main thread, and the call at 0x124B00D, which comes once after every step of a window. So for every frame there is the time of the scripts and how many steps ran in it: 1 as a rule, up to 3 when a long frame is made up for (E1).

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

**Repair.** A number in the file that goes up with every write; `onState` returns at once if it is the last one. Presses are counts already, so nothing is lost. The loading itself stays. Loading at every second step would save more, but adds up to 17 ms to every press: not recommended. How it could be done without loading it in every step: [presses.md](presses.md), a design only.
**What could go wrong.** Code in `onState` that relies on being called in every step, such as counting down. Each line must be looked at first.

## P1 and P2: the Perf addon on the drawing thread

Our addon was found in the samples by laying the places hit over the code of the DLL. The build recorded is not the one installed, so single functions were matched by the distances between their hit places (46 places for `texlod`, 76 for `views`; only one position in the whole DLL fits each).

**All of our addon is 14,456 samples or 0.325 ms a frame on the drawing thread (4.7% of its samples), and 834 or 0.019 ms on the main thread.** This is its cost, not its balance: it stands in for work of the client that took longer.

- **P1, `texlod`:** 7,458 samples, 0.168 ms, more than half of all. 6,873 of them stand right after four reads: the number of the entry, its address, the entry, its row of places. It is waiting for memory, not computing. `performance.md` knows this (2.8%), and `sparks` asks for some of it early. **Not built.** Asking early for all textures of one object was measured outside, in a made-up world (60,000 entries strewn over memory, lists of 1 to 6, caches emptied before each round): 107 / 143 / 154 / 256 / 280 ns for 1 / 2 / 3 / 4 / 6 textures as it is, 115 / 226 / 221 / 268 / 329 with the hint. The processor already reads ahead by itself, so there is nothing to gain. The computer was busy with other work, but both ways took turns and the best of 30 rounds counts. The other way, keeping place and radius of the last "at rest" beside the object, would need to hear when an entry goes, and is not free of risk.
- **P2, `views`:** 2,573 samples, 0.058 ms. 1,142 of them stand at one instruction, after `movdqu xmm0,[esp+0x3c]`, which reads the four targets that were just written one by one. The processor has to wait until the writes are done: the very thing `box` was made to avoid in the client. The compiler did it by itself. **Built:** the four are compared one by one (`among`), with a mark that keeps the compiler from joining them. In the machine code both reads of 16 bytes ([esp+3C] and [esp+2C]) are gone, and no xmm register is used in the function any more. `test/finddraw.sh` finds the same answers as the client's own check. 743 more are the first look into the table of 4,096 places (32 KB); that is needed.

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
| E1 | after a long frame up to three steps of the UI run in one | 0xB16992, 0x124B023 | PROVEN | up to 3.8 ms on top of a frame that is late already | at most that, in frames above 33 ms | medium, not built |
| E2 | what is under the mouse is looked for after every step | 0x124ACF6, 0x12491B7, 0x12434DD | cost PROVEN, no waste | 0.09 ms a game frame | none | not built |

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

**Not built, because the UI's clocks could run slow.** The idea was `6A 01` at 0xB16994: at most two steps in a frame, the rest later. The open question was whether the time handed in is limited before. It is not, anywhere on its way:

```
9acd0e  fld 0.001 ... 9acd71 fstp [esi+28] ; milliseconds since the last frame, as they are (355D6B0)
421105  movss xmm0,[355D6B0] ... 4211ca call b16950 ; the same number
b1698a  movss xmm0,[ebp+8] ... b1699c call eax       ; and the same into Advance
124a66c fcom [ebp+8]                       ; only a time below zero becomes zero
124a9d3 fadd [ebx+200]                     ; all of it is added to what is owed
```

So everything a frame lasts is owed. With at most two steps of 16.7 ms a frame, each frame above 33 ms leaves something over. Below 30 fps for longer that only grows: at 25 fps the UI would play 50 steps a second instead of 60, and fall behind by a sixth of a second every second. What counts steps, such as animations of cast bars and warnings, would come late in exactly the fights that are slow already. The client has the same limit at 20 fps; it should not be moved up. `6A 00` would throw the rest away, which is no better. U1 has taken most of what made such steps long.

**Built instead (`ui/SwlPadMadeUp.as`):** only our own interface leaves such a step out: `SwlPadBar.frame` and the clocks of `SwlPadRota`, while no window of ours is open. The game's own runs on as before, so nothing of the game comes late. A step is taken for one that makes up for time if `Utils.GetGameTime()` has not moved since the last one, it comes within 14 ms, and not more than two were left out in a row. **Seen in the game** (Steam Deck, 2027-01-01, 107 s, 53 fps): the clock does stand still. In 15% of the frames two steps ran, and 13% of our own steps were left out: 3,576 steps came, 3,122 were worked through. The interface for mouse and keyboard (`SwlPadDesk`, `SwlPadSmall`) does not do this yet. Test: `madeup`.

## E2: what is under the mouse

**Not built: no waste found.** The engine looks only when it has to:

```
1249148 mov edx,[esi+3144]  ; shr edx,7 / test dl,1 / je 124920c
                            ; bit 7 is set at 124B056, after a step was played
1249164 je 124920c          ; the mouse was moved in this advance: already looked
124918e test byte [edi+18],10 ; is there a mouse at all?
12491b2 call 1243230        ; look
124921a and [esi+3144],~80  ; until the next step
```

So with a mouse at rest it looks once for each step played, not in every advance. In a step any clip can have moved, come or gone, and then something else is under the mouse. To know that nothing has, one would have to compare all clips, which is what the look does. An answer kept too long would show as buttons that do not light up or take a click meant for another.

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
- **Our addons other than Perf,** apart from what the UI sends them (U1).

## For a new recording

0x135344D (scripts), 0xFFEAED and 0xA83FBD (U1), 0xB8DD05 and 0xB5F6E6 (U2), 0x1363713 (U3), 0x134BE4A (U4), 0x124AFC0 (steps in one frame, E1), 0xCD9FB7 (P1), 0xD43207 (P2). With the recording the place of each DLL should be written down: here it had to be worked out.
