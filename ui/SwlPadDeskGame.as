// The game's own keys, for the hotbars for mouse and keyboard: what each of its commands is for, and which key it has. The game tells that to its interface in every text with a certain word in it, also for changed keys. We only pass on what it says;
// the DLL turns the names back into keys (src/keynames.h) and gives them back in bar.xml ("Keys."), where only those stand that are not as the game comes.
import com.GameInterface.Game.Shortcut; import com.Utils.LDBFormat;
class SwlPadDeskGame {
    static var BAR:Number = 12; // the first of them are the game's own action bar, whose keys rest while our hotbars stand in for it. The same list is in src/gamekeys.h, and the core tests compare them
    static var LIST:Array = [
        ["Shortcutbar_1", "Q", "MOUSE4", "ability 1"], ["Shortcutbar_2", "", "", "ability 2"], ["Shortcutbar_3", "1", "", "ability 3"], ["Shortcutbar_4", "", "", "ability 4"], ["Shortcutbar_5", "2", "", "ability 5"], ["Shortcutbar_6", "E", "", "ability 6"],
        ["Shortcutbar_Ultimate", "Z", "", "the ultimate"], ["Use_Gadget", "C", "", "the gadget"], ["Use_Potion", "TAB", "", "the potion"], ["InventoryShortcuts_1", "SHIFT+1", "", "quick item 1"], ["InventoryShortcuts_2", "SHIFT+2", "", "quick item 2"], ["InventoryShortcuts_3", "SHIFT+3", "", "quick item 3"],
        ["Movement_Dodge", "SHIFT", "", "the dodge"], ["Movement_Forward", "W", "UP", "walking forward"], ["Movement_Backward", "S", "DOWN", "walking backward"], ["Movement_StrafeLeft", "A", "", "walking to the left"], ["Movement_StrafeRight", "D", "", "walking to the right"], ["Movement_TurnLeft", "LEFT", "", "turning to the left"],
        ["Movement_TurnRight", "RIGHT", "", "turning to the right"], ["Movement_Jump", "SPACE", "", "jumping"], ["Movement_SprintToggle", "X", "", "sprinting"], ["Movement_DefaultSprintToggle", "CTRL+X", "", "sprinting always"], ["Movement_ToggleRunWalk", "BACKSPACE", "", "running or walking"], ["Movement_4everForwardToggle", "NUMLOCK", "MOUSE3", "walking on by itself"],
        ["ActionModeTargeting_Use", "F", "", "talking and opening"], ["Toggle_Target_Mode", "ALT", "", "the pointer"], ["Target_AutoAim", "CTRL", "", "the help with aiming"], ["Action_Attack_Stance", "GRAVE", "", "drawing the weapon"], ["AssistOffensive", "CTRL+F", "", "the target of a friend"], ["Combat_SwapAlternateWeapons", "SHIFT+R", "", "changing the weapon"],
        ["Target_FriendlyNext", "CTRL+TAB", "", "the next friend"], ["Target_FriendlyPrevious", "CTRL+SHIFT+TAB", "", "the friend before"], ["ToggleSelectSelf", "F1", "", "choosing yourself"], ["SelectTeammember2", "F2", "", "choosing number 2 of the group"], ["SelectTeammember3", "F3", "", "choosing number 3 of the group"], ["SelectTeammember4", "F4", "", "choosing number 4 of the group"],
        ["SelectTeammember5", "F5", "", "choosing number 5 of the group"], ["SelectRaidMember1", "SHIFT+F1", "", "choosing number 1 of the raid"], ["SelectRaidMember2", "SHIFT+F2", "", "choosing number 2 of the raid"], ["SelectRaidMember3", "SHIFT+F3", "", "choosing number 3 of the raid"], ["SelectRaidMember4", "SHIFT+F4", "", "choosing number 4 of the raid"], ["SelectRaidMember5", "SHIFT+F5", "", "choosing number 5 of the raid"],
        ["Toggle_InventoryView", "I", "", "the bags"], ["Toggle_SP_Character", "", "", "the character window"], ["Toggle_SkillHive", "N", "", "the abilities and passives"], ["Toggle_MissionJournalWindow", "J", "", "the journal"], ["Toggle_Maps", "M", "", "the map"], ["Toggle_AchievementWindow", "L", "", "achievements and lore"],
        ["Toggle_CraftingWindow", "Y", "", "crafting"], ["Toggle_TradepostWindow", "H", "", "the auction house"], ["Toggle_PetWindow", "SHIFT+P", "", "pets and mounts"], ["Toggle_EmotesWindow", "O", "", "the emotes"], ["Toggle_RegionTeleportWindow", "SHIFT+T", "", "the teleport"], ["Toggle_GroupFinderWindow", "SHIFT+V", "", "the group finder"],
        ["Toggle_GroupSearchWindow", "SHIFT+C", "", "the group search"], ["Toggle_ChallengeJournalWindow", "SHIFT+J", "", "the challenges"], ["Toggle_DressingRoom", "SHIFT+I", "", "the dressing room"], ["Toggle_AgentSystemWindow", "P", "", "the agents"], ["Toggle_FriendsView", "SHIFT+F", "", "the friends"], ["Toggle_GuildWindow", "SHIFT+G", "", "the cabal"],
        ["Toggle_LockoutWindow", "SHIFT+L", "", "the lockouts"], ["Toggle_Browser", "B", "", "the browser"], ["ToggleVanityMode", "V", "", "the camera from the front"], ["Toggle_GUI", "CTRL+Z", "", "hiding the whole interface"], ["Toggle_Options", "F10", "", "the options"], ["SendReport", "CTRL+R", "", "the mission report"],
        ["SendBugReport", "CTRL+B", "", "a report to the makers"], ["CopyActiveTextRegion", "CTRL+C", "", "copying a text"], ["TakeScreenShot", "F11", "", "a screenshot"], ["TakeScreenShotJpeg", "CTRL+F11", "", "a small screenshot"], ["Debug_PosToChat", "F9", "", "your place, in the chat"], ["Chat_FastReply", "R", "", "answering in the chat"],
        ["Chat_FastTell", "CTRL+T", "", "whispering"], ["ActivateCommandInput", "NUMDIV", "SLASH", "a chat command"]];
    static var KEYED:Array = ["optionpanel_window", "mainmenu_window", "web_browser", "petition_browser", "leaderboards_browser", "facebook_browser", "itemshop_window"]; static var MORE:Array = ["computer", "keypad"]; static var world:MovieClip; static var last:String; // windows that want keys for themselves without a text field we could see; and those that are clips of their own. world: the one that is open, for SwlPadDeskAway
    var host:SwlPadDesk; var due:Number; var tries:Number; static var field:TextField;
    function SwlPadDeskGame(h:SwlPadDesk) { host = h; due = tries = 0; Shortcut.SignalHotkeyChanged.Connect(changed, this); }
    function stop():Void { Shortcut.SignalHotkeyChanged.Disconnect(changed, this); }
    function changed():Void { due = host.tick + 3; tries = 0; } // one signal for each key: they are told together
    function frame(tick:Number):Void { if (due > 0 && tick >= due) { due = 0; tell(); } }

