# Releases

A release is one zip for Linux and Windows. It needs no compiler and holds nothing of the game: the installer adds fonts, icons, map signs and maps from the player's own copy.

## Making one

There are two kinds. A tag with a dash is a **test version** and comes out by itself; any other waits for you.

**Test version**, to try what is on `main`:

1. `git tag v0.1.0-pre.1 && git push origin v0.1.0-pre.1`. The next one is `-pre.2`; they are counted as numbers, so 10 comes after 9.
2. After some minutes it is published as a pre-release, if the tests on Linux and Windows passed. Its text is the section `## 0.1.0-pre.1` of `CHANGELOG.md`, or without one "Not released". Only who asked for test versions gets it or hears of it.

**Finished version:**

1. In `CHANGELOG.md`, put a section `## 0.1.0 (date)` at the top that says what is new for players. Without it the workflow stops at once.
2. `git tag v0.1.0 && git push origin v0.1.0`
3. After some minutes there is a **draft** under Releases. Look at it, try the zip, then publish it by hand, as "latest". Nobody sees it before that. From then on the short line installs it, and the panel in the launcher says so.

Both kinds get the lines for installing at their end, from `release/how.md`.

Actions > Release > Run workflow does everything except the release, good after changes to the installers. If something fails, correct it and run the job again; an existing draft gets the new files. A published release is never changed: make a new version. The numbers go up only: 0.1.0-pre.1, 0.1.0-pre.2, 0.1.0, 0.1.1-pre.1. At most four parts of letters and digits after the dash.

## What runs when

| | Build and package | Windows | Release |
|---|---|---|---|
| Tag with a dash, `v0.1.0-pre.1` | yes | yes | published as a pre-release, if both passed |
| Tag without, `v0.1.0` | yes | yes | a draft, if both passed |
| By hand (`workflow_dispatch`) | yes, as 0.0.0-test | yes | no |
| Pushes, pull requests | no | no | no |

`.github/workflows/release.yml`. Only the last job may write to the repository. The actions are pinned to commit hashes. What `setup.sh` downloads is cached, and checked by hash again each time.

- **Build and package** (Linux): `setup.sh build`, `build.sh test`, `release/package.sh`, then `test/release/linux.sh`, `test/release/directx.sh` and `test/release/online.sh`.
- **Windows**: `test/release/windows.ps1` and `test/release/online.ps1`, each in Windows PowerShell 5.1 and in PowerShell 7, then `test/release/loader.ps1`. The answer of that last one is in the summary of the run.

## The one line

`install.ps1` for Windows and `get.sh` for Linux lie at the top of the repository, and **whoever runs the line gets them from `main`, not from a release**. So a change to them counts for everybody as soon as it is on `main`, and has to go on working with every version that is published: `install.ps1` is the same file that lies in the package, and installs older ones as well, with `-Version`. If the layout of the package has to change, it must know both.

- `install.ps1` started from the text, or as a file by itself, downloads first; in an unpacked package it takes what lies beside it. That way the search for the game and the installing exist once, and no script file has to run, so the rule for scripts is neither changed nor gone around. `get.sh` runs the `install.sh` of the package.
- Finished versions come from `releases/latest`, which leaves out test versions; with those it takes the highest number of the last 30 releases. That test versions are wanted is `TestVersions=1` in `swlpad.ini`, so it goes when the mod is removed.
- `SWL_SOURCE` is another address than GitHub's, for the tests. `test/release/server.py` answers there, and `again.py` makes the same package under other numbers.

## The version

`release/package.sh 0.1.0` builds with `SWL_VERSION`. It is then in the details of each DLL, in the core (`swlpad.log`, the settings with `/pad`), in the panel in the launcher, and in `swlpad.version` beside the DLLs, by which the installers go. That file is written last, so an installation that was cut short counts as the old one. `check.py` refuses a package in which these differ. The loader's DLL keeps a number of its own. What somebody builds at home has no version: the panel shows the day, and it never asks for a newer one.

The panel asks each time the launcher starts, but not twice within a minute (`src/updates.h`, `lookUp` in `src/launcher.cpp`), on a thread of its own, with 5 seconds for each step and 15 for the answer. When it asked, and what it heard, is in `swlpad/update.txt`. It sends `User-Agent: swl-enhanced`, and nothing else.

## Update now

