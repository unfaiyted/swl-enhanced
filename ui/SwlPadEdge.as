// A text with a dark edge, for places without a ground of their own: over the scenery, on pictures and on coloured bars. Used like a text field; t is the field itself. The edge is made of dark copies, without a filter.
class SwlPadEdge {
    static var X:Array = [-1, 1, -1, 1, 0, 1.4, 0, -1.4]; static var Y:Array = [-1, -1, 1, 1, -1.4, 0, 1.4, 0]; // where the copies are
    var under:Array; var t:TextField;
    function SwlPadEdge(p:MovieClip, n:String, x:Number, y:Number, w:Number, size:Number, align:String, bold:Boolean, col:Number) { under = []; for (var i:Number = 0; i < X.length; i++) under.push(SwlPadArt.text(p, n + "_" + i, x + X[i], y + Y[i], w, size, align, bold, SwlPadArt.GROUND)); t = SwlPadArt.text(p, n, x, y, w, size, align, bold, col); }
    function get text():String { return t.text; }
    function set text(s:String):Void { if (t.text == s) return; t.text = s; for (var i:Number = 0; i < under.length; i++) under[i].text = s; }
    function get textColor():Number { return t.textColor; }
    function set textColor(c:Number):Void { t.textColor = c; }
    function get textWidth():Number { return t.textWidth; }
    function get _alpha():Number { return t._alpha; }
    function set _alpha(a:Number):Void { t._alpha = a; for (var i:Number = 0; i < under.length; i++) under[i]._alpha = a; }
}
