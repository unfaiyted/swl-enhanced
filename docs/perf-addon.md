# Perf: measure, switch, compare

`addons/perf` measures how the game runs, writes it down, and holds the changes meant to make it faster. Each change is a switch of its own, off until you want it. Switch the addon on in the main menu under Addons and open its page. The switches are there by groups, each with its short name (`cores`, `texkeep`), which is the one used below and in the commands, and a card that says what it does and what was measured. "Use the recommended settings" at the top sets everything found worth it.

## The first evening

What we want to know: does it help, is the picture right, and why does the frame rate fall. About an hour and a half, in three parts that can be on different days.

Before: the frame rate must be free. No limit in the game, the driver or an overlay, and the game in front all the time. Main menu > Addons > Perf on, all its switches off, then restart the game.

**1. Does it help? (about 30 minutes)** Stand in a busy place, best Agartha or a town with people, and leave the character and the camera alone. Wait three minutes after you arrive.

| | Type | Takes |
|---|---|---|
| a | `/perf ab query` | 5 min 20 s. The control: it changes nothing that matters, so it should say "no clear difference". If it finds something, tell us and trust the rest less |
| b | `/perf ab all` | 5 min 20 s |
| c | `/perf ab cores` | 5 min 20 s |
| d | `/perf ab lean` | 5 min 20 s |
| e | `/perf ab faster` | 5 min 20 s |

**2. Is the picture right? (10 minutes)** `/perf config load faster`, then walk about, outside and inside, and look for things that flicker, are missing or pop up late. If something is wrong, switch the rows on the page of Perf off one by one until it is gone. `/perf config load none` takes everything out again.

**2b. The new ones.** `/perf config load new`, then ten minutes of walking about: lamps with people behind you, figures half behind walls, water, the windows of the game, and one change of zone. Look for flicker, missing shadows, wrong places or colours. If all is well, stand still and type `/perf ab new`, 5 min 20 s. After it, one minute with "Time the parts of a frame" (`passes`) switched on tells us where to go on.

**3. Why does it fall? (30 to 45 minutes)** Restart the game and leave every switch of Perf off. Go to a place you can find again, stand still for two minutes, type `/perf mark start`. Play as always. When it feels slow, type `/perf mark slow`. At the end go back to the same place, stand still for two minutes, `/perf mark end`, and wait another minute. No comparisons during this part.

**Send back:** from `swlpad/addons/perf` the files `results.txt`, `results.csv`, `perf.csv`, `spikes.csv`, and `swlpad.log` from the game's folder; and in your words what looked wrong. The first four have no names in them; the log is for us only, not for a public place.

**4. The big question: drawing equal things together (another evening, about 25 minutes).** This may help most, or not at all, and nobody has seen it run in the game yet. Switch on "Equal things drawn together" (`instance`) somewhere safe, not in a fight, and walk about there for some minutes: the game makes the shaders it needs one by one, and `/perf` shows how many are still waiting. Look for things that flicker, are missing or stand in the wrong place, shadows and people too; if you see any, switch it off and tell us where. If all is well and few are waiting, stand still and type `/perf ab instance`, 5 min 20 s.

Later: `/perf ab each` (one after the other, 2 min 24 s a switch), `/perf try loadwait` just after a start of the game, and `/perf ab long <switch>` (16 minutes) for whatever was close.

## Commands

| | |
|---|---|
| `/perf` | frame rate, 1% low, longest frame, processor time of both threads, what is on, and how it was at the start. Then the memory: held, in use, empty and free, and what has changed since the last change of zone |
| `/perf show` | the same as a small display. While `crowd` is on it also says how many other players are nearby (within 80 m) and how many of them are hidden; not where players may fight each other |
| `/perf mark <word>` | puts a word into the next line of the table, for example before a fight |
| `/perf ab <switch>` | compares with and without that switch, everything else as it is |
| `/perf ab all` | everything that makes the game faster and looks the same, together, against nothing |
| `/perf ab each` | one after the other. `/perf ab each cores query` only those |
| `/perf ab long ...` | the same as each of these, three times as long, for small gains |
| `/perf ab go` | goes on with `each` after a stop, also after a restart |
| `/perf ab <one> <other>` | two configurations, two switches, or `none` and `now` |
| `/perf try <switch>` | for switches that help single moments: you do the same thing once in each of twelve short rounds, for example open the map and close it, with the switch off and on in turns. It compares what the long frames of a round cost, in ms |
| `/perf stop` | ends a comparison; the switches are as before |
| `/perf config` | what is on, what is saved; `/perf config save <name>`, `/perf config load <name>` |

