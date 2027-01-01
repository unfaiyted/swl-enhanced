SWL Enhanced @VERSION@
Makes Secret World Legends run faster, and adds full controller support: a cross hotbar, and menus made for a controller.
Both work on their own. With mouse and keyboard you get the first and none of the second.

Not made or supported by Funcom. It loads a DLL of its own into an online game; use it at your own risk.
This download contains nothing of the game. The installer takes the fonts, icons and maps from your own copy of it.
So do not pass on the files it puts into the game's folder, only this zip.


WINDOWS 10 AND 11
  1. Install the game, start it once, and close it and its launcher again.
  2. Right-click the zip > "Extract All". Keep the folder that comes out: removing needs it.
  3. Double-click WINDOWS-install in it. It asks nothing unless it cannot find the game.
     Most computers with Windows run no scripts by double-click. It then says so, changes nothing, and shows a line to paste into PowerShell
     instead. That line is the way we recommend anyway, and it needs no zip. Windows may also warn, because the zip came through a browser.
     Stopping is all right then; take the line from the project's page.
  4. Start the game. The character list is used with the mouse the first time. Once you are in the world it asks how you want to play:
     with the game's own controls or with a controller, and whether the game shall run better.

  With mouse and keyboard the game looks as before, but for a small dark button under the bar at the top. Hold Alt and click it: addons, settings, help.
  Typing /pad in the chat opens the settings, too, /padsetup asks again how you want to play, and /perf tells how fast the game runs. The launcher must be set to DirectX 11, which is usual.

  Updating: extract the new zip and do the same with it, or use the one line from the project's page, which needs no download by hand. Your settings are kept.
  Our panel in the game's launcher says when there is a newer version. For that it asks GitHub at each start for the list of versions and sends nothing about you;
  "Look for a newer version at every start" in the settings switches it off.
  Removing: double-click WINDOWS-remove. Where Windows runs no scripts it shows a line to paste, as WINDOWS-install does.
  The game crashed or something looks wrong: "Report a problem" in our panel in the launcher, or /padreport in the game. It makes a file on your computer and sends nothing.
  Nothing works any more: this line in PowerShell puts one zip with the report and our logs on your desktop (swl-report-<date>.zip), without names, accounts or chat, and sends nothing:
    & ([scriptblock]::Create((irm https://raw.githubusercontent.com/unfaiyted/swl-enhanced/main/install.ps1))) -Logs
  The installation does not work: double-click WINDOWS-report, or paste the line that it shows. It writes swlpad-report.txt for us, without names, and sends nothing by itself.

  It needs no other program and no administrator rights, and changes no setting of Windows.

  WHAT WINDOWS MAY SAY
  - "Windows protected your PC" or "Do you want to open this file?": the files are not signed, as that costs money every year, and few people
    have them yet. So Windows does not know them. That is no sign that something is wrong, and none that all is well. Make sure that the zip is
    from the project's own Releases page. If you want to compare: that page also has SHA256SUMS, and in PowerShell
    Get-FileHash <the zip> must show the same number. Then you can choose "More info" > "Run anyway".
  - A virus scanner may complain: the mod stands between the game and Windows' keyboard and graphics functions, which harmful programs do as well.
    We cannot decide for you whether you trust it; the whole source is public. Do not switch your virus scanner off for it.
    If the scanner takes a file away, the game runs as if the mod was not there. Tell us what it calls the find, so that it can be reported as a mistake.
  - Smart App Control (some Windows 11 computers) blocks every unsigned program. The installer sees that and stops: there the mod cannot be used.

  If the game does not start any more: double-click WINDOWS-remove, and the game is as it was before.

  In a PowerShell window instead, if Windows lets scripts run on your computer:
      .\install.ps1
      .\install.ps1 -Game "D:\Games\Secret World Legends"      if it does not find the game
      .\install.ps1 -Native                                    for mouse and keyboard, without the question in the game
      .\install.ps1 -Helper                                    also the small program that Perf's switch "ready" can use


LINUX (Steam with Proton)
      ./install.sh
      SWL_DIR="/path/to/Secret World Legends" ./install.sh      if it does not find the game
      ./install.sh native                                       for mouse and keyboard, without the question in the game
      SWL_MODE=controller ./install.sh                          for a controller, without the question in the game
      ./install.sh directx                                      only Microsoft's three DirectX files, if installing could not add them
      ./install.sh remove                                       takes it out again
  It needs python3. It also adds three DirectX files of Microsoft that the game needs there, from Steam's own
  package on your disk or else from Microsoft (96 MB); to unpack them it needs bsdtar, 7z or cabextract.
  Nothing works any more: this line puts one zip for a report on your desktop and sends nothing:
      curl -fsSL https://raw.githubusercontent.com/unfaiyted/swl-enhanced/main/get.sh | bash -s -- logs


WITH A CONTROLLER
  In Steam, turn Steam Input off for the game (Properties > Controller). Only on a Steam Deck, for its built-in controls, leave it on and
  choose a layout whose name begins with "Gamepad"; nobody has tried the mod there yet. Start the game; if it was running, restart it once.
  In the world the cross hotbar is at the bottom, the Options button opens the main menu, and Create + Options the settings.


CHANGING YOUR MIND
  In the game, /padmode switches between the controller and the game's own controls.
  Run the installer again when the game has downloaded new places, to get their maps.


REMOVING
  Before that, type /padmode game in the chat, if you played with the controller: that puts back what the mod changed in the game's own settings.
  Removing deletes your settings too. Copy swlpad.ini in the game's folder first if you want to keep them.
  The mod's notes of its last starts stay in swlpad/logs in the game's folder, 3 MB at most, for a report.
  They are never sent. Delete that folder if you do not want them.


SOURCE AND LICENCE
  Everything else is in the project's README: the page this zip was downloaded from.
  This mod is free software under the MIT licence.
  Inside are Lua 5.4 and parts of the MinGW-w64 runtime; their licences are in the folder "licences".
