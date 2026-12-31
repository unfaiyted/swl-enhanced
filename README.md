# SWL Enhanced

An unofficial mod for **Secret World Legends** that adds what the game never had:

- **Full controller support,** modelled on Final Fantasy XIV: a cross hotbar, and menus made for a controller in the look of the game.
- **A faster, smoother game: 46% more frames per second** where we measured it, with fewer hitches and more free memory ([below](#faster-and-smoother)).
- **Addons** you switch on and off in the game, for performance, the look of things and more. They also work with mouse and keyboard and the game's own controls.

A small DLL reads the controller and presses the game's keys. A Flash UI mod draws the hotbar and windows inside the game. No file of the game is changed. In a fight every action is one press by you: nothing plays for you.

> **Before you start**
> - Tested on one computer: **Linux, Steam with Proton Experimental, a DualSense by cable or Bluetooth**, the game in English. A first try on a real Windows PC worked at once (2026-12-30); there is little experience there yet, and no measurement.
> - It loads a DLL of its own into an online game. We know of no problem with that, but nobody at Funcom has approved it either. Use it at your own risk.
> - Not made or supported by Funcom.

## Pictures

Taken in the running game. The character's name is replaced.

![The bags, with the cross hotbar below](docs/pictures/bags.webp)

| | |
|:---:|:---:|
| ![Character sheet](docs/pictures/character.webp)<br>Character sheet | ![Abilities](docs/pictures/abilities.webp)<br>Abilities |
| ![Main menu](docs/pictures/menu.webp)<br>Main menu | ![Small map while playing](docs/pictures/map.webp)<br>Map while you play |

| | |
|:---:|:---:|
| ![Moving through the main menu](docs/pictures/menu-clip.webp)<br>Moving through the menu | ![Markers and filters on the map](docs/pictures/map-clip.webp)<br>Markers and filters on the map |

<!-- written by tools/shoot, from the pictures that are there -->
<!-- shoot:play -->
<!-- /shoot -->
<!-- shoot:windows -->
<!-- /shoot -->
<!-- shoot:settings -->
<!-- /shoot -->

## Faster and smoother

The addon **Perf** makes the game itself run better, without turning down its graphics. It leaves out work the game does twice or for nothing, repairs a few of its mistakes, and spreads out what used to happen all in one frame. It works with or without a controller.

| Everything on against everything off | Off | On | |
|---|---|---|---|
| Frames per second | 92.6 | **135.2** | **+46%** |
| Slowest 1% of frames (as frames per second) | 46.5 | **63.7** | +38% |
| Work of the thread that holds the game back | | | -31% |
| Draw calls a frame | about 3,400 | about 1,500 | less than half |

Measured on 29 December 2026. What is recommended is what we play with ourselves: the switches of that day, which are measured, and since then some 20 more against hitches and for memory, most of which are not measured one by one yet; the card of each says so. One of them, `latent` ("Skip the wait for what is hidden"), has a price you should know: the game no longer waits for the graphics card to say what is hidden, which gave 3.5% more frames here, but somebody who comes into view is missing for one frame, and somebody who goes behind a wall can be targeted a little longer. We find that worth it. If you do not, switch it off.

That is a place full of people, where the mod helps most. Running through a zone of the open world, one round each:

| | Off | On | |
|---|---|---|---|
| Frames per second | 123 | **145** | +18% |
| Longest frame | 67 ms | **40 ms** | |
| Frames over 33 ms (hitches) | 10 | **1** | |

**Memory.** The game is a 32-bit program: it can use 4 GB, however much your computer has, and it may crash when that runs out. That happens in long sessions with many zones.

| After a start of the game | Off | On |
|---|---|---|
| Shaders kept in memory | 38,328 | **about 2,400** |
| Memory they take | 226 MB | **14 MB** |
| Memory still free for the game | 943 MB | **1,449 MB** (measured in another zone, so not all of the gain is ours) |

- The game loads some 36,600 shaders at every start and uses one or two thousand. The rest is given back, and comes from the file if it is ever needed
- Its own store for files it may need again soon never worked, because of a mistake in it. Now it does: 1,340 files came back out of it in one round through a zone. It makes itself smaller when memory gets short

**Hitches.** Large pictures are unpacked on another processor core, new textures and scenery are spread over several frames, and ready-made shaders are used instead of being made again while you play (0.5 ms instead of 11 to 142).

> Measured on **one computer** (Ryzen AI 9 HX 370, RTX 5070 Ti Laptop, Linux, Proton Experimental) on 2026-12-29: the first table in Agartha, standing still, in 8 pairs of 20 seconds; the second in one round each, so it is less certain. In the round before those, right after switching, the game still made about 100 shaders, with hitches; we are working on that. Other places and computers will differ, and Windows has not been tried. If the graphics card is your limit, expect less.

All this is on when you say yes to Perf at the first start. Every part is a switch of its own in the main menu under Addons > Perf, with a card that says what it does and what was measured, and `/perf ab off now` measures it on your computer. More: [docs/perf-addon.md](docs/perf-addon.md), [docs/performance.md](docs/performance.md). What is built and waits for a trial: [docs/trials.md](docs/trials.md).

## Features

**Used in the game**

- Moving, looking, zoom, tap and hold, extra layers on Create, Options and the touchpad; inverted look per axis
- Cross hotbar: 16 slots on L2 / R2, four pages on R1 + a shape, for abilities, items, mounts, pets and emotes
- A list that adds up what you just got: things, money and experience; movable, clears by itself
- Bags, main menu, quest list and quest window, teleport, map, friends, daily rewards
- The game's loot window with the controller, without stopping your character; optionally takes everything when opened
- Conversations and questions in the game's own windows, with the choice marked
- Chat window with tabs, typing bar and slash commands; linked items have their colour and tooltip, and yours can be shown to others
- Party list, targets on the D-pad (`/padtarget`; still being improved)
- The controller on the login screens and the character list
- Moving and resizing the parts of the screen, sizes for menus and text, hiding the game's own displays
- Addons in Lua or as DLLs, which reload while the game runs, with a window of their own that explains every setting ([docs/addons.md](docs/addons.md))
- Playing without a controller: `/padmode` gives you the game's own screen, keys and mouse, and leaves only the addons, with a small button that opens them ([docs/native.md](docs/native.md))
- The controller in the game's launcher
- Rumble in the menus (addon, off at first; [docs/rumble.md](docs/rumble.md))
- Enemies that fall when your blow lands, not before (addon Looks, off at first; [docs/addons.md](docs/addons.md#looks))

**Built and tested outside the game, not yet confirmed in it**

- Character creation, crafting, agents, lore, dressing room, trading, group finder and scenarios, auction house and mail, keypads and computers
- Following a member of your group (addon, off at first; [docs/follow.md](docs/follow.md))
- Rumble in fights: hits, dodging, low health and finds, and if you want your own blows and the shakes of the picture
- Buying bag and bank slots, abilities placed on the ground with Cross, the camera that turns freely around you (off at first), and one that turns more evenly with the right stick (off at first)
- Xbox-style controllers (XInput), tried with a simulated one only. They get their own button pictures, or choose them yourself

**Missing**

- Windows over a longer time: a first try worked, but how much Perf gains there is not measured ([docs/roadmap.md](docs/roadmap.md#windows-wanted))
- Steam Deck: prepared, but nobody has tried it yet: [docs/steam-deck.md](docs/steam-deck.md)
- Controllers other than the DualSense only work if they appear as an Xbox-style one
- Light bar, adaptive triggers and motion
- Names in character creation need a keyboard, and so does the login with name and password
- Our own texts are in English only
- PvP has had no testing

What comes next: [docs/roadmap.md](docs/roadmap.md). What changed: [CHANGELOG.md](CHANGELOG.md).

## Install

Install the game in Steam and start it once. Then close it and its launcher.

> There is no finished version yet, only test versions. So for now the lines here take those (`-Pre`, `pre`). Once there is a finished one, they get shorter.

**Windows 10 and 11:** open PowerShell (Start, type "PowerShell", Enter; not as administrator) and paste this line:

```powershell
& ([scriptblock]::Create((irm https://raw.githubusercontent.com/unfaiyted/swl-enhanced/main/install.ps1))) -Pre
```

**Linux** (needs `curl` and `python3`):

```sh
curl -fsSL https://raw.githubusercontent.com/unfaiyted/swl-enhanced/main/get.sh | bash -s -- pre
```

Start the game. Once you are in the world it asks whether you play with its own controls or with a controller. For a controller, turn **Steam Input off** for the game in Steam (Properties > Controller). On a Steam Deck leave it on for the built-in controls: [docs/steam-deck.md](docs/steam-deck.md).

**Update:** the same line again. It compares what you have with the newest version and keeps your settings, configurations and collected shaders. Our panel in the game's launcher says when there is a newer one; **"Update now"** there does it for you: after a short question it gets the new version, checks it, closes the launcher, installs and opens the launcher again. If that fails, nothing has changed, and it shows this line to paste. **"Update automatically"** beside it is off at first; switched on, new versions go in by themselves while the launcher is open, and the panel says so. You can start the game at any time.

**Remove,** your settings included:

| | |
|---|---|
| Windows | `& ([scriptblock]::Create((irm https://raw.githubusercontent.com/unfaiyted/swl-enhanced/main/install.ps1))) -Remove` |
| Linux | `curl -fsSL https://raw.githubusercontent.com/unfaiyted/swl-enhanced/main/get.sh \| bash -s -- remove` |

### What the line does, and how to read it first

It gets a script from this repository and runs it. A line like that is only as good as where it comes from, so look before you run it:

```powershell
irm https://raw.githubusercontent.com/unfaiyted/swl-enhanced/main/install.ps1 -OutFile install.ps1
notepad install.ps1
```

The script finds the game (Steam, or Funcom's own installer; it asks only if it finds none or several), asks GitHub for the newest version, downloads its zip into a temporary folder, compares it with the published checksum, adds the fonts, icons and maps from your own copy of the game, copies the result into the game's folder, and clears up. If the game or its launcher runs, it waits until you have closed them.

It needs no administrator, changes no setting of Windows, and sends nothing about you, the computer or the game. It does not switch off or go around Defender, SmartScreen, Smart App Control or the rule for scripts: if one of them stops it, it says so and ends. The files are not signed, so that can happen; [release/README.txt](release/README.txt) says what the messages mean. The checksum comes from the same place as the zip: it finds a damaged download, not a forged one.

### Test versions

For trying out what is not finished; for now that is all there is. The line remembers it, so later the short one is enough: `irm https://raw.githubusercontent.com/unfaiyted/swl-enhanced/main/install.ps1 | iex` on Windows, `curl -fsSL https://raw.githubusercontent.com/unfaiyted/swl-enhanced/main/get.sh | bash` on Linux.

| | Windows: behind `& ([scriptblock]::Create((irm https://raw.githubusercontent.com/unfaiyted/swl-enhanced/main/install.ps1)))` | Linux: behind `curl -fsSL https://raw.githubusercontent.com/unfaiyted/swl-enhanced/main/get.sh \| bash -s --` |
|---|---|---|
| Test versions, too | `-Pre` | `pre` |
| Only finished ones again | `-Stable` | `stable` |
| One version by its number, also an older one | `-Version 0.1.0` | `version 0.1.0` |
| The installation does not work: a report for us, without names | `-Report` | |
| The game stutters badly: Microsoft's shader compiler (96 MB) | | `directx` |

It never goes back to an older version by itself. After `-Version` the short line updates again.

### By hand

Download `swl-enhanced-<version>.zip` from the [Releases](https://github.com/unfaiyted/swl-enhanced/releases) page, unpack it into a folder of its own, and double-click `WINDOWS-install` in it, or run `./install.sh`. More is in its `README.txt`. If the game stutters badly under Linux: `./install.sh directx`.

### When it asks GitHub

The installer when you run it, and each time you open the game's launcher our panel there, for the list of versions and nothing else. When you press "Update now" there and confirm, our program `swlpad/swlpad_update.exe` asks for the list, downloads that version and its checksum from this project's releases, and writes it into the game's folder. GitHub sees your address on the internet, as with any page you open. If you have switched on "Update automatically", it does the same without the click, only while the launcher is open. Nothing is downloaded or installed unless you want one of the two, and nothing about you, the computer or the game is sent. Off: "Look for a newer version once a day" in the settings, or `Updates=0` in `swlpad.ini`.

### Building it yourself (Linux)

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
4. In Steam, turn **Steam Input off** for the game (Properties > Controller). The DLL reads the controller itself. On a Steam Deck leave it on for the built-in controls: [docs/steam-deck.md](docs/steam-deck.md).
5. Start the game. If it was running, restart it once.

**Check that it works:** in the world the cross hotbar is at the bottom, and **Options** opens the main menu.

**Update:** `git pull`, then `./start.sh` again. A running game takes it over by itself: the DLL within a second, the UI as soon as you stand still outside a fight (or type `/reloadui`). When a restart is needed, the script says so.

**Remove:** type `/padmode game` in the game's chat first; that puts back what the mod changed in the game's own settings. Then `./install.sh remove` and `./install-directx.sh remove`. This deletes your settings (`swlpad.ini` in the game's folder) too, so copy that file first if you want to keep them.

### If something is wrong

| What you see | What helps |
|---|---|
| The controller does nothing | Is Steam Input off (on a Steam Deck: on, with a "Gamepad" layout)? Is the DualSense connected by USB? `swlpad.log` in the game's folder says which controller was found |
| The controller does nothing in Funcom's launcher | `swlpad_launcher.log` in the game's folder says why. `Launcher=0` in `swlpad.ini` switches this part off |
| No hotbar or menus, but the controller moves you | Restart the game completely once; a new part of the UI is only read at the start |
| The game stutters badly | `./install-directx.sh`: Proton's own shader compiler cannot build this game's shaders |
| Very slow on a computer with two graphics chips | Make the game use the fast one. Launch options for NVIDIA: `DRI_PRIME=1 VK_DRIVER_FILES=/usr/share/vulkan/icd.d/nvidia_icd.json prime-run %command%` |
| Something looks wrong after an update | `/reloadui`, or Main menu > System > "Reload the UI" |
| One of our windows misbehaves | Most can be switched off one by one in the settings; the game's own window then opens again |
| The game's ability bar or chat stays hidden after removing | `/setoption ability_bar_visibility true` and `/setoption chat_group_windows_force_off false` in the chat |

## First steps

| Button | |
|---|---|
| Hold **L2** or **R2** + a shape or the D-pad | the hotbar |
| **R1** + a shape | its pages; two taps of R1 dodge |
| **Options** | main menu |
| **Create + Options** | settings |
| **D-pad right** | bags |
| **Cross**, **Circle** | use and confirm, back |

The line at the bottom of each window names its buttons. Everything is in [docs/controls.md](docs/controls.md). If you know FFXIV, try `/padtarget` for targets on the D-pad.

## Settings

Everything lives in `swlpad.ini` in the game's folder. The menu in the game edits that file, and you can edit it by hand; changes apply within a second. `src/swlpad.ini` is the commented default. An update never overwrites yours, so new default buttons have to be added by hand.

## Something went wrong?

Press "Report a problem" in our panel in the game's launcher, or type `/padreport` and what happened in the game's chat. It makes one zip on your computer: on the desktop on Windows, in the game's folder under `swlpad/reports` on Linux. Nothing is sent. Look inside, and if you like, open an [issue](https://github.com/unfaiyted/swl-enhanced/issues/new/choose) and drag it in; everybody can read it there. Chat, account, characters and memory of the game are left out ([how](docs/report.md)).

## Documentation

- [docs/controls.md](docs/controls.md): the default layout and each screen
- [docs/architecture.md](docs/architecture.md): how the parts work and talk to each other
- [docs/development.md](docs/development.md): building, testing, adding things
- [docs/findings.md](docs/findings.md): what we learned about the game, including the traps
- [docs/login.md](docs/login.md), [docs/pets.md](docs/pets.md), [docs/trade.md](docs/trade.md), [docs/cabal.md](docs/cabal.md), [docs/hud.md](docs/hud.md), [docs/style.md](docs/style.md), [docs/crafting.md](docs/crafting.md), [docs/lore.md](docs/lore.md), [docs/agents.md](docs/agents.md), [docs/world.md](docs/world.md), [docs/group.md](docs/group.md), [docs/teleport.md](docs/teleport.md), [docs/menus.md](docs/menus.md), [docs/party.md](docs/party.md), [docs/icons.md](docs/icons.md), [docs/chat-input.md](docs/chat-input.md), [docs/chat-links.md](docs/chat-links.md), [docs/loot.md](docs/loot.md), [docs/map.md](docs/map.md), [docs/daily.md](docs/daily.md): how single parts work
- [docs/native.md](docs/native.md): playing without a controller
- [docs/follow.md](docs/follow.md): following a member of your group
- [docs/release.md](docs/release.md): how a release is made and what is in it
- [docs/roadmap.md](docs/roadmap.md): what is unconfirmed and what comes next

## Not in this repository

The compilers, Microsoft's DLLs, the game API declarations and Funcom's fonts and UI source are fetched or read from your own install. Funcom's licence does not allow republishing its UI source, and the built `SwlPadBar.swf` contains the game's fonts, so don't publish `build/ui` either. The zip that `release/package.sh` makes is free of all that: its installer adds the game's parts on the player's computer.

## Licence

MIT, see [LICENSE](LICENSE). It covers this repository's own code. Lua in `third_party/lua` has its own MIT licence, and the game with everything in it belongs to Funcom; this is a fan project and not connected with them.
