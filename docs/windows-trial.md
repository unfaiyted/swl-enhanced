# First trial on Windows

For the first person who runs the mod in the game on a real Windows, with mouse and keyboard and without a controller. About half an hour. Nobody has done this before: something may not work. If the game does not start any more, step 7 puts everything back.

## Before

- Windows 10 or 11, the game installed, started once, and **DirectX 11** chosen in the options of its launcher (the usual setting).
- **Smart App Control** must be off already. Look under Windows Security > App & browser control > Smart App Control settings. If it is on, stop here: it blocks our files, and we do not ask anybody to switch protection off. The installer looks, too.
- Note the frame rate without the mod: in the game stand still in Agartha, wait a minute, and read it from Steam's own counter (Steam > Settings > In Game). Write down the number and where you stood.

## The trial

1. Close the game and its launcher. Start > type "PowerShell" > Enter (not as administrator).
2. **Install:** paste this line and press Enter. It takes the newest test version.

   ```powershell
   & ([scriptblock]::Create((irm https://raw.githubusercontent.com/unfaiyted/swl-enhanced/main/install.ps1))) -Pre
   ```

   It asks nothing unless it cannot find the game, and ends with "Version ... is installed". What it does, and how to read it first, is in [install.md](install.md#what-the-line-does-and-how-to-read-it-first). If Windows or a virus scanner reports something, stop: see [below](#if-windows-warns).
3. **Start the game.** The launcher has a panel of ours where the advertisement was, with "Play with: the game's own controls"; leave it like that. Enter the world with a character. After some seconds, out of a fight, a window asks **"How do you want to play?"**
   - Choose **the game's own controls**, leave "make the game run better" on yes, and click Done. If it does not come within a minute, type `/padsetup` in the chat and note that.
   - Then the game must look and play as before: same bars, same keys, same mouse, no cross hotbar. New is only a **small dark button under the game's bar at the top**.
   - Three keys are new in the game's list: `/` opens the chat, F6 and F7 choose enemies.
4. **Five things to try**
   1. Hold Alt and click the small button: a list opens with Addons, Settings, How do you want to play? and Help. Open Addons, then Perf, read what stands at the right, look at its groups, click a switch on and off, close with the mouse. Drag the button somewhere else. `/pad` in the chat (Enter, `/pad`, Enter) opens the settings as well.
   2. Type `/perf`: a few lines in the chat, among them the frame rate and which switches are on.
   3. Go back to the place from before, stand still for a minute, and write down the frame rate again.
   4. Play for 15 minutes: a fight, a teleport, a change of zone, a shop, the bags. Look for flicker, missing things, wrong colours, stutter.
   5. Leave the game the usual way, start it again, and look whether your settings and the button's new place are still there. It must not ask again how you want to play.
5. **Report,** also if all went well: the same line with `-Report` instead of `-Pre`. It writes `swlpad-report.txt` into the folder the window is in (usually the one with your name) and shows it. Read it, then send it back.
6. **Update,** when you are told that there is something new: `irm https://raw.githubusercontent.com/unfaiyted/swl-enhanced/main/install.ps1 | iex`. It remembers that you take test versions. The launcher's panel says it as well, within a day; "Update now" there does it without the line. If the login does not work after the launcher has opened again, close it, start the game from Steam, and tell us.
7. **Remove:** close the game, the line from step 2 with `-Remove` instead of `-Pre`, start the game once more: all as before.

## If Windows warns

Our files are new, few people have them, and they are not signed. So a warning is possible, and it does not have to mean that something is wrong. **Stopping is all right**: nothing of ours needs a protection to be switched off, and please do not switch one off.

- **PowerShell**, in red, after the line: "This script contains malicious content and has been blocked by your antivirus software". Nothing was installed.
- **Windows Security**, at the lower right: "Threats found", with a name and one of our files, often `faultrep.dll`. The installer notices when a file is taken away while it works and puts back what was there. If it happens later, take the mod out with step 7.
- **SmartScreen**, a blue window: "Windows protected your PC". The line should not bring it up. A double click in a downloaded zip can, because Windows marks what a browser has downloaded, and the installer leaves that mark on the files. Take the one line then.
- **"Update now"** in the launcher can be stopped by the scanner as well. Nothing has changed then, and the line to paste is shown.
- **Smart App Control**: "blocked an app that may be unsafe", or the game does not start. The mod cannot be used there.

Note the words, or make a picture, and send them.

## What to send back

- `swlpad-report.txt`
- the two frame rates and the place
- for each of the five things: worked, or what happened instead
- every message of Windows or a virus scanner, word by word or as a picture

The report holds our own log (only kinds of lines we know), Windows version, processor, graphics card and driver, name of the virus scanner, our settings, and crashes of the game that Windows noted. It leaves out names of people and computers, addresses, chat, and everything the game itself writes.

## What only a real computer can tell

| | Why the test on GitHub cannot |
|---|---|
| Does the game itself start with our DLL and find its places in it? | There is no game there, only a stand-in |
| Is it faster, and by how much? | Everything was measured under Linux with DXVK. Windows uses Microsoft's Direct3D, where drawing costs something else |
| Do AMD, Intel and NVIDIA drivers draw the same with our switches? | There is no graphics card there |
| Do overlays (Steam, NVIDIA, Discord) get along with us? They change the same functions | None runs there |
| What do Defender, SmartScreen and other scanners say about the line, and about files few people have? | The computers there are set up differently |
| A game under `Program Files`, or Funcom's own installation | Only copied in part |

## Which switches of Perf a stranger gets

The defaults of `addons/perf/options.ini`, except `consts`: its reason is the way DXVK hands out memory, and it has never been measured with Microsoft's Direct3D, so on real Windows it is off (`[Windows]` in that file), and `jobstacks`, as drivers there may need more stack. "Use the recommended settings" leaves both off there. All the others are what the author plays with under Linux. What needs Wine or Linux (`gather`, `stacks`) says so and does nothing. If the picture is wrong, switch Perf off on the `/pad` page and see whether it is right again; that alone is a good answer.
