# Changelog

## Not released

**Repaired**

- **Back from making a character to the list, the controller works there as before.** The line with the buttons and the signs on the game's buttons were missing, and the first Cross only moved the pointer onto "Play now".

## 0.1.0-pre.14, 2027-01-02

**New**

- **"Your buttons": a large picture of your controller, with what every button does.** It reads your own settings and your hotbar, so a button you have changed says what it really does now. L1 / R1 go through: in play, while you hold L2, R2, Create, Options or the touchpad, in our menus, and with a pointer. Or just hold L2 or R2 and their side is there. Press any other button and a sentence says what it does; Cross changes it, and you are back at the same place. Below are the ways to the hotbar, the camera, the sticks, the targets and rumble. It looks like a PlayStation controller, an Xbox controller or a Steam Deck, whichever you use, or as you choose. Main menu > System, the settings of the controller, or `/pad buttons`. It opens once by itself after you choose the controller.
- **After you choose the controller, you are asked whether it should rumble:** yes, no, or try it first. Who has played before sees the question only after `/padsetup`.

**Repaired**

- **"Preparing shaders ... You can play meanwhile" no longer lies on the game's titles.** On the list of characters and while you make one, both could not be read. The line is slimmer now and at the very top of the screen, above the titles.
- **The window that waits on the list of characters shows all of its text.** "Preparing shaders" left out its last line with the letters of the game. It is now as high as what it has to say, also while clothes and weapons are fetched.
- **The settings no longer cover the cast bar while you set its size.** On a screen like the Steam Deck's there is no room for both, so the window gets a little smaller, only as far as it must and only while that setting is chosen. Its title never goes behind the game's menu line at the top.
- **"Size of everything" no longer pushes things onto each other.** From 75 to 150 % the game's displays of your two weapons now get the same size as the hotbar, so they keep clear of hotbar, dodge, health and target with every weapon. On small screens our usual places are lower, and chat and loot make room for a full group. What you have moved yourself stays exactly where it is.
- **Our hotbars for mouse and keyboard keep clear of the game's displays.** One to five of them, as rows, blocks or columns, no longer cover weapons, energy, health, target or cast bars, and tall columns stand side by side. So some of them stand higher than before, and their window stands above them, a little smaller if it must. A hotbar you have moved stays.
- **Making a character: Circle really leaves the field for the name.** The field still looked active and the line of help still said "Type with the keyboard".
- **The game closes sooner when files were missing.** After "Exit now" it waited up to two minutes for files that the download server had already refused, with no window to be seen. Now it does not wait for those any more, and the game no longer stays in memory afterwards because of such files. Part of "givenup" in the Performance addon, which is on by default.
- **Our commands write nothing into the chat any more.** After `/pad`, `/perf` and the others the game added two lines of its own, "Changed variable <SwlPadArgs> ..." and "Changed variable <SwlPadCommand> ...".

## 0.1.0-pre.13, 2027-01-01

**New**

- **The launcher fetches clothes, weapons and figures in advance.** Even the full client leaves some of them out. Then the game stands still for a moment when somebody near you wears one you have not seen yet, or a boss cannot be seen. Even a single scar on a face stopped a Steam Deck for half a second. With "Full client" ticked in the launcher's options they are fetched once as well, by the launcher's own download: monsters and persons first, then clothes and weapons, for a new player 8,551 files, about 1.0 GB to download and 2.7 GB on the disk, about 16 minutes at the speed we measured. Start waits for them, five minutes at most, or you press "Play now anyway"; the rest loads on while the launcher is open, and the next time. We ask Funcom's server for no more files at once than the launcher does itself, for each only once, and stop when it gets slow. After "Pause" the game does not start by itself in that run of the launcher, also with "Start by itself". To switch it off: "Do not fetch" in our panel, or "Fetch missing clothes and weapons in the launcher" in the settings, under General (with mouse and keyboard in `/pad`). Tried in the real launcher on a Steam Deck: 3,210 files, 588 MB, in ten minutes, and none failed.
- **"Mark this moment" keeps what just happened, also without a recording.** Until now it wrote down only the time and the place. Now Perf always holds the last seconds in memory, and a mark writes the 20 seconds before it and the 10 after into a small folder (`swlpad\addons\perf\marks`): every long frame, how long before the mark it was, and what it came from. The chat says what was kept. So when the game stops for a moment, mark it afterwards: with `/perf mark`, or with "Mark this moment" on a slot. The last 20 stay. In the settings of Perf: "Keep the last seconds for a mark". While `/perf record` runs, a mark is written into the recording, and its report shows what was around it.
- **`/perf record` also says how long the game stood still for downloads.** The game fetches some clothes and weapons only when somebody near you wears them, even with the full client, and stands until they are there. The report now has how often and how long that was, the ten longest, and who wanted the file.

**Steam Deck**

- **A new installation is ready to play.** If nobody has played on that Deck yet, the game's graphics are set to what we recommend there, near 60 fps, and letters and windows are larger without a question. The line for installing ends with a list of what was set, and what is left for you.
- **If you have played already, nothing of yours is changed.** The settings have a line, "Graphics as recommended for the Steam Deck", which asks first and also puts everything back.

**Repaired**

- **With mouse and keyboard, picking up a controller is noticed again.** Our small interface took a part of the game that is always loaded for an open window, and so never offered to change over. By the code this was so from 0.1.0-pre.7 to pre.12.

**README and pictures**

- New pictures of the ways to play, in the order in which you meet things, and a section on the Steam Deck.
- For developers: the director for the pictures begins at the list of characters, with invented names, and `tools/review` shows all of them on one page before anything is published.

**Missing files**

- **A loading screen no longer waits two minutes for files that do not come.** When the game's download server does not send a small file, the game gives up on it after two seconds, but the next loading screen still waits for it until two minutes are over. Now it goes on without them (Perf, "No wait for files that do not come"); everything that is really loading is waited for as before. The log says how many files and how many seconds it was. In our own tests two journeys took 7 and 10 seconds with it, and 103 and 130 without. Not tried with Funcom's servers yet.
- **On trial, and off: clothes, weapons and figures that are still missing can also come on the list of characters.** "Full client" leaves them out, and then the game stops for a moment when somebody wears one. The launcher fetches them, and with this switch the game goes on with that before you enter the world. If some are missing when you press play, a small window shows how far it is, how long it still takes, and that your press waits there; you choose: wait, or play now. By itself it lets you in only when all is there. If the connection is lost it says so, waits with you and goes on when it is back. When you quit, nothing more is fetched. In the world nothing is fetched. It is off because it has been tried on one computer only, and we do not know yet how long the game's own list of files is locked meanwhile. Whoever wants to try it: "Fetch before you enter the world (on trial)" in the settings, under "For testing" (with mouse and keyboard under "On trial"), or `FetchInGame=1`. What to look at takes five minutes: [docs/trials.md](docs/trials.md#missing-clothes-and-weapons-before-the-world).

**Smoother fights**

- **Eight more switches against hitches are on from the start** in Perf, and part of "Use the recommended settings": shorter stops for missing files, no wait for the game's log file, no wait for the download sign, no hitch when you find something, the game's own windows open faster, the map closes without waiting, no wait for the glow of the sun, and none for water in view. They have been in use on one Linux computer; what each is worth has not been measured one by one. Whoever has set one of them keeps that setting. On real Windows two others stay off as before, "Quicker handover to the graphics card" and "Uses less memory: helper tasks": neither has been tried there.
- **Our interface does less in every moment, and its larger jobs take turns.** Made for the Steam Deck, where each of them could be felt: the hotbar looks at one or two of its slots at a time instead of all sixteen, the bags are counted a part at a time, and the quest list, the facts for addons, the bags and the group never share a picture. After a long frame the quest list and the facts step back for a moment. Windows that are closed cost nearly nothing. Presses, cooldowns, casts, health, targets and warnings come as fast as before; the numbers for it are in `docs/performance.md`.
- **A slot that switches something on or off** (sprint by itself, follow) lights up at once when you press it, not up to a quarter of a second later.
- **News of a quest is spread over two or three steps** instead of one large one: what the game says about your quests is asked for in one, and the lines are written in the next.
- **On trial, off: "Let hidden displays rest"** (`RestHidden` under `[HUD]`). While our displays of health and target are shown, the game's own ones go on counting down every effect behind them. With this they stop, and have everything back as soon as ours are switched off. Not measured in the game yet.
- `ready` knows 5 more shaders, from first fights on a Steam Deck.
- `reads` of Perf named the kind of a file where its number belongs, and the other way round. What it said of times and how many files was right.
- The report of `/perf record` said too little for each part of our interface: the parts are added up once a minute but were divided by the whole time. Now it says for which time they stand.

**Sprint by itself**

- **It comes back as soon as a fight is over**, if you run. Before, it waited 5 seconds after every fight, and then for the time set in "Starts after running for" again. If the game still says no, it tries a few more times within seconds.
- **It no longer gives up while you run on.** When a hit, a door or water ended the sprint, it took that for your own hand and did nothing until you stood still. Now only your sprint key or button counts as that.

**Small screens and sizes**

- **Health, target, cast bars and dodge no longer lie on the game's displays of your weapons.** They stand above them now, on every screen size. If you have moved or resized any of them or the hotbar, everything stays where you put it.
- **The dark edge of the numbers fits them again.** With another text size in menus, so also with the sizes for a small screen, the numbers on your health, the target, the cast bars, the title of the group and the time of your dodge became larger than their dark edge after every teleport or `/reloadui`. They now keep their own size, which makes them a little smaller than they were there.
- **With the sizes for a small screen nothing lies on anything else:** health and target no longer touch, the cast bars stand above the effects, the hotbar is a little lower, and the quest list makes room for the target beside it. What you have moved yourself stays where it is.
- **The small button is placed anew after every change of the resolution.** Now and then it kept to what fitted the old one.
- **"When you put the controller away" is now in the settings under "Controller".** "General" had become longer than two screens.
- **The game's menu line at the top can hide while you play.** "Top menu" in the settings (Game's displays, and with mouse and keyboard the first page of `/pad`): always, only in menus, or never. "Only in menus" shows it while our main menu is open or the game shows its pointer, for example with Alt, and not while you talk to somebody. That is the usual choice together with the sizes for a small screen; everywhere else nothing changes until you choose it. What you have set yourself stays.
- **New mail is still announced while the menu line is hidden:** a small letter at the top right, until you have read it. Going through the HUD stops at it, and Cross opens the mail. You can move it with the game's messages ("Move the HUD", or "Move things on the screen").
- **Moving things on the screen shows an example where a part is empty now.** The quest list without a quest has two made-up ones, and timers, messages, cast bars and the others show about what will stand there, in its real size. Real things take their place at once. With the controller and with the mouse.
- **The compass has a switch of its own.** Until now one setting was for both. If you had switched both off, the compass stays off, and the menu line comes only in menus.

## 0.1.0-pre.12, 2027-01-01

This version changes the loader, the one file that the launcher itself keeps open: it comes with "Update now" in the launcher, not by itself.

- **The mod works on a computer that has been on for weeks.** Between the 25th and the 50th day after Windows was started, nothing of ours was in the launcher, and in the game the controller was not found, settings were not taken over and our windows got no answers, without a word in the logs. "Shut down" does not help there, as Windows' fast start goes on counting; only "Restart" does. All earlier versions have this fault.

- **A crash at the start on Windows, seconds after the first picture, is repaired.** It came now and then with Steam's overlay on: when the game set up its screen twice while starting, the overlay and our loader called each other in a circle. It now ends before it begins. If something like it should ever come back, the problem report names it (SWL-210).
- **If our panel ever breaks the launcher, it now stays out also when the launcher tidies up after its own crash.** Until now only a launcher that vanished without a word counted. `/padlauncher` in the game and a new installation bring the panel back, also while the launcher is still open.
- **Linux and Steam Deck: the game no longer asks at the start whether you want a newer graphics driver.** It cannot know your driver there, and in the Deck's gaming mode nobody could tick the question away. `SkipDriverQuestion=0` in `swlpad.ini` brings it back; on Windows nothing is changed.
- **Linux and Steam Deck: white menus and long stops are repaired. Please run the install line once more, also if the launcher has updated the mod already.** The game needs three DirectX files of Microsoft. Proton's own ones cannot make thousands of its pictures, so menus stayed white and the game stood still for seconds. The installer now puts Microsoft's files into the game's folder: from Steam's own package on your disk, or else from Microsoft (96 MB). Each is checked before; files that are there already stay as they are, and `remove` takes out only ours. If they are missing, the log and the problem report say so (SWL-404). On Windows nothing is changed.
- **The installer works twice in one window of PowerShell,** and a virus scanner that still holds a temporary file no longer makes it say that the installation failed.

**New**

- **More for the slots of both hotbars and for the buttons, none of which needs a key of the game:** yourself and members 2 to 5 of your group as a target, the target of your friend ("Attack what your friend attacks"), group search, lockouts, screenshot, hide the interface, walk or run, draw the weapon.
- **The timers, counters and progress bars of missions, and the score of PvP, can be moved and sized** with the controller (main menu, "Move the HUD") and with the mouse ("Move things on the screen"). You do not have to wait until the game shows one: an example stands in its place.
- **Currencies and group search in the main menu** (Activities). Currencies shows all you have, with the most you can keep where the game tells it, and the keys for dungeons, scenarios and lairs. What is nearly full says so. Group search opens the game's own window.
- **Reminder, a new addon, off by default.** One quiet line when a long effect of yours is about to end, an agent is back, a currency is nearly full, or the day is nearly over for challenges and login rewards. Each of the four has its switch. Never in a fight, each thing once, and it only tells.
- **One page for when something is wrong,** in the settings with the controller and with mouse and keyboard: make a report, put all settings and buttons back to how they were at first, and the address of our help. You are asked before anything is put back. With the controller one more press undoes it.
- **With mouse and keyboard you can move the messages of the game, too:** subtitles, short messages, mission progress, hints, rewards, achievements and lore, and the line shown with the pointer. They are in "Move things on the screen"; the places count with the controller as well. Nothing is done for it while you have moved none.

**Smoother fights**

- **Our interface does less in a fight, above all in a raid.** When a boss falls and many lines of loot come at once, the game is no longer asked for the whole raid with each line. The name and rank of your target, its effects and the bags are asked about only as often as needed. The hotbars leave nothing behind for the Flash engine to clean up when a cooldown begins or an ability lights up. This also holds for the hotbars for mouse and keyboard. What you see is the same, with one exception: in a fight, something that gets into your bags without the game saying so is listed after up to 4 seconds instead of 1.5. Work that comes up once in a while, such as the list of a raid and the look into your bags, never falls into the same picture any more. Markers that change while our map is open, such as a champion, show up a little sooner than before.

**Windows and questions**

- **The large map of a place without a picture** opens with the signs spread out, not all on one spot. If the picture of a place cannot be loaded, the map now says so, also when other pictures were loaded before.
- **The score at the end of a PvP match closes with Cross or Circle,** and you aim again. Until now it lay over the screen until you took the mouse. In a fight it waits: D-pad left gives it the buttons.
- **A question that is no longer on the screen is no longer armed.** In the settings with the controller, a line that changes the way of playing asks for a second press. If you went to another tab or closed the window in between, the next single press within 15 seconds already changed it. Now it asks again, and Circle takes back the question without closing the window. The same holds for every other "press again", and for a saved build on a slot once a window or a fight came in between.
- **Questions of the game wait while you aim,** also with the quest list, the chat or another small display open beside the game. There an invitation could take the whole controller away in a fight.
- **Finished quests are not handed in by themselves during a fight.** They go as soon as it is over.
- **Options and a held Circle close everything in one press,** also the bank, the shop or the auction house under a question of the game. They came back by themselves.
- **After R3, the game's own window:** Crafting and the auction house, opened again from the main menu, take the work over again. Crafting refused everything after the first thing.
- **The shop has R3, too:** the game's own window, where clothes can be tried on.
- **Umlauts, accents and the sharp s on the keyboard on the screen:** the key "Signs" has one page more.
- **"Return to Agartha" says why it does not go:** the time that is left, or that the way is not unlocked yet. Nothing happened before.
- Smaller things: the character window comes back after a question of the game; undoing "all slots back to default" gives back the first slot, too; when the game refuses the sale of a part of a stack, its reason stays to be read; a line emptied on a computer of the game stays empty; "Friends" opens the friends also if the cabal window had been waiting under a question; questions whose window never comes are forgotten.

**Small screens and sizes**

- **The quest list no longer lies over the missions that somebody offers you.** It steps aside while you talk, and comes back after it. On together with the sizes for a small screen; on a larger one you can switch it on in the settings of the quest list.
- **On a smaller screen nothing of our HUD is out of sight.** If you had moved a part far out on a large screen and then played on a small one, it could be outside the picture. Now a piece of it always stays in sight. Your settings are not changed, so on the large screen it is where it was. If you move such a part on the small screen, it starts from where you see it.
- **With mouse and keyboard our windows and their letters can be made larger, too:** "Size of all menus" and "Text size in menus" in the settings (`/pad`). Before, both only counted with the controller, also if they stood in `swlpad.ini`. The hotbars keep their own sizes.
- **Larger letters and windows on a small screen, such as the Steam Deck's.** On a screen of up to 1280 x 800 points you are asked once, with a line of our menus as it is now and as it would be. Yes makes windows, letters, chat, map and the list of your group larger and puts them so that they do not lie over each other. What you have set yourself stays. The switch "Sizes for a small screen" in the settings takes it back at any time, and on a television or monitor everything keeps its usual size.
- "How do you want to play?" is as large as a small screen allows.
- **The letters and signs of the small map have a size of their own:** "Size of its letters and signs", in the settings of the map. They also follow "Size of everything on the screen" now; the window stays as large as you made it.
- "Back to the usual settings" takes the sizes for a small screen along, and so does undoing it.
- When the screen gets another resolution, our parts take their places again at once. Before, they waited for the next change of a setting.
- "Size of everything on the screen" says when your screen does not allow more, and how far it goes.
- **With an Xbox controller or on the Steam Deck the buttons are called right in the last places, too:** the question before a second press and the text about starting by itself, with mouse and keyboard, still named those of a PlayStation.
- Moving things on the screen: a turn of the wheel shortly after dragging could be lost, and the size went back. It stays now
- Moving things on the screen: on screens narrower than 1430 points the example of a hint for new players stood partly beyond the left edge. It stands on the screen now, and a hint you have moved comes up where its frame is

**Chat**

