// Settings live in swlpad.ini. The DLL hands them to us in bar.xml; changes go back as numbered log lines it watches for.
class SwlPadCfg {
    static var SLOTS:Array = ["DpadUp", "DpadRight", "DpadDown", "DpadLeft", "Y", "B", "A", "X"]; // drawing order within one side
    static var LOOK:Array = [ // label, key, type, default, min, max, step, unit or names
        ["Show the cross hotbar", "Bar.Show", "b", 1], ["Size", "Bar.Scale", "n", 100, 60, 200, 5, "%"], ["Left / right", "Bar.X", "n", 0, -800, 800, 5, ""], ["Height", "Bar.Y", "n", -84, -900, -40, 4, ""],
        ["Grow the held side", "Bar.Grow", "n", 18, 0, 50, 2, "%"], ["Soft shadow behind the held side", "Bar.Glow", "n", 70, 0, 100, 10, "%"], ["Opacity when idle", "Bar.Idle", "n", 85, 10, 100, 5, "%"], ["Opacity of the other side", "Bar.Fade", "n", 45, 0, 100, 5, "%"],
        ["Empty slots", "Bar.Empty", "e", 2, ["Hidden", "On the held side", "Always shown"]], ["Weapon energy on the bar", "Bar.Energy", "b", 1], ["R1 and a shape change the page", "Settings.BarPages", "b", 1], ["Dodge", "Settings.DodgeTwice", "e", 1, ["Tap R1 once", "Tap R1 twice"]], ["Size of all menus", "HUD.MenuSize", "n", 100, 70, 170, 5, "%"], ["Text size in menus", "HUD.TextSize", "n", 100, 90, 125, 5, "%"], ["Size of everything on the screen", "HUD.Size", "n", 100, 70, 150, 5, "%"], ["Sounds in our menus", "Settings.Sounds", "e", 1, ["Off", "On", "On, but not when moving"]], ["Show button tips", "Settings.Tips", "b", 1]];
    static var HUD:Array = [
        ["Controller test overlay (top left)", "Settings.Overlay", "b", 0],
        ["Ability bar", "HUD.AbilityBar", "h", 1, ["ability_bar_visibility"], "abilitybar"], ["Weapon energy strips", "HUD.WeaponEnergy", "h", 1, ["left_energy", "right_energy"]],
        ["Weapon gauges", "HUD.WeaponGauges", "h", 1, ["left_weaponstatus", "right_weaponstatus"]], ["Shading behind the bars", "HUD.Backdrop", "h", 1, ["combat_background"]],
        ["The game's health display, if ours is off", "HUD.PlayerInfo", "h", 1, ["player_info"]], ["The game's target display, if ours is off", "HUD.TargetInfo", "h", 1, ["target_info"]], ["The game's cast bars, if ours are off", "HUD.CastBars", "h", 1, ["player_cast_bar", "target_cast_bar"]],
        ["Team window, if ours is off", "HUD.Team", "h", 1, ["team_window"]], ["The game's experience bar, if ours is off", "HUD.XpBar", "h", 1, ["hud_xp_bar"]], ["Top menu and compass", "HUD.TopMenu", "h", 1, ["main_menu"]],
        ["Mission tracker", "HUD.Missions", "h", 1, ["mission_tracker_visibility"], "missiontracker"], ["Waypoints", "HUD.Waypoints", "h", 1, ["screen_waypoints"]], ["Envelope and other notices", "HUD.Envelope", "h", 1, ["anima_wheel_link"]],
        ["Use our shop window", "Settings.OurShop", "b", 1], ["Use our bank window", "Settings.OurBank", "b", 1], ["Reticle in the middle", "HUD.Reticle", "b", 1], ["Conversations with the controller", "Settings.OurTalk", "b", 1], ["Answer the game's questions here", "Settings.OurPrompts", "b", 1], ["Login and character list with the controller", "Settings.FrontEnd", "b", 1],
        ["Buttons instead of keys in the game's hints", "Settings.ButtonHints", "b", 1],
        ["Group finder, scenarios and trading with the controller", "Settings.OurGroups", "b", 1],
        ["Keypads, computers and pictures with the controller", "Settings.OurWorld", "b", 1],
        ["Use our auction house window", "Settings.OurTrade", "b", 1],
        ["Use our crafting window", "Settings.OurCraft", "b", 1],
        ["Login rewards with the controller", "Settings.OurDaily", "b", 1],
        ["Cabal and friends with the controller", "Settings.OurCabal", "b", 1],
        ["Achievements and lore in our window", "Settings.OurLore", "b", 1],
        ["Dressing room in our window", "Settings.OurWardrobe", "b", 1],
        ["Look at other players in our window", "Settings.OurInspect", "b", 1],
        ["Use our window for agents", "Settings.OurAgents", "b", 1],
        ["Death, group and reward windows with the controller", "Settings.OurPopups", "b", 1], ["Loot window with the controller", "Settings.OurLoot", "b", 1], ["Take all loot when opening it", "Settings.AutoLoot", "b", 0, ["AutoLoot"]]]; // rows without a display of the game
    static var QUESTS:Array = [
        ["Show our quest list", "Quests.Show", "b", 1], ["Also list untracked quests", "Quests.Others", "b", 1], ["Steps of all quests", "Quests.Steps", "b", 1], ["Most quests on the list", "Quests.Max", "n", 8, 1, 20, 1, ""], ["Darkness behind the quest list", "Quests.Back", "n", 55, 0, 90, 5, "%"], ["Distance to the waypoint", "Quests.Distance", "b", 1], ["Announce new and finished quests", "Quests.Notices", "b", 1], ["Sort by", "Quests.Sort", "e", 0, ["Type", "On this map first", "Level", "Name"]], ["Left / right", "Quests.X", "n", -16, -3000, 0, 8, ""], ["Height", "Quests.Y", "n", 300, 0, 2000, 10, ""], ["Size", "Quests.Scale", "n", 100, 60, 200, 5, "%"]];
    static var CHAT:Array = [
        ["Show our chat window", "Chat.Show", "b", 1], ["Hide the game's own while not writing", "Chat.HideGame", "b", 1], ["Send without the game's chat window", "Settings.DirectChat", "b", 0], ["Left / right", "Chat.X", "n", 40, 0, 3000, 8, ""], ["Up / down", "Chat.Y", "n", -60, -1800, 0, 8, ""], ["Size", "Chat.Scale", "n", 100, 60, 200, 5, "%"], ["Width", "Chat.Width", "n", 470, 260, 1200, 10, ""], ["Height of the window", "Chat.Height", "n", 230, 100, 900, 10, ""], ["Text size", "Chat.Text", "n", 14, 10, 24, 1, ""], ["Darkness behind the text", "Chat.Back", "n", 85, 0, 100, 5, "%"], ["Opacity when nothing is new", "Chat.Idle", "n", 90, 0, 100, 5, "%"], ["Time in front of every line", "Chat.Time", "b", 0], ["R answers a whisper, Ctrl+T writes to your target", "Chat.ReplyKeys", "b", 1]];
    static var CAST:Array = [ // all on the page "Health"
        ["Show your health", "Health.Show", "b", 1], ["      Your effects", "Health.Buffs", "e", 2, ["None", "Harmful ones only", "All"]], ["      Left / right", "Health.X", "n", -155, -2000, 2000, 5, ""], ["      Up / down", "Health.Y", "n", -198, -2000, -20, 8, ""], ["      Size", "Health.Scale", "n", 100, 50, 200, 5, "%"],
        ["Show your target", "Target.Show", "b", 1], ["      Effects", "Target.Buffs", "e", 2, ["None", "Only yours", "All, yours first"]], ["      Left / right", "Target.X", "n", 155, -2000, 2000, 5, ""], ["      Up / down", "Target.Y", "n", -198, -2000, -20, 8, ""], ["      Size", "Target.Scale", "n", 100, 50, 200, 5, "%"],
        ["Experience line under the hotbar", "Xp.Show", "b", 1],
        ["Show your casts", "Cast.Show", "b", 1], ["      Left / right", "Cast.X", "n", -155, -2000, 2000, 5, ""], ["      Up / down", "Cast.Y", "n", -290, -2000, -20, 8, ""], ["      Size", "Cast.Scale", "n", 100, 50, 200, 5, "%"], ["Show your target's casts", "CastTarget.Show", "b", 1], ["      Left / right", "CastTarget.X", "n", 155, -2000, 2000, 5, ""], ["      Up / down", "CastTarget.Y", "n", -290, -2000, -20, 8, ""], ["      Size", "CastTarget.Scale", "n", 100, 50, 200, 5, "%"], ["Show your dodge", "Dodge.Show", "e", 1, ["No", "Always", "In a fight, and while it recharges"]], ["      Left / right", "Dodge.X", "n", 0, -2000, 2000, 5, ""], ["      Up / down", "Dodge.Y", "n", -157, -2000, -20, 8, ""], ["      Size", "Dodge.Scale", "n", 100, 50, 200, 5, "%"], ["      Its button", "Dodge.Button", "b", 0], ["      The word Dodge", "Dodge.Name", "b", 0], ["      Time left", "Dodge.Time", "e", 0, ["Hidden", "Seconds", "Seconds, then Ready"]], ["      Dark background", "Dodge.Back", "b", 0], ["      Lights up when it is back", "Dodge.Flash", "b", 1]];
    static var PARTY:Array = [
        ["Show our party list", "Party.Show", "b", 1], ["Also when you are alone", "Party.Alone", "b", 0], ["Hide the game's team window", "Party.HideGame", "b", 1], ["Buffs and debuffs", "Party.Buffs", "e", 2, ["None", "Debuffs only", "Both"]], ["Left / right", "Party.X", "n", 16, 0, 3000, 8, ""], ["Up / down", "Party.Y", "n", 150, 0, 2000, 8, ""], ["Size", "Party.Scale", "n", 100, 60, 200, 5, "%"], ["Opacity", "Party.Opacity", "n", 100, 20, 100, 5, "%"], ["Darkness behind it", "Party.Back", "n", 75, 0, 100, 5, "%"]];
    static var MAP:Array = [
        ["The map is", "Map.Use", "e", 0, ["Our map window", "The game's full map"]], ["Opacity", "Map.Opacity", "n", 90, 10, 100, 5, "%"], ["Opacity while you walk", "Map.Walk", "n", 35, 0, 100, 5, "%"], ["Follow you", "Map.Follow", "b", 1], ["Show where the camera looks", "Map.Cone", "b", 1], ["Picture", "Map.Style", "e", 0, ["Painted", "Plain"]], ["Left / right", "Map.X", "n", 24, 0, 6000, 8, ""], ["Up / down", "Map.Y", "n", 70, 0, 3000, 8, ""], ["Width", "Map.Width", "n", 420, 260, 1600, 20, ""], ["Height", "Map.Height", "n", 340, 180, 1200, 20, ""]];
    static var WINDOW:Array = [["", "Map.Zoom", "n", 100], ["", "Map.Open", "b", 0], ["", "Map.Flag", "k", "0"], ["", "HUD.BagSort", "n", 0]]; // what the map window and the bags remember by themselves
    static var MOVED:Array = [["", "Moved.SubtitlesX", "n", 0], ["", "Moved.SubtitlesY", "n", 0], ["", "Moved.SubtitlesScale", "n", 100], ["", "Moved.FifoX", "n", 0], ["", "Moved.FifoY", "n", 0], ["", "Moved.FifoScale", "n", 100], ["", "Moved.MissionX", "n", 0], ["", "Moved.MissionY", "n", 0], ["", "Moved.MissionScale", "n", 100], ["", "Moved.HintX", "n", 0], ["", "Moved.HintY", "n", 0], ["", "Moved.RewardX", "n", 0], ["", "Moved.RewardY", "n", 0], ["", "Moved.LoreX", "n", 0], ["", "Moved.LoreY", "n", 0], ["", "Moved.PointerX", "n", 0], ["", "Moved.PointerY", "n", 0], ["", "Moved.PointerScale", "n", 100]]; // the game's messages, see SwlPadMoved
    static var STICKS:Array = [
        ["Look speed, left / right", "Settings.LookSpeedX", "n", 1100, 200, 4000, 50, ""], ["Look speed, up / down", "Settings.LookSpeedY", "n", 750, 200, 4000, 50, ""], ["Look curve (higher = finer aim)", "Settings.LookCurve", "n", 1.8, 1, 3, .1, ""], ["The game moves the camera too", "Settings.CameraFollow", "b", 0], ["Keep the view level", "Settings.LookStraight", "n", 15, 0, 40, 5, "%"],
        ["Invert left / right", "Settings.InvertX", "b", 0], ["Invert up / down", "Settings.InvertY", "b", 0],
        ["Free camera: walk where the stick points", "Settings.FreeCamera", "b", 0], ["Keep the mouse out of the camera", "Settings.FreeMouse", "b", 1], ["Mouse buttons do nothing in the game", "Settings.IgnoreMouseButtons", "b", 1], ["Show the mouse while it moves", "Settings.ShowMouse", "b", 1],
        ["Left stick dead zone", "Settings.MoveDeadzone", "n", .3, .05, .6, .05, ""], ["Right stick dead zone", "Settings.LookDeadzone", "n", .15, .05, .6, .05, ""],
        ["Left stick moves the pointer", "Settings.PointerMode", "b", 1], ["Pointer speed", "Settings.PointerSpeed", "n", 900, 200, 3000, 50, ""], ["Hold time (ms)", "Settings.HoldTime", "n", 300, 150, 800, 25, ""], ["Zoom with L1 and the right stick", "Settings.ZoomStick", "b", 1], ["Furthest zoom", "Settings.ZoomOut", "n", 200, 100, 400, 25, "%"]];
    static var BUTTONS:Array = [
        ["Cross", "Buttons.A", "k", "F"], ["Circle", "Buttons.B", "k", "ESC"], ["Triangle", "Buttons.Y", "k", "SPACE"], ["Square", "Buttons.X", "k", "X"], ["L1", "Buttons.LB", "k", "CTRL"], ["R1", "Buttons.RB", "k", "SHIFT"],
        ["L3", "Buttons.L3", "k", "MOUSE3"], ["R3", "Buttons.R3", "k", "ALT"], ["D-pad up", "Buttons.DpadUp", "k", "WHEELUP"], ["D-pad right", "Buttons.DpadRight", "k", "BAGS"], ["D-pad down", "Buttons.DpadDown", "k", "WHEELDOWN"], ["D-pad left", "Buttons.DpadLeft", "k", "TRACKER"], ["Options", "Buttons.Start", "k", "MAINMENU"]];
    static var SLOT_DEFAULTS:Array = ["SHIFT+1", "SHIFT+3", "TAB", "SHIFT+2", "2", "C", "Z", "1", "NONE", "NONE", "PETS", "SHIFT+R", "MOUSE2", "E", "Q", "MOUSE1"];
    static var ACTIONS:Array = [ // key, full name, short caption for a slot without an icon
        ["NONE", "Empty", ""], ["MOUSE1", "Basic attack", ""], ["MOUSE2", "Power attack", ""], ["Q", "Ability 1", ""], ["1", "Ability 3", ""], ["2", "Ability 5", ""], ["E", "Ability 6", ""], ["Z", "Ultimate", ""],
        ["C", "Gadget", ""], ["TAB", "Potion", "POTION"], ["SHIFT+1", "Quick item 1", ""], ["SHIFT+2", "Quick item 2", ""], ["SHIFT+3", "Quick item 3", ""], ["SHIFT+R", "Swap weapons", "SWAP"],
        ["F", "Interact", "USE"], ["SPACE", "Jump", "JUMP"], ["SHIFT", "Dodge", "DODGE"], ["X", "Sprint", "SPRINT"], ["CTRL", "Auto-aim", "AIM"], ["ALT", "Reticle / cursor", "CURSOR"], ["MOUSE3", "Autorun", "RUN"],
        ["ESC", "Cancel / game menu", "ESC"], ["WHEELUP", "Zoom in", "ZOOM +"], ["WHEELDOWN", "Zoom out", "ZOOM -"], ["BAGS", "Bags", "BAGS"], ["MAINMENU", "Controller menu", "MENU"], ["TRACKER", "Select the quest list", "QUESTS"], ["QUESTS", "Quests", "QUESTS"], ["TELEPORT", "Teleport", "TRAVEL"], ["RECALL", "Return to Agartha", "AGARTHA"], ["TARGETPREV", "Target to the left", "TARGET <"], ["TARGETNEXT", "Target to the right", "TARGET >"], ["PARTYPREV", "Group: previous", "GROUP <"], ["PARTYNEXT", "Yourself and your group", "GROUP >"], ["TARGETMENU", "Target menu, or the map", "TARGET"], ["TARGETBACK", "Let go of the target", "BACK"], ["FOCUS", "Go through the HUD", "HUD"], ["CHAT", "Go through the chat", "CHAT"], ["WRITE", "Write in the chat", "WRITE"], ["F6", "The game's previous target (test)", "PREV"], ["F7", "The game's next target (test)", "NEXT"], ["GEAR", "Character and gear", "GEAR"], ["SKILLS", "Abilities and passives", "SKILLS"], ["I", "The game's own bags", "BAGS"], ["N", "Abilities", "SKILLS"], ["J", "The game's own journal", "QUESTS"], ["MAPWINDOW", "Map window", "MAP"], ["M", "The game's full map", "MAP"],
        ["L", "Achievements and lore", "LORE"], ["Y", "Crafting", "CRAFT"], ["H", "Auction house", "TRADE"], ["PETS", "Mounts, pets and emotes", "PETS"], ["PAGE1", "Hotbar page 1", "PAGE 1"], ["PAGE2", "Hotbar page 2", "PAGE 2"], ["PAGE3", "Hotbar page 3", "PAGE 3"], ["PAGE4", "Hotbar page 4", "PAGE 4"], ["SHIFT+P", "The game's own pets and mounts", "PETS"], ["SHIFT+T", "The game's own teleport window", "TRAVEL"], ["SHIFT+V", "Group finder", "GROUPS"],
        ["SHIFT+J", "Challenges", "TASKS"], ["SHIFT+I", "Dressing room", "DRESS"], ["P", "Agents", "AGENTS"], ["O", "The game's own emotes", "EMOTES"], ["SHIFT+F", "Friends", "FRIENDS"], ["SHIFT+G", "Cabal", "CABAL"], ["B", "Browser", "WEB"], ["V", "Vanity camera", "CAMERA"]];
    static var TARGET:Array = [
        ["Tab targeting: the d-pad chooses targets", "Settings.TabTarget", "b", 0], ["People too, outside a fight", "Settings.TargetNpcs", "b", 1], ["Your enemy stays the target", "Settings.KeepTarget", "e", 1, ["No", "Until another", "Until you change"]],
        ["D-pad up", "TabTarget.DpadUp", "k", "PARTYPREV"], ["D-pad down", "TabTarget.DpadDown", "k", "PARTYNEXT"], ["D-pad left", "TabTarget.DpadLeft", "k", "TARGETPREV"], ["D-pad right", "TabTarget.DpadRight", "k", "TARGETNEXT"], ["Square", "TabTarget.X", "k", "TARGETMENU"], ["Circle", "TabTarget.B", "k", "TARGETBACK"], ["L3", "TabTarget.L3", "k", "X"], ["Touchpad", "TabTarget.Touch", "k", "FOCUS"]]; // these apply only while it is on
    static var BUILTIN:Array = [ // on the Addons page too, below the real ones
        ["Built in: tab targeting", "Settings.TabTarget", "b", 0], ["      People too, outside a fight", "Settings.TargetNpcs", "b", 1], ["Built in: cross hotbar", "Bar.Show", "b", 1], ["Built in: quest list", "Quests.Show", "b", 1], ["Built in: shop window", "Settings.OurShop", "b", 1], ["Built in: bank window", "Settings.OurBank", "b", 1], ["Built in: conversations", "Settings.OurTalk", "b", 1], ["Built in: chat window", "Chat.Show", "b", 1], ["Built in: party list", "Party.Show", "b", 1], ["Built in: your health", "Health.Show", "b", 1], ["Built in: your target", "Target.Show", "b", 1], ["Built in: experience line", "Xp.Show", "b", 1], ["Built in: cast bars, yours", "Cast.Show", "b", 1], ["Built in: cast bars, your target's", "CastTarget.Show", "b", 1], ["Built in: reticle in the middle", "HUD.Reticle", "b", 1], ["Built in: the game's questions and player menu", "Settings.OurPrompts", "b", 1]];
    static var ADDONS:Array = []; // filled from bar.xml: whatever the DLL found
    static var values:Object = {}; static var queue:Object = {}; static var seq:Number = 0; static var age:Number = 1000; static var dirty:Boolean = false;

