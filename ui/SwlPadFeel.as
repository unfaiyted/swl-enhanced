// For the "rumble" addon: what happens to you, as "data" lines, and only what your own screen shows anyway. Nothing runs while the addon is off.
// feelhit "<number> <thousandths of your health lost>", feeldodge "<number> <1 used, 2 ready>", feelloot "<number>", feelmenu "<number> <1 press, 2 refused>": another number each time. feellife (percent, in fives), feelfight, feelalive: how it is now.
import com.GameInterface.Game.Character;
class SwlPadFeel {
    static var GATHER:Number = 40; static var count:Number = 0; static var told:Object = {}; static var again:Number = 0; static var hp:Number = -1; static var max:Number = -1; static var place:Number = -1; static var lost:Number = 0; static var from:Number = 0; static var waits:Boolean; static var lootAt:Number = -9999;
    static function works():Boolean { return SwlPadCfg.num("Addons.rumble") != 0; } // the addon's own settings are known only while it is on
    static function wants(k:String):Boolean { return works() && SwlPadCfg.num("Addon.rumble." + k) != 0; }
    static function line(k:String, v:String):Void { SwlPadData.seq++; _global.com.GameInterface.LogBase.Warning("SwlPad", "data " + SwlPadData.seq + " " + k + "=" + v); }
    static function event(k:String, v:Object):Void { if (count == 0) count = getTimer() % 100000; count++; line(k, v == undefined ? String(count) : count + " " + v); } // not from 1 after /reloadui, or the first would look like the last one before it
    static function state(k:String, v:Number):Void { if (told[k] === v) return; told[k] = v; line(k, String(v)); }
    static function frame(host:SwlPadBar):Void {
        if (!works()) { hp = -1; told = {}; waits = undefined; return; } var t:Number = getTimer(); if (t - again > 20000) { again = t; told = {}; } // the DLL misses lines while the game is in the background
        var c:Character = Character.GetClientCharacter(); var S:Object = _global.Enums.Stat; var h:Number = c.GetStat(S.e_Health, 2); var m:Number = c.GetStat(S.e_Life, 2); var pf:Number = c.GetPlayfieldID(); if (!(m > 0) || isNaN(h)) return;
        var alive:Boolean = c.IsDead() != true; if (m == max && pf == place && hp >= 0) { if (h < hp && lost == 0) from = t; if (h < hp) lost += hp - h; } else lost = 0; hp = h; max = m; place = pf; // another maximum: gear or level, not a hit
        if (lost > 0 && t - from >= GATHER) { var n:Number = Math.round(1000 * lost / m); lost = 0; if (n > 0 && wants("Hits")) event("feelhit", Math.min(1000, n)); } // several at once are one push
        state("feelalive", alive ? 1 : 0); state("feelfight", c.IsInCombat() ? 1 : 0); state("feellife", h > 0 ? Math.min(100, Math.ceil(h / m * 20) * 5) : 0);
        var w:Boolean = host.dodge.left() > 0; if (waits != undefined && w != waits && alive && wants("Dodge")) event("feeldodge", w ? 1 : 2); waits = w;
    }
    static function rare(it:Object):Boolean { var e:Object = _global.Enums.ItemPowerLevel; var r:Number = it.m_Rarity; return r != undefined && (r == e.e_Epic || r == e.e_Legendary || r == e.e_Red); }
    static function gained(e:Object):Void { if (e.it == undefined || !rare(e.it) || !wants("Loot") || getTimer() - lootAt < 1500) return; lootAt = getTimer(); event("feelloot"); }
    static function menu(kind:String):Void { if (wants("Menu")) event("feelmenu", kind == "refuse" ? 2 : 1); }
}
