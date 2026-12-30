# Releases

A release is one zip for Linux and Windows. It needs no compiler and holds nothing of the game: the installer adds fonts, icons, map signs and maps from the player's own copy.

## Making one

1. In `CHANGELOG.md`, put a section `## 0.1.0 (date)` at the top that says what is new for players. It becomes the text of the release; without it the workflow stops at once.
2. Optional, but good after changes to the installers: on GitHub, Actions > Release > Run workflow. It does everything except the release.
3. `git tag v0.1.0 && git push origin v0.1.0`. A tag with a dash (`v0.2.0-beta.1`) becomes a pre-release.
4. After some minutes there is a **draft** under Releases. Look at it, try the zip, then publish it by hand. Nobody sees it before that.

If something fails, correct it and run the job again; an existing draft gets the new files. A published release is never changed: make a new version.

## What runs when

| | Build and package | Windows | Draft release |
|---|---|---|---|
| Tag `v*` | yes | yes | yes, if both passed |
| By hand (`workflow_dispatch`) | yes, as 0.0.0-test | yes | no |
| Pushes, pull requests | no | no | no |

`.github/workflows/release.yml`. Only the draft job may write to the repository. The actions are pinned to commit hashes. What `setup.sh` downloads is cached, and checked by hash again each time.

- **Build and package** (Linux): `setup.sh build`, `build.sh test`, `release/package.sh`, then `test/release/linux.sh`.
- **Windows**: `test/release/windows.ps1` in Windows PowerShell 5.1 and in PowerShell 7, then `test/release/loader.ps1`. That last one asks whether Windows loads our `faultrep.dll` or its own; the answer is in the summary of the run, and it does not stop a release. Once it is known, remove `continue-on-error`.

## On your own computer

```sh
release/package.sh 0.1.0-test                                  # build/release/swl-controller-0.1.0-test.zip
test/release/linux.sh build/release/swl-controller-0.1.0-test  # installs into an invented game, updates, removes
```

`test/release/windows.ps1 -Package <that folder> -Made build/release-test` then does the same for the Windows installer. With PowerShell 7 it runs on Linux too, without the registry and the rights of folders.

## What is in the package

| | |
|---|---|
| `install.sh`, `install.ps1`, `remove.ps1`, `README.txt` | for the player |
| `mod/` | our DLLs, the default `swlpad.ini`, the addons, and the UI as `ui/bare.sh` compiles it |
| `tools/` | the steps the installers use. `addgame.sh` with the four `.py` files, and `addgame.cs`, which does the same on Windows |
| `licences/` | our own (MIT), Lua (MIT) and the MinGW-w64 runtime, both inside our DLLs |

`release/check.py` looks through it each time and refuses anything that is not on its list. A `.swf` may only hold code, and only classes named `SwlPad...`: no fonts, pictures, shapes or sounds. The declarations of the game's API (`ui/api`) are only read by the compiler and leave nothing in the result. Microsoft's DLLs are not in the package either; on Linux `./install.sh directx` fetches them from Microsoft, on Windows the game brings its own installer for them.

**Never publish** `build/ui` or anything out of a game folder. After the second step the UI contains the game's fonts and pictures.

## addgame.cs

Windows has no Python, so the four scripts exist a second time in C#, which PowerShell compiles at install time (C# 5, .NET 4.5, nothing else). Whoever changes one changes the other. The three `.swf` files are stored unpacked (`FWS`), so that the client need not unpack them at every start and `/reloadui`; either way of the installer also takes packed ones. The content is the same, but the map signs inside are not byte for byte, because zlib and .NET pack the same picture differently. `test/release/same.py` therefore compares these unpacked. The maps are the same byte for byte.

`test/release/invent.py` makes the game folder for the tests. Everything in it is invented, no file comes from the game.

## Windows: what the installer does not do

It changes no settings of Windows, not even the rule for scripts: a right-click > "Run with PowerShell" works with the usual one. It downloads nothing, and needs administrator rights only if the game's folder cannot be written otherwise. If the game is running and one of the files to be replaced is in use, it stops before changing anything.
