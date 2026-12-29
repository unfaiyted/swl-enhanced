# Perf: measure, switch, compare

`addons/perf` measures how the game runs, writes it down, and holds the changes meant to make it faster. Each change is a switch of its own, off until you want it. Switch the addon on under Settings > Addons; its switches appear below it.

## Commands

| | |
|---|---|
| `/perf` | frame rate, 1% low, longest frame, processor time of both threads, what is on, and how it was at the start |
| `/perf show` | the same as a small display |
| `/perf mark <word>` | puts a word into the next line of the table, for example before a fight |
| `/perf ab <switch>` | compares with and without that switch, everything else as it is |
| `/perf ab all` | everything that makes the game faster, together, against nothing |
| `/perf ab each` | one after the other. `/perf ab each cores query` only those |
| `/perf ab go` | goes on with `each` after a stop, also after a restart |
| `/perf ab <one> <other>` | two configurations, two switches, or `none` and `now` |
| `/perf try <switch>` | for switches that help single moments: you do the same thing once in each of twelve short rounds, for example open the map and close it, with the switch off and on in turns. It compares what the long frames of a round cost, in ms |
| `/perf stop` | ends a comparison; the switches are as before |
| `/perf config` | what is on, what is saved; `/perf config save <name>`, `/perf config load <name>` |

Loading a configuration sets the switches in the settings and starts the addon anew.

## Files, in `swlpad/addons/perf`

- `perf.csv`: one line every 30 seconds, see below. At 4 MB, or when a new version has other columns, it becomes `perf.old.csv`.
- `spikes.csv`: every frame over about 50 ms, at most 60 a minute, with what the two threads did.
- `results.txt`: the newest result of everything compared so far, the largest gain first. `results.csv` has all of them.

There are no names in them, no chat and nothing of the account; the zone is a number. A mark is what you type.

## What the numbers mean

| | | How far to trust it |
|---|---|---|
| `fps` | frames by time | exact |
| `low1_fps`, `low01_fps` | the mean of the slowest 1% and 0.1% of the frames, as frames per second | exact; in 30 seconds the second one is only one to three frames |
| `render_ms`, `main_ms` | processor time per frame of the client's render thread, which prepares the drawing, and of its main thread, which has the window, runs Flash and shows the finished frame. 0 for the first: it was not found in this client | Wine counts in steps of 10 ms. Over a whole block or line that is an error below 0.1%; for a single frame it means nothing |
| `mapped_mb`, `open_mb`, `gap_mb` | addresses in use, still open, largest piece of them. 4096 MB is all a 32-bit program has | good |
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
| `store_mb` | files the client keeps though nothing uses them |

How busy the graphics card is and how fast it runs cannot be seen from inside the game here. `c_gpuwait_ms` and `c_rest_ms` say whether it holds things up.

`since_start_s` counts from the start of the game, `since_ui_s` from the last reload of our UI.

## How it compares

Blocks of 20 seconds with and without, in pairs; the first 2 seconds of each do not count. Every second pair begins with the other one, so that something that only drifts does not look like a gain. A pair is taken again if the zone or the UI changed, another window was in front, or a frame took over a second. Eight pairs take 5 min 20 s. `each` uses 12 seconds and five pairs, two minutes a switch, and so finds only larger differences.

The answer is the mean of the pairs and the range that holds the true value in 95 of 100 cases. If zero is within it, the answer is "no clear difference". That does not mean there is none, only that it is smaller than the range. Of 20 switches that do nothing, about one will look clear by chance: repeat what matters. Numbers of `each` do not simply add up; `all` says what they bring together.

Stand still, in a place with other people passing by if possible, and leave the camera alone.

## The switches

| | | |
|---|---|---|
| `cores` | The client holds its main thread on processor 0 if the processor is from AMD; this sets it free. On processors with two kinds of cores the render thread also stays on the fast ones, without the core of processor 0. Fast and slow come from Windows' efficiency class, else from the highest clock, else from a short timing test. If all are alike, only the main thread is changed. | gain |
| `query` | While the client waits for the graphics card's answers about what is visible, it asks thousands of times with "do not send what is still waiting". This lets the first try send it. | gain |
| `hash` | For every state of the drawing the client works out a check value, byte by byte, and treats two draws as alike if it is equal. This gives the very same value, three parts at a time. So it does not matter which of the two a stored value came from. | gain, but small: a quarter less time for something that takes 2 to 3% of the drawing thread, so about half a percent (estimate) |
| `shade` | A lamp with shadows gets a fresh picture in every frame as soon as a person or animal is near it, with all of them drawn into it in up to six directions, also those behind the camera. This leaves out everybody whose shadow of that lamp cannot reach the picture, with 2 m to spare. If nobody is left, the client leaves out the whole picture and takes the one it keeps of what stands still. The log says how many lamps and figures were spared. | gain, where lamps throw shadows: these cost about 6.5% of the drawing thread in the one place that was looked at; how much of it can go is not known, `passes` says it |
| `loadwait` | Where the main thread waits for a file, it looks every 20 ms (what the UI opens) or 50 ms (the rest, if the loader does not wake it) whether it is there. This makes it 1 and 2 ms. Only for files that have to be read; what is loaded stays. | single moments: `/perf try loadwait` |
| `scratch` | The client has three working areas of 2 MB for its threads. If all are taken the next thread stands still, sometimes the one that draws. This lends four more. After a comparison the log says how many waits were spared. | single moments, best in a busy place |
| `smallcache` | Halves the store of files nothing uses at the moment (512 MB). For long sessions in which `open_mb` runs low. What is let go may stay with the client's allocator: only `open_mb` shows whether it helped. | memory, not speed: by name only |
| `limit` | At most `LimitFps` frames per second, with a precise wait before a frame is shown. Steadier and cooler, not faster, so it is not part of `all`. | by name only |
| `lampfar` | The same for people, animals AND ENEMIES more than 30 m from the camera, in the picture or not: they have no shadow of lamps. They themselves are drawn as always, and so is their shadow of the sun. The shadow comes and goes at once, not slowly. | a look, by name only |
| `passes` | Only for looking: the log says how long each part of a frame takes on the drawing thread by the clock, waiting included. `see+depth` is what is visible, with the depth of the picture and the questions to the graphics card; `collect` and `colour` the picture itself; `lampmaps` and `sunmaps` the kept shadows; `light+figures' lamp shadows` the lighting with what `shade` works on. Then the particle effects: how many there are, how many were not drawn lately, how many of these were worked out all the same, and the models in them. Last the lamps with figures in a frame, and what `shade` would spare or spares. | by name only |
| `instance` | Equal things next to each other in the client's list are drawn with one call. The client can do that itself but does not. It needs other shaders for it, which its own worker makes one at a time, up to about 2 seconds each; until then a thing is drawn as always. So the gain comes only after some minutes in an area. `/perf` says how many are left, and `/perf ab instance` refuses while there are many. The client keeps them only if it ends as it should. | by name only |

A switch looks for its places in the client by their exact bytes. If they are not as expected, it says so and stays off. Switching off, or stopping the addon, puts everything back.

## Another switch

A file `addons/perf/t_<name>.h` with `can` and `set`, a row in `g_all` in `tweaks.h` (read the comments there), a line in `options.ini`, one in `addon.ini`, and a row above. `test/wine.sh findchat` then checks by itself that it finds its places in the installed client and puts every byte back.

`ACTION`, `HOLD` and `LOOK` are never part of `all` and `each` unless named; `START` takes effect at the next start of the game and cannot be compared live.