Four configurations are there from the start: `speed` (all that is faster and looks the same), `new` (that, with `shade`, `twice` and `consts`, which should look the same but nobody has looked at yet), `lean` (that, and a little less detail far away) and `faster` (clearly less detail, grass, smoke, lamps and mirrors). `none` is everything off. What this client does not allow is left out of them. One you save under the same name goes first. None of them hides people and enemies; `people` is a switch of its own.

Loading a configuration sets the switches in the settings and starts the addon anew.

## Writing down how the game runs: `Record`

Off for somebody new; under Measuring on the page of the addon, or `Record=1` in `addon.ini`. On, the tables below are written. Off, none of them, and nothing is counted for them: no frame times, no Flash lists, no owners of memory, no handles or areas, and the two hooks that only count (files opened for the UI, tidying after a change of zone) are not set. `/perf` then counts for 10 seconds from the moment you type it; `/perf show`, `/perf ab` and `/perf try` count while they run.

What stays with it off: our thread wakes four times a second instead of fifty times, asks for the zone and lets the switches do their work. If `store`, `texkeep` or `unpack` is on, the free addresses are counted at a change of zone and 15 and 60 seconds after it, and else every 30 to 240 seconds: the more is free, the more seldom, so that it cannot fall under 256 MB unseen as fast as it ever fell while playing.

