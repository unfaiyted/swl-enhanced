# Steam Deck

The mod works on the Deck, with its built-in controls and on the real servers. Tried on **one Deck**, on 2027-01-01. What nobody has tried there says so.

**In short:** install with one line in the desktop mode, leave Steam Input on, choose a **Gamepad** layout. With everything at "High" the game ran near 60 fps in Kingsmouth, less in Agartha and in fights.

## Installing

**Tip: use 5 GHz Wi-Fi for the download, if your router has it.** On our one Deck the connection broke off again and again for 3 to 7 seconds on 2.4 GHz while the download was fast, and not once on 5 GHz. We have not tried other Decks or routers.

1. In the gaming mode: install the game, start it once, let the launcher finish, and close both.
2. Hold the power button > **Switch to Desktop**. Open **Konsole**. For the keyboard on the screen press the Steam button and X.
3. Paste this line and press Enter. It takes the newest test version:

   ```bash
   curl -fsSL https://raw.githubusercontent.com/unfaiyted/swl-enhanced/main/get.sh | bash -s -- pre
   ```

   It needs no password and changes nothing of SteamOS. At the end it lists what was set. If it does not find the game: `... | SWL_DIR="/run/media/.../steamapps/common/Secret World Legends" bash -s -- pre`. If it says that something is missing, tell us; do not unlock the system for it.
4. **Return to Gaming Mode.** On the game's page: the controller symbol > Templates > **Gamepad with Joystick Trackpad**. The one with the trackpad as a mouse works well too. Steam Input stays on.
5. Start the game. In the world, answer "How do you want to play?" with the controller.

**Proton:** we have no advice of our own for the Deck. On our desktop computer we use Proton Experimental; which version the Deck had was not written down.

**Updating:** "Update now" in the launcher, without the desktop mode (not tried yet on a Deck), or the same line again. Your settings are kept.

## What a new installation sets by itself

`get.sh` ends with a list of it. A Deck is known by the name its maker gives it (`Jupiter`, `Galileo` in `/sys/devices/virtual/dmi/id/product_name`). "New" means: no settings of ours yet, and nobody has entered the game here, as the folder of the game's settings has no folder of an account. That the launcher has run does not count. **Whoever has played already keeps everything as it is.**

