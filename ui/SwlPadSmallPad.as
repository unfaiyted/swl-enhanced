// A window of the small UI, with everything that chooses in it: the mouse pointer, Escape, and a controller. With the game's own controls the DLL reads no controller, except while such a window is open: then it hands over the presses
// and the game hears nothing of them (SMALL in settings.h). Without a controller, or with an older DLL, the mouse does it all.
// The window: mc, press(button), shut(), and deep() / back() for steps inside it.
import com.GameInterface.Game.CharacterBase;
class SwlPadSmallPad {
    static var UP:Number = 0; static var DOWN:Number = 1; static var LEFT:Number = 2; static var RIGHT:Number = 3; static var L1:Number = 8; static var R1:Number = 9; static var CROSS:Number = 12; static var CIRCLE:Number = 13; static var SCREEN:Number = 33;
    var win:Object; var mine:Boolean; var opening:Number; var presses:Number; var told:Boolean; var aimed:Boolean; var node:Object; var used:Boolean; var sticks:String; // sticks: where they are, as state.xml has it; mine: the DLL has given us the buttons; used: one was pressed, so the help names them
    function SwlPadSmallPad() { mine = told = aimed = used = false; opening = 0; }
    function take(w:Object):Void { // a window opens. Another one that is open goes
        if (win == w) return; if (win != undefined) { var old:Object = win; let(old); old.shut(); } win = w; SwlPadSmall.inst.button.config(); mine = told = used = false; SwlPadSmall.send("screen", String(SCREEN));
        aimed = CharacterBase.IsInReticuleMode(); if (aimed) CharacterBase.ExitReticuleMode(); /* so that there is a pointer */ node = escape(function() { w.shut(); });
    }
    function let(w:Object):Void { if (win != w) return; win = undefined; SwlPadSmall.inst.button.config(); SwlPadSmall.send("press", "NONE"); unescape_(node); node = undefined; if (aimed && !CharacterBase.IsInReticuleMode()) CharacterBase.SetReticuleMode(); }
    static function escape(f:Function):Object { // the game's Escape key closes what was opened last
        var G:Object = _global.com.GameInterface; if (G.EscapeStack.Push == undefined || G.EscapeStackNode == undefined) return undefined;
        var o:Object = {f:f, call:function() { this.f(); }}; o.node = {}; o.node.__proto__ = G.EscapeStackNode.prototype; G.EscapeStackNode.apply(o.node); o.node.SignalEscapePressed.Connect(o.call, o); G.EscapeStack.Push(o.node); return o;
    }
    static function unescape_(o:Object):Void { if (o != undefined) o.node.SignalEscapePressed.Disconnect(o.call, o); }
    function heard(a:Object):Void { // state.xml
        sticks = a.z; var m:Number = parseInt(a.m, 10); var n:Number = parseInt(a.n, 10); opening = parseInt(a.g, 10); var from:Number = presses; presses = n; if (win == undefined) return;
        if (m == SCREEN) mine = true; else if (mine) { win.shut(); return; } // Circle, Options or Escape
        if (mine && from != undefined && n > from) for (var i:Number = 8 - Math.min(8, n - from); i < 8 && win != undefined; i++) { var k:Number = parseInt(a.k.substr(i * 2, 2), 10); if (k == 99) continue; used = true; if (k == CIRCLE) { if (win.deep()) win.back(); SwlPadSmall.send("back", opening + " " + (n - 7 + i)); } else win.press(k); }
        if (mine && win != undefined && win.deep() != told) { told = !told; SwlPadSmall.send("deep", opening + " " + (told ? 1 : 0)); }
    }
    function frame(tick:Number):Void { if (win != undefined && tick % 30 == 0 && CharacterBase.IsInReticuleMode()) win.shut(); } // aiming again: nobody can click any more
}