What it costs, measured outside the game with 18,000 areas on a computer that was busy with other things: one count of the free addresses 9 to 16 ms, the threads 3 ms, all on our own thread. Another thread that asked Windows for memory meanwhile waited no longer than otherwise in the middle (4.0 against 3.9 microseconds for taking and giving back 64 KB), and in the slowest one of a hundred 34 instead of 16: the count goes area by area and lets others in between. The 256 KB for frame times are touched only while something is counted. The addon itself takes 3.4 MB of addresses, with or without `Record` (the file has 1.3 MB; most of the rest is room for the switches' own notes, which takes memory only once it is written to).

## Files, in `swlpad/addons/perf`

Only with `Record`, but for the results of comparisons.


- `perf.csv`: one line every 30 seconds, see below. At 4 MB, or when a new version has other columns, it becomes `perf.old.csv`.
- `spikes.csv`: every frame over about 50 ms, at most 60 a minute, with what the two threads did.
- `memory.csv`: who holds the client's memory, one line for each of its up to 128 kinds of blocks (`Cheetah-Texture Loader`, `Sound`, `Scaleform` ...): bytes, blocks in use, and blocks taken since the start. Written with each `zone`, `zone60` and `perf` line. At 2 MB it becomes `memory.old.csv`.
- `results.txt`: the newest result of everything compared so far, for each zone; first what is clear, the largest gain on top. One that was stopped early never replaces a full one. `results.csv` has all of them.

There are no names of people in them, no chat and nothing of the account; the zone is a number and the client's own name for it. A mark is what you type.

## What the numbers mean

| | | How far to trust it |
|---|---|---|
| `fps` | frames by time | exact |
| `low1_fps`, `low01_fps` | the mean of the slowest 1% and 0.1% of the frames, as frames per second | exact; in 30 seconds the second one is only one to three frames |
| `render_ms`, `main_ms` | processor time per frame of the client's render thread, which prepares the drawing, and of its main thread, which has the window, runs Flash and shows the finished frame. 0 for the first: it was not found in this client | Wine counts in steps of 10 ms. Over a whole block or line that is an error below 0.1%; for a single frame it means nothing |
| `mapped_mb`, `open_mb`, `gap_mb` | addresses in use, still open, largest piece of them. 4096 MB is all a 32-bit program has | good. Below about 160 MB open we no longer try out what is free, so as not to be in the client's way; then the last two are carried on from the change of the first |
| `card_mb` | memory on the graphics card, as DXVK reports it | good to compare with itself |
| `threads`, `resident_mb` | | good |
| `handles` | under Wine a lower bound: the number the next one would get | only a steady rise means something |
| `gdi`, `user` | | under Wine perhaps 0 all the time, which then says nothing |
| `flash_movies`, `flash_entries`, `flash_longest` | the lists the main thread walks through for each Flash window in every frame | exact; -1: not found in this client |
| `render_busy_pct`, `main_busy_pct` in `spikes.csv` | how much of a long frame each thread really worked. Low for both: waiting, for the disk, the graphics card or the driver | rough, in steps of 10 ms: only high or low |
| `switches` | what was on, `ab` while a comparison ran | leave `ab` lines out when you look for a trend |

The client keeps statistics of every frame itself, for a display nobody sees. We read those (a few bytes every 10 ms, and nothing if they are not found: then the columns are empty):

| | |
|---|---|
| `draws`, `states`, `tris`, `particles` | drawn in a frame |
| `objects`, `figures`, `dynels` | how many the world holds. Together with `flash_entries` and the row above: if one of them climbs while you stand in one place, work piles up |
| `meshes`, `shaders` | loaded and compiled since the last line |
| `tex_mb`, `buffers_mb`, `targets` | on the graphics card |
| `c_main_ms`, `c_render_ms` | how long the two threads were at work in a frame by the clock, not by processor time as `main_ms` and `render_ms` |
| `c_gpuwait_ms`, `gpuwait_pct` | the part of `c_render_ms` in which the render thread asked the graphics card for what is visible until it had an answer; how many frames in 100 did so for 1 ms or more. It asks without a pause, so processor time cannot show it |
| `c_rest_ms` | what is left of a frame beside the longer of the two threads: mostly showing it. A full queue of the graphics card, a frame limit or the screen's rhythm end up here. The client itself never asks to wait for the screen |
| `c_sync_ms`, `c_jobs_ms`, `c_flash_ms`, `c_step_ms`, `c_particles_ms` | copying between the threads, waiting for helpers, drawing the UI, moving the world on, particles |
| `c_load_ms`, `ui_loads`, `ui_load_ms` | since the last line: the main thread waiting for files; how many files the UI waited for and how long |
| `long`, `long_lost_ms`, `by_...` | frames of 33 ms or more that also took twice as long as usual, what they cost, and why: a file, the graphics card, the main or the render thread, the UI being drawn, helpers, a shader, or waiting |
| `worst_...` | the longest of them |
| `focus_pct` | how much of the time the game was in front. Leave lines below 100 out |
| `others_cores`, `wineserver_cores` | processors kept busy by all other programs, and by Wine's own server for the game |
| `calc_us`, `calc_cpu` | the time a small calculation, always the same, takes on a processor the render thread may use, and which one it was. If it rises, the processor got slower |
| `store_mb` | files the client keeps though nothing uses them: 0 unless `store` is on |
| `heap_mb`, `heap_used_mb` | the client's own allocator: what it has from Windows, with its single large blocks, without pools; and what the client has asked for, without what is in pools. The second is not exactly a part of the first: it contains the buffers for files (`io_used_mb`), which lie elsewhere, so it can be the larger one, and it lacks what each block costs besides (about 32 bytes). What is really empty is in `heap_empty_mb`. Empty if something the addon does not know has taken over the counting |
| `heap_areas`, `heap_back_mb` | in how many areas it holds this, and how much its own clean-up would return at this moment: what `trim` can win. We go through the list of areas once for each line, under the client's lock, as the client itself does whenever it needs a new area. In the test at most 0.04 ms for 400 areas; the numbers before need no lock and cost nothing |
| `pools_mb` | the client's pools for blocks up to 256 bytes, which come on top of `heap_mb` |
| `shaders_held`, `shaders_mb`, `shaders_used` | ready-made shaders the client keeps in its memory, how much their code takes (a part of `heap_used_mb`), and how many shaders have been used since the start. Read once for each line on our own thread, without a lock and without changing anything; 11,000 took 1.4 ms in the test. Empty if the client's shaders were not found |
| `why` | why this line was written: `time` as always, `zone` right after a change of zone, `zone15` and `zone60` that many seconds later, `perf` when you type `/perf`. Not during a comparison. A `zone` line covers the loading before it as well |
| `zone_name` | the last column, also of `memory.csv` and `results.csv`: the client's name for the zone, without commas and quotes. Empty until the UI has sent it, a moment after the number |
| `visit` | how many times you have been in this zone since the addon started |
| `used_peak_mb`, `heap_peak_mb` | the highest `heap_used_mb` (without the buffers for files) and `heap_mb` since the last line, looked at four times a second. Whether the old and the new zone are in memory together shows here |
| `heap_empty_mb` | what the client holds and does not use: `heap_mb` - `heap_used_mb` + `io_used_mb` - 32 bytes for each block outside the pools |
| `blocks` | how many blocks of memory are in use |
| `pools_used_mb`, `pools_empty` | what of `pools_mb` is in use, and how many pools have nothing in them |
| `io_mb`, `io_used_mb` | buffers of 64 KB for reading files: held, in use |
| `single_mb`, `top_mb` | parts of `heap_mb`: large blocks that go back to Windows by themselves; the end of the newest piece, the only place where the client looks whether something can go back |
| `things`, `unused` | files the client has loaded; how many of them nothing used at the last round of `store` |
| `rounds`, `round_ms`, `went`, `went_mb` | only while `store` is on: its rounds since the last line, the longest of them, and what it let go of, as the client counts it (what hangs on such a thing is not in it) |
| `once`, `once_ms`, `once_went`, `once_mb` | when a zone is gone the client tidies at once, in up to 8 rounds. How many it made, how long they took together, how many things went (without those `store` let go of itself), and how much less memory was in use afterwards |
| `hole_back_mb` | what could be given back if one cut empty areas out of the middle of the heap. Only in `zone`, `zone60` and `perf` lines, as this looks through the lists of free pieces |
| `hole64_mb`, `hole1m_mb`, `hole_n` | free pieces from 64 KB and from 1 MB, and how many separate stretches `hole_back_mb` consists of |
| `hole_held_us`, `hole_ms` | how long the client's memory was locked for that and how long it took altogether. After 1 ms under the lock it stops, and the numbers begin with `>` |

How busy the graphics card is and how fast it runs cannot be seen from inside the game here. `c_gpuwait_ms` and `c_rest_ms` say whether it holds things up.

`since_start_s` counts from the start of the game, `since_ui_s` from the last reload of our UI.

## How it compares

Blocks of 20 seconds with and without, in pairs; the first 2 seconds of each do not count. Every second pair begins with the other one, and what merely drifts, like a frame rate that falls slowly, is worked out and taken off. A pair is taken again if the zone or the UI changed, another window was in front, or a frame took over a second. The last is counted for each side: if it happens more with the switch, the switch may be the cause. If a switch does not really go on or off, the comparison ends.

Eight pairs take 5 min 20 s. `each` uses 12 seconds and six pairs, 2 min 24 s a switch.

| gains that are mostly found (simulated) | calm place | busy place |
|---|---|---|
| `/perf ab` | from 3% | from 8% |
| `/perf ab each` | from 5% | more than 10% |
| `/perf ab long`, 16 minutes | from 2% | from 4% |

**Only the frame rate decides.** 1% low, long frames and processor time are written down as information: each of them looks clear by chance now and then. The gain comes with the range that holds the true value in 95 of 100 cases. "No clear difference" does not mean that there is none, only that it is smaller than the range. Of 20 switches that do nothing, about one will look clear: repeat what matters. Numbers of `each` do not simply add up; `all` says what they bring together.

If the rate is the same in every block, something holds it there, a limit or the screen, and `/perf` says so. Our own limit is taken off for a comparison unless you name it.

Stand still and leave the camera alone.

## The switches

| | | |
|---|---|---|
| `cores` | The client holds its main thread on processor 0 if the processor is from AMD; this sets it free. On processors with two kinds of cores the render thread also stays on the fast ones, without the core of processor 0. Fast and slow come from Windows' efficiency class, else from the highest clock, else from a short timing test. If all are alike, only the main thread is changed. | gain |
| `query` | While the client waits for the graphics card's answers about what is visible, it asks with "do not send what is still waiting". This takes that flag away. DXVK, which draws the game under Linux, does not look at the flag, so nothing should change: a control for the comparison. Under Windows it might help. | testing, by name only |
| `hash` | For every state of the drawing the client works out a check value, byte by byte, in four places, and treats two draws as alike if it is equal. This works out several parts at a time, and keeps the values of parts seen lately; every byte is compared before one is used. Where too little comes again for that to pay it stops looking and tries again later. The result is the very same value, so it can be switched at any time. After a comparison the log says how much came again. | gain; how much depends on how much comes again. About 5% of the drawing thread's samples were in these loops. In the test they took 0.2 to 0.8 of the time. In the game: not measured |
| `texlod` | The client sorts the textures of every object anew all the time. Here what has moved less than half a metre is left alone. | gain |
| `views` | Before a texture is used the client checks whether it is being drawn into. Here the answers are kept. | gain |
| `shade` | A lamp with shadows gets a fresh picture in every frame as soon as a person or animal is near it, with all of them drawn into it in up to six directions, also those behind the camera. This leaves out everybody whose shadow of that lamp cannot reach the picture, with 2 m to spare. If nobody is left, the client leaves out the whole picture and takes the one it keeps of what stands still. The log says how many lamps and figures were spared. | by name only, until somebody has looked at the picture. Lamp shadows cost about 6.5% of the drawing thread in the one place that was looked at; how much of it can go is not known, `passes` says it |
| `twice` | Before the picture itself the client draws the depth of everything solid, in two goes. Each begins with the same list of large fixed models, so these are drawn twice, one right after the other, and the second time changes nothing. This leaves out the second, but only if the first go had nothing but these models. The log says how often it could, and how many such models there are. The one difference that is possible: where a figure and a fixed model are at exactly the same depth, the light may follow the slope of the other one. | by name only, until somebody has looked at the picture. About 2 to 3% of the drawing thread in the one place that was looked at, and work for the graphics card (estimate from samples, not measured) |
| `onceonly` | Every part of a model has a block with its numbers and textures. The client builds it when it puts a list of things in order, and builds it again from the same when it draws the list in colour. This leaves out the second, but only where the block was built for this very list. A list that is drawn without having been put in order just before, materials that move by themselves or lie on the ground, parts whose mesh is chosen by an object of their own, parts that the first build itself changes, and three passes that ask for textures are built as before. The log has the client's own count of builds a frame, and how many were left out. | less than 1.4% of a busy frame (0.175 ms for all of them, from samples), 0.3% in quiet places. By name only until somebody has looked at the picture |
| `keepblocks` | The client builds the block of nearly every part anew in each frame, and in 97 of 100 cases the same comes out. This takes a check value of everything the build reads and keeps the block if it is still the same. Parts that move by themselves, lie on the ground, show a mirror picture or go by the time, and five passes, are always built. The log says how many blocks a frame were kept and how many built. | 1.5 to 2.5% of a busy frame (estimate). By name only until `blocks` has said that it is right, and somebody has looked at the picture |
| `blocks` | Changes nothing and costs time. Asks for a quarter of all parts at a time (another quarter each time it is switched on) what `keepblocks` would have done, builds all the same and compares. `WRONG` and `unlike` must be 0. The log and `/perf` also say what a check and a build cost, and which fields of a part change without a word. How to read the line is in [performance.md](performance.md), "Blocks built for nothing". | by name only |
| `ahead` | The client keeps everything it can draw in groups, thousands of them. In every frame the drawing thread goes through all of them only to ask whether one needs something done, and waits for the memory at each. This asks the same with the memory fetched beforehand; the client goes through itself only if the answer is yes for at least one. The log has the time with and without, how many groups there are and how often the client had to go itself. | by name until measured; 15% of the drawing thread in samples, of which it should save a third to three quarters |
| `asked` | While the drawing thread stands still the client copies the state of everything that moves, and asks for every model in every frame whether all its textures are there, going through all meshes, materials and textures. Here a yes holds for up to 8 frames. A no is asked again in every frame as before, so nothing new appears later. Other clothes or weapons, and what was not copied in the last frame, are asked about at once. The log says how many models there are and how many were not asked again. | by name until measured; about 0.09 ms a frame, 1.2% more frames (from samples). `c_sync_ms` should fall by about a third |
| `copies` | The rest of the same step: tells the processor beforehand which places the copying will read. The client still copies everything itself, so nothing can come out differently. The log has the time with and without, and how many things are copied. | by name until measured; 0.05 to 0.08 ms a frame at best, under 1% more frames (estimate). Look at the times in the log, not at `c_sync_ms`: the client's clock does not see the hint itself |
| `checks` | In over 700 places the client asks, before a step of drawing, whether it is on the right thread, only to write a line into its log if not. This jumps over the question. | gain: about 2% (from samples) |
| `box` | To find how large a thing is on the screen the client turns the eight corners of its box. Same result to the last bit, in a ninth of the time. | gain: about 1.5% (from samples) |
| `walk` | In every frame the client goes through the list of all text fields of a window of the UI (about 4,700 with our UI), scattered all over the memory, and waits for the memory at each step. This tells the processor beforehand which places will be needed. The client still goes through its own list, so nothing can come out differently. The log has the time with and without. | gain on the main thread: up to about 0.5 ms a frame (from samples); little once the UI has fewer text fields |
| `distances` | In every frame the client goes through up to 5,000 fixed things and works out how much detail each needs at its distance. Most of that time it waits for the memory. This tells the processor beforehand which things, models and lists come next. The client still works out everything itself, so nothing can come out differently. Works together with `lumps`. | gain: about 1.5% of the drawing thread at best (estimate), not measured in the game |
| `math` | Five sums of the client done quicker, with the same result to the last bit: how far a particle's model is in its loop, the last step of a skeleton, the turn of a bone at a time, rows times rows (only with AVX), a turn out of a matrix. Only on the drawing thread; the main thread, which moves and aims, keeps the client's own, and so does every unusual number. Before it goes on, it compares itself with the client on made-up numbers, and stays off if a single bit differs. The log says how often each was used. | gain: 1 to 1.5% of the drawing thread (estimate), too little for one comparison to show; not measured in the game |
| `sparks` | Particle effects are trees of small things all over the memory (effect, emitter, particle, model, its parts, their textures), and the drawing thread waits for the memory at nearly each of them. This tells the processor beforehand which places the client will read next, for the next few effects at once. The client does all its work itself, in the same order, so no effect can be missing, late or different. One frame in 16 goes without the hint; the log has the time of all effects both ways, and how many there were. If it ever meets a place that is gone, it stops until it is switched on again, and the log says so. | by name only, until it is measured in the game. The effects took 1.7 ms of a frame of 7.4 ms in one place, about 0.6 ms of that waiting; perhaps 0.2 to 0.4 ms of it can go (estimate from samples and a made-up world) |
| `loadwait` | Where the main thread waits for a file, it looks every 20 ms (what the UI opens) or 50 ms (the rest, if the loader does not wake it) whether it is there. This makes it 1 and 2 ms. Only for files that have to be read; what is loaded stays. | single moments: `/perf try loadwait` |
| `scratch` | The client has three working areas of 2 MB for its threads. If all are taken the next thread stands still, sometimes the one that draws. This lends four more. After a comparison the log says how many waits were spared. | single moments, best in a busy place |
| `spread` | Once a frame the drawing thread takes in all textures that have arrived from the disk: it unpacks each and makes its smaller sizes, 7 to 18 ms together when much new scenery comes into view. This stops after about 3 ms and leaves the rest for the next frames; the time grows while a queue lasts, so loading screens are hardly longer. Until its turn a thing is drawn with the small version of its texture, as while the disk is being read. The log says how many frames left some over. | single moments: run the same route with and without |
| `store` | The client has a store for files nothing uses at the moment, so that they need not be loaded again. It has never kept anything: it lets go of what is not too old yet instead of what is, and would keep the oldest instead of the latest. This puts both right, with a limit of `StoreMb` (128). When the largest free piece of addresses falls under 256 MB the limit goes down by a quarter, and again each time that piece has lost another 16 MB; not while the client has more than 96 MB free inside its own memory. Under 128 MB everything goes at once, unless the client has more than 192 MB free inside; with more than 320 it may even fill again, 32 MB a round, as that only uses holes. Otherwise it grows back from 384 MB on, or while the client has more than 192 MB free inside. At most 16,384 things are kept. When it is full, things used in this zone or in several stay before those of other zones. Unless memory is short or the zone has just changed, only 200 things or an eighth go in one round, to avoid long frames. At a change of zone it goes down to a quarter for a moment, unless 704 MB are free (that piece and what is free inside the client), so that the new zone can use that memory: a first visit took 420 MB within 30 s. The log says how far it went down. The log says how much is kept, how many files came back out of it (with the number of their type, and how many of them were last used in another zone), how many found no room, and how long a round takes. | single moments, and things that appear sooner. Takes addresses: watch `open_mb` and `gap_mb`. Measure it like `texkeep` |
| `texkeep` | Textures the client lets go of stay on the graphics card, up to `TexKeepMb` (512). When one is needed again the drawing thread does not unpack it a second time; the file is still read. Stops and lets go of everything while the largest free piece of addresses is under 256 MB. The log says how many came back, the time that spared, and how many had to be unpacked again although seen before. | single moments, and only in places seen before. **Not with `/perf ab` or `/perf try`**: they switch it off every few seconds, which empties it. Run the same round twice without and twice with it, type `/perf` after each, and compare the second rounds |
| `tree` | The client sorts everything that can be seen into a tree of boxes, and goes through all things of a box whenever one of them comes, goes or moves; with 2,000 new things at once that was 12 ms in the test. One of these walks is a slip that can never find anything new, and the others nearly always find what was there before. This leaves out those that cannot change anything, and only those: the tree is the same to the bit. The log says how many were left out. | single moments: run the same route with and without |
| `lumps` | When the detail of many things in the picture changes in one frame, at most about 100 of them do so at once and the others in the next frames; the number grows while a queue lasts. The last quarter is kept for what is near. What is not in the picture yet appears as soon as without it, and what goes, goes at once, so no enemy, target or marking is ever late; that also means that a frame in which much *appears* is not made shorter. The log says how many things appeared, changed and went, how many were put off, and the longest queue. | single moments: run the same route with and without |
| `unpack` | A few kinds of textures are not in the game's own format but are PNG or TGA: every piece of the ground, and some walls, doors and bark. The drawing thread takes about 3 ms for a piece of the ground and 20 ms and more for a large wall, and `spread` cannot divide a single one. This has two threads of our own unpack them, with the same function of the game's d3dx11, and the drawing thread only takes the result. Until then the thing is drawn as while the disk is being read. Other textures, among them all that could belong to an attack on the ground, never wait. At most 48 MB in work; whatever fails, takes over 2 s or comes while addresses are short goes the game's own way. The log says how many, how long they took and waited, and what was left for the drawing thread. | single moments. Together with `spread`, whose "longest single texture" should become much shorter |
| `shipped` | The client comes with a file of 99,898 ready-made shaders. Three groups in it, the vertex shaders of nearly all models, it refuses, because one source file was changed after they were made, and makes the same ones again while you play: 11 to 142 ms each, on the drawing thread. This takes them from the file, 0.03 ms on average in the test. Only while the check values of these three groups and of their sources are exactly those we know, and only a shader with the same key whose own check value is right; everything else goes the client's way. A thread of ours reads, and the client waits for it 10 ms at most. Nothing of it is written into your own shader file. It helps only with shaders this computer has not made yet: places, clothes and creatures never seen before. `/perf` says how many came from the file and how many the client made all the same | single moments: the first visit to a place. A comparison standing still shows nothing. In the game: 122 used in two zones, 0.49 ms on average, 4.9 at most; the client still made 15 others (2026-12-29) |
| `smallcache` | Halves the store of files nothing uses at the moment (512 MB). For long sessions in which `open_mb` runs low. What is let go may stay with the client's allocator: only `open_mb` shows whether it helped. **Most likely does nothing:** the client keeps nothing there in the first place, see "Keeping what comes back" in [performance.md](performance.md). | memory, not speed: by name only |
| `trim` | What the client frees goes back to its own allocator, which keeps the addresses. It has a function that returns areas in which nothing is left, but uses it only in a rare case. This calls it once after each change of zone, never while you play. How much comes back depends on whether what stays lies together: in the test anything from nothing to 88% of what was free. Look at `heap_back_mb` first, which is counted also while this is off: if it stays small, this does nothing. The log has a line for each change of zone, with the MB before and after and how long the client's threads had to wait for memory at most. | memory, not speed: by name only. For long sessions |
| `shaderroom` | At its start the client copies every ready-made shader that fits the options into its memory, about 36,600 or 216 MB, and keeps them; one or two thousand are ever used. This gives back those that were never used, 48 a frame, so about 15 seconds after the start it is done. A shader that is wanted later comes from the file, as with `shipped`; if the disk takes longer than 40 ms, the client makes it itself. The memory goes back to the client's own allocator: `heap_used_mb` falls, `heap_mb` hardly, but it should grow later. Switched off, what is gone stays gone until the next start and still comes from the file. The same when the addon starts anew after a change of a setting, is replaced or is switched off: the copy of its DLL that ends stays in memory (about 3 MB) until the next one has its list and takes over, or until the game ends. Not after a change of the picture's options that makes the client start its shaders over | by name only |
| `first` | On a computer that does other work as well, Linux sometimes gives the processor of the drawing thread to another program for 3 to 8 ms, and the frame waits. This gives the drawing thread and the main thread a higher priority. Under Linux it needs a system that allows programs that (the usual ones for games do); `/perf` says if not. After a comparison the log says how much of the time both threads stood ready without a processor, with and without. With nothing else running there is nothing to gain. Switched off, the priority is as before; but if a tool like `ananicy` had raised the threads by itself, that comes back only when the game starts again, and the log says so. | by name only |
| `limit` | At most `LimitFps` frames per second, with a precise wait before a frame is shown. Steadier and cooler, not faster, so it is not part of `all`. | by name only |
| `lampfar` | The same for people, animals AND ENEMIES more than 30 m from the camera, in the picture or not: they have no shadow of lamps. They themselves are drawn as always, and so is their shadow of the sun. The shadow comes and goes at once, not slowly. | looks, by name only |
| `consts` | Before each draw the client writes its numbers (places, colours) into small buffers, throwing the old content away each time. DXVK fetches new memory for every one of these. This puts them one behind the other into one large buffer and binds the part that is needed. Same pictures in the tests on DXVK, also with our pointer or an overlay drawing in between; a write took 100 to 300 ns less there. | perhaps 2 to 4% (estimate, for roughly 3,500 writes a frame). By name only until somebody has looked at the picture in the game |
| `instance` | Equal things next to each other in the client's list are drawn with one call. The client can do that itself but does not. It needs other shaders for it, which its own worker makes one at a time, up to about 2 seconds each; until then a thing is drawn as always. So the gain comes only after some minutes in an area. `/perf` says how many are left, and `/perf ab instance` refuses while there are many. The client saves them every six minutes and when it ends, so after a crash only the last ones are missing. | by name only |

| `far`, `small`, `water`, `lamps`, `detail`, `grass`, `range` | Less detail, from hardly to clearly seen. The game's own options stay as they are, and nothing is ever raised above them. | looks |
| `latent` | Visibility answers are taken one frame later, so nobody waits for them. What comes into view may be missing for a frame. | looks |
| `crowd` | Only the 12 nearest other players are shown; the rest are hidden the way the client itself hides players who are too far away. Always seen: characters of the game and enemies, your group and raid, your targets, whoever has you as a target, and everybody within 10 m. Nobody is hidden where players may fight each other. Hidden players cannot be clicked. The log says how many there were and how many were hidden, so `/perf ab crowd` in a busy place also tells what one other player costs. | looks, by name only |
| `people` | Does nothing. It sets the client's distance for hiding **other players** to 100 m, but the client only looks at those within 80 m; enemies were never part of it. | testing |
| `calls` | Counts the calls of Direct3D and costs a little. | testing |
| `passes` | Turn it on before the others or alone: it uses the same calls as some of them and stays off if they are on. Only for looking: the log says how many milliseconds of a frame each part takes on the drawing thread by the clock, waiting included. `step` the world moves on; `fx` particle effects; `begin`; `water` the mirror in water, for which the scene is drawn again; `see` what is visible, with the depth of the picture and the questions to the graphics card; `collect` and `colour` the picture itself; `lampmaps` and `sunmaps` the kept shadows; `light` the lighting, with the lamp shadows of figures that `shade` works on; `post`, `flash`, `rest`. Then the effects: how many there are, how many were not drawn lately and how many of these were worked out all the same, the models in them and how many of those nobody sees. Last the lamps with figures in a frame and the figures drawn for them, and what part of both `shade` spares or would spare. | testing |

The gains do not add up: `instance` leaves out draws, and those are the ones `hash` and `consts` make quicker.

A switch looks for its places in the client by their exact bytes. If they are not as expected, it says so and stays off. `consts` and `calls` stand in the same places, so only one of them can be on. Switching off, or stopping the addon, puts everything back.

## Another switch

A file `addons/perf/t_<name>.h` with `can` and `set`, a row in `g_all` in `tweaks.h` (read the comments there), a line in `options.ini`, a part in `cards.ini`, and a row above. `test/wine.sh findchat` then checks by itself that it finds its places in the installed client and puts every byte back.

What is recommended stands in `cards.ini` (`State` and `Recommended`), what is on for somebody new in the third field of `options.ini`. `addon.ini` does not list the switches, so nobody's own choice is overwritten. After a measurement, change the card too: only what [performance.md](performance.md) says, with the place and the date. `./build.sh test` checks that every switch has a card and the right short name.

`ACTION`, `HOLD` and `LOOK` are never part of `all` and `each` unless named; `START` takes effect at the next start of the game and cannot be compared live.