| | Who does it | |
|---|---|---|
| Graphics | we, on a new one | see below. For others one line in our settings |
| Larger letters and windows | we, on a new one (`SmallScreen=1`) | others are asked once, as before |
| Microsoft's three DirectX files | `get.sh` | |
| The question about graphics drivers | we | it does not come |
| Switches of Perf | we | the recommended ones, the same as on every Linux computer. The Deck has none of its own: nothing measured there speaks for one |
| Clothes, weapons and figures in advance (`FetchExtras`) | we, if "Full client" is ticked | about 1.0 GB to download and 2.7 GB on the disk for a new player (8,551 files), once. That takes about 16 minutes at the 9 files a second we measured on a Deck; Start is held for 5 of them at most, and the rest loads while the launcher is open. The tick is the player's: it makes the download much larger, and a small memory card may not have the room |
| "How do you want to play?" | the player | one press. It could be answered for a Deck beforehand, but somebody may play it with a mouse at a desk |
| Layout of the controller | the player, in Steam | only Steam can choose a "Gamepad" template. Without it the game gets keys and a mouse, and the mod sees no controller. Changing Steam's own files behind its back could damage the player's other layouts |
| Language, licence, account, character | the player | the launcher and the game ask, and it is not ours to answer. The controller works in both |
| Resolution and display mode | the game | it takes the size of the screen by itself (`DisplayResolution` 0,0), on a television too, so we set none |
| Frames a second, 40 or 60 Hz | the player, "..." > Performance | the Deck's own limit is better for battery than one in the game, and no program can set it. The limit in Perf is off |
| Sleep and waking up | not solved | see [Troubles](#troubles) |

## What we do for it, and why

- **Microsoft's three DirectX files.** Proton's own ones cannot make thousands of the game's pictures: menus stay white, and the game stands still for seconds. With Microsoft's files the menus are right, seen on a Deck. That our installer puts them there was not tried on one yet. More: [install.md](install.md#microsofts-directx-files-on-linux).
- **No question about an "old" graphics driver.** The game cannot know the driver there and asked at every start, for a mouse. `SkipDriverQuestion=0` in `swlpad.ini` brings the question back.
- **Shaders made in advance.** A shader the game makes while you play took 11 to 142 ms, a ready one 0.5 ms (measured on a desktop computer, not on a Deck).
- **Missing clothes, weapons and figures are fetched before you play.** Otherwise the game stops when somebody near you wears one: on a Deck we recorded eight such stops of 123 to 938 ms. One more, of half a second, came after everything in the lists of models had been fetched: a scar on a face, which stands in no such list. Make-up, scars and beards are fetched as well since then. From the version after 0.1.0-pre.12; tried in the real launcher on a Deck, where 3,210 files (588 MB) came in ten minutes and none failed, but not yet with the scars and the bosses in it.
- **Our interface works in smaller steps.** On the Deck it took 126 ms of each second with 0.1.0-pre.11, and was the most frequent cause of a long frame. Since then it does less at a time; not measured on a Deck again yet ([performance.md](performance.md#our-interface-on-a-steam-deck-2027-01-01)).
- **Larger letters and windows,** as the screen has only 7 inches ([which](#sizes-for-a-small-screen)).

## Findings

All from one Deck on 2027-01-01, as frames a second. They show what is possible, they are no promise: other places, more people and a low battery change them.

| Where | fps | State | From |
|---|---|---|---|
| Kingsmouth | 57 to 60 | everything "High" as below, our recommended switches, several runs | our own log |
| Agartha | 54 | the same | our own log |
| Agartha, 1:56 minutes, at most 7 players near, no fight | 59 on average, 27 in the slowest hundredth | the same, with our recommended switches, plugged in, on 2027-01-01 at 22:05 with what became 0.1.0-pre.13. One long stop of 0.5 s, for a file that was still missing. Proton 11.0-100, SteamOS 3.8.28 | our own recording |
| City of the Sun God | 53 on average | 0.1.0-pre.11, on battery | `/perf record`, 107 seconds |
| there, in fights with up to six enemies | 50 | the same | the same |

In those 107 seconds there were 126 stops, nearly all of 25 to 50 ms, the longest 81 ms. Not measured: dungeons, raids, full groups, and the same place without the mod.

## Graphics

"High" of the game's own options, chosen by playing on a Deck ([what it gave](#findings)). 1280x800, and: view distance, world, textures, vegetation, lighting, effects, filtering and advanced graphics all at 3; ambient occlusion 2 (low); no smoothing of edges, motion blur or tessellation. DirectX 11 is the game's default and is not touched: DirectX 9 would be another program.

- **How:** our interface sets the game's own values, as its options window does (`ui/SwlPadGraphics.as`). The client then saves them itself. We do not write into its file (`Prefs/Prefs_3.xml` in the prefix): the launcher and the client both write it, there is a second, binary copy beside it, it may not exist before the first start, and it holds more than graphics.
- **On a new installation:** `DeckGraphics=2` in `swlpad.ini`, written by `install.sh`. Four seconds after you are in the world for the first time, and not in a fight, they are set once. If a single one of them is no longer as the game comes (all sliders at 1), somebody has chosen, and nothing is changed.
- **For everybody else on a Deck:** the line "Graphics as recommended for the Steam Deck" in the settings, for the controller (General) and with the game's own controls (`/pad`). It asks first. The same line puts back what was there (`DeckGraphicsWas`, a digit for each); what you have changed in the game's options since then stays. On another computer there is no such line.
- **Not tried in the game yet:** that the client takes these values from us as it does from its options window. Until the first time in the world, the login screen and the list of characters have the game's low settings.

## Steam Input: on, for the built-in controls

For a DualSense on a computer we say "turn Steam Input off", because the mod reads that controller itself. **For the Deck's own controls it is the other way round:** they reach a game as an Xbox-style controller through Steam Input, and the mod reads that.

- Leave Steam Input **on**, and choose a **Gamepad** layout for the game: Controller settings > the current layout > Templates > "Gamepad with Joystick Trackpad", or the one with the trackpad as a mouse; both are in use and work well. Steam may otherwise choose keyboard and mouse for this game, as it does not name controller support itself. Then the mod sees no controller at all.
- The back buttons do nothing in the mod by themselves. In Steam's layout they can stand for another button.
- **A DualSense connected to the Deck** is the other case: by USB, with Steam Input off for that controller, the mod reads it directly.
- **Buttons in our pictures** should fit by themselves (A, B, X, Y); not seen yet. To choose: Controller > Buttons > "Pictures of the buttons", or `ButtonPictures=2` (Xbox) in `swlpad.ini`.
- Not known: whether Steam's controller is there while the game's launcher is in front, and whether Steam moves the mouse with it at the same time. Then one press could count twice there.

## Troubles

**About 20 fps everywhere, after sleep.** Seen once: after a sleep that had failed, the graphics chip stood at 200 MHz. It recovered later by itself. To see it: "..." > Performance, and turn the performance overlay up until it shows the clock of the GPU; 200 MHz in the middle of the game is this fault. **Restarting the Deck is the sure way out.** It is not a fault of the game's settings, so leave those. Whether the controls are still there after a normal sleep was not tried yet.

**The first start takes longer,** and so do the first minutes in a new place: files are fetched and shaders are made.

**The controls do nothing.** The layout is probably keyboard and mouse: choose a "Gamepad" template and start the game again. `swlpad.log` in the game's folder says "controller 0 connected" when the mod sees Steam's controller. In the launcher the touch screen always works.

**Menus are white.** Microsoft's files are missing. The line for installing with `directx` instead of `pre` fetches them alone.

**Something else.** In the desktop mode, right after it went wrong:

```bash
curl -fsSL https://raw.githubusercontent.com/unfaiyted/swl-enhanced/main/get.sh | bash -s -- logs
```

It puts one zip on the desktop and sends nothing ([what to do with it](install.md#logs-when-nothing-starts)). The logs themselves are in the game's folder: `swlpad.log`, and those of earlier starts in `swlpad/logs`.

**Taking everything out again,** your settings of the mod too:

```bash
curl -fsSL https://raw.githubusercontent.com/unfaiyted/swl-enhanced/main/get.sh | bash -s -- remove
```

What you have set in the game itself stays, and so do the graphics. If you want those back, use the line in our settings before.

## Sizes for a small screen

On a screen of up to 1280 x 800 points (the Deck's, but also others) we ask once, except on a new installation on a Deck, where the answer is yes already: "This is a small screen. Larger letters and windows?", with a line of our menus as it is and as it would be, in their true sizes. It comes some seconds after entering the world, out of a fight, with no window open; also for somebody who has updated, and not beside "How do you want to play?". Nothing is chosen beforehand. Closed without an answer, it comes again at the next start of the game.

With them the quest list steps aside while you talk to somebody (`HUD.TalkClear`), because there it would lie over the text of the missions. In the settings, Quest list, you can switch that on or off for any screen.

The switch "Sizes for a small screen" in the settings (Sizes and addons; with mouse and keyboard on the first page) does the same at any time and takes it back.

| Setting | Usual | Small screen |
|---|---|---|
| `HUD.MenuSize`, `HUD.TextSize` | 100, 100 | 125, 115 |
| `HUD.Size` | 100 | 105 (more does not fit beside each other) |
| `Chat.Text`, `Quests.Max` | 14, 8 | 17, 5 |
| `Quests.Scale`, `Party.Scale`, `Health.Scale`, `Target.Scale` | 100 | 110 |
| `Map.Width`, `Map.Height`, `Map.Scale` | 420, 340, 100 | 440, 320, 120 |
| `Chat.X`, `Chat.Y`, `Chat.Height` | 40, -60, 230 | 12, -20, 300: in the corner, higher instead of wide. Above the cast bars it would be wider, but lie on the list of a full group |
| `Loot.X` | 40 | 330: beside the group, not under it |
| `Health.X`, `Target.X` | -155, 155 | -163, 163: both are wider, at the usual places they lay on each other by some points |
| `Health.Y`, `Target.Y`, `Dodge.Y`, `Cast.Y`, `CastTarget.Y` | -250, -250, -218, -340, -340 | -216, -216, -181, -312, -312: the game's displays of the weapons are smaller here (0.80 instead of 0.94), so ours come down to them |
| `Bar.Y` | -84 | -64: below those displays |
| `HUD.TopMenu`, and with mouse and keyboard `Style1.TopMenu` | 1, always | 0, only in menus: the game's menu line at the top hides while you play ([hud.md](hud.md#the-top-menu-and-the-compass)) |

Where the target or its cast bar reaches beside the quest list, the lines of the list are shorter from there on, as they are beside the hotbar (`SwlPadTrack.side`, on any screen). Scene `edges`: with a full group, all effects and both casts nothing of ours lies on anything else.

With mouse and keyboard only the first two and `Style1.TopMenu` count.

- **Nothing of it is written** (`SwlPadSizes`). `Settings.SmallScreen` (missing: not asked, 0, 1) is the only answer in the file. While it is on and the screen is small, what stands at its usual value counts as the one on the right. What the player has set stays. So "off" gives back exactly what was there, and on a television, or any larger screen, everything has its usual size.
- Somebody may want the usual value on the small screen, too. In the file that looks like "not set", so `Settings.SmallOwn` keeps a bit for it (the order is that of `SwlPadSizes.KEYS`).
- "How do you want to play?" itself is as large as the small screen allows, up to 1.44 times.
- None of this was seen on a Deck: the sizes are reckoned for its 7 inches, and looked at in pictures of 1280 x 800.

## Still to be tried on a Deck

- A new installation from start to end: does the list at the end fit, do the graphics say after some seconds in the world that they are set, does the game's options window show "High", and is it still so after a new start? For somebody who had played before: the line in our settings, once there and back
- The game on a memory card (the script asks Steam's list of libraries, then looks under `/run/media`), and Steam as a Flatpak
- The launcher's panel with the built-in controls: does one press do one thing?
- Updating in the gaming mode, and "Update automatically"
- Sleep for a minute and for a night: controls, frame rate, connection
- Our sizes, read at arm's length
- Fights with the version after 0.1.0-pre.12: `/perf record`, and `/perf record stop` at the end

Tell us for each: works, does not work, or odd, with a photo if something looks wrong, and the zip of `logs`.
