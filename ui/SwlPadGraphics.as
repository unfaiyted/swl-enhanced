// "Graphics as recommended for the Steam Deck" (docs/steam-deck.md): the game's own graphics settings, changed the way its options window does it, by its values. So the client saves them itself, and no file of its settings is touched by us. Only on a Deck ("System.deck" in bar.xml).
// What stood there before is kept in Settings.DeckGraphicsWas, a digit for each line of KEYS. Settings.DeckGraphics: 1 set, 0 put back, 2 a new installation where nobody has played yet (install.sh): then they are set once by themselves, if all of them still are as the game comes.
// Used by the large UI and the small one, each with a copy of its own (ui/bare.sh): it knows none of our other classes.
import com.GameInterface.DistributedValue; import com.GameInterface.Game.Character;
class SwlPadGraphics {
    static var KEYS:Array = [["RenderControl_ViewDistance", 3, 1], ["RenderControl_WorldDetail", 3, 1], ["RenderControl_TextureDetail", 3, 1], ["RenderControl_VegetationDetail", 3, 1], ["RenderControl_LightingDetail", 3, 1], ["RenderControl_EffectsDetail", 3, 1], ["RenderControl_FilteringMode", 3, 1], ["RenderControl_AdvancedGFX", 3, 1],
        ["RenderSetting_SSAO", 2, 0], ["RenderSetting_FXAAQuality", 0, 0], ["RenderSetting_MotionBlur", 0, 0], ["RenderSetting_Tessellation", 0, 0], ["AntiAliasMode", 0, 0], ["AntiAliasQuality", 0, 0]]; // name, ours, as the game comes. The eight sliders first: the last of them sets the next four by itself (PrefsMap.xml), to just these values at 3
    static var NAME:String = "Graphics as recommended for the Steam Deck"; static var SET:String = "The graphics of the game are set for the Steam Deck"; static var BACK:String = "The graphics of the game are as they were before"; static var CANNOT:String = "The game does not tell its graphics settings, so nothing was changed";
    static var ABOUT:String = "Sets the game's own graphics settings to its \"High\", without smoothing of edges and blur: near 60 pictures a second on a Deck. You are asked before anything changes, and the same line puts everything back.";
    static var due:Number; static var want:Array; static var since:Number; // due: when to look whether they have stayed; since: in the world
    static function deck(v:Object):Boolean { return v["System.deck"] == "1"; }
    static function on_(v:Object):Boolean { return v["Settings.DeckGraphics"] == "1"; }
    static function read():Array { var o:Array = []; for (var i:Number = 0; i < KEYS.length; i++) { var x = DistributedValue.GetDValue(KEYS[i][0]); var n:Number = Math.round(Number(x)); if (x == undefined || typeof(x) == "boolean" || !(n >= 0 && n <= 9)) return undefined; o.push(n); } return o; }
    static function put(a:Array):Void { for (var i:Number = 0; i < a.length; i++) if (Math.round(Number(DistributedValue.GetDValue(KEYS[i][0]))) != a[i]) DistributedValue.SetDValue(KEYS[i][0], a[i]); }
    static function begin(a:Array):Void { want = a; put(a); due = getTimer() + 1500; }
    // f(key, value) writes a setting of ours. What is said afterwards comes back
    static function turn(v:Object, f:Function):String { return on_(v) ? back(v, f) : set(f); }
    static function set(f:Function):String { var a:Array = read(); if (a == undefined) return CANNOT; var o:Array = []; for (var i:Number = 0; i < KEYS.length; i++) o.push(KEYS[i][1]); f("Settings.DeckGraphicsWas", a.join("")); f("Settings.DeckGraphics", "1"); begin(o); return SET; }
    static function back(v:Object, f:Function):String { // only what is still as we have set it: what was changed in the game's options since then stays
        var a:Array = read(); var w:String = String(v["Settings.DeckGraphicsWas"]); if (a == undefined) return CANNOT; for (var i:Number = 0; i < KEYS.length; i++) { var n:Number = w.length == KEYS.length ? Number(w.charAt(i)) : KEYS[i][2]; if (a[i] == KEYS[i][1] && !isNaN(n)) a[i] = n; } f("Settings.DeckGraphics", "0"); begin(a); return BACK;
    }
    static function waits(v:Object):Boolean { return due != undefined || v["Settings.DeckGraphics"] == "2"; } // is there anything to do for step()? Two looks
    static function step(v:Object, f:Function):String { // a few times a second while waits(). Returns what the player should read, or ""
        var n:Number = getTimer(); if (due != undefined) { if (n > due) { due = undefined; put(want); want = undefined; } return ""; } // a slider may have changed what came after it
        var c:Object = Character.GetClientCharacter(); if (!deck(v) || c == undefined || c.IsInCombat() == true) { since = undefined; return ""; } if (since == undefined) since = n; if (n - since < 4000) return "";
        var a:Array = read(); var fresh:Boolean = a != undefined; for (var i:Number = 0; fresh && i < KEYS.length; i++) if (a[i] != KEYS[i][2]) fresh = false; if (!fresh) { f("Settings.DeckGraphics", "0"); return ""; } // somebody has chosen already, or the game has
        return set(f) + ". Our settings have a line that puts them back";
    }
}
