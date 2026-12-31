// The game's saved sets ("builds"): what may be believed of its list, names, places, and what it says when it refuses. For our page of builds (SwlPadBuilds) and for everybody else who asks for one, also the hotbars for mouse and keyboard, which have a copy of it: so it uses no other class of ours.
// The client keeps one list for the whole session, but IsLoaded() belongs to the character it has just made: after a change of zone the character is a new one, the list is still there and right, nobody asks the server again, and IsLoaded() stays false for good. So it only counts when it is true (docs/findings.md).
import com.GameInterface.Game.Character;
import com.GameInterface.DistributedValue;
class SwlPadSets {
    static var NONE:Number = 0; static var ASKING:Number = 1; static var SILENT:Number = 2; static var SURE:Number = 3; static var WAIT:Number = 3000; static var MOST:Number = 30; // the client takes no longer name
    static var asked:String; static var at:Number; static var sure:String; // the character we have asked for, when, and the one whose list was right
    static function forget():Void { sure = asked = undefined; } // a character has gone or come: with another one the client empties its list, and an empty one must not be taken for right until the server has answered
    static function G():Object { return _global.com.GameInterface.GearManager; }
    static function names():Array { var a:Array = G().GetBuildList(); if (a == undefined) return []; a = a.slice(); a.sort(); return a; }
    static function state():Number { // SURE: the list is right, also when it is empty. ASKING: the server was asked just now. SILENT: it has not answered, so there may be sets we do not see
        if (G().GetBuildList == undefined) return NONE; var me:String = String(Character.GetClientCharID()); if (G().IsLoaded() == true) sure = me; if (sure == me || names().length) return SURE;
        if (asked != me) { asked = me; at = getTimer(); G().ForceReload(); } return getTimer() - at < WAIT ? ASKING : SILENT; // asking empties the client's list, so only when it is empty
    }
    static function closed():Boolean { return DistributedValue.GetDValue("Skillhive_Allowed", true) == false; } // the game's window for sets is a part of its abilities window, and the first missions keep that shut. There is no level or unlock for sets by themselves
    static function tweak(n:String):Number { var U:Object = _global.com.GameInterface; U = U.Utils.GetGameTweak != undefined ? U.Utils : U.UtilsBase; return num(U.GetGameTweak(n)); }
    static function num(n):Number { n = Number(n); return n > 0 ? n : 0; }
    static function space():Number { return tweak("FreeGearBuildSlots") + num(Character.GetClientCharacter()["GetStat"](_global.Enums.Stat.e_UnlockedGearBuildSlots)); } // 5, if the server does not say otherwise
    static function room():Boolean { var s:Number = space(); return s == 0 || names().length < s; } // 0: the game did not say
    static function most():Number { return tweak("MaxGearBuildSlots"); }
    static function price():Number { return tweak("GearManagerSlotPurchaseCost"); }
    static function forSale():Boolean { return G().BuyBuildSlot != undefined && space() > 0 && space() < most() && price() > 0; } // the game sells one when all others are used
    static function fight():Boolean { return Character.GetClientCharacter().IsInCombat() == true; }
    static function has(n:String):Boolean { var a:Array = names(); for (var i:Number = 0; i < a.length; i++) if (a[i] == n) return true; return false; }
    static function free():String { var i:Number = 1; while (has("Build " + i)) i++; return "Build " + i; }
    static function trim(s:String):String { while (s.charAt(0) == " ") s = s.substr(1); while (s.charAt(s.length - 1) == " ") s = s.substr(0, s.length - 1); return s; }
    static function wrong(n:String):String { // why the client would not take this name, "" if it does
        if (n == "") return "A build needs a name."; if (n.length > MOST) return "A name has " + MOST + " letters at most."; for (var i:Number = 0; i < n.length; i++) { var c:Number = n.charCodeAt(i); if (c == 45 || c == 47) return "The game allows no - and no / in the name of a build."; if (c < 32 || c > 126) return "The game allows only plain letters, numbers and signs in the name of a build."; }
        return has(n) ? "You already have a build called " + n + "." : "";
    }
    static function refusal(code:Number):String { var t:String = _global.com.Utils.LDBFormat.LDBGetText("CharStatSkillGUI", "Error_" + code); for (var a:Number = t.indexOf("<"); a >= 0 && t.indexOf(">", a) > a; a = t.indexOf("<")) t = t.substr(0, a) + t.substr(t.indexOf(">", a) + 1); return t == undefined || t == "" || t == "undefined" ? "The game reported error " + code + "." : t; }
}
