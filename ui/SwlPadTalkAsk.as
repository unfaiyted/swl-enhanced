// The game's own questions (yes / no, accept / decline, ok), answered in the game's own small window: the controller's choice is marked on its buttons.
import com.GameInterface.DialogIF;
import com.GameInterface.Game.CharacterBase;
class SwlPadTalkAsk {
    var host:SwlPadBar; var wait:Array; var now:Object; var n:Number; var at:Number; var sel:Number; var count:Number; var mark:MovieClip; var drawn:String;
    function SwlPadTalkAsk(b:SwlPadBar) { host = b; wait = []; n = getTimer(); quiet = 0; DialogIF.SignalShowDialog.Connect(onAsk, this); }
    function onAsk(d:DialogIF):Void { if (SwlPadRest.asked) return; SwlPadRota.wake(); wait.push({d:d, seen:false, tries:0, at:getTimer()}); if (wait.length > 10) wait.shift(); } // the game's window queues them too and shows one at a time
    static function alive(d:Object):Boolean { return d.m_Window != undefined && d.m_Window._parent != undefined; } // a removed clip keeps its reference but loses its parent
    function current():Object { // the one the game shows right now
        for (var i:Number = 0; i < wait.length; i++) { var r:Object = wait[i]; if (alive(r.d)) { r.seen = true; quiet = n; return r; } if (r.seen || n - Math.max(r.at, quiet) > NEVER) wait.splice(i--, 1); } return undefined;
    }
    var quiet:Number; static var NEVER:Number = 60000; // when one was up last; a question whose window has not come so long after that never will
    function tick(open:Boolean, talk:SwlPadTalk):Void {
        n = getTimer(); var r:Object; if (SwlPadCfg.num("Settings.OurPrompts") != 0) r = current(); else if (wait.length) wait = []; /* the game's own business */ if (r != now) { unmark(); now = r; if (r != undefined && open) begin(); if (r != undefined && beside()) host.screens[12].leave("the game asks something"); } if (r == undefined) return;
        var w:MovieClip = r.d.m_Window; if (open) { redraw(); return; }
        // only when the game itself has let go of the controls, or a window of ours has the whole pad: an invitation must not take it away in a fight, also not with the quest list, the chat or the like open beside it
        if (w._visible && r.tries < 3 && (r.tries == 0 || n - r.at >= 3000) && ((host.shown > 0 && host.opening != 0) || !CharacterBase.IsInReticuleMode())) { r.tries++; r.at = n; talk.from = beside() ? 0 : host.shown; talk.beside = host.opening == 0; host.request(10); }
    }
    function beside():Boolean { return host.shown == 12 && host.opening == 0; } // the menu for a person, while the player goes on: it goes when a question takes the pad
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
        unmark(); drawn = s; mark = SwlPadPopup.mark(w, b.xMin + sel * wide + 4, b.yMin + 4, wide - 8, tall - 8, free(w, w.m_Button, b.xMin + sel * wide + 4, wide - 8), tall / 2 - 4);
    }
    static function free(w:MovieClip, p:MovieClip, x:Number, wide:Number):Number { // where the button's picture hides nothing of its word: the game writes Yes at the left end and No at the right one
        var r:Object = {a:x + wide, b:x}; words(w, p, x, x + wide, r); if (r.a > r.b) return wide - 14; return x + wide - r.b > r.a - x ? wide - 14 : 14;
    }
    static function words(w:MovieClip, p:MovieClip, from:Number, to:Number, r:Object):Void { // how far the words between two places reach
        for (var k:String in p) { var c:Object = p[k]; if (c._parent != p) continue; if (typeof(c) == "movieclip") { words(w, MovieClip(c), from, to, r); continue; } if (c.textWidth == undefined || !(c.textWidth > 0) || c._visible == false) continue;
            var how:String = c.getTextFormat().align; var spare:Number = c._width - c.textWidth; var x:Number = c._x + (how == "center" ? spare / 2 : how == "right" ? spare - 2 : 2); var a:Object = {x:x, y:0}; var b:Object = {x:x + c.textWidth, y:0}; p.localToGlobal(a); w.globalToLocal(a); p.localToGlobal(b); w.globalToLocal(b); var mid:Number = (a.x + b.x) / 2;
            if (mid > from && mid < to) { r.a = Math.min(r.a, a.x); r.b = Math.max(r.b, b.x); } }
    }
    function stop():Void { DialogIF.SignalShowDialog.Disconnect(onAsk, this); unmark(); wait = []; now = undefined; }
}
