// The game's own questions (yes / no, accept / decline, ok), answered in the game's own small window: the controller's choice is marked on its buttons.
import com.GameInterface.DialogIF;
import com.GameInterface.Game.CharacterBase;
class SwlPadTalkAsk {
    var host:SwlPadBar; var wait:Array; var now:Object; var n:Number; var at:Number; var sel:Number; var count:Number; var mark:MovieClip; var drawn:String;
    function SwlPadTalkAsk(b:SwlPadBar) { host = b; wait = []; n = getTimer(); DialogIF.SignalShowDialog.Connect(onAsk, this); }
    function onAsk(d:DialogIF):Void { wait.push({d:d, seen:false, tries:0, at:n}); if (wait.length > 10) wait.shift(); } // the game's window queues them too and shows one at a time
    static function alive(d:Object):Boolean { return d.m_Window != undefined && d.m_Window._parent != undefined; } // a removed clip keeps its reference but loses its parent
    function current():Object { // the one the game shows right now
        for (var i:Number = 0; i < wait.length; i++) { var r:Object = wait[i]; if (alive(r.d)) { r.seen = true; return r; } if (r.seen) wait.splice(i--, 1); } return undefined;
    }
    function tick(open:Boolean, talk:SwlPadTalk):Void {
        n = getTimer(); var r:Object = SwlPadCfg.num("Settings.OurPrompts") == 0 ? undefined : current(); if (r != now) { unmark(); now = r; if (r != undefined && open) begin(); } if (r == undefined) return;
        var w:MovieClip = r.d.m_Window; if (open) { redraw(); return; }
        // only when the game itself has let go of the controls: an invitation must not take the pad away in a fight
        if (w._visible && r.tries < 3 && (r.tries == 0 || n - r.at >= 3000) && (host.shown > 0 || !CharacterBase.IsInReticuleMode())) { r.tries++; r.at = n; talk.from = host.shown; host.request(10); }
    }
    function begin():Void { // two answers start on the safe one
        var b:Object = _global.Enums.StandardButtons; var k:Number = now.d.m_Buttons; count = k == b.e_ButtonsOk || k == b.e_ButtonsCancel ? 1 : 2; sel = count - 1; at = n; drawn = ""; redraw();
    }
    function press(b:Number):Void {
        if (n - at < 400) return; // the press that caused the question must not answer it
        if (b == SwlPadMenu.CROSS) answer(sel); else if (b == SwlPadMenu.SQUARE) answer(count - 1); else if (count > 1 && (b == SwlPadMenu.LEFT || b == SwlPadMenu.RIGHT)) sel = b == SwlPadMenu.LEFT ? 0 : 1;
        redraw();
    }
    function answer(i:Number):Void { var e:Object = _global.Enums.StandardButtonID; reply(count > 1 && i == 0 ? e.e_ButtonIDYes : e.e_ButtonIDNo); } // the game's single button also reports No
    function dismiss():Void { if (now != undefined) reply(undefined); } // as Esc
    function reply(id:Number):Void {
        unmark(); var d:Object = now.d; for (var i:Number = 0; i < wait.length; i++) if (wait[i] == now) wait.splice(i, 1); now = undefined; if (!alive(d)) return; var w:MovieClip = d.m_Window;
        var f:String = id == undefined ? "SlotESCPressed" : "SlotButtonSelected"; if (w[f] != undefined) w[f](id); else { d.Respond(id == undefined ? -1 : id); d.Close(); }
    }
    function unmark():Void { if (mark != undefined) mark.removeMovieClip(); mark = undefined; drawn = ""; }
    function redraw():Void { // in the game's window itself, so it is above it and goes with it
        if (now == undefined) return; var w:MovieClip = now.d.m_Window; var b:Object = w.m_Button.getBounds(w); if (b == undefined || b.xMin > 100000) return; var wide:Number = (b.xMax - b.xMin) / count; var tall:Number = b.yMax - b.yMin; var s:String = sel + " " + b.xMin + " " + b.yMin + " " + wide; if (s == drawn && mark._parent != undefined) return;
        unmark(); drawn = s; mark = w.createEmptyMovieClip("swlpadmark", w.getNextHighestDepth()); mark._x = b.xMin + sel * wide; mark._y = b.yMin; SwlPadArt.box(mark, 3, 3, wide - 6, tall - 6, 6, 0x5CC8FF, 22); SwlPadArt.ring(mark, 3, 3, wide - 6, tall - 6, 6, 1.5, 0xBFE6FF, 90); var g:MovieClip = mark.createEmptyMovieClip("g", 1); g._x = 19; g._y = tall / 2; SwlPadArt.glyph(g, true, 2, 1.3);
    }
    function stop():Void { DialogIF.SignalShowDialog.Disconnect(onAsk, this); unmark(); wait = []; now = undefined; }
}
