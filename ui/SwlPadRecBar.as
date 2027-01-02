// What SwlPadRecord measures of the large interface: fewer parts than "/pad cost" (SwlPadMeter), as it goes on for hours. What is not named here counts for the step itself.
import com.GameInterface.Game.Shortcut;
class SwlPadRecBar {
    static function clear():Void { if (SwlPadMeter.P != undefined) { SwlPadMeter.stop(); SwlPadDev.over(); SwlPadChat.print("A recording begins, it measures this too: the answer stands in its report."); } }
    static function parts():Array { // name, object, function, kind
        var b:SwlPadBar = SwlPadBar.inst; var T:Array = [["state.xml, asking", b, "poll"], ["state.xml, reading", b, "onState"], ["hotbar: contents", b, "refresh"], ["hotbar: drawing", b, "hotbar"], ["targets", b.target, "frame"], ["chat", b.log, "always"], ["chat: lines coming in", b.log, "take"], ["chat: drawing", b.log, "rows", 4], ["casts", b.cast, "frame"], ["map", b.map, "always"], ["party", b.party, "frame"], ["health and effects", b.frames, "always"], ["facts for addons", SwlPadData, "frame"], ["quest list: all of it", b.tracker, "redraw"], ["quest list: looking", b.tracker, "look"], ["loot list: drawing", b.gains, "draw"], ["windows made", b.later, "frame"], ["tooltip", b.tip, "frame"], ["windows opened and closed", b, "showScreen", 3], ["settings taken in", b, "applyConfig"], ["presses in windows", b, "press"]];
        for (var j:Number = 0; j < SwlPadRota.L.length; j++) T.push([SwlPadRota.L[j].name, SwlPadRota.L[j].o, SwlPadRota.L[j].what]); for (var w:Number = 1; w < b.screens.length; w++) T.push(["the open window", b.screens[w], "frame"]); T.push(["all clocks", SwlPadRota, "run"], ["the step itself", b, "frame", 2]); return T;
    }
    static function taken():Boolean { return SwlPadMeter.P != undefined; } // "/pad cost" stands in the same places
    static function few():Array { // for a mark: the whole step, and what does much at once
        var b:SwlPadBar = SwlPadBar.inst; return [["state.xml, reading", b, "onState"], ["hotbar: contents", b, "refresh"], ["chat: drawing", b.log, "rows", 4], ["quest list: all of it", b.tracker, "redraw"], ["loot list: drawing", b.gains, "draw"], ["windows opened and closed", b, "showScreen", 3], ["settings taken in", b, "applyConfig"], ["presses in windows", b, "press"], ["all clocks", SwlPadRota, "run"], ["the step itself", b, "frame", 2]];
    }
    static function signals():Array { // object, signal, name: always the same ones in the same places
        var b:SwlPadBar = SwlPadBar.inst; var me:Object = b.character; var foe:Object = b.frames.foe.who; var Q:Object = com.GameInterface.QuestsBase; return [[me, "SignalStatChanged", "life and values, yours"], [me, "SignalBuffAdded", "effect added, yours"], [me, "SignalBuffUpdated", "effect renewed, yours"], [me, "SignalBuffRemoved", "effect gone, yours"], [foe, "SignalStatChanged", "life and values, target"], [foe, "SignalBuffAdded", "effect added, target"], [foe, "SignalBuffUpdated", "effect renewed, target"], [foe, "SignalBuffRemoved", "effect gone, target"], [Shortcut, "SignalCooldownTime", "cooldown"], [Shortcut, "SignalShortcutEnabled", "ability usable or not"], [Shortcut, "SignalShortcutRangeEnabled", "ability in reach or not"], [Q, "SignalGoalProgress", "quest goal"], [b.bag, "SignalItemAdded", "bag: added"], [b.bag, "SignalItemChanged", "bag: changed"]];
    }
    static function near():Object { var s:Object = SwlPadBar.inst.target.seen; return s == undefined ? {} : s; }
    static function window():Number { return SwlPadBar.inst.shown > 0 ? SwlPadBar.inst.shown : 0; }
    static function made():Number { var n:Number = _global.GUIFramework.SFClipLoader.m_NextClipID; return n > 0 ? n : 0; }
}
