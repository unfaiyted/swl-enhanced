// Our own commands in the slots of the cross hotbar, and the addon "sprint" in the large UI: its clock, and switching it. SwlPadSmall and SwlPadDesk do the same with mouse and keyboard.
// The DLL decides whether a press counts (Pause in src/mapper.h) and says what it was: 9 follow my target, 40 to 42 marks and measurements, 43 and 44 sprint by itself is on or off now, 45 follow somebody, 46 following has ended, 47 you have pressed the sprint key of the game.
class SwlPadOwn {
    static var sprint:SwlPadSprint; static var host:SwlPadBar;
    // While the addon is on and there is no fight, the clock comes in every step and not four times a second: the time is set in tenths of a second. look() itself lets most of them pass
    static function start(b:SwlPadBar):Void { stop(); host = b; SwlPadRota.add(b, "sprint", {tick:function() { SwlPadOwn.tick(); }, rests:function() { return SwlPadOwn.sprint == undefined || SwlPadOwn.sprint.still; }}); }
    static function stop():Void { sprint.rest(); sprint = undefined; }
    static function on_():Boolean { return SwlPadCfg.num("Addons.sprint") != 0; }
    // The addon "remind" has the same clock; its look() lets all but one call in 2.5 seconds pass. Not while a window of ours covers the line
    static function wish(k:String, def:Number):Number { return SwlPadCfg.values["Addon.remind." + k] == undefined ? def : SwlPadCfg.num("Addon.remind." + k); }
    static function remind():Void { if (host.shown == 0) SwlPadRemind.look(wish("Effects", 1) != 0 ? wish("Minutes", 2) : 0, wish("Agents", 1) != 0, wish("Money", 1) != 0, wish("Day", 1) != 0); }
    static function tick():Void {
        if (sprint != undefined && getTimer() - sprint.at < SwlPadSprint.EVERY && on_()) return; // it would let this one pass anyway
        if (SwlPadGraphics.waits(SwlPadCfg.values)) { var g:String = SwlPadGraphics.step(SwlPadCfg.values, SwlPadCfg.change); SwlPadCfg.flush(); if (g != "") SwlPadTarget.message(g); }
        if (SwlPadCfg.values["Addons.remind"] > 0) remind(); // off: not one call
        if (!on_()) { if (sprint != undefined) stop(); return; } if (sprint == undefined) sprint = new SwlPadSprint(); var after:Number = SwlPadCfg.num("Addon.sprint.After"); sprint.look(after > 0 ? after : 2, host.shown > 0 && host.opening > 0, host.trail.going);
    }
    static function use(b:SwlPadBar, id:Number):Void {
        if (id == 47) { sprint.key(); return; } if (id == 42) { var measuring:Boolean = SwlPadMeter.P != undefined; SwlPadMeter.start(b, SwlPadAction.PAUSE.CMDCOST); if (measuring) return; /* it says so */ }
        if (id == 9) { b.trail.start(); id = 45; } else if (id == 45) b.trail.near(); else if (id == 43 || id == 44) { if (SwlPadCfg.values["Addons.sprint"] == undefined) { SwlPadTarget.message("The addon Sprint is not installed"); return; } SwlPadCfg.values["Addons.sprint"] = id == 43 ? "1" : "0"; SwlPadCfg.nums = {}; switched(); } // the DLL writes it down
        b.acts.command(id); b.wake();
    }
    static function switched():Void { tick(); if (on_()) sprint.press(); SwlPadTarget.message("Sprint by itself: " + (on_() ? "on" : "off")); }
    static function typed(w:String):Void { // /padsprint, with on or off behind it or nothing
        if (SwlPadCfg.values["Addons.sprint"] == undefined) { SwlPadChat.print("The addon Sprint is not installed."); return; } w = w.toLowerCase(); if (w != "" && w != "on" && w != "off") { SwlPadChat.print("/padsprint switches it on or off; also /padsprint on and /padsprint off"); return; }
        var v:Boolean = w == "" ? !on_() : w == "on"; if (v != on_()) SwlPadCfg.change("Addons.sprint", v ? "1" : "0"); switched(); host.wake();
    }
    static function lit(b:SwlPadBar, k:String):Boolean { return k == "CMDSPRINT" ? on_() : b.trail.going == true; } // a slot that is on
}