    static var page:Number = 0; // the page of the hotbar that is shown, 0 to 3
    static function slotKey(i:Number, p:Number):String { if (p == undefined) p = page; return (i < 8 ? "HoldLT" : "HoldRT") + (p > 0 ? String(p + 1) : "") + "." + SLOTS[i % 8]; }
    static function onBar(key:String):Number { for (var p:Number = 0; p < 4; p++) for (var i:Number = 0; i < 16; i++) if (slot(i, p) == key) return p + 1; return 0; } // the page it is on
    static var defs:Object = {}; // what was found once: many settings are not in the file, and some are asked for every frame
    static function def(key:String):String {
        if (defs[key] != undefined) return defs[key];
        var all:Array = [LOOK, HUD, QUESTS, CHAT, CAST, MAP, WINDOW, MOVED, PARTY, STICKS, BUTTONS, TARGET, ADDONS];
        for (var p:Number = 0; p < all.length; p++) for (var i:Number = 0; i < all[p].length; i++) if (all[p][i][1] == key) { defs[key] = String(all[p][i][3]); return defs[key]; }
        for (var s:Number = 0; s < 16; s++) if (slotKey(s, 0) == key) return SLOT_DEFAULTS[s]; if (key.substr(0, 4) == "Hold") return "NONE";
        defs[key] = ""; return "";
    }
    static function str(key:String):String { return values[key] == undefined ? def(key) : values[key]; }
    // The client keeps many functions in a class ...Base (UtilsBase, SpellBase). The compiler finds them there when a class is named with its type; looked up by name at run time they are undefined on the class without "Base", and a call does nothing at all, silently.
    static function lib(c:String, f:String):Object { var G:Object = _global.com.GameInterface; if (c == "Character") G = G.Game; return G[c][f] == undefined && G[c + "Base"][f] != undefined ? G[c + "Base"] : G[c]; }
    static function num(key:String):Number { var n:Number = Number(str(key)); return !isNaN(n) ? n : isNaN(Number(def(key))) ? 0 : Number(def(key)); }
    // "Size of everything on the screen": one factor on top of the sizes of the single parts. The parts around the hotbar move out from the middle of the lower edge by as much, so they stand to each other as before.
    static function whole():Number { return Math.max(.7, Math.min(Math.max(1, Stage["visibleRect"].width / 1200), Math.min(1.5, num("HUD.Size") / 100))); } // on a narrow screen only as far as hotbar, health, chat and quest list fit beside each other
    static function size(part:String):Number { return num(part + ".Scale") * whole(); } // in percent
    static function at(key:String):Number { var n:Number = num(key); var k:Number = whole(); if (k <= 1) return n * k; var v:Object = Stage["visibleRect"]; var most:Number = Math.max(Math.abs(n), key.charAt(key.length - 1) == "X" ? v.width / 2 - 160 * k : v.height - 60 * k); return Math.max(-most, Math.min(most, n * k)); } // but nothing is pushed off the screen
    static function slot(i:Number, p:Number):String { var v:String = values[slotKey(i, p)]; return v == undefined ? "NONE" : v.toUpperCase(); }
    static function change(key:String, v:String):Void { values[key] = v; queue[key] = v; dirty = true; age = 0; }
    static function flush():Void {
        if (!dirty) return; dirty = false;
        for (var k:String in queue) { seq++; _global.com.GameInterface.LogBase.Warning("SwlPad", "set " + seq + " " + k + "=" + queue[k]); }
        queue = {};
    }
    static function tap(key:String):Void { flush(); seq++; _global.com.GameInterface.LogBase.Warning("SwlPad", "press " + seq + " " + key); } // the DLL closes the menu and taps it
    static function quit():Void { flush(); seq++; _global.com.GameInterface.LogBase.Warning("SwlPad", "quit " + seq + " now"); } // the DLL closes the menu and does what "Exit game" of the game's menu does
    static function steps(what:String, opening:Number, v:Number):Void { seq++; _global.com.GameInterface.LogBase.Warning("SwlPad", what + " " + seq + " " + opening + " " + v); } // see SwlPadBar.deep
    static function whisper(who:String):Void { tap("NONE"); seq++; _global.com.GameInterface.LogBase.Warning("SwlPad", "type " + seq + " /" + _global.com.Utils.LDBFormat.LDBGetText("ChatCommands", "TellCommand_Name") + " " + who + " "); } // opens our typing bar
    static function ask(n:Number):Void { seq++; _global.com.GameInterface.LogBase.Warning("SwlPad", "screen " + seq + " " + n); }
    static function askLight(n:Number):Void { seq++; _global.com.GameInterface.LogBase.Warning("SwlPad", "screen " + seq + " " + n + "+"); } // D-pad, Cross, Circle and Triangle only: the player goes on moving and fighting
    static function load(x:XML):Boolean {
        var r:XMLNode = x.firstChild; while (r != null && r.nodeName != "Config") r = r.nextSibling;
        if (r == null) return false;
        ADDONS.splice(0); defs = {}; SwlPadChat.LIST = []; SwlPadData.last = {}; // the DLL may be a new one that knows nothing yet
        var v:Object = {}; for (var c:XMLNode = r.firstChild; c != null; c = c.nextSibling) if (c.attributes.k != undefined) { v[c.attributes.k] = String(c.attributes.v); var t:Object = c.attributes; if (t.t != undefined) ADDONS.push(t.y == undefined ? [t.t, t.k, "b", 0, 0, 0, 0, "", Number(t.r)] : ["      " + t.t, t.k, t.y, Number(t.d), Number(t.a), Number(t.b), Number(t.s), ""]); } else if (c.attributes.n != undefined) SwlPadChat.LIST.push({name:c.attributes.n, help:c.attributes.h});
        for (var u:Number = 0; u < BUILTIN.length; u++) ADDONS.push(BUILTIN[u]);
        for (var q:String in queue) v[q] = queue[q]; // not sent yet
        values = v; return true;
    }
    static function action(key:String):Array { for (var i:Number = 0; i < ACTIONS.length; i++) if (ACTIONS[i][0] == key) return ACTIONS[i]; return undefined; }
}
