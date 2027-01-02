// The developer's stage, docs/stage.md: the "stage" addon opens our screens and moves the marks in them, for pictures. The DLL marks its presses and lets only a few buttons through (src/stage.h);
// here is the second gate, which knows what the screen is really showing. Whatever is not listed is refused. Nothing here ever chooses, confirms, sends or changes anything.
import com.GameInterface.DistributedValue; import com.GameInterface.Game.Character;
class SwlPadStage {
    static var MARK:Number = 50; // added to the number of a button that the stage presses
    static var live:Boolean = false; static var clean:Boolean = false; static var last:Number = 0; static var good:Boolean = false; static var said:String = ""; static var there:Object; static var ended:Boolean = false; static var own:Number = 0; static var pinned:Boolean = false; static var back:Number = 0; // last, good: number of the last press and whether it was let through; own: when a screen that works with a window of the game was last open
    static var HUD:String = " latency pvpminiscoreboard passivebar abilitybar playercastbar targetcastbar dodgebar leftweaponstatus rightweaponstatus leftenergy rightenergy xpbar missiontracker animawheellink signupnotifications compass missiontiertexteffect mainmenuwindow ultimateability mousemodeoverlay crosshaircontroller nametagcontroller playerinfo targetinfo damageinfo teamgui waypoints fifo fadetoblack combatbackground geteffectscontroller "; // parts of the game's screen that come and go without being windows
    static var SCREENS:Object = {s1:1, s2:1, s3:1, s4:1, s5:1, s6:1, s7:1, s8:1, s34:1, s35:1, s11:1, s13:1, s14:1, s15:1, s18:1, s19:1, s20:1, s22:1, s23:1, s25:1, s26:1, s27:1, s29:1, s32:1, s36:1}; static var TIP:Number = 19; // the button that shows the tips of a screen, see SwlPadTip

    static function told(e:Number):Void { // from state.xml: 0 off, 1 on, 2 on and clean, 3 the player plays
        SwlPadStagePlay.told(e); var v:Boolean = e == 1 || e == 2; if (v == live) return; live = v; if (v) pinned = SwlPadBar.inst.screens[18].open == true; else back = SwlPadBar.inst.tick + 10; clean = e == 2; said = ""; ended = good = false; last = 0; there = undefined; own = -9999; if (clean) SwlPadStageNames.begin(); else SwlPadStageNames.end();
    }
    static function line(s:String):Void { SwlPadCfg.seq++; SwlPadBar.say("stage " + SwlPadCfg.seq + " " + s); }
    static function finish(why:String):Void { if (!ended) line("stop " + why); ended = true; } // the DLL ends it. Until then nothing is let through

    // ---- what may be opened ----
    static function why(n:Number):String { // "" if that screen may be shown now. Some ask the game for a window of its own when our setting for them is off, or go on with something unfinished
        var h:SwlPadBar = SwlPadBar.inst; var s:Object = h.screens[n]; if (ended) return "ended"; if (SCREENS["s" + n] != 1 || s == undefined) return "unknown"; if (h.character.IsInCombat()) return "combat"; if (h.screens[10].ask.now != undefined) return "question";
        var set:String = n == 19 ? "OurAgents" : n == 20 ? "OurLore" : n == 25 ? "OurCabal" : n == 26 ? "OurCraft" : n == 27 ? "OurGroups" : n == 29 ? "OurWardrobe" : ""; if (set != "" && SwlPadCfg.num("Settings." + set) == 0) return "off";
        if (n == 4 && s.want != undefined) return "reports"; if (n == 14 && (s.text != "" || s.goal != undefined)) return "unfinished"; if (n == 15 && clean) return "names"; if (n == 23 && s.game.now != undefined) return "window"; if (n == 26 && SwlPadCraft.win() != undefined) return "window"; if (n == 27 && (s.swap.waits() || s.scene.waits())) return "window"; return "";
    }
    static function show(n:Number):Void { // instead of SwlPadBar.showScreen, when the DLL says so
        var no:String = n > 0 ? why(n) : ""; if (no != "") { line("no " + n + " " + no); return; } SwlPadBar.inst.showScreen(n);
    }

