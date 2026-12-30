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