"What is new" in the launcher opens the page of the release. "Update now" asks, then starts `swlpad/swlpad_update.exe` (`src/update.cpp`), which the installers put there. It is one file for Windows and for Proton, where it runs inside the game's own prefix, and it needs nothing that is not in Windows. A double click on it works too, on Windows; it then has a button and opens no launcher.

1. It asks GitHub for the newest version, finished ones or test versions as `TestVersions` says, downloads it and compares it with `SHA256SUMS`. It asks no addresses but those of this project's releases and the place GitHub sends their downloads on to (`updates::mayAsk`). Windows checks the certificate.
2. It unpacks in memory and refuses the whole zip if a name leads out of its folder. It adds the fonts, icons and maps of the player's own game (`src/gameparts.h`).
3. It writes everything that is new into `swlpad/updating`, reads it back, and puts a copy of all it will replace beside it. Until here nothing of the mod has changed, and the launcher is still open.
4. It tells the launcher, which closes in its own way; nothing is ever ended by force. If the game was started instead, it stops here.
5. Each file changes places in one step, so none is ever missing or half written. `swlpad.version` is the last. If one step fails, everything goes back.
6. It starts `ClientPatcher.exe` again, once. If that does not stay open, the window says "Updated. Start the game from Steam as always."

If the program itself is ended during step 5, `swlpad/updating/plan` is left, and new and old files may be mixed until "Update now" is pressed again or the one line is used: both clear that up first. The launcher's panel then says "An update was not finished", also with `Updates=0`; nothing starts by itself. Loader, core and addons know what they were made for and refuse one that does not fit. `OLD=<zip of an older version> test/release/update.sh <zip>` starts a stand-in for the game after each step with such a mixture; our UI is not in that. If those notes are damaged, or a copy is gone, nothing can be put back whole; then all of the newest version is installed over it, and until that has worked the notes stay. Only one of these programs runs at a time, and the installers wait until its window is closed. `swlpad/update.log` has what the window said, without folders. When the update fails, and only then, the line to paste is shown with a button that copies it; when the program cannot even start, the launcher's panel does that.

### Update automatically

`AutoUpdate=1` in `swlpad.ini`, 0 at first. The checkbox in the launcher's panel and "Install new versions automatically" in both settings write it; that click is what allows it, and it counts from the next start of the launcher on. Switching it on in the panel also sets `Updates=1`, as nobody would ask for versions otherwise.

When the launcher opens and a newer version is known, our part starts the same `swlpad_update.exe` with `auto`: no window, below normal priority. Download, checksum, unpacking and the copies are the same as with the button. The difference is the end:

- **The launcher stays open.** What runs in it is a copy of our part (`swlpad/run`), so all files but the loader (`faultrep.dll`) can change places while it is open. The loader has been the same file in every version so far. A version with another one is not installed by itself, the button does it.
- **Start is never held up.** Everything is prepared while the launcher does its own work. The files change only once its Start can be pressed, as before that it may be bringing the game up to date; if the game's own files have changed meanwhile, it stops. Whoever presses Start first ends it: nothing has changed then, and it is tried the next time. Somebody who always presses Start within the first seconds may therefore never get there and still has the button.
- **Never while the game runs**, looked at just before the files change. That takes about a second. A game started in that second loads each file whole, old or new, as when a version is installed beside a running game under Linux.
- **What it says:** "Version 0.2.0 is being installed, start any time", then "Updated to 0.2.0", or "The update to 0.2.0 did not work by itself". After that the version is the third word in `swlpad/update.txt`; it is not tried by itself again, and the button is there as before. No network, GitHub busy or Start pressed do not count as failed.
- An update that was stopped half way is never finished by itself; that needs a click.

**What Windows may show.** The program is not signed, like all our files. The game's launcher starts it, not a click in Explorer, so SmartScreen should not ask; Defender or another scanner may still stop it, and Smart App Control does. Then nothing is tried a second way. No mark of where a file came from is set, removed or changed.

**Three times the same rules.** The parts from the player's game are made by `ui/*.py` (Linux), `ui/addgame.cs` (Windows) and `src/gameparts.h` (this program). `test/release/linux.sh` and `windows.ps1` compare all three. The scripts could call the program one day, and the other two could go.

**Older versions.** The one line takes its scripts from `main`, so they also meet the zips of versions up to 0.1.0-pre.3, which have no program for updating. `test/release/older.py` tries that. If a scanner takes only this program away, `install.ps1` says so and installs the rest; `windows.ps1` tries that.

