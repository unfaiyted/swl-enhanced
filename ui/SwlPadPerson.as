// The game's own menu for a player. Mostly only its entries are wanted: they go into our menu (SwlPadTargetMenu), and the game's is closed before it is drawn.
// With OurPerson=0, or after R3, it stays and is used with the controller: the choice is marked in it, and choosing does what a click would.
import com.GameInterface.Game.CharacterBase; import com.Utils.ID32;
class SwlPadPerson {
    var host:SwlPadBar; var open:Boolean; var clock:MovieClip; var n:Number; var at:Number; var tries:Number; var sel:Number; var now:MovieClip; var mark:MovieClip; var sure:Number; var tag:SwlPadSure; var sureAt:Number; var sureFrom:Number; var shownAt:Number; var was:Number; var more:SwlPadHint; // more: what the game's menu has not
    static var SERIOUS:Array = ["MakeLeader", "RemoveFromGroup", "LeaveGroup", "LeaveRaid", "RemoveFromRaid", "RemoveFriend", "Ignore", "Demote", "Promote", "StartVoteRetreat", "InviteToGuild", "Summon", "CreateRaid", "MoveSelfToTeam"]; // the game does not ask before these
    function SwlPadPerson(m:MovieClip, b:SwlPadBar) { host = b; open = false; n = at = getTimer(); tries = sel = 0; sure = -1; clock = m; tag = new SwlPadSure(m, "tag", 0, 0, 380); SwlPadRota.add(b, "person", this, true); }
    function rests():Boolean { return !open && now == undefined && kept != true && host.screens[12].next == undefined; }
    static function game():MovieClip { return _root["friendlymenu"]; }
    static function ready():Boolean { return game() != undefined && SwlPadCfg.num("Settings.OurPrompts") != 0; }
    static function menu():MovieClip { var m:MovieClip = game()["m_RightClickMenu"]; return m != undefined && m._parent != undefined && m._visible && m["m_DataProvider"].length > 0 ? m : undefined; }
    // ---- its entries for our menu ----
    var hears:Object; static var asking:Boolean; static var kept:Boolean; // asking: we have the game build it for us; kept: this one is to stay
    static function ours():Boolean { return game() != undefined && SwlPadCfg.num("Settings.OurPerson") != 0; }
    static function build(id:ID32, name:String):Boolean { asking = true; _global.com.Utils.GlobalSignal.SignalShowFriendlyMenu.Emit(id, name, false); asking = false; return menu() != undefined; }
    static function grab():Array { var m:MovieClip = menu(); var a:Array = m["m_DataProvider"]; if (m["CloseSelf"] != undefined) m["CloseSelf"](); if (m._parent != undefined) m.removeMovieClip(); return a == undefined ? [] : a; } // the entries know themselves what to do, also without the menu
    static function take(id:ID32, name:String):Array { return build(id, name) ? grab() : []; }
    static function original(id:ID32, name:String, aimed:Boolean):Boolean { kept = true; if (!build(id, name)) { kept = false; return false; } if (aimed) game()["m_ReticuleMode"] = true; return true; }
    function shown_(id:ID32, name:String, mouse:Boolean):Void { SwlPadRota.wake(); if (!asking && !kept && ours() && menu() != undefined) give(mouse == true); } // the game has just built it, as it heard of this before us
    function give(mouse:Boolean):Void { var g:MovieClip = game(); host.screens[12].theirs({id:g["m_CharID"], name:g["m_Name"], items:grab(), aim:g["m_ReticuleMode"] == true, spot:mouse ? {x:_root._xmouse, y:_root._ymouse} : undefined}); }
    static function serious(s:String):Boolean { for (var i:Number = 0; i < SERIOUS.length; i++) if (s == word(SERIOUS[i])) return true; return false; }

    // ---- the game's menu itself ----
    static function word(k:String):String { return _global.com.Utils.LDBFormat.LDBGetText("CharacterMenuGUI", k); }
    function row(i:Number):MovieClip { return now["m_ItemsContainer"]["m_RightClickItemRenderer_" + i]; }
    function item(i:Number):Object { return now["m_DataProvider"][i]; }
    function usable(i:Number):Boolean { var e:Object = item(i); return e != undefined && !e.m_IsSeparator && !e.m_IsHeadline && e.m_Label != "" && e.IsEnabled() != false; }

