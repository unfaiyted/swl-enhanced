// The game's windows for setting up a scenario and for its result, used as they are: what Cross does is marked in them, and a line below names the buttons.
import com.GameInterface.Game.CharacterBase;
class SwlPadGroupGame {
    static var W:Number = 520; static var MENUS:Array = ["Objective", "Location", "Time", "Difficulty", "Role"];
    var host:SwlPadBar; var kind:String; var w:MovieClip; var sel:Number; var since:Number; var sure:SwlPadSure; var note:String; var noteAt:Number; var left:Boolean; var small:Boolean; var aimed:Boolean; var aimAt:Number; var mark:MovieClip; var drawn:String; var plate:MovieClip; var name:SwlPadHint; var help:SwlPadHint;
    function SwlPadGroupGame(p:MovieClip, b:SwlPadBar) {
        host = b; kind = note = drawn = ""; sel = since = noteAt = 0; aimAt = -9999; left = small = aimed = false; plate = SwlPadArt.clip(p, "gameplate"); SwlPadArt.glass(plate, 0, 0, W, 56, 6, SwlPadArt.CLEAR); name = new SwlPadHint(plate, "name", 10, 5, W - 20, 15, "center", true, SwlPadArt.TEXT); help = new SwlPadHint(plate, "help", 10, 32, W - 20, 13, "center", false, SwlPadArt.SOFT); sure = new SwlPadSure(plate, "ask", 6, 4, W - 12); plate._visible = false;
    }
    static function setup():MovieClip { return _root["scenariointerface"]["m_Window"]["m_Content"]; }
    static function report():MovieClip { return _root["scenarioscoreboard"]["m_Window"]["m_Content"]; } // the module is called ScenarioReport, clips go by the name of their file
    static function there(m:MovieClip):Boolean { return m != undefined && m._parent != undefined && m["m_" + (m == setup() ? "Activate" : "Accept") + "Button"] != undefined; }
    function find():Boolean { // is there a window for us?
        if (CharacterBase.IsInReticuleMode()) aimAt = getTimer(); var c:MovieClip = there(setup()) ? setup() : there(report()) ? report() : undefined; if (c != w) { unmark(); w = c; left = small = false; kind = c == undefined ? "" : c == setup() ? "setup" : "report"; aimed = getTimer() - aimAt < 1500; if (c != undefined) SwlPadBar.say("group: scenario " + kind); } return w != undefined;
    }
    function wants():Boolean { return !left && !fight(); }
    static function fight():Boolean { return SwlPadGroupData.me().IsInCombat() == true; }
    function waits():Boolean { return kind == "report" && w._parent != undefined; } // put aside, can be fetched again
    function begin():Void { since = getTimer(); sure.no(); note = drawn = ""; sel = 0; left = false; if (small) { small = false; _root["scenarioscoreboard"]["MaximizeWindowHandler"](); } plate._visible = true; draw(); }
    function end(shut:Boolean):Void { // shut: the player pressed Circle
        unmark(); plate._visible = false; if (!shut || w == undefined) return; left = true;
        if (kind == "setup") { _global.com.GameInterface.ScenarioInterface.CloseSetupInterface(); if (aimed) CharacterBase.SetReticuleMode(); return; } small = true; _root["scenarioscoreboard"]["MinimizeWindowHandler"](); if (aimed) CharacterBase.SetReticuleMode(); // the result takes the aim away without giving it back; the way out stays as the game's small button
    }

    // ---- the choices ----
    function rows():Array { // what can be marked, from top to bottom
        if (kind == "report") return [{b:w["m_AcceptButton"]}]; var o:Array = []; for (var i:Number = 0; i < MENUS.length; i++) { var d:MovieClip = w["m_" + MENUS[i] + "Dropdown"]; if (d != undefined && d._visible) o.push({b:d, key:MENUS[i], y:d._y}); } o.sortOn("y", Array.NUMERIC); o.push({b:w["m_ActivateButton"]}); return o;
    }
    static function words(d:Object):String { var s = d.dataProvider[d.selectedIndex]; return s == undefined ? "" : SwlPadQuestData.plain(String(s)); }
    function turn(r:Object, by:Number):Void {
        var d:Object = r.b; var n:Number = d.dataProvider.length; if (!(n > 1)) return; var was:Object = w["m_Locations"]; d.selectedIndex = (Number(d.selectedIndex) + by + n) % n; if (r.key == "Objective" && w["m_Locations"] == was) w["SlotObjectiveChanged"](); w["SetDescription"](); // the list tells the window itself; if this client's does not, we do
    }
    function deep():Boolean { return sure.key != ""; }
    function back():Void { sure.no(); draw(); }
    function press(b:Number):Void {
        if (getTimer() - since < 400) return; if (b != SwlPadMenu.CROSS) sure.no(); note = ""; var a:Array = rows(); var r:Object = a[sel];
        if (kind == "report") { if (b == SwlPadMenu.UP || b == SwlPadMenu.DOWN) { var l:Object = w["m_EventScrollingList"]; var most:Number = l.dataProvider.length - (l.rowCount > 0 ? l.rowCount : 1); l.scrollPosition = Math.max(0, Math.min(Math.max(0, most), Number(l.scrollPosition) + (b == SwlPadMenu.UP ? -1 : 1))); } }
        else if (b == SwlPadMenu.UP) sel = Math.max(0, sel - 1); else if (b == SwlPadMenu.DOWN) sel = Math.min(a.length - 1, sel + 1); else if ((b == SwlPadMenu.LEFT || b == SwlPadMenu.RIGHT) && r.key != undefined) turn(r, b == SwlPadMenu.LEFT ? -1 : 1);
        if (b == SwlPadMenu.TRIANGLE && kind == "setup") { left = true; unmark(); plate._visible = false; host.showScreen(0); SwlPadCfg.tap("NONE"); return; } // the pointer
        if (b == SwlPadMenu.CROSS) { if (r.key != undefined) sel = a.length - 1; else go(); } draw();
    }
    function go():Void {
        if (kind == "setup" && w["m_BuyDLC"] == true) { say("This one has to be bought first. Triangle: use the pointer for that."); return; } if (kind == "setup" && w["m_ActivateButton"]["disabled"] == true) { var s:String = SwlPadQuestData.plain(w["m_ActivationStatus"].text); say(s == "" ? "Not possible right now" : s.split("\n").join(" ").split("\r").join(" ")); return; }
        if (!sure.yes(kind + question())) return; SwlPadBar.say("group: scenario " + (kind == "setup" ? "started" : "left")); if (kind == "setup") w["SlotActivateClicked"](); else w["ExitScenario"](); since = getTimer() + 1500;
    }
    function say(s:String):Void { note = s; noteAt = getTimer(); sure.no(); SwlPadSound.play("refuse"); }

