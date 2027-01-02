# Installing, in detail

The short way is in the [README](../README.md#install): one line to paste. Here is the rest.

- [What the line does, and how to read it first](#what-the-line-does-and-how-to-read-it-first)
- [Updating](#updating), [removing](#removing)
- [Test versions](#test-versions)
- [By hand](#by-hand)
- [When it asks GitHub](#when-it-asks-github)
- [Your settings](#your-settings)
- [Building it yourself](#building-it-yourself-linux)

## What the line does, and how to read it first

It gets a script from this repository and runs it. A line like that is only as good as where it comes from, so look before you run it:

```powershell
irm https://raw.githubusercontent.com/unfaiyted/swl-enhanced/main/install.ps1 -OutFile install.ps1
notepad install.ps1
```

On Linux and the Steam Deck, and then run the copy you have read:

```sh
curl -fsSL https://raw.githubusercontent.com/unfaiyted/swl-enhanced/main/get.sh -o get.sh
less get.sh
bash get.sh pre
```

If you do not trust it, do not run it. You can also unpack the zip of a release and look at everything in it first: [by hand](#by-hand).

The script finds the game (Steam, or Funcom's own installer; it asks only if it finds none or several), asks GitHub for the newest version, downloads its zip into a temporary folder, compares it with the published checksum, adds the fonts, icons and maps from your own copy of the game, copies the result into the game's folder, and clears up. If the game or its launcher runs, it waits until you have closed them.

It needs no administrator, changes no setting of Windows, and sends nothing about you, the computer or the game. It does not switch off or go around Defender, SmartScreen, Smart App Control or the rule for scripts: if one of them stops it, it says so and ends. The files are not signed, so that can happen; [README.txt of the download](../release/README.txt) says what the messages mean. The checksum comes from the same place as the zip: it finds a damaged download, not a forged one.

## Updating

The same line again. It compares what you have with the newest version and keeps your settings, configurations and collected shaders. Our panel in the game's launcher says when there is a newer one; **"Update now"** there does it for you: after a short question it gets the new version, checks it, closes the launcher, installs and opens the launcher again. If that fails, nothing has changed, and it shows this line to paste. **"Update automatically"** beside it is off at first; switched on, new versions go in by themselves while the launcher is open, and the panel says so. You can start the game at any time.

## Removing

| | |
|---|---|
| Windows | `& ([scriptblock]::Create((irm https://raw.githubusercontent.com/unfaiyted/swl-enhanced/main/install.ps1))) -Remove` |
| Linux | `curl -fsSL https://raw.githubusercontent.com/unfaiyted/swl-enhanced/main/get.sh \| bash -s -- remove` |

If you played with the controller, type `/padmode game` in the game's chat before: that puts back what the mod changed in the game's own settings. Removing deletes your settings too. The mod's notes of its last starts stay in `swlpad/logs` in the game's folder, 3 MB at most, in case you take it out because something did not work and want to tell us. They are never sent. `-Remove -All`, on Linux `remove all`, deletes them as well, or delete that folder.

## Test versions

For trying out what is not finished; for now that is all there is. The line remembers it, so later the short one is enough: `irm https://raw.githubusercontent.com/unfaiyted/swl-enhanced/main/install.ps1 | iex` on Windows, `curl -fsSL https://raw.githubusercontent.com/unfaiyted/swl-enhanced/main/get.sh | bash` on Linux.

| | Windows: behind `& ([scriptblock]::Create((irm https://raw.githubusercontent.com/unfaiyted/swl-enhanced/main/install.ps1)))` | Linux: behind `curl -fsSL https://raw.githubusercontent.com/unfaiyted/swl-enhanced/main/get.sh \| bash -s --` |
|---|---|---|
| Test versions, too | `-Pre` | `pre` |
| Only finished ones again | `-Stable` | `stable` |
| One version by its number, also an older one | `-Version 0.1.0` | `version 0.1.0` |
| The installation does not work: a report for us, without names | `-Report` | |
| Only Microsoft's three DirectX files, if installing could not add them | | `directx` |

It never goes back to an older version by itself. After `-Version` the short line updates again.

## By hand

Download `swl-enhanced-<version>.zip` from the [Releases](https://github.com/unfaiyted/swl-enhanced/releases) page, unpack it into a folder of its own, and double-click `WINDOWS-install` in it, or run `./install.sh`. Most computers with Windows do not run scripts that way: `WINDOWS-install` then says so, changes nothing, and shows the line to paste into PowerShell instead. We do not go around that rule, so there the line is the way. More is in its `README.txt`.

## Microsoft's DirectX files on Linux

The game needs `d3dcompiler_43.dll`, `d3dx11_43.dll` and `d3dx9_43.dll`. With Proton's own ones thousands of its pictures cannot be loaded: menus stay white, and the game stands still while it tries. So the installer for Linux puts Microsoft's into the game's folder, where they stay when Proton changes its version.

- They come from the package that Steam keeps on your disk (`Steamworks Shared`, looked for in every library of Steam). If it is not there, the installer says so and fetches Microsoft's own download (96 MB). Each file is checked by its SHA-256 before it goes in. We ship none of them.
- To unpack them it needs `bsdtar`, `7z` or `cabextract`. SteamOS has `bsdtar`. If none is there, or nothing can be fetched, it says so and installs the rest; the same line again tries once more.
- A file of that name that is there already is never touched. Ours are noted in `swlpad/directx`, and `remove` takes out only those, and only if nobody has changed them since.
- "Update now" in the launcher does not add them. Whoever has updated that way runs the install line once; it then adds them although the version is the newest.

## When it asks GitHub

The installer when you run it, and each time you open the game's launcher our panel there, for the list of versions and nothing else. When you press "Update now" there and confirm, our program `swlpad/swlpad_update.exe` asks for the list, downloads that version and its checksum from this project's releases, and writes it into the game's folder. GitHub sees your address on the internet, as with any page you open. If you have switched on "Update automatically", it does the same without the click, only while the launcher is open. Nothing is downloaded or installed unless you want one of the two, and nothing about you, the computer or the game is sent. Off: "Look for a newer version at every start" in the settings, or `Updates=0` in `swlpad.ini`.

## Building it yourself (Linux)

1. Install the game in Steam and start it once.
2. Install the tools: `git`, `curl`, `bsdtar`, `python3`, `sha256sum`.
   - Arch: `sudo pacman -S --needed git curl libarchive python`
   - Debian, Ubuntu: `sudo apt install git curl libarchive-tools python3`
   - Fedora: `sudo dnf install git curl bsdtar python3`
3. Get this repository and run one command in its folder:

   ```sh
   ./start.sh
   ```

   It fetches the compilers and other people's files (about 700 MB on disk, checked by hash), builds everything with the fonts and maps of your own game, and copies the result into the game's folder. It looks for the game in all your Steam libraries. If it does not find it: `SWL_DIR="/path/to/Secret World Legends" ./start.sh`
4. In Steam, turn **Steam Input off** for the game (Properties > Controller). The DLL reads the controller itself. On a Steam Deck leave it on for the built-in controls: [steam-deck.md](steam-deck.md).
5. Start the game. If it was running, restart it once.

**Check that it works:** in the world the cross hotbar is at the bottom, and **Options** opens the main menu.

**Update:** `git pull`, then `./start.sh` again. A running game takes it over by itself: the DLL within a second, the UI as soon as you stand still outside a fight (or type `/reloadui`). When a restart is needed, the script says so.

**Remove:** type `/padmode game` in the game's chat first; that puts back what the mod changed in the game's own settings. Then `./install.sh remove` and `./install-directx.sh remove`. This deletes your settings (`swlpad.ini` in the game's folder) too, so copy that file first if you want to keep them.

## Your settings

Everything lives in `swlpad.ini` in the game's folder. The menu in the game edits that file, and you can edit it by hand; changes apply within a second. `src/swlpad.ini` is the commented default. `swlpad.ini.bak` beside it is how they were when the last game began. An update never overwrites yours, so new default buttons have to be added by hand.

## Not in this repository

The compilers, Microsoft's DLLs, the game API declarations and Funcom's fonts and UI source are fetched or read from your own install. Funcom's licence does not allow republishing its UI source, and the built `SwlPadBar.swf` contains the game's fonts, so don't publish `build/ui` either. The zip that `release/package.sh` makes is free of all that: its installer adds the game's parts on the player's computer.

## Logs when nothing starts

For when neither "Report a problem" in the launcher nor `/padreport` in the game can be reached. How to send us something:

1. Do this right after it went wrong, before you start the game again.
2. Windows: open PowerShell (Windows key, type `powershell`, Enter), paste the first line below and press Enter. Linux and Steam Deck: the second one, in a terminal (Konsole in the desktop mode).
3. One file is on your desktop then: `swl-report-<date>.zip`. Nothing was changed and nothing was sent.
4. Look inside if you like; `report.txt` begins with what was found.
5. Drag it into an [issue](https://github.com/unfaiyted/swl-enhanced/issues/new/choose), where everybody can read it, or give it to the one who helps you. Write what you saw, and when.

```powershell
& ([scriptblock]::Create((irm https://raw.githubusercontent.com/unfaiyted/swl-enhanced/main/install.ps1))) -Logs
```
```bash
curl -fsSL https://raw.githubusercontent.com/unfaiyted/swl-enhanced/main/get.sh | bash -s -- logs
```

It also works after the mod was taken out, as the notes of the last starts stay. It is the same zip that "Report a problem" makes, on Windows by the same program. If that one cannot run, the script collects by itself, with a little less in it, and says so at the end of `report.txt`.

What is in it, and what never is (chat, accounts, names of characters, command lines, memory): [report.md](report.md#what-is-in-it).
