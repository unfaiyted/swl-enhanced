// The numbers of a place in the corner of our map (SwlPadMapWin): where you are, and below it where the cursor or the mouse points, or the sign that is chosen there.
// Metres from the lower left corner of the zone, x to the right and z up: GetPosition() counts so, and so do the hints that players give each other. Written only when a number changes.
class SwlPadMapSpot {
    var win:SwlPadMapWin; var mc:MovieClip; var you:TextField; var there:TextField; var drawn:String;
    function SwlPadMapSpot(w:SwlPadMapWin) {
        win = w; mc = SwlPadArt.clip(w.mc, "spot"); mc._x = SwlPadMapWin.EDGE + 4; mc._y = SwlPadMapWin.HEAD + 4; drawn = "";
        you = SwlPadArt.text(mc, "you", 6, 1, 150, 13, "left", true, SwlPadArt.TEXT); there = SwlPadArt.text(mc, "there", 6, 19, 150, 13, "left", true, SwlPadArt.GOLD);
    }
    static function pair(a:Number, b:Number):String { return Math.round(a) + ", " + Math.round(b); }
    function always(cursor:Boolean):Void {
        var on_:Boolean = SwlPadCfg.num("Map.Spot") != 0 && win.pf > 0; mc._visible = on_; if (!on_) return;
        var a:String = "You  " + pair(win.px, win.pz); var b:String = ""; if (cursor) { var s:Object = win.sel; var at:Boolean = s != undefined && s.kind[1] != "none"; b = "Cursor  " + (at ? pair(s.x, s.z) : pair(win.cx + (win.x - win.VW / 2) / win.k, win.cz - (win.y - win.VH / 2) / win.k)); }
        if (a + b == drawn) return; drawn = a + b; you.text = a; there.text = b; var wide:Number = Math.ceil(Math.max(you.textWidth, there.textWidth) / 12) * 12 + 18; var tall:Number = b == "" ? 21 : 39; if (mc.wide === wide && mc.tall === tall) return; mc.wide = wide; mc.tall = tall; SwlPadArt.wipe(mc); SwlPadArt.box(mc, 0, 0, wide, tall, 5, SwlPadArt.GROUND, 80);
    }
}
