// The chat's keyboard, writing into a computer of the game instead of the chat.
class SwlPadWorldWrite extends SwlPadWrite {
    var to_:Object; static var HINTS:Array = ["help", "help2"];
    function SwlPadWorldWrite(m:MovieClip, b:SwlPadBar, o:Object) {
        super(m, b); to_ = o; m["from"].removeMovieClip(); m["next"].removeMovieClip(); for (var i:Number = 0; i < 2; i++) m[HINTS[i]].removeMovieClip();
        SwlPadHint.line(m, "helpa", 10, SwlPadWrite.H - 48, SwlPadWrite.W - 20, 13, "center", false, SwlPadArt.SOFT, "Cross: type     Square: delete     Triangle: space     L2: shift     R2: send"); SwlPadHint.line(m, "helpb", 10, SwlPadWrite.H - 28, SwlPadWrite.W - 20, 13, "center", false, SwlPadArt.SOFT, "Circle: back");
    }
    function start(s:String):Void { text = s; row = 1; col = 0; upper = false; page = 0; show(true); beside(to_.box().getBounds(mc._parent)); }
    function beside(b:Object):Void { // below, right, left or above the game's window, where it can be largest: the text stays readable, and we do not know which of the two lies on top. At a side the empty edges of the panel may lie under the window and beyond the screen, so that the keys are larger
        var v:Object = Stage["visibleRect"]; var k:Number = mc._yscale / 100; var W:Number = SwlPadWrite.W; var H:Number = SwlPadWrite.H; if (!(b.xMax > b.xMin)) return; var R:Array = [[v.x, b.yMax, v.width, v.y + v.height - b.yMax], [b.xMax, v.y, v.x + v.width - b.xMax, v.height], [v.x, v.y, b.xMin - v.x, v.height], [v.x, v.y, v.width, b.yMin - v.y]]; var best:Number = 0; var size:Number = 0;
        for (var i:Number = 0; i < 4; i++) { var s:Number = Math.min(k, Math.min(i == 1 || i == 2 ? (R[i][2] - 4) / (W - 72) : (R[i][2] - 16) / W, (R[i][3] - 16) / H)); if (s > size + .01) { size = s; best = i; } }
        if (size < .7) { mc._y = v.y + v.height - H * k - 12; return; } // no room anywhere: over its lower part
        var r:Array = R[best]; mc._xscale = mc._yscale = size * 100; mc._x = r[0] + (r[2] - W * size) / 2; mc._y = best == 0 ? r[1] + 8 : best == 3 ? b.yMin - H * size - 8 : Math.max(v.y + 8, Math.min(v.y + v.height - H * size - 8, (b.yMin + b.yMax) / 2 - H * size / 2));
    }
    function choose(d:Number):Void {}
    function ready():Void {}
    function send():Void { if (text != "") to_.written(text, true); }
    function redraw():Void { super.redraw(); to.text = ""; mc["head"].text = "Write"; }
}
