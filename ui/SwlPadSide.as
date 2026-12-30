// The column at the left of a window with the groups of what is on the right: a sign, the name, and how many things are in it. L1 / R1 go through them; the window sees to that.
class SwlPadSide {
    static var RH:Number = 25; static var TOP:Number = 31; // of a line; where they begin, below the two buttons
    var mc:MovieClip; var most:Number; var cells:Array; var groups:Array; var now:Number; var names:String;
    function SwlPadSide(p:MovieClip, n:String, x:Number, y:Number, w:Number, rows:Number, what:String) { // what: the word between the two buttons
        mc = SwlPadArt.clip(p, n); mc._x = x; mc._y = y; most = rows; cells = []; groups = []; now = 0;
        SwlPadArt.box(SwlPadArt.clip(mc, "ground"), 0, TOP - 4, w, rows * RH + 5, 4, SwlPadArt.GROUND, 40); SwlPadArt.key(mc, "from", 4, 0, "L1"); SwlPadArt.key(mc, "to", w - 33, 0, "R1"); SwlPadArt.label(SwlPadArt.text(mc, "what", 36, 1, w - 72, 13, "center", false, SwlPadArt.SOFT), what);
        for (var i:Number = 0; i < rows; i++) {
            var c:MovieClip = SwlPadArt.clip(mc, "g" + i); c._x = 3; c._y = TOP + i * RH; var hot:MovieClip = SwlPadArt.clip(c, "hot"); SwlPadArt.box(hot, 0, 0, w - 6, RH - 2, 3, SwlPadArt.TABON[1], 100); SwlPadArt.box(hot, 0, 0, 3, RH - 2, 0, SwlPadArt.LINE, 100);
            SwlPadArt.text(c, "n", 32, 1, w - 66, 14, "left", false, SwlPadArt.TEXT); SwlPadArt.text(c, "v", w - 42, 2, 30, 12, "right", false, SwlPadArt.SOFT); c.what = ""; cells.push(c);
        }
    }
    function draw(a:Array, at:Number):Void { // a: {name, sign, count}, count undefined: none is written
        groups = a; now = at; var all:String = ""; var f:Array = []; for (var k:Number = 0; k < a.length && k < most; k++) { all += a[k].name + "|"; f.push(cells[k].n); } if (all != names) { names = all; for (var j:Number = 0; j < f.length; j++) f[j].text = a[j].name; SwlPadArt.level(f); } // all of one size, as large as the longest allows
        for (var i:Number = 0; i < most; i++) {
            var c:MovieClip = cells[i]; var g:Object = a[i]; c._visible = g != undefined; if (g == undefined) continue; var on_:Boolean = i == at; c.hot._visible = on_;
            var s:String = g.sign + on_; if (c.what != s) { c.what = s; SwlPadSign.put(c, "sign", g.sign, 8, 3, 17, on_ ? SwlPadArt.TEXT : SwlPadArt.SOFT); }
            var v:String = g.count == undefined ? "" : String(g.count); if (c.v.text != v) c.v.text = v; c.n._alpha = on_ ? 100 : 80; c.v.textColor = on_ ? SwlPadArt.TEXT : SwlPadArt.SOFT;
        }
    }
    function step(b:Number, n:Number, at:Number):Number { return (at + (b == SwlPadMenu.L1 ? n - 1 : 1)) % n; }
}