**Tests:** `test/release/update.sh` runs all of this under Proton's Wine, and the workflow does on Windows, both against a server that stands in for GitHub: no network, a broken or wrong download, a full disk, a file in use, the game started meanwhile, damaged notes, two at once, and the program ended after each single step; also "Update automatically". **Not tried:** the real GitHub address, and the real launcher closing and opening again. Whether Steam gives the launcher arguments that are missing then is not known, so the first real update has to show that the login works.

**To see the notice without a newer version**, also in a build of your own: `PretendUpdate=9.9.9` under `[Settings]` in `swlpad.ini`, then start the launcher. GitHub is not asked. "Update now" asks its question and then does nothing. Take the line out again afterwards.

## On your own computer

```sh
release/package.sh 0.1.0-test                                  # build/release/swl-enhanced-0.1.0-test.zip
test/release/linux.sh build/release/swl-enhanced-0.1.0-test  # installs into an invented game, updates, removes
```

`test/release/online.sh <the zip>` tries the one line for Linux. **`test/release/all.sh`** runs these and the others one after the other, with one line for each; with names behind it only those.

`test/release/windows.ps1 -Package <that folder> -Made build/release-test` then does the same for the Windows installer. With PowerShell 7 it runs on Linux too, without the registry and the rights of folders; `test/release/online.ps1 -Zip <the zip> -Made build/release-test` tries the one line.

## What is in the package

| | |
|---|---|
| `install.sh`, `install.ps1`, `remove.ps1`, `README.txt` | for the player |
| `WINDOWS-install.cmd`, `WINDOWS-remove.cmd`, `WINDOWS-report.cmd` | to double-click; each looks whether Windows lets scripts run, and starts `install.ps1` or shows the line to paste (`release/line.py` puts it in) |
| `mod/` | our DLLs, the default `swlpad.ini`, the addons, and the UI as `ui/bare.sh` compiles it |
| `tools/` | the steps the installers use. `addgame.sh` with the four `.py` files, and `addgame.cs`, which does the same on Windows |
| `licences/` | our own (MIT), Lua (MIT) and the MinGW-w64 runtime, both inside our DLLs |

`release/check.py` looks through it each time and refuses anything that is not on its list. A `.swf` may only hold code, and only classes named `SwlPad...`: no fonts, pictures, shapes or sounds. The declarations of the game's API (`ui/api`) are only read by the compiler and leave nothing in the result. Microsoft's DLLs are not in the package either; on Linux the installer takes them from Steam's package on the player's disk or fetches them from Microsoft (`release/directx.sh`), on Windows the game brings its own installer for them.

`release/pages.py` comes before everything else in `package.sh`, so also in the release on GitHub: it refuses if a picture or a local link in `README.md`, `CHANGELOG.md` or `docs/*.md` points to something that is not in the repository. `test/release/pages.sh` tries it with broken pages.

**Never publish** `build/ui` or anything out of a game folder. After the second step the UI contains the game's fonts and pictures.

## addgame.cs

Windows has no Python, so the four scripts exist a second time in C#, which PowerShell compiles at install time (C# 5, .NET 4.5, nothing else). Whoever changes one changes the other. The three `.swf` files are stored unpacked (`FWS`), so that the client need not unpack them at every start and `/reloadui`; either way of the installer also takes packed ones. The content is the same, but the map signs inside are not byte for byte, because zlib and .NET pack the same picture differently. `test/release/same.py` therefore compares these unpacked. The maps are the same byte for byte.

`test/release/invent.py` makes the game folder for the tests. Everything in it is invented, no file comes from the game.

## Windows: what the installer does not do

It changes no settings of Windows, not even the rule for scripts, adds no exclusions anywhere, and needs no administrator. If copying fails half way, it puts back what was there. It never ends the game: if that or its launcher runs, it waits, or stops before anything is changed when nobody is there to ask. In an unpacked package it downloads nothing. The three `WINDOWS-*.cmd` do not go around the rule for scripts either (up to 0.1.0-pre.11 they passed `-ExecutionPolicy Bypass`): on `Restricted`, `AllSigned`, or `RemoteSigned` with a script that Windows has marked as downloaded, they start nothing, say so, and show the line to paste. Windows 10 and 11 come with `Restricted`, so most players see that. `release/check.py` refuses a package in which something sets or changes that rule.
