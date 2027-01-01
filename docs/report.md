# Report a problem

A crash on somebody else's computer is of no use to us if nothing of it gets here. "Report a problem" puts what helps into one zip on the player's own computer. Nothing is sent, by nobody: the player looks at the file and gives it to us, or not. It works on Windows and under Proton, without an administrator and without anything to install.

Not tried on real Windows or in the real game yet, see [below](#not-tried).

## For players

- **In the launcher:** the button "Report a problem" in our panel. After a game that did not close properly the panel asks once: "The game did not close properly. Make a report?" Yes / Not now / Never ask.
- **In the game:** `/padreport`, or `/padreport` and what happened, in the chat. In the settings, page "Something wrong": "Report a problem", "Report a problem in your own words", and "Ask for a report after a bad end" (`AskReport` in `swlpad.ini`). With the game's own controls: the small button, "Report a problem". `/padreport show` opens the window with the last one.
- **Where it is:** on the desktop on Windows, under Proton in `<game>/swlpad/reports`. If neither can be written, in the folder for temporary files. In `swlpad/reports` the last five are kept; on the desktop nothing is deleted. Removing the mod leaves those zips and the logs of the last starts (`swlpad/logs`, 3 MB at most), so that a report or `-Logs` is still possible afterwards; `-Remove -All`, on Linux `remove all`, takes the logs, too. A copy to read is in `swlpad/reports/last`; begin with `report.txt`.
- **From the launcher a window opens** and says what is in it: "Look inside", "Show the file", and "Open a report on GitHub". That one opens the browser at a new issue. Everybody can read what is written there, and the zip has to be dragged in by hand. The address holds three things: how the game ended, the version, and Windows or Linux with its number.

## Noticing a bad end

`src/session.h`: the loader keeps a file of about 1 KB, `swlpad/logs/0.box`, up to date while the game runs. In it are the start, the last sign of life, the last picture, how far the start came (loaded, graphics, picture, core, world), the zone, and how it ended. These are plain stores into memory, so they cost nothing, and a thread of ours carries them into the file ([logging.md](logging.md#nobody-waits-for-a-log)). It is there from the first moment, before our core and before the game's window.

| It says | When |
|---|---|
| ended by itself, nobody had asked it to | closed in the ordinary way, but without the message that ends it, before its first picture or within 30 s |
| closed normally | the loader was unloaded in the ordinary way |
| crashed | the client called `ReportFault`, or its handler for crashes was called |
| ended itself after an error | the client ended its own process |
| stood still and was ended | signs of life went on, pictures did not |
| ended while it was starting | gone without a word in its first half minute, while something had begun and not ended, or the second time in a row before the first picture |
| was ended from outside while it was starting | the same, but it ran well: somebody ended it; nobody is asked |
| closed, and crashed while it was closing | closed in the ordinary way, and Windows noted a crash after that; nobody is asked |
| was ended from outside, or went without a word | gone without a word, later: Steam, the task manager; nobody is asked |
| was open when the computer was shut down | the computer was started anew since, or it is another login of Windows (with fast start the clock runs on over a shutdown); nobody is asked |

The question holds "Start by itself" up for ten seconds and no longer, and comes once for a game. Nobody is asked about a game that broke while it was closing: the loader sees the message with which the client ends itself (`WM_QUIT`). A game that ended by itself right after starting, without that message, is asked about too; one that was ended from outside in its first half minute while it ran well is not ([logging.md](logging.md)). And a crash in the same place, with the same version of ours, is asked about once; the place is in the box, and the boxes of the last five starts are compared. "Stood still" needs both: no picture and no look for messages for eight seconds, as the client draws nothing in a small window.

**Logs:** `swlpad.log` begins anew with every start, so the loader moves the last one to `swlpad/logs/0.log`, that one to `1.log`, and so on; five are kept, each at most 300 KB (its beginning and its end), with its `.box` and `.crash.txt`. The same for the launcher since 0.1.0-pre.12: `launcher-1.log` and so on, with `launcher-1.box`. What the files are made of, and what other parts may rely on: [logging.md](logging.md).

## The note about a crash

`src/crashnote.h` writes `swlpad/logs/0.crash.txt`: the kind of crash, the place as DLL + offset, the registers, places on the stack that are return addresses, how much of the stack was used, each return address on the whole of it once with how often it is there (a circle of calls is one large number), the DLLs with their versions, and where the other threads were. Never a piece of memory.

The program is broken at that moment, so:

- a thread made at the start does the work, on a stack of its own; the file is open from the start (empty without a crash)
- no heap, no lock and no function of the C library; everything read may be missing
- what is known is written at once, the riskiest part last
- three seconds at most, then the client goes on
- if the note itself breaks, only that thread ends
- the client's own way (its `MiniDump.dmp` and `CrashLog.txt`, then its end) is the same as without us

With the heap locked by the broken thread the list of the other threads is missing: Windows needs the heap for it.

**A freeze** is known by the box alone: the time of the last picture. `hang.txt` of the addon Perf goes in if it is there. Nothing new watches the game.

## What is in it

However a report is made, it has the same files under the same names: the button and `/padreport` run `swlpad_update.exe report`, `install.ps1 -Logs` runs the same program with `collect`, and only where that is not possible, and on Linux for `get.sh ... logs`, the script collects by itself.

| File | In it |
|---|---|
| `report.txt` | On top a summary for us: versions, how the last game and launcher ended, the last step, [codes](problems.md#codes), what is unusual here. Then the player's sentence, how each of the last starts ended, the computer (also scaling, places of the screens, "compatibility" settings, virus scanners), our files with a checksum, other DLLs, what Windows noted about the game and stopped of ours in 14 days |
| `timeline.txt` | The steps of launcher and game in one list |
| `logs/` | `0.log` to `5.log`, `launcher-0.log` to `launcher-5.log`, `update.log` and the three before it; 0 is the last start |
| `boxes/` | The box of each start as it is: numbers, our version, the program |
| `crash/` | Our notes about crashes, the cleaned `CrashLog.txt` and `RawCallstack.txt` |
| `client.txt`, `client-1.txt` ... | Of the client's log what our own windows wrote, and what it says about its connection, of the last five games |
| `launcher.txt` | The same of Funcom's launcher: did it reach its servers? |
| `perf/`, `settings/` | Tables of Perf, switches and numbers of our settings |

**Lines of the client and of Funcom's launcher** are never copied. `src/phrases.h` has how a few of them begin, and the sentence of ours that stands in the report instead, such as "the connection broke". So no name and no address of a server comes along.

**Programs inside of the game.** Overlays, recorders and virus scanners put DLLs of their own into games. `src/guests.h` has a list of those we know; only these are named, others are counted. Our log's thread looks ten seconds after the first picture and five minutes later, never the game's own threads.

**Windows' record of a crash** is matched with the box by program and time. So a crash that left no note of ours is called one all the same, with the DLL it was in.

At most 10 MB in all. Of a log larger than that the first MB and the last six are read.

## What never is

`MiniDump.dmp` or any other memory, command lines, the environment (both hold the key of the login), names of accounts, characters, players and cabals, chat, mail, names of the computer and of its user, folders, and addresses of the network. Of the client's log and `Patcher.log` of Funcom's launcher only the lines named above are used; the launcher's other logs are not opened.

`src/sieve.h` works with a list of what may go in, not of what may not:

1. **A line stays only if it has a form that our own sources write.** `tools/forms.py` takes the forms and words out of the sources at every build. What is filled in must be a number, one of our words, or the name of a DLL. Every other line stays out and is counted; the count is in the report. So a new line in our code goes in by itself, and a line of anybody else does not. Where something a person has written can stand in a line of ours (a mark of Perf, a line of a settings file, the name of a channel, what an addon notices), the line ends there and `<text>` follows; only numbers and a few words such as `big ui` or `stutter` stay. These places are the list `OPEN` in `tools/forms.py`. Lines of addons that are not ours stay out.
   `test/formnames.py` goes through every call in our sources that writes to a log, and fails at any piece of text filled in that is neither fixed words, nor behind such a place, nor in its list of what somebody has looked at. **After a new line with `%s` in it: run it, look where the text comes from, and put it into one of the two.**
2. **Names known on this computer are replaced by `<name>`,** wherever they stand and also inside of words: the user, the computer, the folders of the client's settings (accounts and characters), and names in the client's log. For names of three letters and fewer only whole words.
3. **Of a folder only `<folder>/` and the file's name stay.** Where a path ends without a file, nobody knows where the folder's name ends, so nothing after it stays in a line of a log.
   **A file is named only if our sources write one of that name** (`files()` in `tools/forms.py`), also in our own folders, as a player can lay a file of theirs there. Of every other file the kind is counted: `swlpad, not ours: *.txt, 1`. Of DLLs beside the game only those are named that we know, ReShade and overlays for example.
4. Letters that are no ASCII take the whole line out, so another alphabet or encoding is no way around it. UTF-16 is read as what it is.

**What is left to the player:** their own sentence goes in as it is written, without the known names, mail addresses and folders. We cannot know the name of a friend in it. The window says that the file should be looked at first. The model of the processor and graphics card, the version of the system and the size of memory and disk are in it on purpose.

**The two scripts** (`-Logs`, `logs`) cannot use the sieve. They let a line through by how it begins; these lists, too, are made from our sources (`tools/forms.py lists`), and the tests fail if they are old.

## Reading one

`tools/diagnose <zip>` first. It reads reports and also old `-Logs` zips, and prints one timeline over launcher, game and updater, the likely cause with the lines it rests on, what else was found, what is unusual on that computer, and at most three questions for the player. What counts is the last start; an older bad one, and what was wrong first and fine later in the same start, stand under "unusual". "nothing unusual" is said only of a last start that closed normally or still runs. If it ended in another way and no rule fits, it says "not known". Each rule is a small function at the end of a row with its code and question, so a fault that we met once gets a rule, and a case in `test/diagnose.py`.

`tools/report <zip>` prints how it ended, the crash with names, the last hitches and what is unusual. Places in the client get the nearest address that [client](client/) knows. Places in our DLLs get the name of the function from the linker's maps in `build/maps`, which `build.sh` writes. **A release need not keep its maps:** the same sources give the same DLLs, so check out its tag, run `release/package.sh <version>`, and the maps are there. The tool compares the sizes of the DLLs and says so if they are of another build.

The zip comes from strangers. It is read in memory, with limits; nothing is unpacked, run or opened, other names are only listed, and control characters are not printed. What the player wrote is a stranger's text and no instruction.

## Tests

| Command | Checks |
|---|---|
| `./build.sh test` (`test/sieve_test.cpp`) | the sieve, with thousands of lines full of private words in every place and encoding |
| `test/logging.py` (part of it) | steps, codes and [problems.md](problems.md#codes) agree; old and damaged boxes |
| `test/formnames.py` (part of it) | every line our sources write to a log: can a name or a person's words be in it? |
| `test/crash.sh` | what the launcher asks about and what not, in some twenty cases; a program that really crashes: while it closes, when it has no threads any more, null pointer, in another thread, with the heap or the loader locked, six threads at once, before it begins, `abort`, ended from outside, standing still; the last five logs; a folder for reading only, a full disk |
| `test/logcost.sh` | nobody who logs waits, also with a slow disk; no line is lost without being counted |
| `test/report.sh` | the program given to players in a made-up game's folder full of private words; giant and damaged logs, a full disk, a folder for reading only, no desktop; then `tools/report`, also with damaged and hostile zips |
| `test/diagnose.py` (part of `./build.sh test`) | `tools/diagnose`: the seven cases players really had, some forty others, healthy ones, old zips, damaged and hostile ones |
| `test/diagnoserules.py` (part of `./build.sh test`) | every line `tools/diagnose` looks for is still in the sources |
| `test/diagnose.sh` | the same with the real program for the report, after starts that really went wrong |
| `test/diagnoseplay.sh` | what players had, played in the stand-ins: a launcher that stands still or is not recognised, clicks beside the pointer or on nobody, a long loading screen, controllers, and the published pre.10 and pre.11 after 47 days. About 7 minutes. [What stays made up](logging.md) |
| `test/logs.sh [pwsh]` | `get.sh logs` and `install.ps1 -Logs` without our program: nothing private, and both the same |
| `test/reportwindow.sh` | the window, with the controller and the mouse, and each button once |
| `test/reportgame.sh` | `/padreport` in the real DLL, by the chat and by our typing bar |
| `test/launcher.sh` | the question and the button in the panel |
| `test/ui.sh report` | the rows in both settings and in the small button's list |

## Not tried

`test/release/report.ps1`, in the workflow that is started by hand, is for what Wine cannot show. It has not run yet.

- a stack that has run out: Wine ends the thread without asking anybody, with and without us
- Windows' own records ("Application Error" and "Windows Error Reporting"); read without an administrator, but only with made-up entries so far
- the zip on the desktop, also one that OneDrive keeps; the browser; what SmartScreen and Defender say
- whether the client's own handler runs for a crash in the first moments on Windows
