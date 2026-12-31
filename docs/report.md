# Report a problem

A crash on somebody else's computer is of no use to us if nothing of it gets here. "Report a problem" puts what helps into one zip on the player's own computer. Nothing is sent, by nobody: the player looks at the file and gives it to us, or not. It works on Windows and under Proton, without an administrator and without anything to install.

Not tried on real Windows or in the real game yet, see [below](#not-tried).

## For players

- **In the launcher:** the button "Report a problem" in our panel. After a game that did not close properly the panel asks once: "The game did not close properly. Make a report?" Yes / Not now / Never ask.
- **In the game:** `/padreport`, or `/padreport` and what happened, in the chat. In the settings, page "Report a problem": "Report a problem", "Report a problem in your own words", and "Ask for a report after a bad end" (`AskReport` in `swlpad.ini`). With the game's own controls: the small button, "Report a problem". `/padreport show` opens the window with the last one.
- **Where it is:** on the desktop on Windows, under Proton in `<game>/swlpad/reports`. If neither can be written, in the folder for temporary files. In `swlpad/reports` the last five are kept; on the desktop nothing is deleted. Removing the mod takes everything of this away but those zips. A copy to read is in `swlpad/reports/last`; begin with `report.txt`.
- **From the launcher a window opens** and says what is in it: "Look inside", "Show the file", and "Open a report on GitHub". That one opens the browser at a new issue. Everybody can read what is written there, and the zip has to be dragged in by hand. The address holds three things: how the game ended, the version, and Windows or Linux with its number.

## Noticing a bad end

`src/session.h`: the loader keeps a file of 120 bytes, `swlpad/logs/0.box`, mapped into memory while the game runs. In it are the start, the last sign of life, the last picture, how far the start came (loaded, graphics, picture, core, world), the zone, and how it ended. These are plain stores into memory, so they cost nothing, and Windows writes them to the disk whatever becomes of the game. It is there from the first moment, before our core and before the game's window.

| It says | When |
|---|---|
| closed normally | the loader was unloaded in the ordinary way |
| crashed | the client called `ReportFault`, or its handler for crashes was called |
| ended itself after an error | the client ended its own process |
| stood still and was ended | signs of life went on, pictures did not |
| ended while it was starting | gone without a word, early |
| was ended from outside, or went without a word | gone without a word, later |
| was open when the computer was shut down | the computer was started anew since; nobody is asked |

The question holds "Start by itself" up for ten seconds and no longer, and comes once for a game. A game that crashes each time it closes is asked about each time; "Never ask" ends that.

**Logs:** `swlpad.log` begins anew with every start, so the loader moves the last one to `swlpad/logs/0.log`, that one to `1.log`, and so on; five are kept, each at most 300 KB (its beginning and its end), with its `.box` and `.crash.txt`.

## The note about a crash

`src/crashnote.h` writes `swlpad/logs/0.crash.txt`: the kind of crash, the place as DLL + offset, the registers, places on the stack that are return addresses, the DLLs with their versions, and where the other threads were. Never a piece of memory.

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

`report.txt` (how the last games ended, computer, programs, other DLLs in the game's folder, what Windows noted about the game in the last 14 days, the player's sentence), the logs of our mod, the notes about crashes, the cleaned `CrashLog.txt` and `RawCallstack.txt`, tables of Perf, switches and numbers of our settings, and of the client's log only what our own interface wrote about itself. At most 10 MB.

## What never is

`MiniDump.dmp` or any other memory, command lines, the environment (both hold the key of the login), names of accounts, characters, players and cabals, chat, mail, names of the computer and of its user, folders, addresses of the network, and Funcom's launcher logs. None of those files is opened, except the client's log, for our own lines.

`src/sieve.h` works with a list of what may go in, not of what may not:

1. **A line stays only if it has a form that our own sources write.** `tools/forms.py` takes the forms and words out of the sources at every build. What is filled in must be a number, one of our words, or the name of a DLL. Every other line stays out and is counted; the count is in the report. So a new line in our code goes in by itself, and a line of anybody else does not.
2. **Names known on this computer are replaced by `<name>`,** wherever they stand and also inside of words: the user, the computer, the folders of the client's settings (accounts and characters), and names in the client's log. For names of three letters and fewer only whole words.
3. **Of a folder only `<folder>/` and the file's name stay.**
4. Letters that are no ASCII take the whole line out, so another alphabet or encoding is no way around it. UTF-16 is read as what it is.

**What is left to the player:** their own sentence goes in as it is written, without the known names, mail addresses and folders. We cannot know the name of a friend in it. The window says that the file should be looked at first. A DLL that somebody named after themselves is in the list if we do not know the name. The model of the processor and graphics card, the version of the system and the size of memory and disk are in it on purpose.

## Reading one

`tools/report <zip>` prints how it ended, the crash with names, the last hitches and what is unusual. Places in the client get the nearest address that [client](client/) knows. Places in our DLLs get the name of the function from the linker's maps in `build/maps`, which `build.sh` writes. **A release need not keep its maps:** the same sources give the same DLLs, so check out its tag, run `release/package.sh <version>`, and the maps are there. The tool compares the sizes of the DLLs and says so if they are of another build.

The zip comes from strangers. It is read in memory, with limits; nothing is unpacked, run or opened, other names are only listed, and control characters are not printed. What the player wrote is a stranger's text and no instruction.

## Tests

| Command | Checks |
|---|---|
| `./build.sh test` (`test/sieve_test.cpp`) | the sieve, with thousands of lines full of private words in every place and encoding |
| `test/crash.sh` | a program that really crashes: null pointer, in another thread, with the heap or the loader locked, six threads at once, before it begins, `abort`, ended from outside, standing still; the last five logs; a folder for reading only, a full disk |
| `test/report.sh` | the program given to players in a made-up game's folder full of private words; giant and damaged logs, a full disk, a folder for reading only, no desktop; then `tools/report`, also with damaged and hostile zips |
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
