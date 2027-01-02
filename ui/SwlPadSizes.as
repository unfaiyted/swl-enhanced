// "Sizes for a small screen" (Settings.SmallScreen, docs/steam-deck.md): other usual sizes on a screen of up to 1280 x 800 points, such as the Steam Deck's. Only what the player has not set is another one, and none of it is ever written into swlpad.ini:
// so switching it off, or a larger screen, gives exactly what was there before. Whoever wants the usual value of the large screen on the small one has chosen it, which looks the same in the file: Settings.SmallOwn remembers it, a bit for each line of KEYS.
// Used by the large UI, the small one and the hotbars, each with a copy of its own (ui/bare.sh): it knows none of our other classes.
class SwlPadSizes {
    static var KEYS:Array = [["HUD.MenuSize", 100, 125], ["HUD.TextSize", 100, 115], ["HUD.Size", 100, 105], ["Chat.Text", 14, 17], ["Quests.Max", 8, 5], ["Quests.Scale", 100, 110], ["Party.Scale", 100, 110], ["Health.Scale", 100, 110], ["Target.Scale", 100, 110], ["Map.Width", 420, 440], ["Map.Height", 340, 320], ["Map.Scale", 100, 120],
        ["Chat.X", 40, 12], ["Chat.Y", -60, -20], ["Chat.Height", 230, 300], ["Loot.X", 40, 330], ["HUD.TalkClear", 0, 1], ["HUD.TopMenu", 1, 0], ["Style1.TopMenu", 1, 0], ["Health.X", -155, -163], ["Target.X", 155, 163], ["Cast.Y", -340, -312], ["CastTarget.Y", -340, -312], ["Health.Y", -250, -216], ["Target.Y", -250, -216], ["Dodge.Y", -218, -181], ["Bar.Y", -84, -64]]; // with a full group the list of it reaches down to the chat: the chat goes into its corner, higher instead of wide, and what you got stands beside the group. Health and target are wider, so they stand further apart, and the cast bars above their effects. The game's displays of the weapons are smaller there: ours come down to them, and the hotbar makes room below.
    // The usual value, and the one for a small screen. New ones at the end, because of the bits
    static var on_:Boolean = false; static var raw:Object = {}; static var own:Number = 0; static var later:Boolean; // raw: how the file has them; later: the question was closed without an answer
    static function small():Boolean { var v:Object = Stage["visibleRect"]; return v.width > 0 && v.width <= 1280 && v.height <= 800; }
    static function line(key:String):Number { for (var i:Number = 0; i < KEYS.length; i++) if (KEYS[i][0] == key) return i; return -1; }
    static function usual(key:String, v:String):String { var i:Number = on_ ? line(key) : -1; return i < 0 ? v : String(KEYS[i][2]); } // what counts as the default now; v: what it is else
    static function free(i:Number):Boolean { var s:String = raw[KEYS[i][0]]; return (s == undefined || Number(s) == KEYS[i][1]) && !(own & (1 << i)); } // the player has not set it
    static function owned(n:Number):Number { var o:Number = 0; for (var i:Number = 0; i < n; i++) if (!free(i)) o++; return o; } // of the first n
    static function take(v:Object):Void { raw = {}; for (var i:Number = 0; i < KEYS.length; i++) raw[KEYS[i][0]] = v[KEYS[i][0]]; put(v); } // the settings came anew
    static function put(v:Object):Boolean { // writes into them what counts; true: that is not as it was
        var was:Boolean = on_; var n:Number = Number(v["Settings.SmallOwn"]); own = isNaN(n) ? 0 : n; on_ = Number(v["Settings.SmallScreen"]) == 1 && small(); if (!on_ && !was) return false;
        for (var i:Number = 0; i < KEYS.length; i++) { var k:String = KEYS[i][0]; if (on_ && free(i)) v[k] = String(KEYS[i][2]); else if (raw[k] == undefined) delete v[k]; else v[k] = raw[k]; } return on_ != was;
    }
    static function change(v:Object, key:String, s:String, out:Object):Void { // a setting was changed to s, and stands so in v. Into out comes what the file is to have
        out[key] = s; if (key == "Settings.SmallScreen") { if (Number(s) != 1 && own) out["Settings.SmallOwn"] = v["Settings.SmallOwn"] = "0"; put(v); return; }
        var i:Number = line(key); if (i < 0) return; raw[key] = s; if (!on_) return; var n:Number = Number(s); var bit:Number = 1 << i; var o:Number = own & ~bit; if (n == KEYS[i][2]) raw[key] = out[key] = String(KEYS[i][1]); else if (n == KEYS[i][1]) o |= bit; if (o != own) { own = o; out["Settings.SmallOwn"] = v["Settings.SmallOwn"] = String(o); }
    }
    static function asks(v:Object):Boolean { return !later && v["Settings.SmallScreen"] == undefined && v["Settings.Mode"] != undefined && Number(v["Settings.Setup"]) != 1 && small() && (free(0) || free(1)); } // is the question still to come? Not beside the window of the first start
}
