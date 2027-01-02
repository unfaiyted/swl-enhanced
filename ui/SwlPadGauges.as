// The game's displays of the two weapons grow and shrink with "Size of everything on the screen", so that hotbar, dodge, health and cast bars stand to them as at 100 % (docs/hud.md, "The usual places"). Through the game's own settings for their size and place, noted in SwlPadKept.
// Hands off where the player has moved or sized one of them, or anything of ours around them: then all stays as it is. Worked out when settings or the screen change and when the game sets its displays back, never in a frame.
import com.GameInterface.DistributedValue;
class SwlPadGauges {
    static var PARTS:Array = ["LeftWeaponStatus", "RightWeaponStatus"]; static var FROM:Array = [-320, 115]; static var UP:Number = 225; // where the game puts them, from the middle and from below, times the size of its interface
    static var ROUND:Array = ["Bar", "Dodge", "Health", "Target", "Cast", "CastTarget"]; var host:SwlPadBar; var heard:Array; var busy:Boolean;
    function SwlPadGauges(b:SwlPadBar) { host = b; busy = false; heard = []; for (var i:Number = 0; i < 2; i++) { heard[i] = DistributedValue.Create(PARTS[i] + "Scale"); heard[i].SignalChanged.Connect(changed, this); } }
    function stop():Void { for (var i:Number = 0; i < heard.length; i++) heard[i].SignalChanged.Disconnect(changed, this); heard = []; }
    static function unit():Number { return Math.max(Math.min(1600, Stage["visibleRect"].width) / 1702, .8); } // GUIResolutionScale, as HUDController works it out
    static function wanted():Number { return Math.round(100 * SwlPadCfg.whole() / (SwlPadSizes.on_ ? 1.05 : 1)); } // the sizes for a small screen were made for 105 %
    static function left():Number { return Stage["visibleRect"].width / 2 - 398 * unit() * wanted() / 100; } // how far the left one reaches: the grenades of a rifle
    static function num(k:String):Number { var v:Object = DistributedValue.GetDValue(k); return v == undefined || v == "undefined" ? NaN : Number(v); }
    static function spot(i:Number, size:Number):Object { var v:Object = Stage["visibleRect"]; var k:Number = unit() * size / 100; return {x:Math.round(v.width / 2 + FROM[i] * k), y:Math.round(v.height - UP * k), k:k}; }
    static function usual(i:Number, size:Number):Boolean { var s:Object = spot(i, size); var x:Number = num(PARTS[i] + "X"); var y:Number = num(PARTS[i] + "Y"); return (isNaN(x) || Math.abs(x - s.x) <= 2) && (isNaN(y) || Math.abs(y - s.y) <= 2); } // nobody has moved it
    static function free(i:Number, kept:Object):Boolean { var n:Number = num(PARTS[i] + "Scale"); var e:Object = kept.list[PARTS[i] + "Scale"]; return (n == 100 || (e != undefined && e.set == SwlPadKept.code(n))) && usual(i, n); }
    static function around():Boolean { // is all of ours around them where it comes?
        for (var i:Number = 0; i < ROUND.length; i++) for (var j:Number = 0; j < 3; j++) { var k:String = ROUND[i] + [".X", ".Y", ".Scale"][j]; if (SwlPadCfg.num(k) != Number(SwlPadSizes.usual(k, SwlPadCfg.def(k)))) return false; } return true;
    }
    static function meets(i:Number, size:Number):Boolean { // would it lie on the other one, which the player has moved?
        var a:Object = spot(i, size); var k:Number = unit() * num(PARTS[1 - i] + "Scale") / 100; var x:Number = num(PARTS[1 - i] + "X"); var y:Number = num(PARTS[1 - i] + "Y"); return a.x - 75 * a.k < x + 235 * k && x - 75 * k < a.x + 235 * a.k && a.y - 14 * a.k < y + 78 * k && y - 14 * k < a.y + 78 * a.k;
    }
    function fit():Void {
        if (busy || host.screens[13].open) return; var kept:Object = SwlPadKept.read(); if (kept == undefined || !around()) return; /* unknown to the game until it was restarted: what cannot be put back is not changed */ var to:Number = wanted(); var ok:Array = [free(0, kept), free(1, kept)]; busy = true;
        for (var i:Number = 0; i < 2; i++) { if (!ok[i] || (num(PARTS[i] + "Scale") == to) || (!ok[1 - i] && meets(i, to))) continue; var s:Object = spot(i, to); DistributedValue.SetDValue(PARTS[i] + "X", s.x); DistributedValue.SetDValue(PARTS[i] + "Y", s.y); SwlPadKept.put(PARTS[i] + "Scale", to); } busy = false; // the last one makes the game lay them out
    }
    function changed(v:Object):Void { var n:String = v.GetName(); if (isNaN(num(n.substr(0, n.length - 5) + "X"))) fit(); } // the game has set its displays back, as for another screen: it forgets their places first. The wheel in its own edit mode leaves them, and is the player's
    function back():Void { var kept:Object = SwlPadKept.read(); stop(); if (kept != undefined) for (var i:Number = 0; i < 2; i++) if (num(PARTS[i] + "Scale") != 100 && free(i, kept)) { DistributedValue.SetDValue(PARTS[i] + "X", "undefined"); DistributedValue.SetDValue(PARTS[i] + "Y", "undefined"); } } // before SwlPadKept puts the sizes back: the game finds the places itself
}