    // ---- which key is whose ----
    function told():Boolean { return host.values["Keys.told"] == "1"; }
    static function find(id:String):Number { for (var i:Number = 0; i < LIST.length; i++) if (LIST[i][0] == id) return i; return -1; }
    function key(i:Number):String { var s:String = host.values["Keys." + LIST[i][0]]; return s == undefined || s == "?" ? LIST[i][1] : s; }
    function what(k:String):Number { // what the game has this key for; -1: nothing we know of
        if (k == "") return -1; k = SwlPadDesk.same(k); for (var w:Number = 0; w < 3; w++) for (var i:Number = 0; i < LIST.length; i++) if (w == 2 ? SwlPadDesk.same(LIST[i][2]) == k : (host.values["Keys." + LIST[i][0]] == "?") == (w == 1) && SwlPadDesk.same(key(i)) == k) return i; return -1; } // what the game has told goes before what we only assume, as in GameKeys.exact
    function foreign(k:String):Number { var i:Number = what(k); return i < (host.way == 1 ? BAR : 0) ? -1 : i; } // the same, without what rests anyway
    static function words(i:Number):String { return LIST[i][3]; }
    function moved(i:Number):String { var s:String = host.values[host.own("Move" + LIST[i][0])]; return s == undefined || s == "NONE" ? "" : s; } // another key for it, which the player has chosen here
    function mover(k:String):Number { if (k == "") return -1; k = SwlPadDesk.same(k); for (var i:Number = 0; i < LIST.length; i++) if (moved(i) != "" && SwlPadDesk.same(moved(i)) == k) return i; return -1; }
    function unread():String { var o:Array = []; for (var i:Number = 0; i < LIST.length; i++) if (host.values["Keys." + LIST[i][0]] == "?") o.push(words(i)); return o.length > 4 ? o.slice(0, 4).join(", ") + " and " + (o.length - 4) + " more" : o.join(", "); }

