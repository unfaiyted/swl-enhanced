// The cross hotbar as a drawing in a window: the same slots, pictures and words as on the screen, any of its four pages, with the cursor and what is being moved.
class SwlPadCross {
    var mc:MovieClip; var host:SwlPadBar; var slots:Array; var marks:Array; var pages:MovieClip;
    function SwlPadCross(p:MovieClip, n:String, b:SwlPadBar, x:Number, y:Number, scale:Number) { // x, y: its middle
        mc = SwlPadArt.clip(p, n); mc._x = x; mc._y = y; mc._xscale = mc._yscale = scale; mc.steady = true; host = b; slots = []; marks = [];
        for (var i:Number = 0; i < 16; i++) { var at:Object = b.slots[i]; slots.push(b.makeSlot(mc, i, at.x, at.y, i % 8 > 3, i % 4)); }
        for (var h:Number = 0; h < 2; h++) { var t:MovieClip = SwlPadArt.clip(mc, "tag" + h); t._x = h ? SwlPadBar.HALF : -SwlPadBar.HALF; t._y = -62; SwlPadHint.line(t, "t", -60, 0, 120, 13, "center", false, SwlPadArt.TEXT, h ? "Hold R2" : "Hold L2"); }
        pages = SwlPadArt.clip(mc, "pages"); pages._y = -52; SwlPadArt.box(SwlPadArt.clip(pages, "back"), -43, -11, 86, 22, 11, SwlPadArt.GROUND, 70);
        for (var k:Number = 0; k < 4; k++) { var c:MovieClip = SwlPadArt.clip(pages, "p" + k); c._x = -30 + k * 20; var hot:MovieClip = SwlPadArt.clip(c, "hot"); SwlPadArt.ring(hot, -9, -8.5, 18, 17, 5, 1.5, SwlPadArt.LINE, 100); SwlPadArt.glyph(SwlPadArt.clip(c, "g"), true, k, 1.1); marks.push({mc:c, hot:hot}); }
    }
    function draw(page:Number, cursor:Number, carried:Number):Void { // cursor -1: none; carried: the slot on this page that is being moved, -1: none
        for (var i:Number = 0; i < 16; i++) {
            var s:Object = slots[i]; var k:String = SwlPadCfg.slot(i, page); if (s.key != k) host.bind(s, k); SwlPadCross.face(host, s); s.edge._visible = s.filled; s.back._alpha = s.filled || s.isname != "" ? 100 : 70;
            s.pick._visible = i == cursor; s.mc._alpha = i == carried ? 45 : 100;
        }
        for (var p:Number = 0; p < 4; p++) { marks[p].hot._visible = p == page; marks[p].mc._alpha = p == page ? 100 : 50; }
    }
    static function face(h:SwlPadBar, s:Object):Object { // picture, number and word of a slot, here and in the Hotbar window. true in its "news": it looks different now
        if (s.kind == "tag") s.caption = SwlPadPets.caption(s.id); var l:Object = h.look(s); h.setIcon(s, SwlPadBar.path(l.icon)); // the names may arrive after the bindings
        SwlPadBar.set_(s, "count", l.count == undefined || (l.count == 1 && s.kind != "potion") ? "" : String(l.count)); var cap:String = s.path == "" && s.caption != undefined ? s.caption : ""; if (s.isname !== cap) { SwlPadBar.set_(s, "name", cap); l.news = true; var nk:Number = Math.min(1, 35 / Math.max(1, s.name.textWidth)); s.name._xscale = 100 * nk; s.name._x = (SwlPadBar.SIZE - (SwlPadBar.SIZE + 8) * nk) / 2; }
        if (s.kind == "item" || s.kind == "potion") s.dim._visible = !(l.count > 0); var full:Boolean = s.path != "" || (cap != "" && s.kind != "pocket"); /* an empty quick item is an empty slot that says what it is */ if (full != s.filled) { s.filled = full; l.news = true; } return l;
    }
}
