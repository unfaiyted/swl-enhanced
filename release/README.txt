SWL Controller @VERSION@
Controller support for Secret World Legends: a cross hotbar, and menus made for a controller.

Not made or supported by Funcom. It loads a DLL of its own into an online game; use it at your own risk.
This download contains nothing of the game. The installer takes the fonts, icons and maps from your own copy of it.
So do not pass on the files it puts into the game's folder, only this zip.


BEFORE YOU START
  1. Install the game in Steam and start it once.
  2. Unpack the whole zip into a folder of its own, and keep that folder: updating and removing need it.


WINDOWS 10 AND 11
  Right-click install.ps1 > "Run with PowerShell".
  (Windows 11: it may be under "Show more options". If Windows asks whether to run a script from the internet, that is this one.)

  In a PowerShell window instead:
      .\install.ps1
      .\install.ps1 -Game "D:\Games\Secret World Legends"      if it does not find the game
      .\install.ps1 -Native                                    without the controller parts, see below
  It needs no other program and no administrator rights, unless Windows does not let you write in the game's folder. It then says so.
  Windows is new and little tested. Some virus scanners may complain, because the DLL listens in on the game's keyboard handling.


LINUX (Steam with Proton)
      ./install.sh
      SWL_DIR="/path/to/Secret World Legends" ./install.sh      if it does not find the game
      ./install.sh native                                       without the controller parts, see below
      ./install.sh directx                                      if the game stutters badly: fetches Microsoft's shader compiler
  It needs python3.


WITHOUT A CONTROLLER
  The first time, the installer asks whether you play with a controller. If you say no, the game keeps its own screen, keys and mouse,
  and you only get the addons, such as "Perf". In the game, /pad opens their settings, and /padmode switches to the controller and back.
  If you switch to the controller later, run the installer once more: it then adds the keys / (chat) and F6 / F7 (enemies).


THEN
  In Steam, turn Steam Input off for the game (Properties > Controller). Start the game; if it was running, restart it once.
  In the world the cross hotbar is at the bottom, and the Options button opens the main menu.


UPDATING
  Unpack the new zip and run its installer. Your settings (swlpad.ini in the game's folder) are kept.
  Run it again too when the game has downloaded new places, to get their maps.

REMOVING
  Windows: right-click remove.ps1 > "Run with PowerShell".      Linux: ./install.sh remove
  Before that, type /padmode game in the chat, if you played with the controller: that puts back what the mod changed in the game's own settings.
  Removing deletes your settings too. Copy swlpad.ini first if you want to keep them.


SETTINGS, HELP AND SOURCE
  Create + Options opens the settings in the game. If something is wrong, look into swlpad.log in the game's folder.
  Everything else is in the project's README: the page this zip was downloaded from.

  This mod is free software under the MIT licence.
  Inside are Lua 5.4 and parts of the MinGW-w64 runtime; their licences are in the folder "licences".
