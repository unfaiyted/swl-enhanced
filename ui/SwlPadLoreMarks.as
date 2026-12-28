// The small signs of the lore and achievement window, the game's own where they are there (see addicons.py) and drawn ones otherwise: padlock, tick, wheel for "under way", mark for new ones, reward. And its bars.
class SwlPadLoreMarks {
    static var KINDS:Array = ["lock", "tick", "cog", "fresh", "gift"]; static var FROM:Object = {lock:"Icon_Modifier_Lock", tick:"checkmark", cog:"Icon_Modifier_InProgress", fresh:"NewNotification", gift:"RewardIcon"};
    static function sign(p:MovieClip, kind:String, x:Number, y:Number, h:Number):Void { // one of them in the clip p, or none (""); each is made once, when it is first needed
        if (p.sign_ != kind) { p[p.sign_]._visible = false; p.sign_ = kind; } if (kind == "") return; var c:MovieClip = p[kind]; if (c == undefined || c.high != h) c = make(p, kind, h); c._visible = true; c._x = x + (h - c.wide) / 2; c._y = y;
    }
    static function make(p:MovieClip, kind:String, h:Number):MovieClip {
        var w:Number = SwlPadIcon.put(p, kind, FROM[kind], 0, 0, h); var c:MovieClip = p[kind]; if (!w) { w = h; c = SwlPadArt.clip(p, kind); draw(c, kind, h); } c.wide = w; c.high = h; return c;
    }
    static function draw(c:MovieClip, kind:String, h:Number):Void {
        if (kind == "lock") { SwlPadArt.ring(c, h * .3, h * .08, h * .4, h * .6, h * .2, h * .11, SwlPadArt.TEXT, 100); SwlPadArt.box(SwlPadArt.clip(c, "body"), h * .18, h * .44, h * .64, h * .52, 1, SwlPadArt.TEXT, 100); }
        else if (kind == "tick") SwlPadDaily.tick_(c, "t", h / 2, h / 2, h / 13); else if (kind == "cog") { SwlPadArt.box(c, 0, 0, h, h, h / 2, SwlPadArt.KEY, 100); SwlPadArt.ring(c, h * .2, h * .2, h * .6, h * .6, h * .3, h * .14, SwlPadArt.TEXT, 100); }
        else if (kind == "fresh") { SwlPadArt.box(c, 0, 0, h, h, h / 2, 0xE02020, 100); var i:MovieClip = SwlPadArt.clip(c, "i"); SwlPadArt.box(i, h * .43, h * .18, h * .14, h * .4, 0, SwlPadArt.TEXT, 100); SwlPadArt.box(i, h * .43, h * .68, h * .14, h * .14, 0, SwlPadArt.TEXT, 100); }
        else { SwlPadArt.box(c, h * .1, h * .35, h * .8, h * .6, 1, SwlPadArt.THUMB, 100); SwlPadArt.box(SwlPadArt.clip(c, "band"), h * .42, h * .1, h * .16, h * .85, 0, SwlPadArt.BAD, 100); }
    }
    // ---- bars: blue as far as one is, green when there is nothing left ----
    static function meter(p:MovieClip, n:String, x:Number, y:Number, w:Number, h:Number):MovieClip {
        var m:MovieClip = SwlPadArt.clip(p, n); m._x = x; m._y = y; SwlPadArt.box(m, 0, 0, w, h, Math.min(2, h / 2), SwlPadArt.TRACK, 100); for (var i:Number = 0; i < 2; i++) { var f:MovieClip = SwlPadArt.clip(m, i ? "full" : "part"); SwlPadArt.fade(f, 0, 0, w, h, false, i ? SwlPadArt.FULL : SwlPadArt.BAR, [100, 100], [0, 255]); SwlPadArt.path(f, 0, 0, w, h, 0); f.endFill(); f._visible = false; } return m;
    }
    static function fill(m:MovieClip, have:Number, need:Number):Void { var k:Number = need > 0 ? Math.min(1, have / need) : 0; m.full._visible = k == 1; m.part._visible = k > 0 && k < 1; m.part._xscale = Math.max(2, 100 * k); }
    static function brief(n:Number):String { return n < 10000 ? SwlPadQuestData.number(n) : n < 10000000 ? SwlPadQuestData.number(Math.floor(n / 1000)) + "k" : SwlPadQuestData.number(Math.floor(n / 1000000)) + "m"; } // for the narrow places; never more than there is
    static function pair(have:Number, need:Number):String { return brief(have) + " / " + brief(need); }
}
