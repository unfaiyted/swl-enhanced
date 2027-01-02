# Steam Deck

**First trial on 2027-01-01:** the line for installing worked as it stands, and with the right layout in Steam the built-in controls work as an Xbox-style controller. Later that day it was played on the real servers with 0.1.0-pre.11, on battery: **53 fps on average in the City of the Sun God, 50 in fights,** with 126 stops in 107 seconds, nearly all of 25 to 50 ms, the longest 81 ms. That is one recording in one zone; **sleep is still to be tried.** What was not tried is marked below; it comes from reading our own scripts and from what is generally known about the Deck.

**In short:** install with the line below, leave Steam Input on, and choose a **Gamepad** layout for the game. Without that layout the controls do nothing in the mod.

## What should work, and what is not known

| | |
|---|---|
| Installing | `get.sh` needs `bash`, `curl`, `python3` and `sha256sum`. It writes only into the game's folder and a temporary one, needs no `sudo` and changes nothing of SteamOS, so the read-only system is no obstacle. **Worked** |
| Game on a memory card | The script asks Steam's own list of libraries, and then looks at everything mounted under `/run/media`. Tried with neither |
| Steam as a Flatpak, on other systems | Its two usual folders are looked at. Not tried |
| Updating | The button in the launcher and "Update automatically" need no terminal, so they should work in the gaming mode. Not tried. The line to paste, shown if an update fails, needs the desktop mode |
| The built-in controls | **Work with a "Gamepad" layout**, see below. Played with in the world, too |
| Buttons in our pictures | By themselves they fit the controller, so A, B, X and Y are expected on the Deck; not seen yet. To choose: Controller > Buttons > "Pictures of the buttons", or `ButtonPictures=2` (Xbox) in `swlpad.ini`. PlayStation shapes there mean that the mod does not see the Deck as an Xbox-style controller |
| The question about old graphics drivers | The game asks it there at every start, and it needs a mouse. With the mod it does not come (`SkipDriverQuestion=0` in `swlpad.ini` brings it back). Not seen on a Deck yet |
| White menus | Proton's own DirectX files cannot load thousands of the game's pictures, so menus stay white and the game stands still for seconds. Since 0.1.0-pre.12 the install line puts Microsoft's three files into the game's folder ([install.md](install.md#microsofts-directx-files-on-linux)). With these files there the menus are right, **seen on a Deck**; that our installer puts them there was not tried on one yet. `protontricks` is not needed, and what it does is lost when Proton changes its version |
| Speed | The switches in Perf were measured on a desktop computer only |

## What a new installation sets by itself

`get.sh` ends with a list of it. A Deck is known by the name its maker gives it (`Jupiter`, `Galileo` in `/sys/devices/virtual/dmi/id/product_name`). "New" means: no settings of ours yet, and nobody has entered the game here, as the folder of the game's settings has no folder of an account. That the launcher has run does not count. **Whoever has played already keeps everything as it is.**

| | Who does it | |
|---|---|---|
| Graphics | we, on a new one | see below. For others one line in our settings |
| Larger letters and windows | we, on a new one (`SmallScreen=1`) | others are asked once, as before |
| Microsoft's three DirectX files | `get.sh` | |
| The question about graphics drivers | we | it does not come |
| Switches of Perf | we | the recommended ones for Linux. The Deck has none of its own yet: nothing measured there speaks for one |
| Clothes, weapons and figures in advance (`FetchExtras`) | we, if "Full client" is ticked | the tick is the player's: it makes the download much larger, and a small memory card may not have the room |
| "How do you want to play?" | the player | one press. It could be answered for a Deck beforehand, but somebody may play it with a mouse at a desk |
| Layout of the controller | the player, in Steam | only Steam can choose a "Gamepad" template. Without it the game gets keys and a mouse, and the mod sees no controller. Changing Steam's own files behind its back could damage the player's other layouts |
| Language, licence, account, character | the player | the launcher and the game ask, and it is not ours to answer. The controller works in both |
| Resolution and display mode | the game | it takes the size of the screen by itself (`DisplayResolution` 0,0), on a television too, so we set none |
| Frames a second, 40 or 60 Hz | the player, "..." > Performance | the Deck's own limit is better for battery than one in the game, and no program can set it. The limit in Perf is off |
| Sleep and waking up | not known | to be tried, see the steps |

## Graphics

"High" of the game's own options, chosen by playing on a Deck, near 60 fps with our recommended switches: view distance, world, textures, vegetation, lighting, effects, filtering and advanced graphics all at 3; ambient occlusion 2 (low); no smoothing of edges, motion blur or tessellation. DirectX 11 is the game's default and is not touched: DirectX 9 would be another program.

- **How:** our interface sets the game's own values, as its options window does (`ui/SwlPadGraphics.as`). The client then saves them itself. We do not write into its file (`Prefs/Prefs_3.xml` in the prefix): the launcher and the client both write it, there is a second, binary copy beside it, it may not exist before the first start, and it holds more than graphics.
- **On a new installation:** `DeckGraphics=2` in `swlpad.ini`, written by `install.sh`. Four seconds after you are in the world for the first time, and not in a fight, they are set once. If a single one of them is no longer as the game comes (all sliders at 1), somebody has chosen, and nothing is changed.
- **For everybody else on a Deck:** the line "Graphics as recommended for the Steam Deck" in the settings, for the controller (General) and with the game's own controls (`/pad`). It asks first. The same line puts back what was there (`DeckGraphicsWas`, a digit for each); what you have changed in the game's options since then stays. On another computer there is no such line.
- **Not tried in the game yet:** that the client takes these values from us as it does from its options window. Until the first time in the world, the login screen and the list of characters have the game's low settings.

## Steam Input: on, for the built-in controls

For a DualSense on a computer we say "turn Steam Input off", because the mod reads that controller itself. **For the Deck's own controls it is the other way round:** they reach a game as an Xbox-style controller through Steam Input, and the mod reads that.

- Leave Steam Input **on**, and choose a **Gamepad** layout for the game: Controller settings > the current layout > Templates > one whose name begins with "Gamepad". Steam may otherwise choose keyboard and mouse for this game, as it does not name controller support itself. Then the mod sees no controller at all.
- The back buttons do nothing in the mod by themselves. In Steam's layout they can stand for another button.
- **A DualSense connected to the Deck** is the other case: by USB, with Steam Input off for that controller, the mod reads it directly.
- Not known: whether Steam's controller is there while the game's launcher is in front, and whether Steam moves the mouse with it at the same time. Then one press could count twice there.

## The steps

1. In the gaming mode: install the game, start it once, let the launcher finish, and close both. Note whether the game itself runs at all; if not, stop here, the mod cannot help with that.
2. Hold the power button > **Switch to Desktop**. Open **Konsole**. For the keyboard on the screen press the Steam button and X.
3. Paste this line and press Enter. It takes the newest test version:

   ```bash
   curl -fsSL https://raw.githubusercontent.com/unfaiyted/swl-enhanced/main/get.sh | bash -s -- pre
   ```

   It should end with "Done". If it does not find the game, put the folder into the line: `... | SWL_DIR="/run/media/.../steamapps/common/Secret World Legends" bash -s -- pre`. If it says that something is missing, stop and note what. Do not unlock the system for it.
4. **Return to Gaming Mode.** On the game's page: the controller symbol > choose a "Gamepad" layout from the templates. Steam Input stays on.
5. **Start the game and look at the launcher.** Is our panel there, with "Play with: ..."? Does it show a controller, or "No controller found"? Try the D-pad and A. Does one press do one thing? If the controls do nothing, use the touch screen.
6. **Enter the world** and answer "How do you want to play?" with the controller. Then try: walking, the camera, the hotbar with L2 and R2, the main menu, a fight. Can the text be read at 1280x800? On a new installation the letters are large already, otherwise a question comes some seconds later: say yes. Look at the settings, the bags, the chat and the small map.
7. **Graphics:** on a new installation a short message says after some seconds that they are set for the Deck. Look into the game's options: is everything at "High"? Does it stay so after a new start? If you had played before: the line in our settings, once there and back.
8. **Speed:** stand still in Agartha for a minute and read the frame rate from the Deck's own display (the "..." button > Performance). Type `/perf` in the chat if a keyboard is there.
9. **Sleep:** press the power button, wait a minute, wake it up. Are the controls still there?
10. **Update**, when the next version is out: "Update now" in the panel, in the gaming mode. Later "Update automatically".

**Taking it out again**, in the desktop mode:

```bash
curl -fsSL https://raw.githubusercontent.com/unfaiyted/swl-enhanced/main/get.sh | bash -s -- remove
```

## If the controls do nothing

Look into `swlpad.log` in the game's folder. "controller 0 connected" means that the mod sees Steam's controller. If that line is missing, the layout is probably keyboard and mouse: choose a "Gamepad" template and start the game again. If it is still missing, turn Steam Input off once and note whether that changes anything; we expect that it does not help.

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
| `HUD.TopMenu`, and with mouse and keyboard `Style1.TopMenu` | 1, always | 0, only in menus: the game's menu line at the top hides while you play ([hud.md](hud.md#the-top-menu-and-the-compass)) |

With mouse and keyboard only the first two and `Style1.TopMenu` count.

- **Nothing of it is written** (`SwlPadSizes`). `Settings.SmallScreen` (missing: not asked, 0, 1) is the only answer in the file. While it is on and the screen is small, what stands at its usual value counts as the one on the right. What the player has set stays. So "off" gives back exactly what was there, and on a television, or any larger screen, everything has its usual size.
- Somebody may want the usual value on the small screen, too. In the file that looks like "not set", so `Settings.SmallOwn` keeps a bit for it (the order is that of `SwlPadSizes.KEYS`).
- "How do you want to play?" itself is as large as the small screen allows, up to 1.44 times.
- None of this was seen on a Deck: the sizes are reckoned for its 7 inches, and looked at in pictures of 1280 x 800.

## What we need to know afterwards

- Where the game was installed (inside or memory card), and what the script said at the end
- The zip that `logs` makes, see [install.md](install.md#logs-when-nothing-starts): in the desktop mode, in Konsole
- For steps 5 to 10: works, does not work, or odd, with a photo if something looks wrong
