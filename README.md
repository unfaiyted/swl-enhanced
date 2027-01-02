# SWL Enhanced

An unofficial mod for **Secret World Legends**. It makes the game run faster and smoother, adds small helpers you can switch on and off, and lets you choose how you play: with mouse and keyboard as you know it, with hotbars of your own, or with a controller.

- **Faster and smoother:** 46% more frames per second where we measured it, fewer hitches, more free memory. The graphics are not turned down. [Numbers](#faster-and-smoother)
- **Addons:** each one a switch in the game, with a card that explains it. [Which there are](#addons)
- **Your way to play:** you can have the speed and the addons and leave everything else as the game has it. [The ways](#ways-to-play)

No file of the game is changed. In a fight every action is one press by you: nothing plays for you.

> **Before you start**
> - Tested on one computer: **Linux, Steam with Proton Experimental, a DualSense by cable or Bluetooth**, the game in English. A first try on a real Windows PC worked at once (2026-12-30); there is little experience there yet, and no measurement.
> - It loads a DLL of its own into an online game. We know of no problem with that, but nobody at Funcom has approved it either. Use it at your own risk.
> - Not made or supported by Funcom.

## Faster and smoother

The addon **Perf** leaves out work the game does twice or for nothing, repairs a few of its mistakes, and spreads out what used to happen all in one frame. It works in every way to play.

In Agartha, a place full of people, where it helps most:

| Everything on against everything off | Off | On | |
|---|---|---|---|
| Frames per second | 92.6 | **135.2** | **+46%** |
| Slowest 1% of frames (as frames per second) | 46.5 | **63.7** | +38% |
| Work of the thread that holds the game back | | | -31% |
| Draw calls a frame | about 3,400 | about 1,500 | less than half |

Running through a zone of the open world, one round each:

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

> Measured on **one computer** (Ryzen AI 9 HX 370, RTX 5070 Ti Laptop, Linux, Proton Experimental) on 2026-12-29: the first table standing still, in 8 pairs of 20 seconds; the second in one round each, so it is less certain. Other places and computers will differ, and nothing has been measured on Windows. If the graphics card is your limit, expect less. Some 20 switches came later, against hitches and for memory; most of them are not measured one by one yet, and their cards say so.

**One price you should know:** with the switch "Skip the wait for what is hidden" (`latent`) somebody who comes into view is missing for one frame, and somebody who goes behind a wall can be targeted a little longer. It gave 3.5% more frames. If you do not want that, switch it off.

All this is on when you say yes to Perf at the first start. `/perf ab off now` measures it on your computer. What was measured and what was not: [docs/performance.md](docs/performance.md#in-short-what-the-readme-says). All switches: [docs/perf-addon.md](docs/perf-addon.md).

## Addons

They work in every way to play. With mouse and keyboard, hold Alt and click the small dark button under the game's bar at the top, then "Addons"; with a controller, main menu > Addons.

| | |
|---|---|
| **Perf** | makes the game run faster and smoother, and can show the frames per second |
| **Looks** | for what looks wrong: enemies fall when your blow lands, not before; names and fight numbers never fill the screen. Both off at first. The first was tried in the game and looks better; for the second nobody can say yet, as what it repairs is rare |
| **Status** | a small display with the clock, frames per second, latency, zone and target |
| **Notes** | a small list on the screen for your own notes: `/note` |
| **Follow** | walks behind a friend of your group: `/padfollow`. Not yet confirmed in the game |
| **Sprint** | starts to sprint by itself when you walk on outside of a fight |
| **Reminder** | one quiet line when a long effect ends, an agent is back, a currency is nearly full or the day is nearly over. Off at first |
| **Rumble** | the controller shakes when something happens to you |
| **Watch** | writes memory and slow moments into a file, for finding problems |

You can write your own, in Lua or as a DLL: [docs/addons.md](docs/addons.md).

## Ways to play

The game asks once, "How do you want to play?". Change it whenever you like: in the settings, or with the command in the chat.

| | Command | |
|---|---|---|
| **The game's own controls** | `/padmode game` | The game's own screen, keys and mouse. New are only the small button at the top and the addons you want. [More](docs/native.md) |
| **Extra hotbars beside the game's bar** | `/padmode extra` | The same, with one to five more hotbars for mounts, pets, items and emotes. On trial |
| **Our hotbars, with mouse and keyboard** | `/padmode hotbar` | In place of the game's bar: your own number, shape, place and keys, also keys of the mouse. Tab chooses the next enemy. On trial. [More](docs/styles.md) |
| **The mouse as in The Secret World** | `/padmode mouse`, with our hotbars | The pointer is always there; left button turns the camera, right button turns you, both run. **A trial, and not finished:** clicking people and things in the world does not work yet, and Tab finds only enemies. [More](docs/classic.md) |
| **A controller** | `/padmode controller` | A cross hotbar as in Final Fantasy XIV, and bags, map, quests, abilities and the other windows made for a controller, in the look of the game. [More](docs/controls.md) |

With mouse and keyboard you can also move and resize everything on the screen: `/padhud`. What is used in the game, what is built and not yet confirmed, and what is missing: [docs/features.md](docs/features.md).

## Pictures

Taken in the running game, names replaced. Below each stands the way to play it shows; the windows for the controller are only there if you choose it.

<!-- written by tools/shoot, from the pictures that are there -->
<!-- shoot:mouse -->
<!-- /shoot -->

**With a controller**

![The bags, with the cross hotbar below](docs/pictures/bags.webp)

| | |
|:---:|:---:|
| ![Character sheet](docs/pictures/character.webp)<br>Character sheet<br><sub>With a controller</sub> | ![Abilities](docs/pictures/abilities.webp)<br>Abilities<br><sub>With a controller</sub> |
| ![Main menu](docs/pictures/menu.webp)<br>Main menu<br><sub>With a controller</sub> | ![Small map while playing](docs/pictures/map.webp)<br>Map while you play<br><sub>With a controller</sub> |
| ![Moving through the main menu](docs/pictures/menu-clip.webp)<br>Moving through the menu<br><sub>With a controller</sub> | ![Markers and filters on the map](docs/pictures/map-clip.webp)<br>Markers and filters on the map<br><sub>With a controller</sub> |

<!-- shoot:play -->
<!-- /shoot -->
<!-- shoot:windows -->
<!-- /shoot -->
<!-- shoot:settings -->
<!-- /shoot -->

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

What this line does, how to read it first, test versions, installing by hand or building it yourself: [docs/install.md](docs/install.md). On Linux and the Steam Deck the line also adds three DirectX files of Microsoft, without which menus stay white; they come from Steam's own package on your disk or from Microsoft. The game's question about old graphics drivers is left out there. On a Steam Deck installing and the controls work with a "Gamepad" layout in Steam; playing there is still to be tried: [docs/steam-deck.md](docs/steam-deck.md).

**Update:** the same line again, or "Update now" in our panel in the game's launcher. Your settings are kept.

**Remove,** your settings included. If you played with the controller, type `/padmode game` in the chat before:

| | |
|---|---|
| Windows | `& ([scriptblock]::Create((irm https://raw.githubusercontent.com/unfaiyted/swl-enhanced/main/install.ps1))) -Remove` |
| Linux | `curl -fsSL https://raw.githubusercontent.com/unfaiyted/swl-enhanced/main/get.sh \| bash -s -- remove` |

## First steps

Start the game and enter the world. After some seconds it asks how you want to play, and whether the game shall run better.

| With mouse and keyboard | |
|---|---|
| Alt, and a click on the small button at the top | addons, settings, moving things, help |
| `/pad`, `/padaddons` | settings, addons |
| `/padsetup` | asks again how you want to play |
| `/perf` | how fast the game runs |

| With a controller | In Steam, turn **Steam Input off** for the game first (Properties > Controller). On a Steam Deck leave it on and choose a "Gamepad" layout. Graphics and larger letters are set there by themselves if nobody has played on it yet ([what else](docs/steam-deck.md#what-a-new-installation-sets-by-itself)) |
|---|---|
| Hold **L2** or **R2** + a shape or the D-pad | the hotbar |
| **R1** + a shape | its pages; two taps of R1 dodge |
| **Options** | main menu |
| **Create + Options** | settings |
| **D-pad** | left / right enemies and people, up / down yourself and your group |
| **Create + D-pad right** | bags |
| **Cross**, **Circle** | use and confirm, back |

The line at the bottom of each window names its buttons. Everything is in [docs/controls.md](docs/controls.md).

## Help

- Something does not work: [docs/problems.md](docs/problems.md) has the usual causes
- Neither the launcher nor the game can be used: one line for Windows, Linux or the Steam Deck puts one zip for a report on the desktop. It sends nothing ([how](docs/install.md#logs-when-nothing-starts))
- It crashed or looks wrong: "Report a problem" in our panel in the launcher, or `/padreport` and what happened in the chat. It makes one zip on your computer and sends nothing. Look inside, and if you like, add it to an [issue](https://github.com/unfaiyted/swl-enhanced/issues/new/choose); everybody can read it there. Chat, account, characters and memory of the game are left out ([how](docs/report.md))

## More

[What changed](CHANGELOG.md) · [What comes next](docs/roadmap.md) · [What waits for a trial](docs/trials.md) · [All documents](docs/README.md), also for developers

## Licence

MIT, see [LICENSE](LICENSE). It covers this repository's own code. Lua in `third_party/lua` has its own MIT licence, and the game with everything in it belongs to Funcom; this is a fan project and not connected with them.