    // ---- drawing ----
    static function bounds(m:MovieClip, p:MovieClip):Object { var b:Object = m.getBounds(p); return b == undefined || !(b.xMax - b.xMin > 0) || b.xMax - b.xMin > 9999 ? undefined : b; }
    static function ring(p:MovieClip, m:MovieClip, cross:Boolean):MovieClip { // a mark in the game's window p, around its part m
        var b:Object = bounds(m, p); if (b == undefined) return undefined; var k:MovieClip = p.createEmptyMovieClip("swlpadmark", p.getNextHighestDepth()); k._x = b.xMin; k._y = b.yMin; var x:Number = b.xMax - b.xMin; var y:Number = b.yMax - b.yMin; SwlPadArt.box(k, -2, -2, x + 4, y + 4, 6, 0x5CC8FF, 16); SwlPadArt.ring(k, -2, -2, x + 4, y + 4, 6, 2, 0xBFE6FF, 95);
        if (cross) { var g:MovieClip = k.createEmptyMovieClip("g", 1); g._x = -2; g._y = y / 2; SwlPadArt.box(g, -10, -10, 20, 20, 10, 0x0A0C10, 95); SwlPadArt.glyph(g.createEmptyMovieClip("x", 1), true, 2, 1.3); } return k;
    }
    function unmark():Void { mark.removeMovieClip(); mark = undefined; drawn = ""; }
    function question():String { if (kind == "report") return "leave. What you have not picked up stays behind."; var o:Array = [words(w["m_LocationDropdown"])]; if (w["m_RoleDropdown"]._visible) o.push(words(w["m_RoleDropdown"])); else o.push(words(w["m_TimeDropdown"]), words(w["m_DifficultyDropdown"])); return "start " + o.join(", "); }
    function tick():Void { if (note != "" && getTimer() - noteAt > 5000) note = ""; draw(); }
    function draw():Void {
        var a:Array = rows(); if (sel >= a.length) sel = a.length - 1; var r:Object = a[sel]; var b:Object = bounds(r.b, w); var key:String = sel + " " + b.xMin + " " + b.yMin + " " + b.xMax; if (key != drawn || mark._parent == undefined) { unmark(); mark = ring(w, r.b, r.key == undefined); drawn = key; }
        if (sure.key != "" && (a[sel].key != undefined || !sure.asks(kind + question()))) sure.no(); sure.show("Cross again: " + question()); name.visible = sure.key == ""; name.textColor = note != "" ? SwlPadArt.COIN : SwlPadArt.TEXT; name.text = note != "" ? note : r.key != undefined ? words(r.b) : kind == "report" ? "You can look around before you go" : question().substr(6);
        help.text = sure.key != "" ? "Square / Circle: no" : kind == "report" ? "Cross: leave the scenario     Up / Down: scroll     Circle: put aside" : r.key != undefined ? "Cross: to the start     Triangle: the pointer     Left / Right: change     Circle: close" : "Cross: start     Triangle: the pointer     Up / Down: change it     Circle: close";
        under(plate, W, 56, w._parent);
    }
    static function under(p:MovieClip, wide:Number, high:Number, win:MovieClip):Void { // below the game's window, or above it if there is no room
        var b:Object = bounds(win["m_Background"] != undefined ? win["m_Background"] : win, p._parent); if (b == undefined) return; var v:Object = Stage["visibleRect"]; var k:Number = Math.max(.9, Math.min(1.5, v.height / 850)); p._xscale = p._yscale = k * 100; p._x = Math.max(v.x + 4, Math.min(v.x + v.width - wide * k - 4, (b.xMin + b.xMax) / 2 - wide * k / 2)); var y:Number = b.yMax + 8; if (y + high * k > v.y + v.height) y = Math.max(v.y + 4, b.yMin - (high + 8) * k); p._y = y;
    }
}
