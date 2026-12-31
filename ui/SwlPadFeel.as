// For the "rumble" addon: what happens to you, as "data" lines, and only what your own screen shows anyway. Nothing runs while the addon is off.
// feelhit "<number> <thousandths of your health lost>", feeldodge "<number> <1 used, 2 ready>", feelloot and feelreward "<number>": another number each time. feellife (percent, in fives), feelfight, feelalive, feelcast (0, or 1 to 4: the quarter your cast is in): how it is now.
// The clicks of buttons in our menus are not ours: SwlPadTouch.
import com.GameInterface.Game.Character;
class SwlPadFeel {
    static var GATHER:Number = 30; static var count:Number = 0; static var told:Object = {}; static var again:Number = 0; static var hp:Number = -1; static var max:Number = -1; static var place:Number = -1; static var lost:Number = 0; static var from:Number = 0; static var waits:Boolean; static var lootAt:Number = -9999;
    static function works():Boolean { return SwlPadCfg.num("Addons.rumble") != 0; } // the addon's own settings are known only while it is on
    static function wants(k:String):Boolean { return works() && SwlPadCfg.num("Addon.rumble." + k) != 0; }
    static function line(k:String, v:String):Void { SwlPadData.seq++; _global.com.GameInterface.LogBase.Warning("SwlPad", "data " + SwlPadData.seq + " " + k + "=" + v); }
    static function event(k:String, v:Object):Void { if (count == 0) count = getTimer() % 100000; count++; line(k, v == undefined ? String(count) : count + " " + v); } // not from 1 after /reloadui, or the first would look like the last one before it
    static function state(k:String, v:Number):Void { if (told[k] === v) return; told[k] = v; line(k, String(v)); }
    // Dodge and casts in every step, your health in every second one, the rest in every sixth: each question to the game costs, and a push that comes with the next step is not felt as late.
    static var turn:Number = 0; static var me_:Character; static var on_:Boolean = false; static var alive:Boolean = true; static var hits:Boolean; static var dodges:Boolean; static var casts:Boolean; static var gifts:Boolean;
    static function frame(host:SwlPadBar):Void {
        var full:Boolean = turn++ % 6 == 0; if (full) { on_ = works(); if (on_) { hits = wants("Hits"); dodges = wants("Dodge"); casts = wants("Casts"); gifts = wants("Rewards"); me_ = Character.GetClientCharacter(); } }
        if (!on_) { if (hp != -1 || waits != undefined || full) { hp = -1; told = {}; waits = undefined; } return; } var t:Number = getTimer(); if (t - again > 20000) { again = t; told = {}; } // the DLL misses lines while the game is in the background
        var c:Character = me_; if (turn % 2 == 1 || hp < 0) {
            var S:Object = _global.Enums.Stat; var h:Number = c.GetStat(S.e_Health, 2); var all:Boolean = full || h != hp; var m:Number = all ? c.GetStat(S.e_Life, 2) : max; var pf:Number = all ? c.GetPlayfieldID() : place; if (!(m > 0) || isNaN(h)) return;
            if (m == max && pf == place && hp >= 0) { if (h < hp && lost == 0) from = t; if (h < hp) lost += hp - h; } else lost = 0; hp = h; max = m; place = pf; // another maximum: gear or level, not a hit
            if (lost > 0 && t - from >= GATHER) { var n:Number = Math.round(1000 * lost / m); lost = 0; if (n > 0 && hits) event("feelhit", Math.min(1000, n)); } // several at once are one push
            if (full) { alive = c.IsDead() != true; state("feelalive", alive ? 1 : 0); state("feelfight", c.IsInCombat() ? 1 : 0); if (gifts) rewards(c, S); else level = -1; } state("feellife", h > 0 ? Math.min(100, Math.ceil(h / m * 20) * 5) : 0);
        }
        var w:Boolean = host.dodge.wait > 0; if (waits != undefined && w != waits && alive && dodges) event("feeldodge", w ? 1 : 2); waits = w; if (casts) cast(host, c);
    }
    static function rare(it:Object):Boolean { var e:Object = _global.Enums.ItemPowerLevel; var r:Number = it.m_Rarity; return r != undefined && (r == e.e_Epic || r == e.e_Legendary || r == e.e_Red); }
    static function gained(e:Object):Void { if (e.it == undefined || !rare(e.it) || !wants("Loot") || getTimer() - lootAt < 1500) return; lootAt = getTimer(); event("feelloot"); }
    static var level:Number = -1; static var signal:Object; static var me:SwlPadFeel = new SwlPadFeel(); // me: the game holds a listener by its object, and dies with a class
    static function rewards(c:Character, S:Object):Void { // a quest is done, or a new level
        if (signal == undefined) { signal = SwlPadCfg.lib("Quests", "SignalMissionCompleted").SignalMissionCompleted; if (signal != undefined) signal.Connect(me.rewarded, me); } var v:Number = c.GetStat(S.e_Level, 2); if (level > 0 && v == level + 1) reward(); if (v > 0) level = v;
    }
    static function stop():Void { if (signal != undefined) signal.Disconnect(me.rewarded, me); signal = undefined; level = -1; }
    function rewarded():Void { SwlPadFeel.reward(); }
    static function reward():Void { if (wants("Rewards") && getTimer() - rewardAt > 1500) { rewardAt = getTimer(); event("feelreward"); } }
    static var rewardAt:Number = -9999;
    static function cast(host:SwlPadBar, c:Character):Void { var b:Object = host.cast.bars[0]; var p:Number = b.busy && !b.empties ? c.GetCommandProgress() : 0; state("feelcast", b.busy && !b.empties ? 1 + Math.min(3, Math.floor((p > 0 ? p : 0) * 4)) : 0); }
}
