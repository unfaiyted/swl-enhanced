// "Do you want to change over?": a small question with three answers, yes, always and no, for the mouse and for a controller. When a controller is picked up (SwlPadSmallPick) and when it is gone (SwlPadMode). Closed in any other way it is a no.
class SwlPadOffer {
    static var W:Number = 520; static var H:Number = 204; static var WORDS:Array = ["Yes", "Yes, and always from now on", "No"]; static var WIDE:Array = [96, 236, 96];
    var mc:MovieClip; var act:Function; var sel:Number; var keys:Array; var help:SwlPadHint; var done:Boolean; // act(n): 0 yes, 1 always, 2 no
    function SwlPadOffer(m:MovieClip, title:String, about:String, f:Function) {
        mc = m; act = f; sel = 0; done = false; keys = []; SwlPadArt.panel(mc, W, H, title); var ground:MovieClip = SwlPadArt.clip(mc, "ground"); ground.beginFill(0, 0); SwlPadArt.path(ground, 0, 0, W, H, 0); ground.endFill(); ground.useHandCursor = false; ground.onPress = function() {}; // a click beside a button does not reach the game
        var t:TextField = SwlPadArt.text(mc, "about", 22, 50, W - 44, 14, "left", false, SwlPadArt.SOFT); t.multiline = t.wordWrap = true; t._height = 74; t.text = about; var x:Number = 22; for (var i:Number = 0; i < 3; i++) { key(i, x); x += WIDE[i] + 10; } help = new SwlPadHint(mc, "help", 22, H - 29, W - 44, 13, "left", false, SwlPadArt.SOFT); SwlPadArt.place(mc, W, H);
    }
    function key(i:Number, x:Number):Void { var self:SwlPadOffer = this; var b:MovieClip = SwlPadArt.button(mc, "key" + i, x, 130, WIDE[i], 30, WORDS[i]); b.onPress = function() { self.answer(i); }; b.onRollOver = function() { self.redraw(true, i); }; b.onRollOut = b.onReleaseOutside = b.onDragOut = function() { self.redraw(self.help.text != ""); }; /* what the controller has chosen stays: the pointer may lie there by chance */ keys.push(b); }
    function redraw(lit:Boolean, at:Number):Void { if (at == undefined) at = sel; for (var i:Number = 0; i < 3; i++) SwlPadArt.lit(keys[i], lit && i == at); }
    function pad():Void { redraw(true); help.text = "Left / Right: choose     Cross: " + ["yes", "always", "no"][sel] + "     Circle: no"; } // somebody chooses with a controller
    function press(b:Number):Void { if (b == 2 || b == 3) sel = Math.max(0, Math.min(2, sel + (b == 2 ? -1 : 1))); else if (b == 12) { answer(sel); return; } pad(); }
    function answer(n:Number):Void { if (done) return; done = true; mc._visible = false; act(n); mc.removeMovieClip(); }
    function shut():Void { answer(2); }
    function deep():Boolean { return false; }
    function back():Void {}
    static function escape(f:Function):Object { // the game's Escape key closes what was opened last
        var G:Object = _global.com.GameInterface; if (G.EscapeStack.Push == undefined || G.EscapeStackNode == undefined) return undefined;
        var o:Object = {f:f, call:function() { this.f(); }}; o.node = {}; o.node.__proto__ = G.EscapeStackNode.prototype; G.EscapeStackNode.apply(o.node); o.node.SignalEscapePressed.Connect(o.call, o); G.EscapeStack.Push(o.node); return o;
    }
    static function unescape_(o:Object):Void { if (o != undefined) o.node.SignalEscapePressed.Disconnect(o.call, o); }
}
