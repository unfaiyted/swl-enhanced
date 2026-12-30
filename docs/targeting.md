# Tab targeting: what is there, and the experiment

Goal: choose enemies with left / right as in FFXIV or WoW instead of aiming with the reticle, and move independently of the aim.

## Found in the client (read, not yet proven in the game)
- The old commands still have names in the executable: `Target_HostileNext`, `Target_HostilePrevious`, `LockTarget`. Their lines in `Data/Gui/Default/Hotkeys.xml` are commented out. The friendly ones are still active.
- The settings for them remain: `TabTargetRange`, `TabTargetConeSize`, `TabTargetIgnoreConeRange`, `TabTargetResetTime` (Options.xml, CharPrefs.xml). So do `AutofacingTarget` and `AutoTarget`.
- `ReticuleModeEnabled` is in the executable but in none of the settings files read. What it does, and whether it can be set, is unknown.
- The UI can set a target (`TargetingInterface.SetTarget`), leave aiming (`CharacterBase.ExitReticuleMode`), and knows the characters with name tags, their screen position and distance.
- There are separate commands for turning (`Movement_TurnLeft` / `Right`, cursor keys) and strafing (A / D).

## What is built
`TabTarget=1` puts targeting on the D-pad (see controls.md). `ui/SwlPadTarget.as` picks from the characters the game reports as near (`VicinitySystem`), those with name tags, those fighting you and the one under the reticle, and hands the choice to `TargetingInterface.SetTarget`. Each step is logged to `ClientLog.txt` (`target: ...`): who was found, who was picked, and whether it was still the target a second later.

Touchpad + D-pad left / right tries the game's own previous / next enemy instead, through F6 / F7. `./keys.sh`, run by the installer, binds those in a custom copy of the hotkey file (restart the game); `./keys.sh remove` deletes it. That the client reads `Data/Gui/Custom/Hotkeys.xml` is an assumption.

First try in the game (2026-12-27): the list was always empty, because the client only gives name tags to other characters if an option is on, and it is off by default. Group targeting and letting go worked. Each step now also logs how many characters were near and why they were passed over, for example `(7 near, dead 1, far 1, hidden 1)`.

People can be used without the reticle on them: conversations open by leaving the aim and sending the same signal the game's use key ends in (`QuestsBase.SignalOpenMissionWindow`). Vendors have no such door, so the view is turned to them in measured steps and the use key pressed once.

Not built: moving independently of the aim. With aiming off the client shows its pointer, and the left stick then moves that. It needs the answers below first.

Seen in the game on 2026-12-28, camera 14 m away:
- The reticle takes the target back after about half a second. That is what `KeepTarget` is for (movement.md); it is on by default now. With the camera far away the reticle hardly ever rests on anybody, so without it nothing stayed at all.
- Friends stay chosen. Turning to one ended exactly on the spot `GetScreenPosition(141)` for six steps, and `SignalCrosshairTargetUpdated` never came: 141 is the name tag above the head. Now `e_CameraAim`, then other heights between feet and tag. `target: could not turn` tells the place, the distance and how far the camera is.
- What the reticle finds (0xAB0880) is measured along the view from where your character stands, so a camera far away does not shorten its reach. A first look for things in the way starts at the camera, though: a wall or a counter between camera and person can hide them.
- Only somebody who never became the target is left out of the next presses, for 10 seconds.

## Other players

Until 2026-12-30 left / right passed over them on purpose: `around()` took only enemies and people of the game. The client announces players as it does everybody else (`VicinitySystem`), and nothing was found that keeps `SetTarget` from taking one; the list of the group and the mouse use the same call. Whether that holds for strangers in the open world only the game can show; one that never becomes the target is left out for 10 seconds, as always.

- Outside a fight, with `TargetPlayers=1`: the eight nearest within 30 m that are drawn and on the screen, among the others in their order from left to right. So a full place stays usable: `crowd` in the log counts those left out. `TargetPlayers=2`: only while no enemy is in the list. The first press takes who is nearest to the middle of the screen and to you, player or not.
- In a fight, and in a PvP zone (`InPvPPlayfield`, `InMatchPlayfield`), everything is as before. A player who is an enemy was always an enemy like others, and still is.
- `PLAYERPREV` / `PLAYERNEXT` go through players only, whatever the setting says, but not in a fight or PvP. On no button by default.
- The client does not tell our UI whether a wall is between. Only who is not drawn at all is left out.
- A player stays chosen like any friend: the reticle takes only enemies back. Cross opens their menu if nothing is under the reticle, but only for somebody chosen with left / right: who heals has a member of the group chosen all the time, and Cross must stay free for doors.
- After our UI has started, name tags of players are switched on for a moment (15 frames) to hear who is there already, as for the people of the game.
- The log says "a player", never a name.

## The circle of abilities placed on the ground (`src/place.h`, `src/circle.h`)
Read from the installed client; not yet confirmed in the game.
- The client has a controller of input modes. The usual mode stands at +0x18 (5: aiming), one laid over it at +0x1C; 4 there is `ActionModeGroundTargetting_c`, the circle.
- **Set down:** the left button, down and up within `MouseClickTime` (half a second). Longer counts as dragging and does nothing, so a button held for a while never worked. We send a click of 60 ms, however long the button is held.
- **The ability's key again** ends the mode instead of setting it down. That is why pressing it twice did nothing.
- **Cancel:** the client has a function that takes nothing, looks for the circle itself and ends it. Circle calls it, on the thread of the game's window. Escape was not found to have anything to do with it.
- Nothing of the client is changed, the mode is only read. If the bytes are not as expected, `place: this client is not as expected` is logged and all buttons do what they did before.
- Log: `place: a circle is up, from R2`, `set down`, `given up with Circle`, `the circle is gone, after … ms`, `it is still up` (half a second after we did something about it).

## Open questions
2. With aiming off (R3), do abilities hit the chosen target, also when it is not in front of the character?
3. Does the server accept that, or does it insist on the aim?
4. Can the character run in one direction while the camera looks in another with aiming off?
