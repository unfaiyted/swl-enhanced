// The small sounds of our menus: the ones the game's own windows make, played the way they play them. Switched with Settings.Sounds.
// Every button press in a menu gets one by itself (see SwlPadBar.press). A screen only calls play() where it knows better: "refuse", "done", "learn", "ask"; that replaces the usual one of this press.
class SwlPadSound {
    static var NAMES:Object; static var played:Boolean = false; static var busy:Boolean = false; static var last:Number = -1000;
    static var HUD:Array = [5, 15, 18, 21]; // quest list, chat, map and the game's small windows: these are on while you play
    static function name(kind:String):String { // the game has one click for all its buttons
        if (NAMES == undefined) NAMES = {move:"click_tiny", confirm:"click_tiny", back:"click_tiny", ask:"click_tiny", done:"item_slot", refuse:"item_slot_fail", learn:"purchase_power"};
        return "sound_fxpackage_GUI_" + (NAMES[kind] == undefined ? NAMES.confirm : NAMES[kind]) + ".xml";
    }
    static function menu(screen:Number):Boolean { if (!(screen > 0)) return false; for (var i:Number = 0; i < HUD.length; i++) if (HUD[i] == screen) return false; return true; }
    static function play(kind:String):Void {
        if (SwlPadRest.asked) return;
        SwlPadTouch.says(kind);
        var on1:Number = SwlPadCfg.num("Settings.Sounds"); played = true; if (on1 == 0 || (on1 == 2 && kind == "move") || !menu(SwlPadBar.inst.shown)) return;
        var t:Number = getTimer(); if (t - last < (kind == "move" ? 90 : 30)) return; last = t; // a held direction must not rattle
        var c:Object = com.GameInterface.Game.Character.GetClientCharacter(); if (c != undefined) c.AddEffectPackage(name(kind));
    }
    static function game(who:Object, file:String):Void { played = true; who.AddEffectPackage("sound_fxpackage_GUI_" + file + ".xml"); } // a sound the game's own window makes here; our click would only double it
    static function before():Void { played = false; busy = true; SwlPadTouch.before(); }
    static function after(b:Number):Void { busy = false; SwlPadTouch.after(played); if (!played) play(b == SwlPadBar.CIRCLE ? "back" : b < 4 || b == SwlPadMenu.L1 || b == SwlPadMenu.R1 || b == 16 || b == 17 ? "move" : "confirm"); }
    static function closing():Void { if (!busy) play("back"); } // Circle: the DLL closes the screen, no press arrives
}