    // ---- what may be pressed ----
    static function may(b:Number):Boolean {
        var h:SwlPadBar = SwlPadBar.inst; var n:Number = h.shown; var s:Object = h.screens[n]; if (!live || ended || SCREENS["s" + n] != 1 || h.character.IsInCombat() || deep(h) || h.editing) return false;
        var side:Boolean = b == 2 || b == 3; var tab:Boolean = b == 8 || b == 9; var low:Boolean = b == 16 || b == 17; if (b == SwlPadStageLook.BUTTON) return SwlPadStageLook.can(h); if (b == TIP) return n != 18 || s.big != true; if (!(b >= 0 && b < 4) && !tab && !low) return false; if (SwlPadStageLook.inside(h)) return SwlPadStageLook.may(n, b);
        if (n == 1 || n == 35) return !side; if (n == 34) return !side || s.page == 0; // left and right change a setting, except on the drawing of the hotbar
        if (n == 5 || n == 11) return b < 2; if (n == 13) return tab || low; // the D-pad would move the HUD, and change the minimap
        if (n == 18) return s.big != true; if (n == 19) return !low || (s.tab == SwlPadAgents.PEOPLE && s.mode == "");
        if (n == 20) return b != 17; // R2 goes through the new ones and marks them as read
        if (n == 25) { if (b == 17) return false; if (!tab || !clean) return true; var to:Number = s.page; do { to = (to + (b == 8 ? SwlPadCabal.PAGES.length - 1 : 1)) % SwlPadCabal.PAGES.length; } while (!SwlPadCabal.mine(to)); return to != SwlPadCabal.LOG; } // the log names people who are on no list any more
        if (low) return false; // bags: buys slots, sorts; mounts and dressing room: settings; keyboard: R2 sends
        if (n == 4) return !tab || (s.tab + (b == 8 ? 3 : 1)) % 4 != SwlPadQuests.REPORTS; // that page tells the server that rewards are being looked at
        if (n == 23) return s.ours == true; if (n == 26) { if (!tab) return true; if (s.busy()) return false; for (var i:Number = 0; i <= SwlPadCraft.LAST; i++) if (s.bench.GetItemAt(i) != undefined) return false; return true; }
        if (n == 32 || n == 36) return b < 2; // left and right switch things on and off
        if (n == 27) return s.now == undefined && s.foot != true; return n == 2 || n == 3 || n == 6 || n == 7 || n == 8 || n == 14 || n == 15 || n == 22 || n == 29;
    }
    static function press(b:Number, n:Number):Void { good = may(b); last = n; if (!good) return; if (b == TIP) good = SwlPadBar.inst.tip.stage(); else if (b == SwlPadStageLook.BUTTON) SwlPadStageLook.go(SwlPadBar.inst); else SwlPadBar.inst.press(b); }
    static function deep(h:SwlPadBar):Boolean { return h.screens[h.shown].deep() == true && !SwlPadStageLook.inside(h); } // a step of ours, or a question

    // ---- every frame, the last thing in it ----
    static function frame():Void {
        var h:SwlPadBar = SwlPadBar.inst; if (SwlPadStagePlay.lit) { SwlPadStagePlay.frame(h); return; } if (!live) { if (pinned && h.tick > back) { pinned = false; if (h.shown == 0 && !h.screens[18].open) h.screens[18].appear(); } return; } /* the map had stood open beside the game */ if (h.character.IsInCombat()) finish("combat"); if (h.tick % 4 == 0) windows(h); if (clean) SwlPadStageNames.frame(h);
        var s:String = h.shown + " " + (deep(h) ? 1 : 0) + " " + (!clean || SwlPadStageNames.tidy(h) ? 1 : 0) + " " + last + " " + (good ? 1 : 0); if (s != said || h.tick % 30 == 0) { said = s; line(s); }
    }
    static function windows(h:SwlPadBar):Void {
        if (h.shown == 26 || h.shown == 29) own = getTimer(); var now:Object = {}; for (var k:String in _root) if (typeof(_root[k]) == "movieclip" && _root[k]._parent == _root) now[k] = true;
        if (there != undefined) for (var o:String in now) if (there[o] == undefined) { var l:String = o.toLowerCase(); if (l.substr(0, 12) == "layer2dtext_" || HUD.indexOf(" " + l + " ") >= 0 || l.indexOf("tooltip") >= 0) continue; if ((l == "itemupgrade" || l == "dressingroom") && getTimer() - own < 3000) continue; finish("window " + word(o)); break; }
        there = now;
    }
    static function word(s:String):String { var o:String = ""; for (var i:Number = 0; i < s.length && i < 30; i++) { var c:Number = s.toLowerCase().charCodeAt(i); if ((c > 96 && c < 123) || (c > 47 && c < 58)) o += s.charAt(i); } return o; }
}