    // ---- asking the game ----
    static function text(id:String):String { // the game puts the key into the text itself. As its own ability bar does it, with an empty text before
        if (field == undefined || field._parent == undefined) { var r:MovieClip = SwlPadDesk.inst.root; r.createTextField("asked", 901, -5000, -5000, 300, 20); field = r["asked"]; } field.text = ""; field.text = "<variable name='hotkey:" + id + "'/ >"; return field.text; }
    static function safe(s:String):String { var H:String = "0123456789ABCDEF"; var o:String = ""; for (var i:Number = 0; i < s.length; i++) { var c:Number = s.charCodeAt(i); if (c == 32 || c == 43 || c == 64 || (c > 47 && c < 58) || (c > 64 && c < 91) || (c > 96 && c < 123)) o += s.charAt(i); else o += "%" + H.charAt(c >> 12 & 15) + H.charAt(c >> 8 & 15) + H.charAt(c >> 4 & 15) + H.charAt(c & 15); } return o; }
    function tell():Void {
        var B:Array = []; var i:Number; for (i = 3; i < 6; i++) B.push(LDBFormat.LDBGetText(10027, "MouseButton" + i)); /* the client's words for them */ var o:Array = []; var any:Boolean = false;
        for (i = 0; i < LIST.length; i++) { var s:String = SwlPadDeskGame["text"](LIST[i][0]); if (s == undefined || s.indexOf("<var") == 0) { SwlPadDesk.say("hotbars: the game does not say its keys here"); return; } if (i < BAR && s != "") any = true; for (var b:Number = 0; b < 3; b++) { var w:String = B[b]; if (w != undefined && w.length > 1 && s.length >= w.length && s.substr(s.length - w.length) == w) s = s.substr(0, s.length - w.length) + "@MOUSE" + (b + 3); } o.push(LIST[i][0] + "=" + safe(s)); }
        if (!any) { if (tries++ < 5) due = host.tick + 60; return; } // not one key for the whole bar: it does not know them yet
        var line:String = ""; for (i = 0; i < o.length; i++) { if (line.length + o[i].length > 380) { SwlPadDesk.send("gamekeys", line); line = ""; } line += (line == "" ? "" : ";") + o[i]; } SwlPadDesk.send("gamekeys", line);
    }
    static function keyed():Boolean { // is a window open that wants keys for itself?
        var i:Number; for (i = 0; i < KEYED.length; i++) if (com.GameInterface.DistributedValue.GetDValue(KEYED[i]) == true) return true; for (var k:String in _root) for (i = 0; i < MORE.length; i++) if (k.toLowerCase().indexOf(MORE[i]) == 0 && typeof(_root[k]) == "movieclip" && _root[k]._visible) { world = _root[k]; return true; } return false; }
    static function typed(path:String):Void { // a text field has the keyboard. If it stands in such a window, that is known without a look at all clips
        if (path == last) return; last = path; var n:String = path.split(".")[1]; if (n == undefined) return; for (var i:Number = 0; i < MORE.length; i++) if (n.toLowerCase().indexOf(MORE[i]) == 0) world = _root[n]; }
}
