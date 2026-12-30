SWL Controller @VERSION@
Makes Secret World Legends run faster, and adds full controller support: a cross hotbar, and menus made for a controller.
Both work on their own. With mouse and keyboard you get the first and none of the second.

Not made or supported by Funcom. It loads a DLL of its own into an online game; use it at your own risk.
This download contains nothing of the game. The installer takes the fonts, icons and maps from your own copy of it.
So do not pass on the files it puts into the game's folder, only this zip.


WINDOWS 10 AND 11
  1. Install the game, start it once, and close it and its launcher again.
  2. Right-click the zip > "Extract All". Keep the folder that comes out: updating and removing need it.
  3. Double-click WINDOWS-install in it. It asks how you play; type 1 for mouse and keyboard, or 2 for a controller.
  4. Start the game as always.

  With mouse and keyboard the game looks as before. To see that the mod is there, press Enter in the game, type /pad and press Enter again:
  its settings open. /perf tells how fast the game runs. The launcher must be set to DirectX 11, which is usual.

  Updating: extract the new zip and do the same with it. Your settings are kept.
  Removing: double-click WINDOWS-remove.
  Something does not work: double-click WINDOWS-report. It writes swlpad-report.txt for us, without names, and sends nothing by itself.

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

  In a PowerShell window instead:
      .\install.ps1
      .\install.ps1 -Game "D:\Games\Secret World Legends"      if it does not find the game
      .\install.ps1 -Native                                    for mouse and keyboard, without the question
      .\install.ps1 -Helper                                    also the small program that Perf's switch "ready" can use


LINUX (Steam with Proton)
      ./install.sh
      SWL_DIR="/path/to/Secret World Legends" ./install.sh      if it does not find the game
      ./install.sh native                                       for mouse and keyboard, without the controller parts
      ./install.sh directx                                      if the game stutters badly: fetches Microsoft's shader compiler
      ./install.sh remove                                       takes it out again
  It needs python3.


WITH A CONTROLLER
  In Steam, turn Steam Input off for the game (Properties > Controller). Start the game; if it was running, restart it once.
  In the world the cross hotbar is at the bottom, the Options button opens the main menu, and Create + Options the settings.


CHANGING YOUR MIND
  In the game, /padmode switches between the controller and the game's own controls.
  If you began with mouse and keyboard and switch to the controller, run the installer once more: it then adds the keys / (chat) and F6 / F7 (enemies).
  Run it again too when the game has downloaded new places, to get their maps.


REMOVING
  Before that, type /padmode game in the chat, if you played with the controller: that puts back what the mod changed in the game's own settings.
  Removing deletes your settings too. Copy swlpad.ini in the game's folder first if you want to keep them.


SOURCE AND LICENCE
  Everything else is in the project's README: the page this zip was downloaded from.
  This mod is free software under the MIT licence.
  Inside are Lua 5.4 and parts of the MinGW-w64 runtime; their licences are in the folder "licences".