    function tick():Void {
        n = getTimer(); host.screens[12].wait(n); if (game() != undefined) { var s:Object = _global.com.Utils.GlobalSignal.SignalShowFriendlyMenu; if (s != hears) { hears.Disconnect(shown_, this); hears = s; s.Connect(shown_, this); } }
        if (menu() == undefined) kept = false; else if (!kept && !open && ours()) give(false); // built before we could hear of it
        var m:MovieClip = ready() ? menu() : undefined; if (m != now) { now = m; tries = 0; mark = undefined; if (open && m != undefined) begin(); }
        if (now == undefined || !open) extra(false); if (now == undefined) { tag.no(); if (open) leave(); return; } if (open) { redraw(); return; }
        if (tries < 3 && (tries == 0 || n - at >= 3000)) { tries++; at = n; host.request(17); } // again if the DLL missed it
    }
    function other():Boolean { return SwlPadFollow.may(game()["m_CharID"]); }
    function extra(v:Boolean):Void { // "Square: follow", below the menu or above it
        if (!v) { if (more != undefined) clock.extra._visible = false; return; } var e:MovieClip = clock.extra; if (more == undefined) { e = SwlPadArt.clip(clock, "extra"); SwlPadArt.box(e, 0, 0, 110, 28, 5, 0x101318, 92); more = SwlPadHint.line(e, "words", 10, 3, 200, 14, "left", false, SwlPadArt.TEXT, "Square: follow"); }
        var b:Object = now.getBounds(clock._parent); var s:Object = Stage["visibleRect"]; var k:Number = SwlPadArt.scale(); e._visible = true; e._xscale = e._yscale = 100 * k; e._x = Math.max(s.x + 6, Math.min(s.x + s.width - 110 * k - 6, b.xMin)); e._y = b.yMax + 6 + 28 * k > s.y + s.height ? b.yMin - 28 * k - 6 : b.yMax + 6;
    }
    function leave():Void { host.showScreen(0); SwlPadCfg.tap("NONE"); }
    function begin():Void { sure = -1; tag.no(); shownAt = n; sel = -1; step(1); }
    function show(v:Boolean):Void { if (v == open) return; open = v; if (v) { now = menu(); if (now == undefined) { open = false; leave(); return; } begin(); redraw(); } else close(); }
    function close():Void { // as clicking beside it, and back to aiming if that is where the player was
        tag.no(); var m:MovieClip = now; now = undefined; mark.removeMovieClip(); mark = undefined; if (m == undefined || m._parent == undefined) return; if (m["CloseSelf"] != undefined) m["CloseSelf"](); else m.removeMovieClip(); if (game()["m_ReticuleMode"]) CharacterBase.SetReticuleMode();
    }
    function step(d:Number):Void { var most:Number = now["m_DataProvider"].length; for (var i:Number = 0; i < most; i++) { sel = (sel + d + most) % most; if (usable(sel)) return; } }
    function press(b:Number):Void {
        if (now == undefined || n - shownAt < 300) return; // not the press that opened it
        if (b == SwlPadMenu.UP || b == SwlPadMenu.DOWN) { ask(-1); step(b == SwlPadMenu.UP ? -1 : 1); redraw(); return; } if (b == SwlPadMenu.SQUARE && sure < 0 && other()) { var who = game()["m_CharID"]; close(); leave(); host.trail.start(who); return; } if (b != SwlPadMenu.CROSS || !usable(sel)) return;
        var e:Object = item(sel); var s:String = e.m_Label; if (serious(s) && sure != sel) { ask(sel); return; }
        if (sure == sel && (n - sureAt < 500 || host.tick - sureFrom < SwlPadSure.FRAMES)) return; // a double press is no answer
        if (s == _global.com.Utils.LDBFormat.LDBGetText("FriendsGUI", "sendAMessageMenuItem") && host.log.hidden) { var who:String = game()["m_Name"]; close(); host.showScreen(0); SwlPadCfg.whisper(who); return; } // the game would write it into its own window, which is hidden
        tag.no(); var m:MovieClip = now; now = undefined; mark.removeMovieClip(); mark = undefined; e.SignalItemClicked.Emit(s); if (m._parent != undefined && m["CloseSelf"] != undefined) m["CloseSelf"](); leave();
    }
    function ask(i:Number):Void { if (sure >= 0) { row(sure)["m_Label"].text = item(sure).m_Label; row(sure)["m_Label"].textColor = was; } sure = i; sureAt = n; sureFrom = host.tick; if (i >= 0) { var l:TextField = row(i)["m_Label"]; was = l.textColor; l.textColor = SwlPadArt.GOLD; SwlPadSound.play("ask"); } remark(); mark.removeMovieClip(); mark = undefined; redraw(); }
    function remark():Void { // the question in full, in our own look: the game's menu is only as wide as its words. Below the menu, or above it
        tag.no(); if (!(sure >= 0)) return; tag.key = "?"; tag.show("Cross again: " + item(sure).m_Label + "     Circle: no"); var b:Object = now.getBounds(clock._parent); var v:Object = Stage["visibleRect"]; var k:Number = Math.min(SwlPadArt.scale(), (v.width - 12) / 380); var t:MovieClip = tag.mc; t._xscale = t._yscale = 100 * k;
        t._x = Math.max(v.x + 6, Math.min(v.x + v.width - 380 * k - 6, b.xMin)); t._y = b.yMax + 6 + 26 * k > v.y + v.height ? b.yMin - 26 * k - 6 : b.yMax + 6;
    }
    function deep():Boolean { return sure >= 0; }
    function back():Void { ask(-1); }
    function redraw():Void { // the highlight is the game's own, as under the mouse
        extra(!(sure >= 0) && other());
        var most:Number = now["m_DataProvider"].length; for (var i:Number = 0; i < most; i++) row(i)["m_Background"]._visible = i == sel;
        var r:MovieClip = row(sel); if (r == undefined || (mark._parent == r)) return; mark.removeMovieClip(); mark = r.createEmptyMovieClip("swlpadmark", r.getNextHighestDepth()); mark._x = r["m_Background"]._x + r["m_Background"]._width - 12; mark._y = r["m_Background"]._y + r["m_Background"]._height / 2; SwlPadArt.glyph(mark, true, 2, sure == sel ? 1.4 : 1.1);
    }
    function stop():Void { hears.Disconnect(shown_, this); hears = undefined; mark.removeMovieClip(); SwlPadRota.end(this); }
    function frame():Void {}
}
