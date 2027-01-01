// "This is a small screen. Larger letters and windows?" (docs/steam-deck.md): asked once on a screen of up to 1280 x 800 points, with a line of our menus as it is and as it would be, both in their true size. Nothing is chosen beforehand.
// For the mouse and for a controller, with both of our UIs. Only an answer is remembered: closed in any other way it comes again at the next start.
class SwlPadSizeAsk {
    static var W:Number = 560; static var H:Number = 306; static var NO:Number = 0; static var YES:Number = 1; static var CLOSED:Number = 2;
    var mc:MovieClip; var act:Function; var sel:Number; var keys:Array; var help:SwlPadHint; var done:Boolean; var pads:Boolean;
    function SwlPadSizeAsk(m:MovieClip, many:Number, menus:Number, letters:Number, f:Function) { // many: how many of the sizes count here; menus and letters: as they are now, in percent
        mc = m; act = f; sel = -1; done = pads = false; keys = []; mc.steady = true; SwlPadArt.panel(mc, W, H, "Larger letters and windows?"); var ground:MovieClip = SwlPadArt.clip(mc, "ground"); SwlPadArt.target(ground, 0, 0, W, H); ground.useHandCursor = false; ground.onPress = function() {}; // a click beside a button does not reach the game
        SwlPadArt.text(mc, "about", 20, 46, W - 40, 15, "left", false, SwlPadArt.TEXT).text = "This is a small screen. A line of our menus:"; SwlPadArt.fit(mc, W, H, true);
        sample("now", "As it is now", 82, menus, letters); sample("then", "Larger", 130, SwlPadSizes.free(0) ? SwlPadSizes.KEYS[0][2] : menus, SwlPadSizes.free(1) ? SwlPadSizes.KEYS[1][2] : letters);
        var t:TextField = SwlPadArt.text(mc, "back", 20, 190, W - 40, 13, "left", false, SwlPadArt.SOFT); t.multiline = t.wordWrap = true; t._height = 42; var o:Number = SwlPadSizes.owned(many); SwlPadArt.words(t, "Settings > \"Sizes for a small screen\" takes it back at any time. On a larger screen everything keeps its usual size." + (o ? " " + o + (o == 1 ? " size that you have set yourself stays." : " sizes that you have set yourself stay.") : ""));
        var self:SwlPadSizeAsk = this; key(YES, 20, "Yes, larger"); key(NO, 180, "No, as it is"); help = new SwlPadHint(mc, "help", 340, H - 50, W - 350, 13, "left", false, SwlPadArt.SOFT); SwlPadArt.appear(mc);
    }
    function sample(n:String, name:String, y:Number, menus:Number, letters:Number):Void { // the line in the size it has on this screen, whatever that of this window is
        SwlPadArt.text(mc, n + "name", 20, y + 5, 96, 13, "left", false, SwlPadArt.SOFT).text = name; var k:Number = SwlPadArt.plain() * menus / mc._xscale; var s:MovieClip = SwlPadArt.clip(mc, n); s._x = 120; s._y = y; s._xscale = s._yscale = k * 100; var w:Number = Math.min(300, (W - 140) / k); SwlPadArt.chosen(SwlPadArt.clip(s, "hot"), 0, 0, w, 32, 100);
        SwlPadArt.text(s, "t", 12, 16 - 9.5 * letters / 100, w - 76, 14 * letters / 100, "left", false, SwlPadArt.TEXT).text = "Text size in menus"; SwlPadArt.text(s, "v", w - 62, 16 - 9.5 * letters / 100, 50, 14 * letters / 100, "right", false, SwlPadArt.COIN).text = letters + "%";
    }
    function key(i:Number, x:Number, label:String):Void { var self:SwlPadSizeAsk = this; var b:MovieClip = SwlPadArt.button(mc, "key" + i, x, H - 56, 150, 34, label); b.onPress = function() { self.answer(i); }; b.onRollOver = function() { self.light(i); }; b.onRollOut = b.onReleaseOutside = b.onDragOut = function() { self.light(self.sel); }; keys[i] = b; }
    function light(n:Number):Void { for (var i:Number = 0; i < 2; i++) SwlPadArt.lit(keys[i], i == n); }
    function pad():Void { pads = true; light(sel); help.text = sel < 0 ? "Left / Right: choose" : "Cross: " + (sel == YES ? "yes" : "no") + "     Circle: later"; } // somebody chooses with a controller
    function fresh():Void { sel = -1; pad(); } // it was away from the screen: what was chosen before that does not count
    function press(b:Number):Void { if (b == 2 || b == 3) sel = b == 2 ? YES : NO; else if (b == 12 && sel >= 0) { answer(sel); return; } pad(); } // left is yes, as it stands there. Cross alone answers nothing
    function answer(n:Number):Void { if (done) return; done = true; mc._visible = false; act(n); mc.removeMovieClip(); }
    function shut():Void { answer(CLOSED); }
    function deep():Boolean { return false; }
    function back():Void {}
}
