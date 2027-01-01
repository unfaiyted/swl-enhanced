# What our logs are made of

For who works on them. What a player gives us, and what never goes into it: [report.md](report.md).

## The parts

| Part | Where | What |
|---|---|---|
| number of a start | `src/run.h` | `yymmdd-hhmmss-NN`, UTC and two digits. Our part of the launcher makes it and leaves it in the environment as `SWLPAD_RUN`; the game and `swlpad_update.exe` started from there have the same one. Started in another way, each makes its own |
| first line of each log | `src/run.h` | `== run <number>, <launcher, game, update or report>, version <version, or own build>, <date and time here>, UTC-06:00, Windows 10.0.22631, up 47.2 days`. Under Proton `Wine as Windows ...`. "up" counts since Windows was really restarted: "shut down" does not reset it |
| lines | `src/writer.h` | `logf_` puts the finished line into a ring in memory (256 lines, of at most about 1000 letters); a thread of ours with low priority writes them |
| box | `src/session.h` | numbers about one start, in memory; the same thread carries them into a file: `swlpad/logs/0.box`, for the launcher `launcher-0.box` |
| steps | `src/steps.h` | in the box: the first 16 and the last 48 things that began, were there, or failed |
| codes | `src/codes.h` | `SWL-202` and so on, one plain sentence each; what helps is in [problems.md](problems.md#codes) |
| reader | `tools/swlbox.py` | says in words what is in a box, and is a module for other tools |
| made-up report | `test/example.py <out.zip>` | the form a report is to have, all of it invented |

Logs that are kept: `swlpad.log` and `swlpad_launcher.log` begin anew with every start. The ones before are in `swlpad/logs` as `1.log` to `5.log` and `launcher-1.log` to `launcher-5.log`, each at most 300 KB, and each belongs to the box with its number. `0.box` belongs to `swlpad.log`, `launcher-0.box` to `swlpad_launcher.log`; only when the mod is taken out do those two logs move in beside them, as `0.log` and `launcher-0.log`. A second game at the same time writes at the end of `swlpad.log` and has no box.

## Nobody waits for a log

Smooth frames come first. So whoever logs, in whatever thread, only writes into memory: no file, no flush, no lock another thread could hold.

| | In the caller | In the file | Lost if the program dies without any warning (killed, fast fail) |
|---|---|---|---|
| a line, `logf_` | formed and put into the ring; if that is full, dropped and counted, and the log says how many | within 100 ms, until the first picture within 10 | that much |
| `session::mark` | a few stores | the same | that much |
| `session::sure` | the same, and two small writes, not waiting for the disk | at once | nothing |
| times and zone in the box | a store | once a second, or with the next step | that much |

After a crash that reaches our handler, after `TerminateProcess` by the client itself, and at a normal end everything is written first.

**`session::sure` only where nobody plays:** at the start, in loading screens, when an addon or a switch goes on or off, before a hook into something foreign. Both the BEGINS and the step that ends it, or the reader takes the wrong one for the last. In play `session::mark`.

Until 0.1.0-pre.11 each line was written and flushed by its caller, and the box was a mapped file: a store into one can wait while the system writes that page out. `test/logcost.sh` measures both ways, also with a disk that takes 30 ms.

What looks at the computer (the check of ourselves, other programs hooked in, Windows' own records) runs in the loading screen or in a thread of ours with low priority, never in a frame of play.

## What can be relied on

**Everybody**

- Numbers of steps and codes are never used again for something else. New ones go into the table, one a line; `test/logging.py` checks that `docs/problems.md` and the reader agree.
- `session::mark(box, steps::X, value)` costs a few stores, no lock, no disk. Any thread, any time, also with no box. `session::sure` is the same and in the file at once, outside of play only (see above). `X | steps::BEGINS` before, `X` after; `X | steps::FAILED` if it did not work. Not for things that come many times a second: the ring has 48 places.
- `logf_` may be called from any thread. What is longer than about 1000 letters is cut.
- A box only ever becomes longer, at the end. `session::read` takes those of 0.1.0-pre.11 and older and gives 0 for what they lack. **In a running program ask `session::whole(box)` before you touch anything after `offset`:** the loader may be an older one with a shorter box. `mark` does that by itself.
- The loader never contains the version: it has to stay the same file while its code does, or every update needs "Update now".
- `DllMain` closes the box of the launcher, too: `end` is 1 only if the program ended in its own way.

**P1, noting more, and the guard of the launcher**

- Written today: LOADED, CORE, GRAPHICS, PICTURE, QUIT, WORLD, and in the launcher LOADED, PANELDLL, KNOWN, WINDOW, PICTURE, FLASH, PANEL, START, LETGO. All other steps are only in the table.
- Empty so far: `stood`, `stoodAt`, `stoodZone`, `fine`, `wrong`. Codes (`session::code`, into `found`) come so far only from the launcher: 101, 102, 103.
- The updater writes its log in the same form: a head, its steps, `code N, after M s`, `end`. Those of the last three times are `swlpad/logs/update-1.log` to `update-3.log`.
- The loader moves the launcher's boxes up and begins the new one **before** it touches `swlpad_launcher.dll`. So at that moment `launcher-1.box` is the start before, whole, with `end`, the steps, and the fields of the guard: which DLL it was (`partTime`, `partSize`), `part` (TRIED before loading, GOOD, LEFT out, BAD: let go by itself), `bad`, the bad starts in a row, and `stage`, where in our part its window was. The guard ([client/launcher.md](client/launcher.md#the-guard)) decides with them. Of the launcher `asked` means: the player was told in the game that our part stays out.
- **Still to build, decided by the user: the launcher asks for a report also when the game ended by itself right after starting.** An ordinary end must never lead to the question, also an early one by choice: Exit at the login, Alt+F4, the X of the window, ending from Steam. Today such a game is `end` 1, "closed normally". The step QUIT and `leaving` tell that the client has seen `WM_QUIT`; whether every ordinary way goes through there is not known and has to be read in the client first. What cannot be proven goes into log and report without a question, and onto the list of things to see in the game. Yes, Not now and Never ask, as with the other question.
- A launcher that crashes has no note like the game's (`crash.txt`), and its box stays at `end` 0.
- With no box (folder only for reading) the launcher works as before, without notes.

**P2, looking at ourselves and telling the player**

- Results go into `fine` and `wrong` (bits of its own, to be named beside the box) and `found` (up to 16 codes). `codes::words(202)` is the sentence for the player.
- Where the value of a step is a name (an addon, a switch), it is `steps::name("perf")`; the reader finds the word among our own. Nothing a player has written may be given to it.

**P3, the report and its reader**

- `test/example.py` is the form: `report.txt` with `== summary` on top, `timeline.txt`, `logs/`, `crash/`, `perf/`, `settings/`, `client.txt`, and the boxes as they are in `boxes/`. In a box are numbers, our version, the number of the start and the name of the program, nothing else.
- Done already: the sieve lets the first line through in exactly that form and no other; the report takes `logs/launcher-0.log` to `launcher-5.log`, and takes `swlpad/logs/0.log` where `swlpad.log` is gone because the mod was removed.
- Since P3 the summary, the timeline and the boxes are in every report, `tools/report` and `tools/diagnose` read them, and `-Logs` has the same files ([report.md](report.md#what-is-in-it)).
- `tools/diagnose` works from the boxes and, where a step is not written yet, from the log lines. Every line it looks for is given to `says()` in `tools/diagnose`, and `test/diagnoserules.py` (part of `./build.sh test`) holds each against the texts in the sources: it fails if one fits no text any more, if a rule looks for words without `says()`, and if a line marked `soon='<branch>'` has come, so that the mark goes. Who changes such a line changes the rule in the same commit. A line that only versions up to a certain one wrote stays with `until='<version>'`.
- What players had is played, not only made up: `test/diagnose.sh` and `test/diagnoseplay.sh` bring it about with the real DLLs in our stand-ins and let the real program make the report. **What no stand-in can play stays made up**, with the real form of the lines but invented numbers, in `test/diagnose.py`:
  - a slow disk, a slow graphics driver, a slow server and long downloads. The lines come from Perf's own function (`build/loads_test lines`), what it is fed with is invented. Played is only a long loading screen in which nothing is read.
  - clicks beside the pointer from the scaling of Windows itself (`it has 720 lines for the launcher and 1080 in truth`). Wine has no such scaling for one program. Played is a click that arrives 29 lines above the pointer.
  - what Steam does with a controller. Played is what we see of it: a controller that is there and never says anything.
  - the published launcher part after 25 days: it only works in Funcom's launcher, which no test starts. Played are the published game parts of pre.10 and pre.11, 2 and 47 days after Windows was started.
  - a driver that crashes, Defender and Windows' own notes, a full address space, a lost connection in the middle of a game, and everything that needs real Windows.
- A new line of a log: `tools/forms.py lists` puts how it begins into `install.ps1` and `get.sh`. `test/formnames.py` fails if that was forgotten.
- `tools/swlbox.py` believes nothing in a box beyond its numbers and prints only plain letters.

## Words of a player in `-Logs`

`install.ps1` and `get.sh` cannot use the sieve. The places behind which a person's own words can stand are the same, though: `tools/forms.py lists` writes them into both, and the tests fail if it is an old one. There only a number stays, else `<text>`. Paths: the game's folder is `<game>`, of every other one only the file's name stays. The names of the folders of the client's settings (accounts, characters) are read to take them out.
