// Health, target, cast bars and dodge stand above the game's displays of the two weapons (docs/hud.md, "The usual places"). Until pre.12 they lay on them, and swlpad.ini comes with every place written out. So in an older file nobody can see
// by one number whether it was chosen. But by all of them: where nothing of this was ever moved, it gets the new places, once. Where anything was, all stays as it is, also what the file does not have. Dodge.Y tells an older file: it never came with one.
class SwlPadUsual {
    static var WAS:Array = [["Health.Y", -198, -250], ["Target.Y", -198, -250], ["Cast.Y", -290, -340], ["CastTarget.Y", -290, -340], ["Dodge.Y", -157, -218], ["Bar.Y", -84, -84], ["Bar.X", 0, 0], ["Health.X", -155, -155], ["Target.X", 155, 155], ["Cast.X", -155, -155], ["CastTarget.X", 155, 155], ["Dodge.X", 0, 0]]; // as it was, as it is
    static var PARTS:Array = ["Bar", "Health", "Target", "Cast", "CastTarget", "Dodge"];
    static function moved(v:Object):Boolean {
        for (var i:Number = 0; i < WAS.length; i++) { var s:String = v[WAS[i][0]]; if (s != undefined && Number(s) != WAS[i][1] && Number(s) != WAS[i][2]) return true; }
        for (var j:Number = 0; j < PARTS.length; j++) { var z:String = v[PARTS[j] + ".Scale"]; if (z != undefined && Number(z) != 100) return true; } return false;
    }
    // v: the settings as the file has them, before SwlPadSizes.take. Into out comes what the file is to have. true: something does
    static function carry(v:Object, out:Object):Boolean {
        if (v["Dodge.Y"] != undefined || v["Health.X"] == undefined) return false; /* the last: SwlPadFrames.apply comes first */ var own:Boolean = moved(v); var bits:Number = Number(v["Settings.SmallOwn"]); if (isNaN(bits)) bits = 0; var were:Number = bits;
        for (var i:Number = 0; i < WAS.length; i++) { var k:String = WAS[i][0]; var n:Number = SwlPadSizes.line(k); if (own && n >= 0) bits |= 1 << n; if (own ? v[k] == undefined : Number(v[k]) != WAS[i][2]) v[k] = out[k] = String(WAS[i][own ? 1 : 2]); }
        if (bits != were && SwlPadSizes.small()) v["Settings.SmallOwn"] = out["Settings.SmallOwn"] = String(bits); return true; // nor do the places for a small screen move anything there
    }
}