- **A whisper never goes out as public chat, or to somebody else.** In our chat with the controller, and with a real keyboard there too, a whisper was sent to whoever was your target when you pressed send. If you had lost the target, the line was said to everybody near. Now the name is fixed when you choose Whisper, it stands above the line, and only you can change it. The same for answers: they go to the one who had whispered when you began, also if somebody else whispers meanwhile. If your group, raid or cabal is gone or is another one, nothing is sent: your line stays, the window says why, and you choose anew where it goes (L1 / R1, or Tab). A line left unfinished keeps its receiver; after a reload of the interface it asks you. All earlier versions have this fault.
- **What was said and written no longer stays on the disk.** Our chat window reads files in the game's folder: the latest 600 lines, whispers too, and the line typed last. They stayed there after the game was closed. Now they go when it closes, when you change to the game's own controls, and after a crash at the next start of the game or its launcher; a typed line goes as soon as it is sent. [What is there, and how long](docs/problems.md#is-my-chat-kept-on-the-disk).
- **The chat never holds up the game or the controller.** A thread of its own writes its files. Before, the one that reads the controller did that, and the game could have to wait for it with its next line.

- **A line you have finished is never lost without a word.** If you read your line over for more than ten seconds before Enter, or it had to wait behind a trade or a question, it could vanish. Now it is sent whenever its turn comes, and if the game cannot take it, it comes back to where you wrote it.

**Settings and starting**

- **Your settings are safe.** A settings file that was empty, damaged by a power failure, saved as "Unicode" by Notepad or held by another program could change how you play in the middle of the game, or be cut down to one line with the next change. Now what you play with stays, the last good text goes back into the file by itself, and there is a copy from the start of each game: `swlpad.ini.bak`. If you change something in the launcher while the game runs, neither undoes what the other has just saved. A change that cannot be saved is tried for two seconds, and then the game tells you and why. All of this is done beside the game, which never waits for a file.
- **The mod comes even if a virus scanner looks at it first.** If its file cannot be read when the game starts or after an update, it is tried again for five seconds, the addons too. If nothing helps, a small line over the game says so.
- Two games from one folder answered each other's presses. Now the second one says that this does not work, and leaves the files to the first. If a game hangs when it is closed, the next one does not wait for it: after about 20 seconds it has the files.
- **An update while the game runs, on a slow disk:** the parts of the old version always go before the new ones come. They could stay beside each other until the next start of the game.

**Controller and hotbars**

- **With a controller the D-pad now chooses targets from the start:** left and right go through enemies and people, up and down through your group. Square opens the map or what you can do with your target, Circle lets go of the target instead of opening the game's menu, and the touchpad, or the View button, goes through quest list, effects, chat and map. Only new installations begin with it. If you have the mod already, nothing changes until you type `/padtarget` or switch it on under Controller, Targets. With mouse and keyboard it has no effect.
- **Tab, then an ability:** our interface hears of the Tab up to a fiftieth of a second sooner, so the ability more often finds the new target.
- **Coming back to the game with a button held, or connecting the controller that way, presses nothing.** Let go and press again.
- **A DualSense over Bluetooth that runs empty or is carried away** lets go of everything after half a second. Before, a stick pushed forward went on until the system noticed.
- **Following somebody ends when nobody can say any more whether you are in a fight,** for instance because the interface is being loaded again.
- **Our part in the game presses keys only after you have pressed something.** Our windows ask it for that with a line in the game's log, and another addon for the game could have written such a line, too. Each of your presses now allows one.
- **Our hotbars with mouse and keyboard no longer swallow letters in the game's own chat line.** "/padsetup" could arrive as "/padstup", because E belongs to an ability, and the extra hotbars did the same with their keys. Now every letter goes into the line, however fast or slowly you write, and as soon as you press Enter or Escape the keys are the hotbar's again. With a controller and the game's own chat window, a button or the stick no longer writes letters into your line; a stick that is still held walks as soon as the line is closed.
- **Our hotbars with mouse and keyboard:** two quick presses both count, also of Tab; Tab goes on from the one you clicked, not from the one before; a click into the gap between two slots no longer goes to the world behind it; a key that you held while another window was in front does not use the game's own ability; and as soon as a text field has the keyboard, your keys are letters.
- **New, off by default: point at somebody of your group to heal them.** While the pointer is on them in the game's list of the group, your heal goes to them; when it leaves, the friend you had chosen before is your target again. The game has this itself and only took the option out of its menu. `/pad`, Hotbars, "Your group". When you switch it off, the game's setting is as it was.
- **Triangle on the only slot of a hotbar page that is not at its default** can be taken back with a second press, as it can when others differ as well.
- **Two quick presses on slots both count** when they are ones that the interface works for: items, mounts, emotes, builds, targets. The first one could be lost.
- **A saved build on a slot no longer takes away a setup that you have not saved.** If what you have now is in none of your builds, the first press says so, and a second one within five seconds puts the build on. Otherwise one press is enough, as before.

**The mouse as in The Secret World**

- **The mouse as in The Secret World: turning the camera no longer changes your target.** You were given a new target as soon as the left button went down on somebody, also if you only wanted to look around. Now a target is chosen, and a target let go, only by a click: a short press without a move, when the button goes up. A button held for longer uses nothing, either.
- **There windows close when you walk away from what opened them,** as a talk does: loot, keypads, computers, looking at somebody, and the small menus. The loot stays in its bag on the ground. What you open with a key, such as your bags, stays open.
- **There the click that brings the game back to the front does nothing else.** It used the door behind your pointer, or let your target go.
- With that mouse, a short click with the right button keeps your target also when a picture of the game takes long just then, and it talks only to what was really under the pointer.
- **Mouse buttons exchanged in Windows:** the mouse as in The Secret World now knows which one is which.

**Perf**

- **Loading screens on a slow disk.** If one of the game's ready-made shaders took longer than 0.04 s to read, the mod gave up on it and on all others wanted in that moment, and the game made them itself, which takes longer. In a loading screen it waits for the disk now, a second at most, and the part of the game that draws the picture a tenth of a second, all in all. While you play nothing has changed.
- **The preparing of shaders gets going again by itself.** A virus scanner that looked at our file for a moment, a second game, one failed write or a second program that was slow to start switched it off until the next start of the game, or moved all its work into the game's own memory. Now it tries again in the loading screens, and never while you play. If it has to work inside the game, it makes only what was asked for.
- **When the game runs out of addresses, you are told, once.** A 32-bit program can only use 4 GB of them, and a long evening with many zones can use them up, which ends in a crash. At the last 128 MB in one piece a line in the chat says that a restart of the game helps. The log has the numbers after every loading screen.
- **The log says what goes in before it does,** for every part of Perf, so a game that closes itself at the start leaves the name of the part it was at.
- **On real Windows Perf leaves the graphics driver's table alone for the lines about loading.** That count is only on under Linux now, unless `LoadCount=1` stands in `addon.ini` of Perf.
- A change of a setting of Perf waits for up to 30 seconds until all is put back, not 8: before, the old and the new copy could be at work at the same time.
- **`/padsetup` leaves your settings of Perf alone.** Whoever opened "How do you want to play?" again and went through to Done had every switch of Perf set back to what we recommend, without a word. Now they stay. If some are not as recommended, the window says how many, and a tick there changes them. The same holds for the first start: whoever closed the question, changed something in Perf and was asked again the next day keeps it, and Perf itself stays off if it was switched off.
- The window "Preparing shaders" on the character list now says what happens if you do not wait: the picture can stop for a moment now and then, until all are made.
- "Decide later" in that window is now called "Keep it as it is", as that is what it does.
- **Found: why the plain game can close itself while loading on a Steam Deck, or on Linux without an NVIDIA card.** It looks for NVIDIA's library with each shader it makes, finds no such card, and throws the library away again: 1,032 times in 50 seconds on a Deck, until the game ended. The setting `odds` of Perf, on as recommended since the first version, keeps it from that: 5 times there, and no crash. Seen in our own test world, not yet in the game's.
- **The cards of Perf say what was measured.** Nine settings said "not measured in the game" although we had numbers; now they are there, also where they are small. `stacks` says that one trial of it is still to come.
- **The displays of the addons no longer lie over each other** at their usual places: the list of Notes begins further down, below the fps of Perf. If you have moved it, it stays where you put it.
- New in Perf, For testing: "Count driver work while loading". Nothing changes unless you look for the reason of a long loading screen.

**Funcom's launcher**

- **The launcher keeps its mouse until we are sure of it.** As long as our part has not recognized the launcher's window, it does not touch a single click. If that takes longer than 10 seconds, `swlpad_launcher.log` says what is missing.
- **A fault of ours cannot keep the launcher from working.** If the launcher crashes, stands still or gets slow in our part, the next start goes without our panel. After the second time it stays out until there is another version; the game says so once, and `/padlauncher` in its chat lets it in again.
- **The launcher's window never waits for us.** What our buttons write and start, and our log, is now done beside it.
- `swlpad_launcher.log` also says why our part was not loaded, and the logs of the last three updates are kept.

**Installing and removing**

- **The Windows installer never leaves a file out.** If its window was closed or the power failed in the wrong moment, a file of the mod could be missing, and with `-Pre` or `-Stable` even your settings. Now each file changes from old to new in one step. Ctrl+C puts everything back, too, and if that does not work the old files are kept and the installer says where.
- **Windows: our files no longer go around the rule for scripts.** `WINDOWS-install`, `WINDOWS-remove` and `WINDOWS-report` in the zip started our script even where Windows lets none run, which is the usual setting. Now they look first. If scripts may not run, they say so, change nothing, and show the line to paste into PowerShell, the way we recommend anyway.
- **After taking the mod out, the notes of its last starts stay,** in `swlpad/logs` in the game's folder, 3 MB at most: who removes it because something did not work can still make a report. They are never sent, and removing says where they are. `-Remove -All`, on Linux `remove all`, takes them as well.

**Logs and reports**

- **Our notes never hold the game up.** Each line of our log was written to the disk in the moment it was said, now and then also by the game's main thread; a slow disk or a virus scanner could make that a hitch. Now a thread of its own with low priority does it, and nobody waits for it.
- The logs of the launcher's last five starts are kept, as those of the game were. Each log begins with the version, the date, the system and a number that the launcher and the game it started have in common.
- **`-Logs` takes out more:** what you have written yourself (marks, names of chat tabs and styles, lines of your settings), all folders but the game's own, and the names of your accounts and characters. Of files that are not ours it names only the kind.
- **A report begins with what it has found:** how the last start ended, in plain sentences for you, and codes such as SWL-202 for us, with what helps in each case: [docs/problems.md](docs/problems.md#codes).
- **The same report, whichever way you make it:** in the launcher, in the game or with the line for when nothing starts. That zip is now called `swl-report-<date>.zip`.
- **That line exists for Linux and the Steam Deck, too:** [docs/install.md](docs/install.md#logs-when-nothing-starts).
- Reports now also say whether the game and its launcher reached their servers (as a sentence of ours, without names and addresses), which known overlays, recorders and virus scanners have put something into the game, what Windows noted about a crash, and whether Windows or Defender has stopped a file of ours.
- **A game that ends by itself right after starting is asked about, too:** our panel in the launcher offers once to make a report, as after a crash. Never after you closed the game yourself, however early, and no longer when you end it from Steam in its first half minute.
- **The mod looks whether its own parts work** and writes down what does not, with its code: no controller found, one that is there but silent, an interface that does not answer, a settings file that cannot be read, a virus scanner that took a file, little memory or few addresses left. Nothing of it runs in the game's own threads.
- The last start that went well stays among the five that are kept, also when only bad ones follow.
- **Fewer false alarms:** a report no longer names a fault that settled itself, the computer's sleep, an ordinary logout, or an older bad start as if it were the last one. If a game ended badly and nothing explains it, it says so.
- **A file of yours in our folders is never named in a report,** only counted by its kind.
- For us: `tools/diagnose` reads a report, names the likely cause and the questions to ask.

## 0.1.0-pre.11, 2027-01-01

**Tested only outside the game:** its servers were down while this was made. Nothing on this list has been seen in the running game, apart from the Steam Deck as it says there. If something is odd, go back with the line for installing and `-Version 0.1.0-pre.10` ([docs/install.md](docs/install.md)), and please report it.

- **The mouse as in The Secret World: clicks find who is under the pointer.** They never found anybody: in Legends the game looks under its pointer only for the people who make it. Now a click chooses, talks, opens and picks up, and an enemy or a player is only chosen. **Openly said: this skips a check of the game.** It lets only its game masters click in the world; the mod goes past that on your own computer. Your character gets no rights by it, and a click only does what F and the reticle can do as well. Funcom has not approved it. If you do not want it, switch it off: "Hotbars and keys", "Mouse, on trial", "Click on people and things in the world". It counts at once, and the rest of this mouse goes on as before. Each of the first 30 clicks writes a line into `swlpad.log` that says why, if it still finds nobody.
- **There a talk ends when you walk away,** as in the normal game. Before, the window of somebody with a mission stayed open wherever you went.
- **There Tab reaches people and players, too:** first the enemies, then the nearest of the others. In a fight and in PvP enemies only.
- **Sprint by itself, a new addon, off by default.** Once you have run for a moment outside a fight, it starts the sprint or mount you have chosen. It stays away in a fight and shortly after, while you cast, talk or trade, and when you have ended the sprint yourself, until you stand still. If the game says no, it waits longer each time. It works in every way to play: switch it on under Addons or with `/padsprint`.
- **New for the hotbars, with the controller and with mouse and keyboard:** "Sprint by itself: on / off", "Follow: on / off" and "Follow my target" (was "Follow somebody of your group"; your slots keep it). A slot that is on has a lit edge. Off works at once, on again after 2 seconds.
- **A colour for each kind of mission on our map.** The circles and signs of quest goals have the colours of the game's own map: story light blue, action red, sabotage yellow, investigation green, side quests blue-green, groups pink. A circle also carries the small picture of its kind, and the quest you track has a white line. The list beside the large map has the same colours, and a small list in the corner says what they mean. Settings, map: "A colour for each kind of mission"; off, all circles are red as before.
- **Our map can show the minimap's map.** L3 on the map changes between the painted map and the dark one with streets and houses that the game's minimap shows, at once. With the mouse: click the small folded map at the top of the window, or on the large map the words in the line at the bottom. The small map starts with the minimap's map, the large one painted, and each keeps its own choice, also in the settings ("Picture of the small map", "Picture of the large map"). It needs no more room on the disk.
- **Fewer buttons on the small map.** One line instead of three: what Cross does to the marker under the cursor, play on, large map, close. Hold L1 to see the others (zoom, other map, back to you, next marker, floor); they work without that too, as before. Holding L1 to look no longer changes the filter. With the mouse the line has words to click. The large map needs one line instead of two.
- Dungeons and other places that only the minimap has a picture of were empty on our map. Now that picture is shown there.
- On the large map the picture of a mission and its colour always say the same kind, the one the game's map uses. For missions of an area, daily and weekly ones the list showed another picture than the circle.
- In places with many markers, every twelfth frame after they came made twice as many new signs as the others. Now none makes more than twelve.
- **Long fights without the big stop.** The Flash engine has to clean up its memory now and then. In a fight that now happens in small steps, mostly 10 to 20 thousandths of a second each by our logs, instead of one of up to 72. There are more of them. A short fight has none.
- **Perf: new switch "No hitch when a window closes"** (`latesweep`), off. The game searches its whole memory in the same frame in which a window closes. This waits for a quiet frame, and searches once if several windows close.
- The chat window reads a long history in pieces, not in one step, and leaves less behind to be cleaned up.
- **No more keys of the keyboard in the game's hints.** "Press O to open the Emote Window, and click ..." stayed as it was, as the O has no brackets. Now keys are found wherever they stand, and "click" becomes "choose": in hints, quests, missions of agents and in what the game tells about things, in English, French and German. Buttons that you hold are named too, such as Options + D-pad left. It is also right if you have changed the keys in the game. With mouse and keyboard the texts stay as they are.
- **One press for the window that a hint names.** While such a hint is there, Options opens that window instead of the main menu, and the hint goes away. If it names an emote, that one is chosen, and you press Cross to use it.
- **Back and on between the pictures of a mission.** When a picture of a mission is open and you know more than one, L1 / R1, left / right on the D-pad or a click turn to the others, and the line below says which one it is, such as "Picture 2 of 5". The game never says how many a mission has. So these are the ones its journal names and those you have looked at since you started the game. In a fight L1 and R1 stay with the game.
- **Picking up a controller is noticed beside people who have a mission or something to say, too.** The sign over their head counted as an open window of the game, so you were not asked whether to change to the controller.
- **Steam Deck:** tried for the first time. Installing works, and so do the built-in controls with a "Gamepad" layout in Steam. Playing there is still to be tried: [docs/steam-deck.md](docs/steam-deck.md).
- **The README is for everybody now,** and shorter: speed first, then the addons, then the ways to play, with the controller as one of them. The details have pages of their own: [installing](docs/install.md), [when something is wrong](docs/problems.md), [what there is and how sure it is](docs/features.md), and [a list of all documents](docs/README.md).
- For developers: `tools/shoot` has eleven scenes for mouse and keyboard, 39 in all: addons, the question at the start, settings, moving things, extra hotbars, our hotbars. They are grouped by the way to play; the card asks you to change it and never does so itself. Names and the chat are hidden there, too, F8 and Shift+F8 go on and repeat, and the pointer is drawn into the films.

## 0.1.0-pre.10, 2026-12-31

- The launcher can be used with the mouse again. Since 0.1.0-pre.9 it was told of every click 29 pixels too high, as its window has a frame that nobody sees: Start and our own buttons did not answer. The controller was not affected.
- The log of the launcher part says after 5, 20 and 60 seconds whether the launcher draws, where our part stands and whether it has found what it looks for: on one computer our panel stays away, and nothing said why.
- The install line with `-Logs` puts one zip on the desktop with the report and our logs of the last starts, for when neither the launcher nor the game can be used. Chat, names of characters, accounts and command lines are left out, and nothing is sent.

## 0.1.0-pre.9, 2026-12-31

- **Clicks on our panel in the launcher count.** "Start by itself" and the other checkboxes and buttons take a click on their words and on the room around them, also when the pointer moves a little or you only tap the touchpad. They no longer wait until the launcher has said where the pointer is: where it did not, without a controller, they did nothing. A double click is one change, no longer on and off again. After a click the panel says what happens now: "On: the next time the launcher opens, the game starts". If a click does not count, `swlpad_launcher.log` says why. Not tried in the real launcher yet
- **The launcher no longer hides our lowest row under the taskbar.** On laptops with 1920 x 1080 at 150 % it stands so low that the taskbar lies over "Start by itself", "Show news" and "Update automatically". Now it moves up a little when it opens. Not tried on such a computer yet
- **What a loading screen was spent with.** After each one Perf writes two lines into `swlpad.log`: how long it took and where the time went (downloading, the disk, unpacking, the graphics driver, the main thread, the server), how busy the processors were and with what. So two computers can be compared. `/perf` says the last one in plain words, `/perf record` and a problem report have them too. For the question why the game loads slower on some Windows computers; nothing loads faster by it. Not tried in the game yet
- **You keep playing while the menu for a player is open.** It took the whole controller, so you stood still until it was closed. Now walking, camera, aiming, dodging, jumping and the hotbar go on, and only the D-pad and Circle belong to the menu. Cross belongs to it once you have chosen something with the D-pad, so nothing is answered by accident. It closes by itself when you use an ability, a fight begins, you choose somebody else, walk on for 4 seconds after choosing, or do not use it for 10 seconds. The map and the game's own menu are entries at the end; Square again closes it. From the list of friends and other windows it is as before. Not tried in the game yet
- **Report a problem.** When the game crashed, stood still or something looks wrong: a button in our panel in the launcher, a row in the settings, or `/padreport` and what happened in the chat. It makes one zip on your computer with what helps us, and sends nothing. You look at it and give it to us, or not. No names, no chat, nothing of your account and no memory of the game is in it. On Windows and on Linux. Not tried on real Windows yet
- **After a game that did not close properly the launcher asks once** whether to make a report: Yes, Not now or Never ask. It does not ask when the game was ended from outside while it ran well, when it broke while closing, or again for a crash in the same place. Setting: "Ask for a report after a bad end"
- **The mod's logs of the last five starts are kept,** and a crash leaves a small note about where it happened. Needs a restart of the game
- **R1 dodges whatever key the dodge has in the game.** It pressed Shift, so it did nothing for anybody who had given the dodge another key. Now it needs no key at all: the game is told directly, with the way the stick points, and decides as ever whether you may dodge. Not tried in the game yet
- **Hotbar and buttons need no keys of the game any more.** Abilities, ultimate, gadget, potion, quick items, jumping, sprinting, talking and the game's windows are given to the game directly, whatever keys you have set there, or none. It is the same for the controller and for our hotbars for mouse and keyboard. Walking, the help with aiming and the pointer use the key the game has for them now. A key you put into swlpad.ini yourself stays a key. Everything happens in the order in which you press it, also after a hitch, and nothing is carried out late after a change of zone or window. If it feels wrong in a fight, "Actions need no keys of the game" (controller settings, Sticks) or "The slots need no keys of the game" (`/pad`, Hotbars) goes back to keys at once; in swlpad.ini `DirectCommands=0`. Not tried in the game yet
- **Things for a mission have their picture in the list of what you got,** such as a rat corpse or a lump of coal. The game keeps them in a bag of their own, where the list did not look. Not tried in the game yet
- **Coordinates on our map:** your place in the corner, small map and large, and below it the place under the cursor or the mouse. On a sign it is the place of the sign. Settings, map: "Coordinates". Not tried in the game yet
- **Look at yourself in the dressing room.** The window stands at the left and your character beside it. The right stick turns you and goes up and down, L2 / R2 zoom, L3 goes through head, upper body, legs, feet, back and all of you, and the view follows the kind of clothing you choose. The touchpad puts our window away, so that only you are left. With the mouse: drag, wheel and right click. In a first trial only turning worked; the rest is repaired and not tried again yet
- **Saved looks.** Save what you see under a name and put all of it on with one press. For each character, up to 20; saving over one or deleting one asks first. Go to your looks and what you tried on is what gets saved; without any, what you wear. After this update the game has to be started once before it keeps them. Not tried in the game yet
- **The dressing room shows and finds more:** favourites, a search by name or colour, lists of what is yours, not yours yet or to buy, all colours of a piece side by side, its picture, price and where it comes from. You can buy there now; it always asks first
- **Buttons in the dressing room have changed:** Triangle goes back to what you wear (it was Square), Square opens a menu with everything else, L2 zooms (it switched between yours and all)
- **The dressing room opens and closes without a hitch.** The recording of a real evening showed 197 ms and 85 ms. The work is now spread over many frames. Not measured in the game yet
- **"No hitch when you find something", a new setting of Perf (Against stutter), off by default.** Not tried in the game yet: for the notice of an achievement, a step of one or a piece of lore the game reads its whole list of thousands of entries each time. In one evening that was behind about 30 hitches of 0.04 to 0.16 seconds, often in a fight. With this only the one you got is looked up
- **The clean-up of the interface's memory stays out of fights.** It could come in the middle of one, into a frame that was slow already. Now it waits much longer there, comes when you stand still afterwards, or some seconds later, and does not go into a slow frame. Not measured in the game yet
- **Less at once when several enemies fall.** The list of what you got loads one picture a frame, and lines that only move up keep theirs; the quest list changes the look of two lines a frame
- **The mouse as in The Secret World**, beside our hotbars: the pointer is always there and windows stay open while you walk and fight. Left button held turns the camera, right button camera and character, both run. A click chooses a target, and your abilities go to it without the reticle. Off; a tick on the card "Our hotbars" under "How do you want to play?", or `/padmode mouse`, which also ends it. You turn with the right button, also while standing, and with both buttons you run where you look. If you let go of the right button first, the left one goes on turning the camera. Moving is confirmed in the game; the use of things with a click is not yet
- `logwait`, a switch of Perf ("No wait for the game's log file"), off by default. Not tried in the game yet: the game writes notes about itself into a file and stands still until each line is on the disk, once for 0.38 seconds. With this it goes on at once, and the lines are written beside it, all of them and in the same order. It also no longer waits after each line for other files that are in use just then. `/perf record` now also says how long the game waited for this
- `fetch` of Perf ("Shorter stops for missing files") now also helps with the first file the game downloads after its start. There it still stood still, once for 0.07 seconds, until the network had told the address of the file server. Now the game goes on meanwhile, however long the network takes. Every file is ordered by the game as before, once. Tested with the game's own code outside the game, not in it yet. `/perf` also says how often and how long somebody still waited for the game's downloads, and at which place
- `loadsign`, a switch of Perf ("No wait for the download sign"), off by default. Not tried in the game yet: for the small download sign in its top bar the game asks once a second how many files are left, and stood still for a third of a second until the network had answered. With this it takes the last number then. "Shorter stops for missing files" (`fetch`) is against the same wait and helps in more places
- **Your builds with everything in them.** The page "Gear sets" is now called "Builds", as in the game, and shows the chosen one like the game's build manager: weapons, talismans and gadget in their places, abilities, passive skills, agents and anima. A blue arrow marks what will change, a red sign what is not with you any more. D-pad right (or a click) goes to a single part, with its own tooltip and what you have there now. Before a build with missing items is equipped, it asks; afterwards it says whether you wear it. Not tried in the game yet
- **Builds are in the Abilities window as well,** as the last tab or with Square: the same page, with a list of all that will change
- **A build on a slot.** Where you fill the hotbars, with the controller and with mouse and keyboard, there is a new group "Builds". One press puts the build on. The slot shows its first weapon and its name, and a gold line while you wear it. In a fight, or when an item of it is not with you, it does nothing and says why. A slot keeps the build by its name: after renaming it, choose it again. "Save as a new build" can go on a slot, too; it never replaces one. Afterwards they rest for a moment, 3 and 10 seconds. Not tried in the game yet
- **Buying another place for a build,** when all are used. It shows the price and what you have, asks, and then the game asks once more. Not tried in the game yet
- **Names, signs or fight numbers that suddenly fill the screen** can be tracked down now. It happens rarely, probably without our mod too, and the cause is not proven. When something is bigger than the game ever makes it, a line about it goes into `swlpad.log`, without names or chat. If you see it, mark the moment: `/perf mark big`, or "Mark this moment" on a slot, also with Perf off. Then all sizes on the screen are written down
- **"Fight text and names never fill the screen"**, a setting of the addon Looks, off at first: names and signs are drawn flat, without the game's extra camera, and a wrong size is put back within a quarter of a second. Nothing is hidden. Not tried in the game yet
- **The Secret World's mouse: a click uses things.** Doors, people, loot and whatever else can be used, with the left button or a short click with the right one, if you are near enough; otherwise it says that it is too far away. The game itself only chooses with its pointer up, so nothing happened. Enemies and players are only chosen, never attacked. F uses what is near in front of you. Not tried in the game yet
- **The whole card can be clicked** under "How do you want to play?". Only its words took the mouse, and the tick hardly at all. Now all of a card chooses it, and the box of a tick, its words and a little room around them are one. What is under the pointer is lit
- **The same fault in other places:** tabs, the rows of the button's list, the groups, cells and empty slots of the hotbars' window, empty hotbar slots, the group's rows, the quest list and the names while you move things. In the settings a click on the words of an On or Off now changes it as well. Not tried in the game yet

### Fixed

- The envelope and the group finder's sign could stand off the screen, where the controller's HUD layout could not bring them back: every step was refused that still ended outside. One step towards the middle now brings such a display in again. Signs that are more than half off the screen are shown at its edge by themselves.

## 0.1.0-pre.8, 2026-12-31

- **Updating from pre.7 with "Update now":** the group finder shows our own drawn signs for the roles, and the map plain dots for shops, the bank and the hairdresser, until the next update or until you run the install line once more. Nothing else is affected
- **Gear sets work for a character without any, and after a change of zone.** The page said "The game has not loaded your sets yet" and offered nothing. The game forgets with every new zone that it has loaded them, so we no longer rely on that. Your first set can be saved at once; Square saves it under a name you type. New in the menu of a set (Square): rename and delete, which asks first. With the controller and the mouse. Not tried in the game yet
- The warning "in a saved set" before an item is sold or used up in crafting was missing for the same reason, and so was keeping a set from a chat link
- **Trading with the controller works.** Confirming, taking it back and cancelling never reached the game: "Cross again: trade this" just went back to your bags. Now both sides stay in view after you confirm, with what the game says: on its way, waiting for the other side, both. If the game does not answer or takes your confirmation back, you are told, and also whether the trade was done or cancelled. Money from the other side is shown now, too.
- **Settings show what they change.** While you choose a setting of the quest list, health, party, casts, dodge bar or loot, that display is on the screen, with an example if it has nothing to show, and follows at once. The settings window goes aside for it. "Size of everything on the screen" shows them all. Until now the quest list was hidden behind the settings
- **The experience line is as small as it can be.** Only a small orange mark for the next ability point and a blue one for the next skill point, inside the line; the signs and numbers below it are gone. At the highest level the line shows how far both are. Settings, Health and casts: "Marks with signs" is the way it was before
- **New setting: no experience line at the highest level** ("Experience line at the highest level")
- **Our own commands on a slot.** Where you fill the hotbars, under "Pages, commands" with the controller and "Our commands" with mouse and keyboard: "Mark this moment" (for a hitch you have just felt), "How the game runs", and for the controller "What our interface costs". One press, also in a fight. Each rests for a moment afterwards, which the slot shows: 3 seconds, 10, and as long as it measures
- `/perf mark` needs no word any more: marks are counted, and the log has the exact time of each
- **New items in your bags stand out.** What came since you last looked has a bright edge and "NEW" on it, and the line at the top says how many there are. The mark goes when you have looked at an item, or when you close the bags. R2 also sorts "new first". Gear that you only take off is not new
- **Our interface no longer makes a slow frame slower.** After a long frame the game runs its interface up to three times at once to catch up. Ours now sits out the extra turns. `/pad cost` says how many
- **Move things on the screen with the mouse.** Everything gets a frame with its name: the game's health, target, cast bars, compass, weapon gauges, ability bar, missions, notices, minimap and PvP score, and of ours the hotbars, the dodge and the small button. Drag it; the wheel or its corner changes its size; a right click puts it back. Undo, "Everything back", and Done or Escape to end. What is not there just now can be placed, too. In the settings, behind the small button, in the window of the hotbars, or `/padhud`. It works with the game's own look, too, and nothing changes there until you move something. Restart the game once after installing. Not tried in the game yet
- **Your dodge, beside our hotbars for mouse and keyboard:** the thin bar that the controller has, right above them. It fills up while the dodge recharges. On when our hotbars take the place of the game's bar, otherwise if you want it; with or without the word and the time. `/pad` > Hotbars. Not tried in the game yet
- Moving one of our hotbars no longer makes the others fall down
- **Group finder: story dungeons come first, and nothing is hidden any more.** Story and elite dungeons, and all kinds of scenarios, are in one list with headings. A row above it names every kind; left / right or a click goes there. Not tried in the game yet
- **"Own group only" says what it does:** only your group, or you alone, also in dungeons you are too high for. A dungeon that is closed only without it says so, and Cross offers to turn it on
- **Roles have the game's signs:** shield, sword and cross. Chosen ones are in colour, with a frame and a tick; the others are grey. Also in the question for your role, for wanted roles and in the party list
- The group finder shows beside its button what you will join and whether a role is missing, marks closed rows with a lock, and in the queue names what you wait for
- The question before joining says for how many you sign up, and no longer says "own group only" for PvP, which does not have that. When a dungeon has begun, the old choice is forgotten
- The door of a dungeon opens the group finder on the dungeon of that zone. Not tried in the game yet
- **Our map shows what the game's big map shows:** people and things with a quest for you (with their own sign for a quest you never did), shops, banks, ways to other places, dungeons, Agartha, champions and the markers you set on the game's map. Point at a spot to read the name of the place. The game never told its interface about these, so they are now read from its own list. What you switch off on the game's map is off here too. As on the game's map, people with quests show only when you are near them. Not tried in the game yet
- **`/perf record` before a dungeon, `/perf record stop` after it,** and there is a report of the whole run: frames a second in fights and outside, every hitch with what is known about its cause, and what our interface cost. In between you have nothing to do: it goes on through loading screens, deaths and a reload of the interface, a crash loses at most the last second, and it ends by itself after two hours or when you log out. No names and no chat are in it, only counts. Needs the addon Perf. Not tried in the game yet
- **A long fight no longer pushes whispers and group chat out of our chat window.** The window kept the last 300 lines of all tabs together, and a fight writes that in minutes. Now each tab has its own 120, and the messages of the fight go first
- **Our chat window costs less in a big fight.** Lines of a fight come in a few at a time, those nobody would see are not prepared, and a line that is already there only moves when new ones come. What somebody says is still shown at once
- **Our hotbars instead of the game's bar: the keys of the game's bar no longer work behind them.** Q, E, Z, C, Tab, Shift+1 to 3 and the fourth mouse button still used the hidden bar. Now they do nothing there unless you give them to a slot. Nothing is changed in the game: back on its own bar all is as before. Not tried in the game yet
- **Set the keys of a hotbar one after the other:** "Set its keys" beside each hotbar, then press a key for each slot, or Skip, Back, No key, Stop. A click on a slot's key changes only that one
- **Buttons of the mouse can be keys of a slot.** For the left and the right one you choose: attacks as in the game, attacks nobody, or what a slot holds. Windows, talking and setting down an ability stay as they are. Not tried in the game yet
- **A key that the game uses for something else:** the window says for what, and you choose: use it here, use it here and give the game's use another key, or take another. All of them are listed under "Keys", with "Give back"
- **The hotbars know the keys you have changed in the game,** and press those. Not tried in the game yet
- **Dodge can stand on a hotbar,** with a key of its own. Shift goes on working
- Your hotbar keys now work while your bags are open, and Ctrl or Shift held at the same time no longer changes what they do
- **Fewer presses are lost on the hotbars:** two slots pressed one after the other never turn the second into a quick item, a dodge works while an ability key is held, quick items no longer dodge while you walk, and `/` can be a key of a slot. After R (answer in the chat) the first letters reach the chat. Not tried in the game yet

## 0.1.0-pre.7, 2026-12-31

- **After a new contract you get our agents' window, on your missions.** The game opened its own there, which the controller cannot use. Ours also comes when the game's key or menu opens theirs; R3 still leads to the game's. Not tried in the game yet
- **One experience line that shows where the next ability point and skill point come**, as on the game's own bar: an orange mark for AP and a light blue one for SP, with the game's signs. A point that comes only after the next level has no mark yet. At the highest level the line is full, and below it stands how much experience is missing. This takes the place of the two lines below it; Settings, Health and casts, "Next ability and skill point" brings them back, or shows neither (`[Xp] Points`). Not tried in the game yet
- **Free camera, ready to be tried:** your character runs where the left stick points, also towards you, and the camera stays where you put it. A dodge goes where the stick points, even if you pull it round in the same moment, and walking with the keyboard is as in the game. Off; Controller > Camera > "Free camera: walk where the stick points". Not tried in the game yet
- **"How do you want to play?" shows three cards with pictures:** controller, our hotbars for mouse and keyboard, and the game's own look. The third has a tick for extra hotbars beside the game's bar. The hotbars are still on trial, and say so. Not tried in the game yet
- **The same choice is the first line of the settings,** with the controller and with the mouse. No chat command is needed. `/padmode hotbar` and `/padmode extra` now work from the controller, too
- **One window for the mouse:** settings, addons and hotbars are its three pages, with the explanation at the right
- **Pick up a controller, press a button, and you are asked whether to change to it.** "Always" does it without asking from then on. When the controller has been gone for 10 seconds, it goes back in the same way. Never in a fight, during a cast, in a cutscene or while you type; that first press does nothing in the game. Settings: "When you pick up a controller" (`PickUp`: 0 nothing, 1 ask, 2 at once). Not tried in the game yet
- **Less work at once when a quest is handed in, and while you change settings.** New lines of the quest list and of what you got come in over a few frames, and the quest list is no longer made anew for settings that have nothing to do with it. Closed windows give their memory back after half a minute instead of a minute. Measured in tests, not in the game yet
- **A shorter hitch when you open one of the game's own windows again.** The game threw the pictures of a window away each time it closed. The new setting `KeepPics` of Perf (Against stutter, "Open the game's own windows faster") keeps them. Off, and not tried in the game yet
- **The launcher can start the game by itself**, as soon as it is ready. Our panel there counts down from 3 before. To stay there this time, hold Shift, or L1 on the controller, for two seconds; the panel says so at once. It waits for an update of this mod, never answers a question or the licence, does not start with DirectX 9 chosen, and does not start again right after a game that ended within a minute. **Off:** "Start by itself" in the panel, or "Start the game by itself from the launcher" in the settings. Not tried in the real launcher yet
- The mouse beside these hotbars, also on trial: the pointer always there, clicks that do not attack, and the view with the right button held. Off until you switch it on. These are two settings now: "Clicks do not attack" and "The right button turns the view"
- **Beside these hotbars, Tab is the next enemy, and a click on somebody makes them your target.** Shift+Tab goes back. A click needs a pointer: hold Alt, or let the right button turn the view. Both only choose, they never attack, and your target stays until you aim at another. The potion is on 9. Two settings, on with our hotbars; with the game's own controls Tab and clicks are as ever. Not tried in the game yet
- **Extra hotbars, and the game's bar stays**, on trial: one to five hotbars for mounts, pets, items and emotes beside the game's own ability bar. They begin empty and take no key of the game until you give one to a slot. `/padmode extra`, or `/pad` > Hotbars. They keep their own things, apart from the hotbars that stand in for the game's bar; you can change over in their window. Not tried in the game yet
- **The window for these hotbars looks like the controller's:** a drawing of them to click a slot on, what goes there with pictures and in groups, and the slot's key drawn as a key, with what the game uses that key for. Not tried in the game yet
- These hotbars: the name of a slot no longer covers the hotbar above it, the numbers can be read while you move them, a "Done" button ends moving, and the game's bar is no longer seen beside ours for a moment at the start
- **Three new settings in Perf, all off, none tried in the game yet.** "Fewer fps behind another window": a cooler and quieter computer while you do something else. "Read a zone's files before they are asked": for quicker loading from a hard disk or a memory card, from the second visit on. "Read game files side by side (Windows)": the game's helpers no longer wait for each other at a file. Why, and what else was looked at: [ideas-2027.md](docs/client/ideas-2027.md)
- The quest window: the rewards of a quest and the line below them stay inside their frame

## 0.1.0-pre.6, 2026-12-31

- **The launcher no longer opens with Funcom's old news.** You see the picture and what you need to start. "Patch notes" still opens the page, and "Show news" in our panel or in the settings brings it back for good
- **New versions show up at every start of the launcher**, no longer only once a day
- **Pictures that show how to do a step of a quest are one button away:** Triangle, in the quest window and in the quest list on the screen. A line says when a step has one, and closing it leads back to the quest. They were hidden under More
- **A door that opens the group finder opens ours.** Until now it only came from our menu; the door of a dungeon, or the game's key, brought up the game's window
- **A contract for a new agent can be accepted with the controller**, and with the mouse. The game's window came up beside our bags, no button led to it, and our bags kept the clicks from it. The other windows of the game that ask something also take the mouse now
- **A fight no longer makes our chat window build all its lines anew for lines you do not see.** Each new line of the game's fighting messages did that, also while another tab was open. Now only lines for the open tab are drawn, at most five times a second. `/pad cost` counts the chat's lines too, which it left out until now. Not yet measured in the game
- **The sprint can be upgraded in our window for mounts and pets.** Its new page "Sprint" shows the six levels with their speeds, which one you use (Cross changes it), and the next upgrade: Cross shows its price, and only a second Cross buys it. R3 there opens the game's own purchase window. Not tried with a real purchase yet
- **How far the next ability point and skill point are**, as two short lines under the experience line: orange for AP, light blue for SP, with the game's signs. At the highest level they take its place. One that has nothing left to earn is not shown. Settings, Health and casts: "Next ability and skill point below it" (`[Xp] Points`). The experience is now read only when it changes, not twice a second. Not tried in the game yet
- **"Character select" and "Exit game" ask only once.** Cross twice in our menu, and you leave; the game's own window with its 15 seconds is answered for you. In a fight or in an activity of the group finder its countdown stays, and Circle ends it, also when the window opens in any other way. The line below that window is gone: Cross and Circle stand on its two buttons. Not tried in the game yet
- **Xbox button pictures.** With an Xbox-style controller the hotbar, the lines of help, our windows, the login screens, the launcher and the game's own hints show A, B, X, Y, LB, RB, LT, RT, View and Menu. They follow the controller, also when you plug in another one while playing. Controller > Buttons > "Pictures of the buttons" fixes them to PlayStation or Xbox. Only the pictures change, not what a button does. Not tried in the game yet
- **Create (View) alone does what the touchpad does**, as Xbox-style controllers have no touchpad: a short press, counted when you let go. Held with another button it does only what it did before. `Back=NONE` under `[Buttons]` turns it off
- **The game no longer freezes for good when you leave the barber shop.** The game's Flash engine cleaned up its memory while it was still giving up the objects of the closed window, and went round in circles. This clean-up now waits. It works with a controller and with the game's own controls, and has no switch

- **On trial: hotbars for mouse and keyboard.** One to five hotbars instead of the game's ability bar, each in a row, a column or a block (12 x 1, 6 x 2, 3 x 4 and so on), with its own place, size and keys: 1 to =, or those with Shift, Ctrl or Alt, or a key of your own for a slot. They hold abilities, potion, gadget, items, mounts, pets and emotes. **Off, and not tried in the game yet:** `/pad` > "On trial: hotbars for mouse and keyboard" makes them ready to be chosen. Nothing of the game's keys or settings is changed, so its own bar is back at once when you leave them. Needs one restart of the game after the update
- The mouse beside these hotbars, also on trial: the pointer always there, clicks that do not attack, and the view with the right button held. Off until you switch it on
- **Main menu:** Crafting is on the first page now, and Mission reports under Activities instead. "Return to Agartha" is at the bottom right, Chat beside it
- **Every setting of the addons has a name and a text that say what it is for.** The names of Perf spoke of how the game is made ("A frequent check done once"); now they say what a setting is about ("Smoother arrival of other players", "Uses less memory: sound"), and the first sentence says why you would want it. The commands and the short names (`arrive`, `soundroom`) are the same, stand small on the card, and everything you have set stays as it is
- **Perf begins with a page of its own, "Start here"**: whether everything is as recommended, the button that sets it, the fps on the screen and the fps limit. After it: Against stutter, More fps, Less memory, Simpler picture, For testing
- **With mouse and keyboard the settings have the same card as with a controller**, always visible beside the list: what a setting is for, what you may notice, what was measured, its default. It shows the line you point at or click, and before that what the page is about. The wheel scrolls it. Not tried in the game yet
- **On real Windows "Use the recommended settings" no longer switches on `consts` and `jobstacks`**, which are off there on purpose. The first question ("make the game run better") did so, too. If you have said yes to it on Windows, press "Use the recommended settings" once
- **Following with mouse and keyboard:** "Follow" is in the game's own menu for a player of your group, and `/padfollow` takes the friend you have chosen, or the nearest of your group. Before, `/padfollow` did nothing there and did not say so
- **Our own chat commands from a shell**, for developers: `tools/dev perf`, `tools/dev pad cost 60`, a configuration, one setting, or a whole measurement as a list that puts the settings back at its end ([docs/stage.md](docs/stage.md#commands-from-a-shell-toolsdev)). Part of the addon `stage`, off until you switch it on, and not in the release. It can say nothing in the chat and uses no command of the game but `/reloadui`, by its key and only in a calm moment; `/dev stop` ends it. Not tried in the game yet
- **Pictures of the game as it is**, for developers: `tools/dev shot`, `tools/dev pair cores` (a switch of Perf off and on, and where the pictures differ), and steps of the stage in a sequence, with ready ones in `tools/looks/`. They show everything, names and chat too, so they stay on this computer and a release with one is refused. With the game's own controls as well, where `page open perf` opens the small settings page. Not tried in the game yet
- The stage's `look` goes from the page of one addon to the next
- **Our interface does less while nothing happens, and in fights.** In our tests it calls less than half as many of its own functions, and has 1,401 elements after the start instead of 6,542. How many milliseconds that is in the game is not measured yet. Buttons, hotbar, casts, dodge, targets and pointer are looked after in every step as before. The windows that wait for something of the game to open (bank, shop, trade, prompts and so on) rest until the game says so; without such a word, as when another player starts a trade, ours comes up to 0.25 s later, 0.5 s in a fight
- **Settings, Controller and the window for the hotbar are made when you open them**, and let go again a while after you closed them. The first opening takes a little longer, about a hundredth or two of a second by our estimate; a loading screen or teleport has that much less to do
- **The small interface for mouse and keyboard** lets its windows go a minute after you closed them, and asks the game for the names of quest and zone only now and then, when an addon needs them
- **Closed windows are let go after one minute**, not five: one at a time, while you stand still, never in a fight. One that you open again and again stays five minutes. After a teleport within the zone all closed ones go
- **Fewer hitches in a fight**: the quest list writes only what has changed instead of making itself anew at every goal, which took up to 30 ms. Hotbar, rumble, key pictures and moved messages ask the game less often. Not measured in the game yet
- **`/pad cost`** in the chat measures for 30 seconds what each part of our interface costs (`/pad cost 60`: for 60), and says so in the chat and in `swlpad.log`. Until you type it nothing of it runs
- **The freeze when changing characters is repaired.** Its cause was our own switch "Names for crash reports only when needed" (`symbols`) in Perf: the game writes a small report of its own at the first change of character, needs these names for it, and got stuck. Found by trying the switches in groups; without this one two changes in a row went well with nearly everything else on. The switch is gone. If you had it on, nothing needs to be done, the old setting is ignored
- **The game could refuse to close** if it ended in the very moment in which `Watch` was looking at it. Rare, but found in a test of its own and repaired
- **A place where the game could stand still for good is repaired**: it could wait for a file that it had itself put aside and not asked for yet. Found by reading and shown in a test; whether anybody ever met it is not known, and it is not the freeze at changing characters
- **Installing with one line**, for Windows (PowerShell) and Linux; the same line again updates and keeps your settings. It is in the README, with what it does and how to read it first. `-Pre` takes test versions, `-Version` goes to one by its number, `-Remove` takes all out again. Not tried on a real Windows computer yet
- **The panel in the launcher says when there is a newer version.** It asks GitHub each time the launcher starts for the list of versions, and sends nothing about you, the computer or the game. "What is new" opens the page of that version. Settings > General > "Look for a newer version once a day" switches it off (`Updates=0`), and "Test versions too" also counts those (`TestVersions=1`)
- **"Update now" in the launcher.** One click and a short question; then a small window gets the new version from GitHub, checks it, closes the launcher, installs it and opens the launcher again, on Windows and under Linux. Settings are kept, and nothing starts by itself. If anything goes wrong, what you had stays or comes back, and the window says why and offers the line to paste
- **Steam Deck, prepared but not tried by anybody:** the line for Linux also finds the game on a memory card that is mounted elsewhere than Steam has noted, says on SteamOS to leave Steam Input on for the built-in controls, and can fetch the shader DLLs (`directx`). Steps for a first trial: docs/steam-deck.md
- **"Update automatically"**, a checkbox in the launcher's panel and in the settings, off until you switch it on. Then a newer version is installed when the launcher opens, checked as with the button, while the launcher stays open. It never holds up Start and never runs beside the game: if you start first, it is tried the next time. If it does not work, the old version stays and the button is there as before. Not tried in the real launcher yet
- **If an update fails half way, the installer for Windows puts everything back as it was**, also when a virus scanner takes a file away. `docs/windows-trial.md` says what a warning may look like; stopping is all right then
- The installer for Windows no longer takes the mark "from the internet" off the files it copies. Only after a double click in a downloaded zip can there be one, and Windows may warn then; the one line does not cause it
- The line for Linux waits until the game and its launcher are closed, instead of ending
- The version stands in the settings, in `swlpad.log`, in the launcher's panel and in the details of our DLLs
- The installer for Windows waits until the game and its launcher are closed, also if only a part changes that could be replaced while they run
- **The project is called SWL Enhanced now**, as it does much more than controllers. Names inside the game's folder (`swlpad`) stay, so settings and installs carry on
- **If the game ever stands still for more than 5 seconds, Perf writes down where**: `hang.txt` in its folder, while it lasts, so also when the game has to be ended. Only places in programs, no names and nothing from memory
- **A director for the README's pictures and films**, for developers: `tools/shoot`, with the addon `stage` ([docs/showcase.md](docs/showcase.md)). A card in the game says what to do, scene by scene; menus go by themselves, and what has to be played is played by you, with the tool pressing nothing. Create + D-pad up goes on, or `/take`, `/done`, `/again`, `/skip`, `/scenes` and `/cut`. A fight, loot, a conversation and a mission handed in are filmed from the first moment and the seconds before it. Names are hidden, the card is in no film, and nothing of the desktop can be. Not tried in the game yet
- The stage can take one step into the large map, the page of Perf and the groups of the Hotbar window (`look`), without choosing anything. If a button is still held when it is to begin, it waits now; before, it began and ended at once
- **Settings and Controller are two menus now**, both in the main menu under System. "Settings" has what everybody needs: size and text, sounds, health, party, quests, chat, map, loot, whose windows you use, and what the game itself shows. "Controller" has the buttons, targets, camera, sticks and pointer. Both list their kinds at the left, L1 / R1 change them, and show only a short list at the right. Triangle twice puts one kind back to default, a third time undoes that. Create + Options opens Settings. Everything you set stays as it is. Not tried in the game yet
- `/pad controller` and `/pad hotbar` open those menus, as `/pad settings` does
- **The hotbar has a window of its own**, on the first page of the main menu below Abilities. It shows a drawing of the bar with the same pictures and words as on the screen; choose a slot and it says in words which buttons it is, what is on it and what that does. An empty quick item no longer looks like an empty slot there: it says that nothing is in it yet, and how to fill it. Not tried in the game yet
- **What goes on a slot is chosen from groups** instead of one long list: abilities, potion and quick items, your bags, mission items, mounts, pets, emotes, targets, moving, windows, pages. L1 / R1 change the group, every entry has a sentence, and what is already on the bar says where. Mounts, pets and emotes can be chosen here too, not only in their own window. The buttons in the menu "Controller" use the same groups
- In that window Cross chooses, Square moves a slot (the two swap, also between pages), Triangle puts back its default, pressed again the whole page, and once more undoes that. Before, Cross moved, Square chose and Triangle emptied; emptying is Square in the list now
- Size, opacity, pages and dodge are its second tab, "Look". Settings and Controller have an entry that leads there. The dressing room moved to Activities
- **Enemies that you kill fall over when your blow lands**, not before: a new addon, Looks, with "Enemies fall when your blow lands", both off at first. The game already waits like this with the damage numbers. Only the picture waits, 0.6 s at most; health, target, loot and experience are as quick as ever. Players, bosses and what others kill fall as before. `/looks` says how often and how long falls waited. Not tried in the game yet
- **The challenges and the login rewards that the game opens after logging in come in our window.** Until now the challenges opened in the game's window, for the pointer only, and the login rewards in the game's with marks on it. R3 in our window still opens the game's
- **The game's tooltips stand beside our windows**, upper edges level, instead of hanging down from the middle over the health bar and the cross hotbar. Where a window left too little room, as the abilities, the auction house and crafting did, the tooltip covered the middle of it; those windows now move a little to the left when they open
- **Rumble in our menus is no longer late, and quick presses are no longer left out**: the click now starts with the press itself, not after the UI has answered. And a mistake of ours is gone that threw away whatever was playing if the game drew a picture at the wrong moment, hits as well as clicks. A step, a button and going back feel different, and holding a direction is fainter. It also works in the map, the chat, the quest list and the game's small windows
- **Rumble is clearly stronger, and each kind has a feel of its own.** It was too short for the motors to get going, and mostly on the weaker one of the two. Now everything short begins with a kick: a high tick for a step in a menu, a firm push for a button, a low one for back, two low knocks for "not possible". Hits on you fade away in one piece, a strong blow of yours has a low echo, a critical one a high echo, a dodge is a swish, a rare find is tap, tap, push. Shakes far away can be felt. **If you had raised a strength, set it back to 100 first.** Not tried in the game yet
- **Rumble has more to feel**: a quest done and a new level; and, off at first until they are tried in the game, your blows (weaker, usual, stronger, critical, without any list of abilities), the shakes of the picture, and your casts building up. Each group has a strength of its own and a row "Try it"
- A DualSense with newer firmware plays its motors in the finer way that Sony added later; `swlpad.log` says which. What begins after a rest is sent twice, as SDL does it
- For addons: `host->feel`, interface 8. Addons built for interface 6 or 7 go on working
- **"Only you tilt the camera"**, a setting under Controller > Camera (`KeepTilt`), on by default: while you play with a controller, the game no longer changes how far the camera looks up or down. It still did so when you came out of deep water, even with "The game moves the camera too" off. `swlpad.log` says when something else tilts the view, and also when the right stick does it while hardly out of its dead zone: then raise `LookDeadzone`. Not tried in the game yet
- **A first installation asks in the game how you want to play**: the game's own controls or the controller, and whether Perf shall make the game run better. Whoever has the mod already is not asked and keeps everything. `/padsetup` asks again, and whoever chooses with our button in the launcher is not asked. The keys `/`, F6 and F7 are now installed with the game's own controls, too. Not tried in the game yet
- **A button for the mouse, with the game's own controls**: small and dark, under the game's bar. It opens the addons, the settings and the help, can be dragged elsewhere and switched off. Each addon has its page with groups, explanations and the recommended settings there too, and a controller works in these windows. Not tried in the game yet
- **Our windows without a controller**: in controller mode `/pad` and the clicks in our windows and on the page marks work with the mouse alone too, for example while the controller is charging. While such a window is open the mouse neither turns the view nor attacks. Not tried in the game yet
- Windows: double-click `WINDOWS-install`, `WINDOWS-remove` or `WINDOWS-report`. The installer also finds the game without Steam or lets you drag its folder in, checks that the download is whole, and says clearly why if something stops it. The report is a text file for us, without names. Still not tried in the game on Windows
- On real Windows `consts` of Perf is off by default: it was only measured with DXVK under Linux
- The copies of our DLLs that run while you play lie in the game's folder (`swlpad/run`) instead of the one for temporary files, and are cleared away at the next start
- Removing also takes away the chat commands we wrote into `Scripts` and the notes of Perf. Your own scripts and addons stay
- Fixed: the line "the right stick rests at" could fill `swlpad.log` 20 times in one second
- **Make the shaders anew**, for a test or if something looks wrong: three rows in Addons > Perf > For testing, or `/perf shaders clear`, `clear all` and `restore`. It happens at the next start of the game; the old ones are put aside and can be brought back. Not tried in the game yet
- Two texts about shaders did not fit: the line at the top of the screen reached the edges of its ground, and in the window on the character list the button lay over the last words
- Addons can have rows in the settings menu that do something instead of a setting: `c` in `options.ini`
- An update of ours that makes shaders in another way is noticed now, and they are made anew. No such update has come yet
- **The controller in Funcom's launcher**: D-pad or left stick choose, Cross presses, Circle goes back or answers No, Square opens the options, the right stick scrolls. It never starts, accepts or answers anything by itself: a press counts only after everything was let go and the button was there for half a second, questions begin at No, and at the licence nothing is chosen until you choose. Off with `Launcher=0` in `swlpad.ini`. If the launcher is another version than the one it was made for, it does nothing and `swlpad_launcher.log` says so. **The loader changed: close the game and the launcher once.**
- Fixed, in the launcher: Cross, Square and all other presses did nothing, and the frame stood a little too high. The launcher's picture is stretched in height, by 2.5 %, which we did not know; now it is measured there at each start. Not tried again in the real launcher yet
- **A panel of ours in the launcher, where the advertising field was dead**: version, which controller is there, the hints, and a button "Play with: controller / the game's own controls", for D-pad and mouse. It also says when DirectX 9 is chosen, with which this mod does not work. If an advertisement does come, the panel leaves it free. Without a controller it is there too; `Launcher=0` switches it off. Not tried in the real launcher yet
- **The menu for another player is a window of ours**: whisper, trade, inspect, invite and whatever else the game offers for that player at that moment, in our look and size, with D-pad, mouse and Escape. It comes for your target, a member of the group, a name in the chat and a friend. R3 gives the game's own; Settings > Our windows > "Menu for a player" (`OurPerson=0`) goes back to it for good. Not tried in the game yet
- **Addons can have entries in that menu.** "Follow" is the first: with the addon on, choose a member of your group, Square, Follow. For others it is grey and says why: the game lets you follow only members of your group. For your own addons: `host->person` or `swl.person`, see docs/addons.md. Addons built before go on working
- **D-pad left / right also stops at other players**, outside a fight: the eight nearest within 30 m, mixed with enemies and people of the game in their order on the screen. Cross, or Square, then opens the menu for them, without aiming. Controller > Targets, `TargetPlayers`: no, yes, or only while no enemy is near. In a fight and in PvP nothing changes. "Player to the left / right" can be put on a button of their own. Not tried in the game yet
- After a teleport or a loading screen our interface is there in smaller steps: first the bars, then the large windows, one a frame. A window you open before that is complete at once. `swlpad.log` says how long it took. Not tried in the game yet
- `watch` of Perf also notes who has the game close and open all its windows, and under Linux why a thread stood still: no processor free, memory fetched from the disk, or waiting
- `nofreeze`, a switch of Perf ("No freeze when a shader is missing"), off by default and not tried in the game yet: while a shader that nobody knew of is being made, the game draws with another one, mostly the very same under another name, otherwise a plainer one for a moment. Nothing is left out of the picture. Needs `ready`
- `onesweep`, a switch of Perf ("Quicker closing of windows at teleports"), off by default and not tried in the game yet: at a teleport Flash looks through its memory once and not after each window
- `keepui`, a switch of Perf ("Keep the hotbar loaded at teleports"), off by default and not tried in the game yet: the hotbar and other windows that show only yourself are no longer closed and opened again
- `keepscene`, a switch of Perf ("Keep the hotbar loaded in cutscenes"), off by default and not tried in the game yet: the hotbar and a few other windows are only hidden during a cutscene, instead of being thrown away and made anew at its end. If a window of ours or a talk is open when the scene begins, only that window is made anew. The gauges of the weapons rest too, without a sound
- `mapback`, a switch of Perf ("Close the map without waiting"), off by default and not tried in the game yet: old pieces of the map are given back at the end of the frame, not while the game would have to wait for the drawing. Expect little from it, about 20 thousandths of a second at the end of a cutscene
- `nofreeze`, a switch of Perf ("A missing shader does not stop the picture"), off by default and not tried in the game yet: while a shader that nobody knew of is being made, the game draws with another one, mostly the very same under another name, otherwise a plainer one for a moment. Nothing is left out of the picture. Needs `ready`
- `onesweep`, a switch of Perf ("One clean-up when many windows close"), off by default and not tried in the game yet: at a teleport Flash looks through its memory once and not after each window
- `keepui`, a switch of Perf ("Windows stay at a teleport within the zone"), off by default and not tried in the game yet: the hotbar and other windows that show only yourself are no longer closed and opened again
- `keepscene`, a switch of Perf ("Windows rest during a cutscene"), off by default and not tried in the game yet: the hotbar and a few other windows are only hidden during a cutscene, instead of being thrown away and made anew at its end. If a window of ours or a talk is open when the scene begins, only that window is made anew. The gauges of the weapons rest too, without a sound
- `fetch`, a switch of Perf ("Shorter stops for missing files"), off by default and not tried in the game yet: while the game asks for the address of its file server, which it does again after each quiet minute, nothing has to wait for the answer any more, and a file it cannot go on without is taken as soon as it is there. Found in a pause on a teleport pad. `watch` also notes who holds the locks of the files and the downloads
- `mapback`, a switch of Perf ("Pieces of the map are put away without waiting"), off by default and not tried in the game yet: old pieces of the map are given back at the end of the frame, not while the game would have to wait for the drawing. Expect little from it, about 20 thousandths of a second at the end of a cutscene
- `unpack` and `outside` no longer have a picture unpacked just to learn how large it is
- `arrive`, a switch of Perf ("Smoother arrival of other players"), off by default: after a jump pad or near a crowd the people around you are made over several frames instead of all in one, possible enemies first, then the nearest. How many in a frame depends on how fast your computer is, so it stays smooth and on a slow one takes some seconds. In a fight all is as before. Its first two versions still made everybody at once too often; this third one is not tried in the game yet
- `physics` of Perf counts how long the game waits for its physics, and whether anybody was at work on it; `reads` which files the game reads itself while the picture stands still
- `splash`, a switch of Perf ("Make the teleport picture in one size"), off by default; its first version made the stop 50 ms longer under Linux, this one is not tried in the game yet: the large picture is no longer also made in ten smaller sizes that nobody looks at
- `outside`, a switch of Perf ("Keep drawing while a zone loads"), off by default and not tried in the game yet: while a zone loads, helpers no longer keep all drawing locked while they unpack
- For developers: `test/all.sh --near` and `NEAR=1 tools/ship` run only the tests a change can have touched, by what each scene of the UI really enters ([docs/development.md](docs/development.md#everything-before-an-install)). Two runs of a scene are now the same frame by frame, and `test/all.sh` draws no pictures any more, which was about half of its work
- For developers: `findchat` is ten tests now (`test/wine.sh finds` runs them all), so a second try repeats only the part that failed
- For developers: a test of the DLL can no longer pass with an older build: `test/all.sh` builds if `build/` is not from the sources as they are now, `test/wine.sh` refuses
- The tests end what Wine leaves behind. 63 such programs had filled 44 GB of swap on the computer they ran on, and the game stuttered while its memory came back from there
- Fixed: long lines of `/perf` in `swlpad.log`, such as those of `lockwait` and `lumps`, ended after 511 letters. What follows now stands in further lines that begin with the name and "more"
- **"Preparing shaders" counts all that is left**, goes on where it was in the next loading screen instead of starting at 0 again, and says how long it will take. The same number is in the log and in `/perf shaders`. It counted only a part before, so near the end there always seemed to be about 32 left
- **On the character list the game waits for the shaders** (with `ready` of Perf on): if some are left when you press play, a panel shows the progress, and you enter by yourself when they are done. Cross, or Enter on the keyboard, goes on without waiting, Circle goes back to the list. Not tried in the game yet
- Chat: links that players keep in script files, with single quotation marks or with the brackets around the link, are links now too. If a name in brackets is none, `swlpad.log` says how it was written, never what was said
- Fixed: `/perf config load` could stay without an answer. If the configuration is set already it says so at once, and all switches are written in one go, so Perf cannot start with half of them
- Changing settings waits while another program writes `addon.ini`, and nothing of that file can get lost. If a click in the settings menu cannot be written, the log says so. Before the first change since the start of the game the file is kept as `addon.ini.bak`
- **`lumps` is no longer recommended and off for somebody new**, until it is measured in the game again; whoever switched it on, or used "recommended", keeps it, and "recommended" now switches it off. It could shift a little what can be aimed at: with another step of detail a thing has a slightly other outline, and the crosshair and the game's search for what is in view go by it. That is repaired: it now only touches what is farther away than anybody can be aimed at, 65 m and more, and farther when you zoom out, and it puts nothing off right after the camera leaps to another place. So it may do less than before. What is left over is in `docs/performance.md`
- **"Even camera turn"**, a setting under Controls > Camera (`EvenCamera`), on by default; whoever has `EvenCamera=0` in `swlpad.ini` keeps it off: the right stick turns the camera by the same amount in every frame. Until now a frame got one, two or three small turns, which looks like stutter though the frames come evenly. Speed, dead zone, curve and inversion stay as they are, and after a long frame the camera no longer jumps round. Nor does it, with the setting on or off, if you hold the stick while the game takes no turning and then does again. With it on or off, `swlpad.log` says how even the turning is
- `/perf heaps` (who holds the memory) is a tool for developers now and off: it could crash or freeze the game, rarely and only in the moment of that command. What we found is repaired, but it still makes the game stand for moments. None of the switches do this
- Perf: `c_rest_ms` in `perf.csv` was about twice too high. Older lines cannot be compared with new ones in this column
- Perf, `copies`: a new way, on by default while `copies` is on (`CopiesEarly`): the fetching is done while the main thread waits anyway. The log now has the time both threads stand, with and without. Not measured in the game
- `stacks`, a switch of Perf ("Uses less memory: Wine (Linux)"), off by default and not tried in the game yet: about 88 MB more room for long sessions under Proton. Only with a Proton it was tested with; with another one it stays off and says so
- `pointer`, a switch of Perf ("Less work for the mouse pointer"), off by default and not tried in the game yet: the game asked its windows three times a frame what is under the mouse, also when it rests
- `held`, a switch of Perf ("Keep models together between frames"), off by default and not tried in the game yet: the step in which both busy threads stand still gets a little shorter
- `odds`, a switch of Perf ("Two small shortcuts in drawing"), off by default and not tried in the game yet
- `/perf heaps` could crash or freeze the game if another part of it gave up a heap of Windows in the very moment we looked into it. Rare, and only in the moment of that command; none of the switches do this. Repaired
- Fixed: `ready` could keep a shader made without its options for good, if the list of the game was just changing. None was found among 9,242 shaders of one computer. One wrong bit in its file threw away all behind it
- **`ready` also makes shaders nobody has met yet**. First what makes the picture stand still: 4,277 for materials of the game that its own file has in no light, the kind that was missing in New Dawn, and 10,412 with another light, the kind of Kaidan and the Blue Mountain. Then 28,732 for `instance`, and last a long list of rarer ones. Each different one once, the likeliest first. Before the login, at the choice of characters and in loading screens, going on where it stopped, never while you play. They are in `variants.bin`; with less than 2 GB free on the disk only the first ones are made. Tested outside the game, not yet in it
- `ready` tidies up its two files at a start when more than a tenth of one is of no use any more, such as shaders that were made again after an update of the game. Never while you play, and what it made ahead of time only at the second start with the same game files
- Fixed: `ready` took a shader for damaged and made it again when its file could not be read for a moment, and the log said at every start that shaders are made anew though they had been long ago
- Fixed: while the game loaded files or waited for shaders, `/perf ab` could end with "please restart the game" and Perf could not be renewed, with `starts`, `shipped`, `ready` or `shaderroom` on
- Fixed: `gather` could do less and less in a long session, as its limit of 128 MB was never given back
- **Recommended is now what we play with ourselves**, and it is on for somebody new: 24 switches more, among them `lumps`, `ready`, `nofreeze`, `arrive`, `keepui`, `keepscene` and those that save memory. Most are tried in the game but not measured one by one; their cards say so. On real Windows `consts` and `jobstacks` stay off. An update does not change what you have set
- **`latent` is recommended again, and on for somebody new.** It changes who can be targeted (next point), but a smoother game is worth one frame of delay to us. Its card says what it costs
- **`latent` changes who can be targeted**, which we did not know: who comes into view is seen by the game one frame late, and who goes behind a wall counts as seen two to four times as long as without it, also for the crosshair. Found by a test with the game's own code. Without it the game has about 3.5% fewer frames. The card in the settings says so, and the rule for all switches is in `docs/performance.md`
- Perf has room for 128 switches instead of 64. Your saved configurations and results are read as before. With many switches on, long configurations, long lines of `results.csv` and the column `switches` of `perf.csv` (until now cut after 200 characters) are no longer cut, and a long list in the chat takes several lines
- `watch`, under For testing in Perf ("Record what causes a hitch"), off by default and not tried in the game yet: when a frame takes longer than 33 ms it writes into `frames.csv` where in the program the game was. `tools/frames` adds it up
- `lists`, a switch of Perf ("Quicker clearing away of old scenery"), off by default and not tried in the game yet: short lists are put in order without the work of long ones, and a model that goes is found in the lists of all models eight entries at a time. The lists come out the same to the byte. The log says what a change of zone would have cost without it
- `told` ("Look only at scenery with news"), off by default and not tried in the game yet: the game no longer asks thousands of groups in every frame whether anything is new with them. Leave `news` on for a long trip first; it should say "nobody told: 0"
- `tide` ("Skip the wait for water in view"), off by default and not tried in the game yet: near water the game waits for the graphics card a little less
- `sunglow`, a switch of Perf ("Skip the wait for the glow of the sun"), off by default and not tried in the game yet: the game no longer stands still, up to a quarter of a second, to learn how much of the sun can be seen; its glow can follow a few frames late
- `letgo` of Perf counts the pictures that the interface gives back while the game draws, and `c_gpuwait_ms` in `perf.csv` now includes the wait for the sun
- `cold` ("Time the waits for memory") changes nothing: it finds out whether fetching the things to draw beforehand would help
- `points`, a switch of Perf ("New meshes prepared without the drawing lock"), is gone again: tried in the game, it had nothing to do, as the game's files bring the finished result. If you had it on, nothing needs changing: the old setting is passed over, also in saved configurations
- `lockwait` ("Time the waits for drawing") changes nothing: it says who waits for whom, and how much of it falls into long frames
- `lockwait` no longer keeps other switches of Perf from going off while the game loads, and it leaves no way into our DLL behind when it is off
- `lumps` also counts how many things go back to the detail they had less than 10 seconds before, and says what was in it when its look at all things took over 5 ms
- `downloads`, a switch of Perf ("Less processor use during downloads"), off by default and not tried in the game yet: while files are downloaded the game asked for them some 100,000 times a second on up to half of the processors. Now one thread sleeps 1 ms in each round. With `Record` on, `perf.csv` and `/perf` count this with the switch on or off
- `checks` also leaves out a question to Windows about the memory of the game, once in every frame
- `gather` ("Tidy the memory while loading (Linux)"), off by default and not tried in the game yet: while a zone loads, Linux puts the memory of the game into large pages, which the processor finds quicker. Under Windows it does nothing and says so
- `/perf` and the column `half_pct` say how much of the time the other half of the drawing thread's processor core is busy
- `steps` ("Take memory in large pieces (Linux)"), off by default and not tried in the game yet: from the next start on, the game takes memory 2 MB at a time, so that Linux can use large pages at once. It rests by itself when addresses get short. Under Windows it only asks less often
- `ready` knows 435 more shaders, from first visits to Kaidan, Seoul, New Dawn, the Blue Mountain and others
- Our interface asks the game for much less while nothing happens. The quest list and the names of zone and quest are asked for when the game says that something has changed, and otherwise only now and then. Whether your character is still there is asked twice in a step, not eight times. New subtitles are found in the game's own list, and the file with the presses is only taken apart when it is new. Presses arrive as fast as before
- `views` waits less for memory: the compiler had joined four numbers in a way that made the processor wait. Same answers
- `ready` knows 283 more shaders, from first visits to Kaidan and Seoul
- Fixed: no tooltips in the bags, the character window, the shop and others while you aim. It was the same fault as in the chat; all windows open them the safe way now
- Fixed: the tooltip of an item in the chat, and Cross to compare it, never showed. The game closes every tooltip at birth while you aim, and our chat is used while aiming goes on. The loot window and the row of effects had the same fault
- `ready`, a switch of Perf ("Prepare shaders before you need them"), off by default and not measured yet: a second process makes the shaders this computer has used before, and those `instance` will need, and keeps them on disk
- `starts`, a counter of Perf ("Count files that wait their turn"), under For testing: whether the game holds back files while the helpers that load them have nothing to do. It changes nothing
- `news`, a counter of Perf ("Count scenery with news"), under For testing: whether the game could be told what is new instead of asking thousands of groups in every frame. It changes nothing
- `/perf` says how many things the game looks at to find what is visible, how many questions it asks the graphics card for that, and how many of them hide something. `perf.csv` has seven more columns for it, beginning with `vis_`; the old table is kept as `perf.old.csv`
- `groups`, a counter of Perf ("Count things that are drawn alone"), under For testing. It changes nothing
- Our own UI files are stored unpacked, so the game has 4 to 6 ms less to do when it loads them. They take about 1 MB more on the disk
- `bones` ("Less work when monsters appear"), off by default and not tried in the game yet: the moment in which many people or monsters appear at once may be up to 4 ms shorter
- `texts` ("Uses less memory: game texts"), off by default and not tried in the game yet: the game no longer prepares all of its 395,000 texts when it starts, only those that are shown. About 68 MB less. Counts from the next start of the game

## 2026-12-29, the store counts what it really holds

- **`store` held about ten times the memory it said**: 170 MB where it counted 16, and 4 to 5 MB more each minute in a busy place. The game's own numbers for the size of its files, which we trusted, are far too small for some kinds. Now it counts what they really take, main memory and graphics card, and no longer keeps textures that are only read to make something else, or lists that hold many other files. So `StoreMb` now means what it says
- `StoreMb` is 128 for somebody new, instead of 256. **If you set more, set it to 128**: the same number now keeps less, but the old one was never meant to be this much
- `/perf` and `memory.csv` say what kinds of files the store keeps

## 2026-12-29, items in the chat

- **Items that others link are links in our chat too**, in the colour of their quality. Up and down choose a line, right goes to its items, and the game's tooltip appears; Cross puts what you wear beside it. With the mouse, rest on one, or click to keep the tooltip open. Scrolling is on the right stick
- Left goes to the name of who said it: Cross there offers to whisper, and the player menu
- Shared builds are links as well. Cross asks and then puts the build with your sets, never over one of yours
- Bags: Square > **Show in chat**, or Ctrl and the right mouse button, puts an item into your chat line. You write the rest and send it
- Ctrl and the right mouse button in the game's own bags, and "share" in its window of saved sets, put the link into our chat line too. Before, it went into the game's hidden line, which then took what you typed
- A new line no longer moves the one you are reading
- The game has no links for missions, lore, achievements or the map, so there are none here ([docs/chat-links.md](docs/chat-links.md))

- **`shipped` also brings most of the shaders that are not in the game's file**: they differ from one that is there in the place of one texture, so a few numbers are changed instead of compiling for 30 to 100 ms while you play. Of the 27 shaders that held up the drawing on a tour through five zones it would have brought 26
- **`/perf shaders`** says which shaders the game had to make itself although `shipped` or `ready` was on. With `ready` they are kept for the next start; in any case they are written into `missed.txt` in the addon's folder: send it to us, and the next version makes them beforehand for everybody
- `shaderroom` also gives back the 2,560 shaders of the colour correction, 25.6 MB: it had refused their source because that includes a file from a subfolder
- `ready`, a switch of Perf ("Shaders made before they are needed"), off by default and not measured yet: a second process makes the shaders this computer has used before, and those `instance` will need, and keeps them on disk. Somebody new gets the shaders others needed made before the first login, from a list that comes with it; `/perf` and the log say how long the drawing thread stood for shaders

## 2026-12-29, a softer loot list

- The dark ground behind the list of what you got fades out to the right instead of ending at an edge, and is one piece for all lines
- **When its time is up the lines fade one after another**, from the top down, and the ground goes down with them. What is left never moves. If something new comes meanwhile, whatever is still there comes back and goes on adding up
- **"Move the HUD" shows an example list**: invented things of several qualities, shards and XP, with as many lines and as wide as your settings allow. What you really get meanwhile waits and is shown afterwards, for its full time

## 2026-12-29, the old zone goes before the new one comes

- **`store` let the files of the old zone go bit by bit while the new one was already loading**, so for a while both were in memory, and the game does not give such room back. That was a mistake of ours: the game tidies up in several rounds when a zone has gone, and stopped after the first because we did not tell it what we had let go of. Now all of it goes in the loading screen; 32 MB of what several zones use stay. While playing nothing changes. Coming back to a zone loads its files again. Tested on the game's own code outside the game, not yet in it

## 2026-12-29, nothing written down unless you want it

- **Perf no longer records how the game runs unless you ask for it**: `Record`, "Write down how the game runs", under Measuring, off for everybody who has not set it. **If you have been recording, switch it on once.** With it off no tables are written and nothing is counted for them. `/perf`, `/perf show` and the comparisons work all the same: they count from the moment you ask
- The free memory, which `store` needs to know, is counted at each change of zone and otherwise more seldom while there is plenty, if Record is off

## 2026-12-29, what a zone leaves in memory

- `/perf` also says how much memory the game holds, how much of it is in use and how much is empty, what is still free, and what the last change of zone added
- `perf.csv` has a line at each change of zone and 15 and 60 seconds after it, and 28 new columns at the end: the highest use in between, what is really empty, and how thoroughly the game tidied up after the old zone. `memory.csv` is new: which part of the game holds how much. All only counted, nothing is changed
- Zones have names beside their numbers: in `/perf`, in `results.txt`, and in a last column of the tables
- `store` counted the game's buffers for files as if they lay in its main memory, and forgot what each block costs besides, so what it took for empty was a little wrong either way

## 2026-12-29, more free addresses

New switches of Perf, off by default and not yet tried in the game ([docs/client/addresses.md](docs/client/addresses.md)):

- `symbols` ("Names for crash reports only when needed"): the game reads the names of all its functions at the start and keeps them, about 100 MB. This lets go of them once; a crash report reads them again
- `soundroom` ("Less memory set aside for sound"): the sound begins with 64 MB instead of 100 and takes more if it needs it. Counts from the next start of the game
- `jobstacks` ("Less memory set aside for helpers"): the workers of the game's job system get 1 MB of stack each instead of 2. `/perf` says how much of it they used at most. Counts from the next start of the game

## 2026-12-29, 46% more frames

- All switches of Perf together against none: 92.6 to 135.2 frames per second in Agartha, +46.1%, with `latent` on ([docs/performance.md](docs/performance.md)). One place, one computer
- **Perf is on for somebody new, with 26 switches**: those that were measured or looked at and found good, `store` with 256 MB. Your own settings stay as they are
- The README has the numbers, also those for memory
- The cards of `instance`, `shade`, `consts`, `twice`, `math`, `distances` and `shaderroom` say what was measured

## 2026-12-29, free memory counted properly to the end

- Perf stopped counting the free memory anew below 700 MB and only followed the changes. That missed part of them: it said 418 MB when 209 were left. Now it counts down to 160 MB, so `store` also notices in time

## 2026-12-29, no error where there is none

- The addons window said "Stopped by an error" for a moment after a setting was changed, while the addon started anew

## 2026-12-29, a calmer warning about memory

- Watch warned of a crash as soon as less than 350 MB were free once, which happens for a moment while a zone loads. Now less than 300 MB must be free for three measurements in a row, and it says how much is free and when a restart makes sense

## 2026-12-29, shaders the game has already

- `shipped`, a switch of Perf ("Ready-made shaders used, not made again"): the game comes with ready-made shaders, but refuses those for the shapes of nearly all models because of a check value that is out of date, and makes the same ones again while you play. This takes them from the game's own file. In the test 0.03 ms instead of 11 to 142. It helps where you have not been before. In the game it used 122 of them in two zones, 0.49 ms each. Recommended, but off until you switch it on
- `shaderroom`, a switch of Perf ("Shaders not in use are forgotten"): the game keeps about 36,600 shaders in its memory, 216 MB, and uses one or two thousand. This gives the others back; one that is wanted later comes from the file. In the game 13 MB were left of 226. It keeps its way to the file when Perf starts anew, is replaced or switched off; before, the game made the missing ones again then, with long hitches. Off until you switch it on
- `store` keeps things of the zone you are in, and those several zones use, before those of other zones. It no longer stays empty when addresses are very short but the game has much free inside its own memory, lets go in small parts unless memory is short or the zone has just changed, and may hold 16,384 things instead of 8,192. The log says how many of those that came back were from another zone. Not tried in the game yet
- `perf.csv` has three new columns at the end: how many shaders the game holds, how much memory they take, and how many were used
- New shaders are saved every six minutes, not only when the game ends as it should, as we had written

## 2026-12-29, a window for the addons

- **Addons have a window of their own**: main menu > Addons, or `/padaddons`. It lists them with a line about each and whether it is on, off, stopped or kept off; Cross opens the page of one. The tab in the settings is gone
- **Every setting of every addon has a card**: what it does, what you may notice, what was measured and where, whether it is recommended, and its default
- The settings of an addon can be in groups. Those of Perf are: Recommended, Against stutter, More frames, Other looks, No gain found, Measuring. Each row shows the short name (`texkeep`, `keepblocks`, `lumps`) that the commands and these notes use, and the titles are new
- **"Use the recommended settings"** on the page of Perf switches on what was found worth it and off what was not, or is not tested yet. It asks first, can be undone while the page is open, and leaves matters of taste alone. All switches are still off for somebody new
- Settings can be changed while an addon is off
- For authors: `cards.ini` beside `options.ini` holds groups and texts, see [docs/addons.md](docs/addons.md). Addons without it work as before. A default now has one place, the third field in `options.ini`: what `addon.ini` does not name is as it says there

## 2026-12-29, distances and sums

- `distances`, a switch of Perf ("Faster: distances of all things fetched in one go"): in every frame the game looks how far away up to 5,000 things are, and mostly waits for the memory. With this it is fetched beforehand. The game works everything out itself, so nothing looks different. Off, not tried in the game yet
- `math`, a switch of Perf ("Faster: slow calculations replaced by quicker ones"): five calculations for particles, bones and places, only for drawing, with the same result to the last bit; it checks that itself before it goes on. Off, not tried in the game yet

## 2026-12-29, less waiting while both threads meet

- `asked`, a switch of Perf ("To be measured: finished models checked less often"): in every frame the game asks for every model whether all its textures are there, even long after they were. With this a yes holds for up to 8 frames; whatever is not ready yet is asked about in every frame as before, so nothing appears later. Off, not tried in the game yet
- `copies`, a switch of Perf ("To be measured: the state of moving things fetched in one go"): what the game copies for its drawing thread in every frame is fetched from memory beforehand. The game copies everything itself, so nothing looks different. Off, not tried in the game yet
- Both save time in the part of a frame in which the main thread and the drawing thread cannot work side by side. What else takes the main thread's time: [docs/client/mainthread.md](docs/client/mainthread.md)

## 2026-12-29, new scenery in smaller steps

- `spread`, a switch of Perf ("Less stutter: new textures over several frames"): when textures arrive from the disk, the game unpacks all of them within one frame. In a recording of three minutes of running that made 22 steps of 7 to 18 ms, and 12 of the 19 longest frames had one. With this it stops after about 3 ms a frame and goes on in the next. Off, not tried in the game yet
- `store`, a switch of Perf ("Less stutter: unused files stay in memory a while"): the game has a store for files it may need again, but through a mistake in it everything is thrown away at once. This repairs it, with a limit of 128 MB. Off, not tried in the game yet
- `texkeep`, a switch of Perf ("Less stutter: textures stay on the graphics card"): textures the game lets go of stay on the card, up to 512 MB, so that coming back to a place does not unpack them again. Off, not tried in the game yet
- `trim`, a switch of Perf ("Long sessions: give back unused memory at a zone change"): the client keeps memory it has freed for itself and almost never returns it. This calls its own clean-up after each change of zone. In the test it returned anything from nothing to 88% of what was free. Off, not tried in the game yet
- `perf.csv` has five new columns at the end: what the client's own allocator holds, how much of it is in use, and how much a clean-up would return
- The small display of Perf says how many players are nearby and how many are hidden, while `crowd` is on
- `tree`, a switch of Perf ("Less stutter: new scenery sorted in without needless steps"): when much comes into view at once, the game goes through the same long lists again and again without finding anything new. This leaves those rounds out; the result is the same to the bit. In the test 2,000 new things take 0.6 ms instead of 12. Off, not tried in the game yet
- `store` may now keep up to 768 MB (`StoreMb`, still 128 unless you change it). When addresses get short it makes itself smaller step by step, and grows again when there is room, instead of stopping altogether; then it also makes room at a change of zone
- `lumps` did not start while `checks` was on, which it nearly always is. A new test now turns all switches of Perf on at the same time, in both orders
- `lumps`, a switch of Perf ("Less stutter: scenery changes its detail over several frames"): what is in the picture already changes to more or less detail about 100 things a frame, not all at once. Nothing appears later than without it. Off, not tried in the game yet
- `onceonly`, a switch of Perf ("To be looked at: colours of a thing worked out once, not twice"): the game puts the numbers and textures of each part of a model together when it sorts what it will draw, and once more when it draws it. This leaves out the second time where it is certain to be the same; whatever moves by itself, lies on the ground or could change in between is always done as before. Less than 1.4% in busy places. Off, not tried in the game yet
- `keepblocks`, a switch of Perf ("To be looked at: colours of a thing kept while nothing changes"): the game puts these numbers together anew in every frame, though 97 of 100 times nothing has changed. This compares everything they are made of and keeps them if it is the same. About 1.5 to 2.5% in busy places (estimate). Off, not tried in the game yet
- `blocks`, a switch of Perf for testing: counts whether `keepblocks` would have been right each time. It changes nothing and costs time. Its count of builds a frame was always 0, as was that of `onceonly`; repaired
- `unpack`, a switch of Perf ("Less stutter: large pictures unpacked on another core"): the ground and some walls come as PNG or TGA, which held up drawing for 3 to 21 ms each. Two threads of our own unpack them now, and until they are ready the thing looks as it does while the disk is being read. Off, not tried in the game yet
- Measured in the game: `latent` +3.5% (1.7 to 5.3), `sparks` +2.3% (0.6 to 4.0, its own times explain only a part), `ahead` and `crowd` no clear difference where they were tried
- Tests: after a change only those run again that depend on the changed files, two instead of 112 for a switch of Perf; and a quick run for small changes. See [docs/development.md](docs/development.md)
- A chat command of an addon now also gets the word `none`: `/perf config load none` and `/perf ab none now` did not work

## 2026-12-29, particle effects

- `sparks`, a switch of Perf: what particle effects need is fetched from memory beforehand, for several effects at once. The game does all its work itself, so nothing looks different. Off, not tried in the game yet
- Why particle effects cannot be spread over several cores: [docs/performance.md](docs/performance.md)

## 2026-12-29, lighter windows

- **Our larger windows are built when you open them for the first time**, no longer all at the start: bags, bank, crafting, auction house and mail, character, abilities, dressing room, inspection, quests, agents, pets, group finder, trading, daily rewards, cabal and friends, achievements and lore. In the test the UI starts with 2,504 elements instead of 15,713. The game goes through every element, also hidden ones, whenever a window starts or stops something that moves, which was a part of the hitches while running
- **And they are taken away again** once they have been closed for five minutes, or for one minute while more than four of them are there: one at a time, outside a fight and with no window open. Opened again they start afresh, as after loading the UI. The group finder and the lore window stay, because they keep track of things while closed
- **Addons no longer switch themselves off after a game that was closed early.** Closing the game before an addon had run for 120 frames looked like a crash, and the addon stayed off until it was switched off and on. Now it gets a second try; only two starts in a row that end early keep it off
- **The real reason was Funcom's launcher:** it loads our DLL too, started the addons, never showed a picture, and ended when the game began. There our DLL now does nothing at all, so no addon is kept off because of it, and the launcher does not read the controller
- **When addons are kept off after two such starts, you are told and can turn them on again with one button:** a line on the login screen, and a question once you are in the world. Settings > Addons shows "Kept off", and Cross there turns a single one on

## 2026-12-29, the list of everything that can be drawn

- `ahead`, a switch of Perf: in every frame the game goes through all groups of things it can draw and waits for the memory at each, about 1 ms; this fetches them in one go. Off, not tried in the game yet
- Why visibility cannot be spread over several cores, and what a frame of the drawing thread is made of: [docs/performance.md](docs/performance.md)

## 2026-12-29, the main thread and crowded places

- `walk`, a switch of Perf: the game looks through the list of all text fields in every frame; this lets the processor fetch them beforehand. Off, not tried in the game yet
- `crowd`, a switch of Perf: only the 12 nearest other players are shown. Your group, your targets, whoever targets you, characters of the game and enemies always stay, and nobody is hidden where players may fight each other. Off, not tried in the game yet
- Perf's `people` never did anything, and never touched enemies: its description says so now
- What the long frames while running are made of, and what one other player may cost: [docs/performance.md](docs/performance.md)

## Without a controller (not yet tried in the game)

- **The game's own controls:** Settings > Controls > "Play with the game's own controls", or `/padmode`, turns everything for the controller off and gives you the game as it is without us. The core, the addons and their commands, and the lines about updates stay. `/padmode` brings the controller back. It works while you play, both ways. Needs one restart of the game after this update. See [docs/native.md](docs/native.md)
- What the mod changes in the game's own settings is noted first, for each character, and your own values come back when you switch
- A small second UI with a page of settings for the mouse (`/pad`): updates, less stutter, addons with their options
- The installers ask at the first installation whether you play with a controller. `./install.sh native` or `.\install.ps1 -Native` answers it
- `Mode` in `swlpad.ini`: 0 the controller, as before; 2 the game's own controls

## 2026-12-29, the stutter once a second

- **The regular stutter came from our UI, and is meant to be gone.** With it loaded, the game's Flash engine stopped the game for about 60 ms every 0.7 to 1 second to clean up its memory. Found by measuring in the game: 72 long frames in 30 seconds with our UI, none without.
- Our UI no longer makes the kind of leftovers that only this clean-up can remove, each time it asks for the controller's state
- **The clean-up waits until you stand still**, outside a fight and with no window open, at most once a minute; only after ten minutes, or with very much to clean up, it no longer waits. Settings > For testing > "Less stutter: clean up while standing still" (`SmoothUI`), on

## 2026-12-28, measuring how the game runs

- **The addon "Perf":** frame rate, 1% low, long frames and the processor time of the two busiest threads, on the screen or with `/perf`. Every 30 seconds it writes a line to a table, also with memory, handles and the length of the game's Flash lists, to find out why the frame rate falls while you play. `/perf ab <switch>` compares with and without a change and says honestly if there is no clear difference ([docs/perf-addon.md](docs/perf-addon.md)).
- Comparisons take out what merely drifts, so a real gain is also found while the frame rate falls; only the frame rate decides; they say beforehand how small a gain they can show, and warn when a limit holds the rate. `/perf ab long`, and the ready configurations `speed`, `lean` and `faster`. A plan for a first evening is in [docs/perf-addon.md](docs/perf-addon.md)
- **Its first three switches, all off:** the busiest threads on the fast processor cores, visibility answers sent at once (a control: under DXVK it should change nothing), and a frame limit. Sets of switches can be saved, loaded and compared
- **The game's ability bar leaves a timer running after every dodge**, also while it is hidden, and they add up while you play. "End leftover timers" (settings: Dodge, off for now) ends each once you can dodge again
- `hash`, a switch for quicker check values of render states
- `shade`, `lampfar` and `passes`, switches of Perf: no lamp shadows of figures that are out of the picture, or far away, and how long each part of a frame takes. Not tried in the game yet
- `twice`, a switch of Perf: large fixed models go into the depth of the picture once instead of twice. Not tried in the game yet
- `checks`, `box` and `consts`, three more switches for the drawing thread
- Addons: interface 6, with `rest`. DLL addons have to be built again

## 2026-12-28, fifty-fifth round: updates that load themselves

- **A new UI loads by itself.** When a new version is installed while the game runs, our UI reloads as soon as you stand still, outside a fight, with no window open. No `/reloadui` any more. Needs the controller to be on.
- **A line at the top of the screen** says when the UI, the controller core or an addon was updated or reloaded, when a new UI is waiting for a quiet moment, and when an addon's new version does not start.
- Both can be switched off: Settings > For testing ("Reload this UI by itself after an update", "Say when something was updated").

## Following (addon, not yet tried in the game)

- **Follow a member of your group** (addon, off at first, not yet confirmed in the game): the game has a hidden `/follow` of its own. It can now be started from the hotbar, with Square in the player menu, from the target menu or with `/padfollow`. A sign shows whom you follow; any press, a fight, a window, a loading screen or the time limit ends it.

## Rumble (addon, not yet tried in the game)

- **Rumble**, off by default: the controller is felt when you are hit (by how much), low on health in a fight, die, dodge, can dodge again, or find something rare. DualSense by cable and Bluetooth, and Xbox-style pads. `/rumble test` plays every pattern and says which one. Ideas and plan: [docs/rumble.md](docs/rumble.md)
- For addons: `host->rumble`, with interface 6. Addons of your own must be built again

## 2026-12-28, fifty-fourth round: quick items, mission items and autorun

- **An empty quick item says which one it is:** QUICK 1, 2 or 3 on its hotbar slot.
- **Bags: a page "Mission"** with the mission items, which the game keeps in a bag of their own and which were nowhere to be seen. Cross uses one, Square puts it on the hotbar.
- **Bags: Square > "Quick item..."** makes any usable thing, mission items too, quick item 1, 2 or 3, shows what is there now, and takes it off again.
- **Autorun with L1 + the left stick**, as in Final Fantasy XIV: you keep running that way until you pull back. L3 starts and stops the same autorun instead of the game's hidden switch.
- The client log says when the game fills a quick item by itself (`quick items: ...`).
- Your health bar no longer shines through a window that lies over it, such as the character sheet.

## 2026-12-28, fifty-third round: quests that do not interrupt, and a loot list that adds up

- **A quest that hands itself in no longer switches to the mouse pointer** ("HUD mode") while you walk or fight. One of the two calls we had copied from the game's window does nothing but end aiming; it is gone. The same for a report handed in from the quest list.
- **The loot list is a running summary:** each thing, each currency and now also experience once, with its sum. It goes on adding up until nothing new has come for 15 seconds (settings: Loot list), then all of it clears together. Experience stands on top, then money, then things; what has no room is counted in one line. All lines are equally wide.

## 2026-12-28, fifty-second round: nothing missing on the loot list

- Things that never come into a bag are on the list of what you got, too: clothes from a present, which go straight to the wardrobe, and others such as a Lump of Coal. The game's own chat names them ("You received [...]"), so what the bags do not show within a moment is taken from there.
- What a present adds to your collections is on the list as well, and not only in the chat.

## 2026-12-28, the stage

- For developers: `tools/stage` and the addon `stage` open our screens in the running game, step through them and take pictures and short clips, with the names of people replaced ([docs/stage.md](docs/stage.md)). Only installed by `./install.sh stage`, and off until switched on. It can choose, buy, send or use nothing, and ends when you touch anything
- Addons: interface 4. DLL addons have to be built again

## 2026-12-28, licence

- The project is under the MIT licence now. The release zip carries it, too.

## 2026-12-28, fifty-first round: delivered items

- **"Delivered items" and the rewards from PvP have a window of ours**, for what the sign with the claims opens: a list with pictures, where each thing comes from and how long it stays. Cross takes one, Triangle takes all, Circle closes, R3 brings the game's window.
- It asks before it takes, wherever the game's window asks. If the game does not give something, it says so.
- The vanity items of the old game and items from Steam are rows of their own when there are any. Deleting stays in the game's window. `Settings.OurClaims=0` leaves everything to the game's.

## 2026-12-28, fiftieth round: anima wells, and a mission that pauses another

- **Anima wells are on both maps**, with their names. Cross on one travels there: the game asks first, with its price, as on its own map. The price also stands on the map. Only wells you have found, in the place you are in.
- On the large map the wells come after your quests in the list; with "Services" (R1 twice) they stand alone, the nearest first.
- **"Accepting this mission will pause ..." can be answered with the controller:** Cross accepts, Circle cancels. If you have to choose which mission is paused, the D-pad goes through them.
- The game never tells its Flash side about anima wells, which is why the map had none. The DLL now reads them (`src/wells.h`).

## 2026-12-29, forty-ninth round

- Opening something from your bags (a present, a cache) says what came of it: a line in the chat window, in the bag window and on the loot list, with items, money, experience, wardrobe pieces and collections. If nothing did, it says so
- Mail, messages, items to claim and the queue signs can be selected with the touchpad, right after the quest list, and opened with Cross. The stop is only there while one of them is

## 2026-12-29, forty-eighth round

- The loot list also finds things for which the game sends no usable signal, as with a looted bag that was missed
- The loot list shows the game's own picture for shards, SP and other currencies, not only for items
- The game's own party list and its small window for a friend no longer flash up when you change your target: the layer they are made in stays transparent while ours are shown
- A finished quest is handed in by itself, wherever you are, without selecting or opening anything. The quest list then says what you got: experience, money and every item by name. With full bags it waits and tries again once there is room. Settings, Quest list, "Hand in finished quests" has the two older ways: with Cross in the list, or in the quest window

## 2026-12-28, forty-seventh round

- Mission reports are handed in from the quest list itself: select it, Cross, done. The row says "Hand in: ..." with the name of the quest and what you get; one press is one report, and the next one follows. Triangle reads it first, in the quest window. Settings, Quest list, "Cross hands in reports" brings the old way back
- New: a list of what you just got, for auto loot above all. Name, picture and number of each thing and of money, the newest at the bottom, fading away after 8 seconds. It has a place of its own that can be moved with "Move the HUD" (Loot list), and settings for size, time, number of lines, money and darkness
- Fixed: the settings and the place of the dodge bar were not kept. The DLL did not know their section and refused them. A test now compares all settings of the UI with what the DLL accepts

## 2026-12-28, forty-sixth round

- Our map shows the red circles in which a quest wants you to look, as the game's minimap does, small and large, for all quests: those you are not tracking are fainter. Until now they were left out for the others, went away as soon as their middle was out of sight, and were hard to see on the painted maps
- With the cursor on such a goal the map says "you are in the area" once you are, and the list on the large map says "inside". Settings, Map window, "Areas of quests"

## 2026-12-28, forty-fifth round

- Every window of ours can be used with the real mouse as well, beside the controller. A click chooses, a click on what is chosen is Cross, the right button brings up what can be done with it; tabs, sliders and every button drawn in a help line can be clicked, the wheel scrolls lists and texts, parts of the HUD are pulled into place. A light frame shows what a click would reach
- Nothing needs fewer steps to be bought, sent, used up or answered than with the controller, and a double click never answers a question or a menu it has just opened
- The mouse never moves the cursor of the controller by itself, and a click on a window does not reach what is behind it

## 2026-12-28, forty-fourth round

- The real mouse works on our map while you play with the controller: drag it, zoom at the pointer with the wheel, point at a marker for its name, click one to do what Cross does there (track the quest, then open it; else the flag). The rows of the large map, L1 / R1, the line of help, the small menu, the head and the corner of the window can be clicked too. A right click goes back to you. Pointing never moves the controller's cursor
- And on the game's minimap: a click opens the large map, a right click its settings, its small buttons work, pointing at a marker names it, and the wheel zooms it. The last two have only been tried against a stand-in
- A map moved with the mouse goes along with you again as soon as you walk on
- Fixed: a click on a tracked quest on the small map opened the quest window without giving it the controller

## 2026-12-28, forty-third round

- The game no longer moves the camera by itself: its option "Camera follow", hidden deep in its own menu and on by default, is held at "never". Settings, Camera, "The game moves the camera too" gives it back.

## 2026-12-28, forty-second round

- Each page begins with an overview: how far you are in everything and in every region or group, with bars and numbers, what is closest to done (Cross goes there), and what you found last
- Lore shows its parts as numbered marks: lit when found, with a padlock when missing, with a red mark when new, and framed while you read them. The Buzzing and the Filth have a line and a colour each, and the Filth grows over the picture as in the game
- Achievements have their pictures in the list and large beside it: dark with a padlock, bright with a wheel when under way, with a tick when done. The list shows counters, steps, points and whether there is a reward
- Bars in the game's blue, green when nothing is missing. The window is a little larger

## 2026-12-28, forty-first round

- The quest list shows for every active quest what has to be done next, with its kind and tier, not only for the one you track. Of the others at most three steps each. Settings, Quest list, "Steps of all quests" switches it off.

## 2026-12-28, fortieth round

- The view no longer wanders up or down while you turn sideways: the little that a thumb pushes up or down with it is left out (`LookStraight`, 15 %; Settings, Camera, "Keep the view level").
- `swlpad.log` says so if the right stick rests outside its dead zone and turns the camera by itself.

## 2026-12-28, thirty-ninth round

- The touchpad opens found lore and achievements every time. After the first hint for new players, every later notice was taken for that hint, so its key stayed and the touchpad brought the quest list.
- Lore you have not read yet waits at the top of the quest list, Cross opens it. For 25 seconds the touchpad goes straight to it, even when its notice is gone.

## 2026-12-28, thirty-eighth round

- "Inspect" opens a window of ours: level, name, title and faction, all ten places of the clothes, the talismans and the gadget on the body, both weapons, and how the player has split damage, survivability and healing
- The D-pad moves over all of it. For talismans and weapons the details at the right show bonuses, glyph and signet, the item power beside yours, and what would change if you wore theirs; the right stick reads on
- Clothes you do not have show their price; buying stays with the game's own window (R3). Square opens the menu for that player
- If the player walks off, what was seen stays, and the window says so. Settings, "Our window, or the game's", "Inspecting players" switches it off

## 2026-12-28, thirty-seventh round

- Messages from your faction handler need no pointer and no envelope any more. Press the touchpad while the notice is there (with tab targeting), or read them later: they wait at the top of the quest list, Cross opens them.
- "Move the HUD" can move the envelope properly. It was listed as "Unspent points", with a frame far too large; now it is "Envelope and other notices". Settings > HUD can hide it.
- Quests that name a key: crafting (Y), lore, agents, group finder, challenges, dressing room, friends and cabal have their button too now.

## 2026-12-28, thirty-sixth round

- The mouse pointer no longer disappears on your other screen. The game hides it while you play, and on a desktop where a screen only gets the focus by a click it stayed hidden there too. With a controller in use, the real pointer is now visible while the mouse moves and two seconds longer, and stays when it leaves the game. It takes the place of the arrow we drew (`ShowMouse`, on; Settings, Camera)
- The Escape key of the keyboard closes our windows: menus, lists, questions (as no, or later) and the map, all with one press, together with the game's window behind ours, and the game's menu does not open. While you type, the first Escape only ends the typing

## 2026-12-28, thirty-fifth round

- The right stick scrolls long texts up and down in our windows: lore, quests and reports, mail, the cabal's message, abilities, challenges, group finder and the chat's history. A push is one line, further is faster. Texts that end in dots there show all of themselves when scrolled. If the stick was turning the view when the window came, it scrolls only after it has been let go. The old buttons for it still work
- The notice for found lore and the like says "press the touchpad to view" beside the picture, as the picture alone did not say which button that is

## 2026-12-28, thirty-fourth round

- The dodge bar is only a bar now. Its button, the word "Dodge", the seconds left (with or without "Ready"), the dark background and the glow when it is back are settings of their own (Settings, HUD, Dodge); all but the glow are off until you want them. It stays centred whichever you show
- Quests that tell you to press a key, "Press (N) to open your skill window", name the button instead: as a picture in the quest list, in words in the quest window and on the map

## 2026-12-28, thirty-third round

- The dodge is more reliable. With an ability button held, R1 used a pocket item instead of dodging, because the game reads Shift together with any other key that is down first; those keys are let go of now, walking goes on. Shift is let go of at once, so an ability pressed right after a dodge is an ability and no item. The second tap may come half a second after the first (it was 0.4)
- Found lore, an achievement, a pet, a mount, an emote or a place to teleport to? The game's notice shows the touchpad instead of "(L) to view", and while it is there (and three seconds longer) the touchpad opens just that
- `swlpad.log` says for every dodge that it was sent, how far apart the taps were and whether you were moving, and when two taps were too slow

## 2026-12-28, thirty-second round

- The real mouse works on our displays while you play with the controller, without leaving the fight: a click on a slot of the hotbar uses it, on the page marks turns the page, on somebody in the party list (or your own health) chooses them, a right click there opens their menu, on a quest tracks it, on the tracked one opens it, and in the chat window everything works, with the wheel scrolling. A light frame shows what a click would reach. A click on the world still does nothing
- The same clicks work while the game shows a pointer

## 2026-12-28, thirty-first round

- Your dodge has a bar above the hotbar: bright when it is ready, with the seconds left while it recharges, and it lights up once when it is back. Settings, HUD: always, only in fights and while it recharges, or not at all; "Move the HUD" moves and resizes it

## 2026-12-28, thirtieth round

- The buttons and the wheel of the real mouse do nothing in the game while you play with the controller, so a click by accident is no attack (`IgnoreMouseButtons`)
- An arrow shows where the real mouse is while it moves (`ShowMouse`); the game hides its own
- Both are on, and so is keeping the mouse out of the camera, now called `FreeMouse` (it was `MouseCamera`, the other way round). All three are under Settings, Camera

## 2026-12-28, twenty-ninth round

- The real mouse no longer turns the camera and is no longer held by the game while you play with the controller. It works as before whenever the game shows a pointer. Settings, Camera: "The mouse turns the camera too" (`MouseCamera`, off) brings the old way back

## 2026-12-28, twenty-eighth round

- Fixed: the game could end while loading, seen after character creation and after a skipped scene. The hotbar asked for the weapon slots of a character who had already been taken away. Our UI now waits for the next character, and the client itself answers such questions with "nothing"
- Character list: no golden frame around the chosen character, only the Cross at its right end

## 2026-12-28, a package for players

- `release/package.sh <version>` makes a zip that needs no compiler and holds nothing of the game; its installer adds the fonts, icons and maps from the player's own copy
- An installer for Windows (`install.ps1`), which needs nothing but Windows, and one for Linux. The mod itself is still untried in the game on Windows
- GitHub builds a draft release from a version tag, after trying both installers on an invented game folder; see [docs/release.md](docs/release.md)
- The installers leave a `faultrep.dll` of another mod alone

## 2026-12-28, twenty-seventh round

- Abilities window, built anew after the game's own trees: three pages (active, passive, anima allocation) on L1 / R1, weapons on L2 / R2. Passive skills that can be equipped are square, bonuses that simply count once learned are round, and only the first are ever offered for a slot. Each shows whether it is equipped, learned, can be learned now, or what has to come first
- New: anima allocation. The left stick or the D-pad moves the marker between damage, survivability and healing, with the values before and after; Cross saves, and asks first
- `test/all.sh` writes down a pass as soon as it comes

## 2026-12-28, twenty-sixth round

- `./start.sh` does the whole installation, and the scripts find the game in every Steam library (or in `SWL_DIR`). New README with features, what is missing, and help when something is wrong
- Character list: real marks and button pictures instead of a jumping pointer (Cross plays, Square makes a new character, Circle asks to quit). For that our part is let in on this one screen, never where the password is entered; `LoginClip=2`, needs a restart of the game. An older `swlpad.ini` has `LoginClip=0` and keeps the old way
- Character creation: no golden frame over rows and hexagons any more, but the game's own light and a small Cross
- Character creation works with the controller in the game's own pages: faction and its video, body, outfit, class. Only typing the names needs a keyboard, and creating asks a second time. The right stick turns the character, L2 / R2 zoom, R3 takes the pointer
- Abilities with a circle on the ground: Cross, or the ability's button once more, places them; Circle cancels. Until now only a click of the mouse did it, because the game takes a second press of the key for "never mind", and a click held for more than half a second for dragging
- The hotbar's pages go clockwise, like the buttons: Triangle, Circle, Cross, Square are page 1 to 4 (before: Triangle, Square, Circle, Cross)
- Dodge is two taps of R1 now, with or without a trigger held, so changing the page never dodges by mistake. The setting "Dodge" (`DodgeTwice=0`) brings back the single tap
- Main menu: the mark on Abilities shows ability points and passive points apart, each with the game's sign, and red at the limit. It appears only while they can buy something; the levels of a weapon's mastery now count as well
- No more green health bar of the game in the middle of a scene: for a scene the client unloads our UI and only hides its health, target and team displays, and on its way out our UI showed them again
- Bags: "All" shows the empty spaces in every order, not only in the bag's own
- Fixed: L2 always said that there were no more slots to buy. The client has these functions in a class of another name; the same mistake may have kept ending an effect with a button from working, and hidden the limits of the group finder's keys
- Bank and bags: L2 buys more slots, like the game's "+". It shows the size and price the game gives, and asks first
- The hotbar's crosses look as in FFXIV: up and down touch in the middle, left and right stand beside them at half height. L2 / R2, the page and the energy sit in the free corners, so the bar is a third lower than before
- Character creation: the game could be aiming there, without a pointer, so that neither mouse nor controller could click anything. Our UI now leaves the aim as long as creation is open
- The game's hints for new players now really show controller buttons, and the mover for messages really moves hints, rewards, achievements and lore: the client names a module after its file (`geteffectscontroller`), not as in `Modules.xml` (`GetEffects`)
- Map: a quest marker under the cursor shows the picture of its kind, the quest's name and what is to be done there, instead of only "Story quest". Cross tracks it, and opens the quest window if it is tracked already
- The mover for the game's messages took a third of the UI's time in every frame although nothing was moved. It now looks at its settings three times a second, and leaves alone what was never moved

## 2026-12-28, twenty-fifth round

- Four pages of the cross hotbar: R1 + Triangle, Square, Circle or Cross. The middle of the hotbar shows which one. Settings, bags, mounts, pets and emotes can fill all of them (L2 / R2 turns the page). R1 alone now dodges when it is let go; with L2 or R2 held still at once. `BarPages=0` brings the old way back
- Main menu, System: "Character select" and "Exit game". Both ask first, and the game's countdown can be answered with the controller
- HUD layout: a second group, "Messages" (L2 / R2), with what the game shows now and then: subtitles, short messages, mission progress, hints for new players, rewards and levels, achievements and lore, the line shown with the pointer. Each has an example in its place, so it can be moved before it ever appears. The first group also has the PvP score and the mark for unspent points while the game shows them
- The game's hints for new players name the buttons of the controller instead of keys and mouse clicks, and Circle closes them

## 2026-12-28, twenty-fourth round

- The real cause of the pale, see-through headers, tags and chosen rows: the client does not blend two fills drawn in one clip, the later one takes the place of the earlier, so the dark ground was missing wherever a light stood on it. Every window, tag, strip of buttons and chosen row is now dark there too. The tests look for it from now on
- Chat lines finished while a window of ours was open waited until it was closed; now they go out at once. Only windows in which Enter could answer something of the game still make them wait
- The game's chat window stays unseen: a check that should notice if it hangs open was misled by the client, and let it be shown after four seconds
- Bags: R2 sorts what you see by kind, rarity or name, or shows the bag's own order. Nothing is moved in the bag, and the choice is remembered
- Questions of the game: the picture of Cross no longer covers the word Yes
- Minimap settings: smaller, and beside the minimap wherever that was moved to
- Bank and cabal bank: our window was empty in the game. It asked for the contents when the UI loaded, before the client had them, and that stays empty. It now asks when it opens, and again until they are there. The same for sales and purchases in the auction house, the vendor's buyback list and the workbench
- Targets: the reticle no longer drops your enemy when it is on nobody; only another enemy it moves onto takes its place (`KeepTarget=1`, now the default with tab targeting; 2: only you change it). Until now it dropped them after half a second, above all with the camera far away, where it hardly ever rests on anybody. One lost that way is no longer left out of the next presses, and the first press prefers somebody near
- Cross on a chosen person: the view turned to the name tag above the head, where the reticle finds nobody. It now turns to the body, and tries other heights if something is in front
- The strip of buttons over the chat is shorter: no wider than the chat, "newest" only when you have scrolled up
- Teleport: the first place in the list stands clear of the header
- Sending without the game's chat window (`DirectChat`) can be switched on in the settings under Chat

## 2026-12-28, twenty-third round

- Texts can now be read over snow, bright sky and busy scenery: hotbar numbers, effects, cast bars and the party list have dark edges or darker grounds, and the chosen row looks the same everywhere
- The quest list has dark edges around its letters and one soft darkness behind it, the same whether it is selected or not (Settings, Screen, Quest list: "Darkness behind the quest list")

## 2026-12-28, twenty-second round

- New first group in the settings, "Size and text": the size of all menus, the text size in menus, and the size of everything on the screen. Menus are also larger by themselves on high screens and never leave the screen
- The boxes for details (quests, teleport and all other windows with one) have a solid, lighter ground instead of thin white glass, so their text can be read
- The quest list on the screen keeps its size and place when it is selected: only a dark bar with a golden edge marks the quest, and one line below names the buttons
- The teleport window is larger, with larger text and pictures
- The game's own chat window no longer shows up behind ours when you send a message, and answers the game used to drop while it was hidden now appear in our chat. New and off as standard: `DirectChat=1` sends your lines without that window at all
- Replacing the core while a chat or login hook runs waits for it, and a core that cannot start leaves no hook behind
- Loot: an item the game did not hand over no longer disappears from the window when a similar one reaches your bags
- Messages that something was done are green in every window with items, and Mail has its own picture in the main menu
- The map has a large view: Triangle on the small map, or "Show on the map" for a quest. It lists the goals of your quests in this area; step through them, show one quest only, track it or open it. The game's own full map is on R3 there
- The first two times a window opens, a small strip names buttons that are easy to miss. It can be switched off, or all tips shown again, in the settings under Screen
- The dressing room opens its pages with far less work for the game and no longer floods its log

## 2026-12-27, twenty-first round

- Buttons mean the same everywhere: Square opens the menu with everything else you can do, R3 hands over to the game's own window, and every question is answered with Cross and names its buttons. The chosen row is always readable, messages have their own line in red or green, the hotbar's small texts are larger. The main menu has a Mail tile; the mark for the debug log has moved to the end of the settings
- Map window: your arrow and all signs are the game's own again (some showed pieces of other icons), the arrow points the right way from the start, a soft cone shows where the camera looks (can be switched off), the cursor is four golden corners, and quest goals and group members outside the window show as arrows at its edge
- After an adversarial review, items and money: a double press on Bags or Teleport no longer acts on the screen it opened; a changed list refuses quick further presses too; Return to Agartha asks when it costs something; selling asks for upgraded things, glyphs, signets and items of a saved set; more entries of the player menu ask first; the auction house remembers the price of one piece
- And control: the DLL knows which of our screens has the pad, so the stick no longer dismisses a question over the map and letters are no hotkeys in the chat screen; saving a setting lets go of no held button; a held stick chooses nothing when a screen opens; menus close when the controller is gone; the mouse pointer comes back over our screens; chat lines wait instead of getting lost, and work without a controller; undoing a whole settings tab keeps every value
- And the client: no loops on missing data, teleport prices are asked for once per opening (the log was flooded), potion cooldowns after death, nothing left hidden or changed after a reload, zoom rests while a zone loads
- Quests, abilities, agents, crafting, cabal, group finder, teleport, pets, lore, dressing room and daily rewards share one look. Sending an agent, joining a queue and inviting to the cabal ask first. Questions lapse when the price or contents change. The login reward window is now found
- Before login: the D-pad moves the pointer from button to button on the login screen and the character list, Cross presses. The game switches off every added menu there; `LoginClip=1` lets our own in, off as standard. Needs a full restart
- Circle goes back one step inside a screen (a question, a list, something being moved) and closes from the first page. Holding Circle or pressing Options always closes
- The hotbar costs less while nothing on it moves
- Chat is easier to read: each player has their own name colour and channels are framed tags. The quest list can be read on bright scenes. The map makes room for the party list. Windows used while playing share one look and one mark
- Stacks can be split in the bags and the bank (Square, Split)
- Bags, bank, shop, auction house, trading and character sheet share one look and one way of asking. A question lapses when the thing it was about changes. Overwriting a gear set is confirmed with Cross

## 2026-12-27, twentieth round

- Fixed: the game crashed when changing zones, because the group finder and the lore window had signed up for game events in the name of a class, which the game cannot hold
- Main menu with pictures, marks for waiting rewards, reports and points, and a line about each entry; Triangle opens the last one again
- Settings in six tabs with groups, sliders, switches and explanations. Changed values are marked, and defaults can be restored per row or per tab, with undo

## 2026-12-27, nineteenth round

- Teleport window: places sorted by region with Agartha on top, price, cooldown time, lock, picture and description; marks where you are; asks before a teleport that costs something and says why a place is closed
- Group finder with the controller: choose dungeons, raids, scenarios and PvP, see what is missing, set roles, join and leave, and see keys and lockouts. The main menu shows how long you have been queued
- Scenario windows and trading with players work with the controller. A trade shows both sides before you confirm, and any change takes the confirmation back
- The game's hints at doors, people and things show your controller button instead of the keyboard key, and the key again while you use the keyboard
- Keypads, computers, text adventures, pictures and films work with the controller
- Agents have a window of their own: see what is under way, collect finished missions, and send the agent with the best chance in a few presses. Equipment and borrowed abilities are there too. The main menu shows how many missions can be collected. Triangle opens the game's window

## 2026-12-27, eighteenth round

- Achievements and lore have their own window: a tree with progress, comfortable reading, voices, and R2 for the next new entry
- The dressing room has its own list beside your character: try on by resting on a piece, Cross to wear or take off. Nothing is bought there
- New crafting screen: upgrade, fuse, and take glyphs and signets out with the controller, with your bags beside the workbench. Nothing is used up without a second press. Upgrade in the character screen opens it too; "Use our crafting window" turns it off
- Square in the bags opens a small menu: put on the hotbar, upgrade, move
- Our windows look like the game's own: black glass, grey tabs, rarity frames, and one golden bar whenever something needs a second press. The measured style is in docs/style.md
- Menus make the game's own small sounds (Settings > Look > "Sounds in our menus": off, on, or silent while only the selection moves)
- A second press counts only after about a third of a second, now also when pausing a quest

## 2026-12-27, seventeenth round

- Character screen rebuilt like the game's sheet: talismans and weapons where you wear them, main stats, title and rank at a glance, a menu for each place (upgrade, hide weapon, take off), and shortcuts to dressing room, mounts and pets, emotes and abilities. Bag items show the item power you would win or lose
- Auction house window for the controller: search with filters, buy, sell with a price set on the D-pad, your own sales, things you bought, and mail. Everything that costs something asks first. R3 shows the game's own window; "Use our auction house window" turns ours off
- Your health and your target's stand above the hotbar, with shields, effects and their time left; experience is a thin line below it. Each can be switched off, and the game's own display then returns. Cast bars line up with them; bars that stood in their place move above them once
- The touchpad also stops at the effects: the D-pad steps through them with the game's explanation, Cross twice ends a helpful one of yours
- Cabal window for the controller: overview, members, ranks, log and friends, in place of the game's cabal and friends windows. Triangle still opens the game's own; "Cabal and friends with the controller" turns ours off

## 2026-12-27, sixteenth round

- Map window: the left stick walks. The map stays open, see-through, and lets go of the controller. The right stick moves the cursor, L1 + right stick zooms as before. Circle closes the map while you play, too

## 2026-12-27, fifteenth round

- Loot opened with the controller no longer ends aiming: the pointer does not come up at all. With the keyboard it is as the game has it
- Loot window: the buttons are a small column at the left of the window, where the item's details do not cover them
- L1 waits for the right stick before it sends auto-aim, also while you walk, so zooming no longer picks a target. A short tap is auto-aim
- The windows after dying, resurrection offers, group finder, role choice, PvP invitations, votes and mission reports work with the controller, in the game's own windows. In a fight they wait, and a line names the button that goes to them

## 2026-12-27, fourteenth round

- Zoom with L1 + right stick changes the distance in the camera itself instead of turning a pretended mouse wheel, which did nothing in the game. It is smooth now, and reaches the further limit

- New map window: a small map you can move and resize that stays open while you play, follows you and fades while you walk. Works with the controller (cursor, zoom with L1 + right stick, markers, quests, your own flag, floors) and the mouse. The game's full map is one press away (Triangle), or can be made the default under Settings > Map
- Daily page: challenges with progress, rewards and time left, and the calendar of login rewards; Cross claims. The game's login reward window works with the controller, also when it opens by itself. The main menu shows a number when something can be claimed

## 2026-12-27, thirteenth round

- The game's loot window works with the controller: D-pad chooses, Cross takes, Triangle takes all, Circle closes, and you keep moving and aiming. The first ability closes it. Items that do not fit stay in it, with the reason
- New option, off by default: "Take all loot when opening it" (Settings > HUD)

## 2026-12-27, twelfth round

- The controller works from the first screen on: login, character list and the game's questions are marked in the game's own windows; character creation, renaming and the options use the pointer. Deleting a character always needs the pointer or keyboard. Needs a full restart of the game once
- Mounts, pets and emotes in one window for the controller: icons, favourites shared with the game's own windows, a random one, what sprinting uses, and any of them on the cross hotbar
- The chat works with the mouse: wheel, tabs, scrollbar, typing bar, and clicking a name to whisper. Names, channels and words are easier to tell apart, with better contrast and optional times. R and Ctrl+T open our typing bar, and function keys no longer fire while you type. The game's own chat window is hidden again at once whenever the game brings it back. Ready-made lines no longer erase what you typed. On narrow screens the chat keeps clear of the hotbar
- Fixed: lines and commands written in our chat were never sent. The UI remembered how to send in a value the game had not been told about, lost it, and tried again for ever, pressing Enter each second. The values are declared now and nothing depends on them

## 2026-12-27, eleventh round

- Party list on the HUD in place of the game's team window: role, level, health, barrier, buffs and debuffs, who leads, who is away, far or dead. The member chosen with the D-pad is marked. Compact in raids, movable in the HUD layout, and shown alone if wanted (Settings > Party)
- Keep the chosen enemy (Settings > Targets, off by default): the reticle no longer replaces or clears the enemy you chose
- Free camera (Settings > Sticks, off by default): the camera moves freely and the character walks where the left stick points, also towards you. Abilities turn it to the middle of the screen, where the reticle is
- Currency and mission icons from the game, taken from the installation when the UI is built: prices, wallet and details in the shop, kinds of quest in the quest window and on the HUD, rewards, bags and abilities
- The quest window shows tiers as a bar. The quest list on the HUD uses the same buttons as the quest window and hides behind large windows. Larger text in these windows
- Watch: free memory is measured correctly under Wine

## 2026-12-27, tenth round

- Typing in the chat window no longer sets off hotkeys. The game acts on letting go of a key too, and that still got through; now a key typed here is the typing bar's until it is up again. Messages fetched by other parts of the game, such as its built-in browser, are covered as well
- After an update of only the DLL, `/` goes to the game's own chat line until the UI has been reloaded, instead of to a typing bar that is not there yet
- Bank window: bags on the left, bank or cabal bank on the right, items go across with one press, or to a chosen space. Merging of split stacks. R3 hands over to the game's window (for selling and more room)
- The game's own menu for a player (interact, or Square on a target) works with the controller, with all its entries. "Send a message" starts a whisper in our typing bar
- The main menu has pages: Main, Activities, The game's own, System
- L1 and R1 are drawn at the ends of every row of tabs (d-pad left / right for the weapons on the Abilities screen)
- Cross hotbar: the pressed slot dips and lights up at once, whatever is on it, also when the game does nothing with it
- Addon "Watch": a debug log with memory, frame rate, slow frames, screens and windows opened, and errors of the game. `/watch`, `/watch some note`, `/watch show`, or "Mark for the debug log" in the menu

## 2026-12-27, ninth round

- The chat window has its own typing bar. `/` and Enter open it, Tab changes the channel, up / down brings back earlier lines; the character does not react to the keyboard meanwhile, the pad goes on. Before, `/` brought up the game's window, which closed again at once
- The game's chat window no longer appears when the UI is reloaded or the game resets its setting
- The game's questions ("do you want to travel?") stay in the game's own window; the controller's choice is marked on its buttons. Our large window for them is gone
- The target menu is as small as a context menu and opens beside the target; the teleport list is smaller; no menu of ours is blown up on large screens, and Settings > Look > Size of our menus changes them all
- "Reload the UI" in the main menu

## 2026-12-27, zoom

- L1 + right stick zooms, faster the further it is pushed. Standing still, a tap of L1 sends its own key on release; moving, at once
- The camera can go twice as far away as the game allows, up to four times (Settings > Sticks > Furthest zoom). 100% is the game's own limit
- Dodge is on R1 and auto-aim on L1. Existing settings files keep what they have

## 2026-12-27, eighth round

- Conversations stay in the game's own small window. The controller chooses there, and a tag beside the choice says what Cross does. Our large window is gone
- Chat window with history, tabs and scrolling, fed by the game's own chat; the game's window is hidden while nobody writes. `/` and Enter still open the game's input line. `/padchat` and the touchpad go through it
- With tab targeting on, Cross talks to the chosen person without the reticle on them, within 5 m. For shops and the like it turns the view to them first, then presses the game's use key once
- People the game refuses as targets are skipped after the first try
- The reticle can be hidden (Settings > HUD)
- Cast bars for you and your target, movable, instead of the game's
- Help lines show the buttons as pictures instead of their names

## 2026-12-27, seventh round

- Tab targeting finds enemies and people: it asks the game who is near instead of relying on name tags, which are off by default. The log says who was passed over and why
- Addons in Lua: a `main.lua` instead of a DLL, reloaded on save, shut off from files and programs, stopped safely on errors and endless loops. `notes` is the example (`/note`)
- Addons can write to the chat window. Interface version 3, so native addons need a rebuild
- The Addons page lists the built-in features too, tab targeting first
- Writing in the chat with the controller: on-screen keyboard, channels, whisper to the target, ready-made lines (`/padchat`, main menu, or the touchpad's last stop)
- `/` opens the chat like Enter. `tabkeys.sh` became `keys.sh` and is run by the installer

## 2026-12-27, sixth round

- Tab targeting as a switch (Settings > Targeting): D-pad for enemies, people, yourself and the group; Square target menu or map, Circle lets go, touchpad goes through the HUD
- Target menu, minimap settings, and a HUD layout screen that moves and resizes our parts and the game's
- Chat commands: `/pad`, `/padsettings`, `/padhud`, `/padaddons`, `/padtarget`, `/padhelp`
- Addons can register chat commands and list options for the settings menu; the menu shows when one did not start. Interface version 2, so addons need a rebuild

## 2026-12-27, fifth round

- Tab targeting, first experiment, and `tabkeys.sh` for the game's switched-off commands

## 2026-12-27, fourth round

- Addons: DLLs in `swlpad/addons`, switched under Settings > Addons, reloaded live, with panels, text and live game data. `status` is the first one and the example

## 2026-12-27, third round

- Pointer mode shows the game's real cursor, smooth and scaled to the screen; fixed cases where the pointer vanished or doubled
- "Return to Agartha" action
- Character screen: equip and take off gear by slot with comparison tooltips, stats page, saved sets
- Abilities window: equip, unequip, swap and learn abilities, passives and capstones
- Quest window: completed quests by region, cooldowns, all reached tiers, recommended level, rewards, attached media, sharing, sorting; mission reports can be handed in with the controller. Pausing moved to Triangle, "Pause this quest"
- Quest list: distance, timers, goal progress and notices; new `[Quests]` settings `Max`, `Distance`, `Notices`, `Sort`
- The controller test overlay is switched under Settings > HUD, and is off on new installs
- Shop and conversation screens that open by themselves, and the game's yes / no questions, all answered with the controller; each can be turned off

## 2026-12-27, second round

- Our own mouse pointer in pointer mode, because the desktop's pointer did not follow
- Quest list on the right edge in place of the game's tracker, selectable with the controller
- Quest window: goals, story text, track, show on map, pause
- Teleport list; mission reports can be sent from the quest list and the main menu

## 2026-12-27

Everything so far was built on this day, before the repository existed; the first commits import it part by part.

- Loader (`faultrep.dll`) with a hot-swappable core, and a test display in the game
- DualSense over HID, XInput as fallback
- Bindings with layers, tap/hold, combos and mouse wheel, reloaded live from `swlpad.ini`
- FFXIV-style layout and a single 16-slot cross hotbar
- Settings menu, hiding of the game's own displays, slot editor, bag items in slots
- Soft shadow behind the held side in place of a bordered panel; font self-test after text drew as boxes
- Look inversion for left/right as well as up/down
- Pointer mode: the stick moves the mouse pointer whenever the game shows one
- Controller bag window and main menu
- `setup.sh`, documentation and this repository
