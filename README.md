# SWL Enhanced

**[Install](#install)** · [Faster and smoother](#faster-and-smoother) · [Addons](#addons) · [Steam Deck](#steam-deck) · [First steps](#first-steps) · [Ways to play](#ways-to-play) · [Our windows](#our-windows) · [Help](#help)

An unofficial mod for **Secret World Legends**. It makes the game run faster and smoother, adds small helpers you can switch on and off, and lets you choose how you play: with mouse and keyboard as you know it, with hotbars of your own, or with a controller.

- **Faster and smoother:** 46% more frames per second where we measured it, fewer hitches, more free memory. The graphics are not turned down. [Numbers](#faster-and-smoother)
- **Addons:** each one a switch in the game, with a card that explains it. [Which there are](#addons)
- **Your way to play:** you can have the speed and the addons and leave everything else as the game has it. [The ways](#ways-to-play)
- **On the Steam Deck too:** plays well in what we have tested, with larger letters and windows and the controls of the Deck. [How](#steam-deck)

![A fight in the game with our hotbars for mouse and keyboard at the bottom of the screen](docs/pictures/hotbars-fight-clip.webp)

No file of the game is changed. In a fight every action is one press by you: nothing plays for you.

> **Before you start**
> - **Tested quite a bit:** the game's own controls and the controller, aiming with the reticle, on Linux, Windows and a Steam Deck. Most of it on Linux with Steam, Proton Experimental and a DualSense, the game in English.
> - **Tested only a little so far:** [the mouse as in The Secret World](#ways-to-play). What else waits for a trial: [docs/features.md](docs/features.md).
> - It loads a DLL of its own into an online game. We know of no problem with that, but nobody at Funcom has approved it either. Use it at your own risk.
> - Not made or supported by Funcom.

## Faster and smoother

The addon **Perf** leaves out work the game does twice or for nothing, and spreads out what used to happen all in one frame. It works in every way to play.

| In Agartha, a place full of people, where it helps most | Off | On | |
|---|---|---|---|
| Frames per second | 92.6 | **135.2** | **+46%** |
| Slowest 1% of frames (as frames per second) | 46.5 | **63.7** | +38% |

Running through a zone of the open world, one round each: 123 and **145** frames per second (+18%), and 10 and **1** frames over 33 ms. After a start the game also has more memory left.

> Measured on **one computer** (Ryzen AI 9 HX 370, RTX 5070 Ti Laptop, Linux, Proton Experimental) on 2026-12-29. Other places and computers will differ, and nothing has been measured on Windows. If the graphics card is your limit, expect less.

**One price you should know:** with the switch "Skip the wait for what is hidden" (`latent`) somebody who comes into view is missing for one frame, and somebody who goes behind a wall can be targeted a little longer. If you do not want that, switch it off.

All numbers, also for memory, and what was not measured: [docs/performance.md](docs/performance.md#in-short-what-the-readme-says). All switches: [docs/perf-addon.md](docs/perf-addon.md). `/perf ab off now` measures it on your computer.

## Addons

They work in every way to play. With mouse and keyboard, hold Alt and click the small dark button under the game's bar at the top, then "Addons"; with a controller, main menu > Addons.

| | |
|---|---|
| **Perf** | makes the game run faster and smoother, and can show the frames per second |
| **Looks** | for what looks wrong: enemies fall when your blow lands, not before; names and fight numbers never fill the screen. Both off at first. The first was tried in the game and looks better; for the second nobody can say yet, as what it repairs is rare |
| **Status** | a small display with the clock, frames per second, latency, zone and target |
| **Notes** | a small list on the screen for your own notes: `/note` |
| **Follow** | walks behind a friend of your group: `/padfollow` |
| **Sprint** | starts to sprint by itself when you walk on outside of a fight |
| **Reminder** | one quiet line when a long effect ends, an agent is back, a currency is nearly full or the day is nearly over. Off at first |
| **Rumble** | the controller shakes when something happens to you |
| **Watch** | writes memory and slow moments into a file, for finding problems |

![The list of addons, each with a switch, and a card on the right that explains it](docs/pictures/addons-list.webp)

You can write your own, in Lua or as a DLL: [docs/addons.md](docs/addons.md).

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

> **These lines run a script from the internet.** With any project, read such a script before you run it, and do not run it if you do not trust it. Here they are: [install.ps1](install.ps1) for Windows, [get.sh](get.sh) for Linux and the Steam Deck. [How to download it, read it and then run it](docs/install.md#what-the-line-does-and-how-to-read-it-first), or unpack the zip of a release and [install by hand](docs/install.md#by-hand), where you can look at everything first. It comes without any warranty ([licence](LICENSE)).

What this line does, how to read it first, test versions, installing by hand or building it yourself: [docs/install.md](docs/install.md). On Linux and the Steam Deck the line also adds three DirectX files of Microsoft, without which menus stay white; they come from Steam's own package on your disk or from Microsoft. The game's question about old graphics drivers is left out there.

**Update:** the same line again, or "Update now" in our panel in the game's launcher. Your settings are kept.

**Remove,** your settings included. If you played with the controller, type `/padmode game` in the chat before:

| | |
|---|---|
| Windows | `& ([scriptblock]::Create((irm https://raw.githubusercontent.com/unfaiyted/swl-enhanced/main/install.ps1))) -Remove` |
| Linux | `curl -fsSL https://raw.githubusercontent.com/unfaiyted/swl-enhanced/main/get.sh \| bash -s -- remove` |

## Steam Deck

Plays well with the built-in controls in everything we have tested on our Deck, a dungeon among it, and runs at about 50 to 60 frames a second. There is room for more: if you want it steadier or the battery to last longer, lower the graphics in the game's options. The whole story: [docs/steam-deck.md](docs/steam-deck.md).

1. Install the game, start it once and close it. Then hold the power button > **Switch to Desktop** and open **Konsole** (keyboard: Steam button and X).
2. Paste this line. It needs no password, and ends with a list of what was set:
   ```bash
   curl -fsSL https://raw.githubusercontent.com/unfaiyted/swl-enhanced/main/get.sh | bash -s -- pre
   ```
3. Back in the gaming mode: on the game's page the controller symbol > Templates > **Gamepad with Joystick Trackpad**, which works well for us; the one with the trackpad as a mouse does too. Leave Steam Input **on**.

**What we do for it:** Microsoft's three DirectX files (without them menus are white and the game stops for seconds), no question about an "old" driver, shaders made in advance, larger letters and windows, and with "Full client" ticked in the launcher the missing clothes and weapons before you play. If nobody has played on that Deck yet, the graphics are set as well: everything "High", no smoothing of edges, blur or tessellation. If you have played, yours stay, and our settings have a line for it.

| One Deck, 1280x800, "High" | Frames a second |
|---|---|
| Agartha, 2 minutes, at most 7 players near, no fight, 0.1.0-pre.13 | 59 on average, slowest 1%: 27 |
| Kingsmouth, several short runs | 57 to 60 |
| Fights with up to six enemies, 0.1.0-pre.11, on battery | about 50 |

One Deck and short times; nothing was measured in fights since 0.1.0-pre.11.

**About 20 fps everywhere after sleep?** Seen once: the graphics chip was stuck at 200 MHz. Restart the Deck. Not tried yet: raids, a game on a memory card, updating in the gaming mode.

At the size of the Deck's screen:

|  |  |  |
|:---:|:---:|:---:|
| ![The game at 1280x800, with our hotbar for the controller](docs/pictures/deck-hotbars.webp)<br>Playing, with larger letters | ![Our main menu, filling most of the small screen](docs/pictures/deck-menu.webp)<br>Main menu | ![A question: larger letters and windows for this small screen?](docs/pictures/deck-sizes.webp)<br>Asked once, if it is not set already |

## First steps

Start the game and enter the world. After some seconds it asks how you want to play, and whether the game shall run better. Our panel is already in the launcher: version, updates and settings. With a controller you also choose your character and press "Play".

|  |  |  |
|:---:|:---:|:---:|
| ![The game's launcher with our small panel in it](docs/pictures/launcher.webp)<br>Our panel in the launcher | ![The game's list of characters. Small signs of a controller's buttons stand on its buttons, and a line at the bottom says what each does](docs/pictures/characters.webp)<br>The list of characters, with a controller | ![A window with the question How do you want to play, and the answers to choose from](docs/pictures/question-card.webp)<br>Asked once, in the game |

| With mouse and keyboard | |
|---|---|
| Alt, and a click on the small button at the top | addons, settings, moving things, help |
| `/pad`, `/padaddons` | settings, addons |
| `/padsetup` | asks again how you want to play |
| `/perf` | how fast the game runs |

| With a controller | In Steam, turn **Steam Input off** for the game first (Properties > Controller). On a Steam Deck leave it on and choose the layout "Gamepad with Joystick Trackpad". Graphics and larger letters are set there by themselves if nobody has played on it yet ([what else](docs/steam-deck.md#what-a-new-installation-sets-by-itself)) |
|---|---|
| Hold **L2** or **R2** + a shape or the D-pad | the hotbar |
| **R1** + a shape | its pages; two taps of R1 dodge |
| **Options** | main menu |
| **Create + Options** | settings |
| **D-pad** | left / right enemies and people, up / down yourself and your group |
| **Create + D-pad right** | bags |
| **Cross**, **Circle** | use and confirm, back |

The layout closely follows Final Fantasy XIV on the PlayStation 5: if you know that one, your hands know most of this one. The line at the bottom of each window names its buttons. Everything is in [docs/controls.md](docs/controls.md).

**What every button does** is in the game too: after you choose the controller, "Your buttons" opens once. It reads your own settings and your hotbar, for a PlayStation controller, an Xbox controller or a Steam Deck. Hold L2 or R2 and it shows that half of your hotbar; press Cross on a button to change it. Later: main menu > System > Your buttons.

![A large picture of the controller, with a line from each button to what it does](docs/pictures/your-buttons.webp)

## Ways to play

The game asks once, "How do you want to play?". Change it whenever you like: in the settings, or with the command in the chat.

| | Command | |
|---|---|---|
| **The game's own controls** | `/padmode game` | The game's own screen, keys and mouse. New are only the small button at the top and the addons you want. [More](docs/native.md) |
| **Extra hotbars beside the game's bar** | `/padmode extra` | The same, with one to five more hotbars for mounts, pets, items and emotes. On trial |
| **Our hotbars, with mouse and keyboard** | `/padmode hotbar` | In place of the game's bar: your own number, shape, place and keys, also keys of the mouse. Tab chooses the next enemy. On trial. [More](docs/styles.md) |
| **The mouse as in The Secret World** | `/padmode mouse`, with our hotbars | The pointer is always there; left button turns the camera, right button turns you, both run. **On trial, tested only a little so far:** above all clicking people and things in the world, and Tab for people. [More](docs/classic.md) |
| **A controller** | `/padmode controller` | A cross hotbar as in Final Fantasy XIV, and bags, map, quests, abilities and the other windows made for a controller, in the look of the game. [More](docs/controls.md) |

The same place, four times:

|  |  |
|:---:|:---:|
| ![The game's own screen with its bar of abilities at the bottom](docs/pictures/spot-own.webp)<br>The game's own controls | ![The same place, with more hotbars beside the game's own](docs/pictures/spot-extra.webp)<br>Extra hotbars, still empty |
| ![The same place, with our hotbars for mouse and keyboard](docs/pictures/spot-hotbars.webp)<br>Our hotbars, with mouse and keyboard | ![The same place, with a cross hotbar and the signs of a controller's buttons](docs/pictures/spot-controller.webp)<br>A controller |

What is used in the game, what is built and not yet confirmed, and what is missing: [docs/features.md](docs/features.md).

## Our windows

With a controller bags, map, quests, abilities and the rest are windows of ours, in the look of the game, and no pointer is needed. With mouse and keyboard the game keeps its own windows; ours are only the settings, the hotbars and moving things on the screen.

| With a controller | With mouse and keyboard |
|:---:|:---:|
| ![Our main menu with its groups, a line at the bottom names the buttons](docs/pictures/menu.webp)<br>The main menu | ![The settings in a smaller window for the mouse](docs/pictures/settings-mouse.webp)<br>The settings |
| ![Frames around the parts of the screen, one of them chosen](docs/pictures/hud-layout.webp)<br>Moving the parts of the screen | ![The health display is dragged to another place with the mouse, made larger with the wheel, and stands there in play](docs/pictures/move-hand-clip.webp)<br>Moving the parts of the screen |
| ![A window in which abilities, mounts and items are put on the slots of the cross hotbar](docs/pictures/hotbar-assign.webp)<br>What goes on the hotbar | ![The window of our hotbars: the slots, the keys, and below what can go on them](docs/pictures/hotbars-slots.webp)<br>What goes on our hotbars |
| ![Going from the main menu to the bags and the character](docs/pictures/menus-clip.webp)<br>Through the menus | ![A small button at the top opens a list, then the settings, the addons, the switches of one of them and the hotbars](docs/pictures/menus-mouse-clip.webp)<br>Through the menus |

Everything on the screen can be moved and resized, with the controller and with the mouse: `/padhud`. With the mouse one button puts it all back, "Everything back"; with the controller Square puts back the part you have chosen.

More with a controller:

|  |  |
|:---:|:---:|
| ![The bags, with the description of the chosen item below](docs/pictures/bags.webp)<br>Bags | ![The character sheet with what is worn](docs/pictures/character.webp)<br>Character |
| ![Abilities of two weapons, with a description](docs/pictures/abilities.webp)<br>Abilities | ![From the small map to the large one, along the goals of the quests, and back](docs/pictures/map-hand-clip.webp)<br>Small map and large map |
| ![A fight with the cross hotbar](docs/pictures/fight-clip.webp)<br>A fight | ![The large map with the goals of the quests](docs/pictures/map-large.webp)<br>The large map |

More pictures: [docs/gallery.md](docs/gallery.md)

## Help

- Something does not work: [docs/problems.md](docs/problems.md) has the usual causes
- Neither the launcher nor the game can be used: one line for Windows, Linux or the Steam Deck puts one zip for a report on the desktop. It sends nothing ([how](docs/install.md#logs-when-nothing-starts))
- It crashed or looks wrong: "Report a problem" in our panel in the launcher, or `/padreport` and what happened in the chat. It makes one zip on your computer and sends nothing. Look inside, and if you like, add it to an [issue](https://github.com/unfaiyted/swl-enhanced/issues/new/choose); everybody can read it there. Chat, account, characters and memory of the game are left out ([how](docs/report.md))

## More

[What changed](CHANGELOG.md) · [What comes next](docs/roadmap.md) · [What waits for a trial](docs/trials.md) · [All documents](docs/README.md), also for developers

## Licence

MIT, see [LICENSE](LICENSE). It covers this repository's own code. Lua in `third_party/lua` has its own MIT licence, and the game with everything in it belongs to Funcom; this is a fan project and not connected with them.
