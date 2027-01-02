// A text with a dark edge, for places without a ground of their own: over the scenery, on pictures and on coloured bars. Used like a text field; t is the field itself. The edge is made of dark copies, without a filter.
class SwlPadEdge {
    static var X:Array = [-1, 1, -1, 1, 0, 1.4, 0, -1.4]; static var Y:Array = [-1, -1, 1, 1, -1.4, 0, 1.4, 0]; // where the copies are
    var under:Array; var t:TextField; var how:Array; var seen:Number; // how: what the copies are made with; seen: _alpha
    // The copies are made with the first letter that is to be seen: most of these texts (cooldowns, numbers on pictures) stay empty for long, and the client goes through every field there is. Their places below the text are kept free.
    function SwlPadEdge(p:MovieClip, n:String, x:Number, y:Number, w:Number, size:Number, align:String, bold:Boolean, col:Number) { how = [p, n, x, y, w, size, align, bold, p.getNextHighestDepth()]; t = SwlPadArt.text(p, n, x, y, w, size, align, bold, col, how[8] + X.length); }
    function make():Void { var h:Array = how; how = undefined; under = []; for (var i:Number = 0; i < X.length; i++) { var u:TextField = SwlPadArt.text(h[0], h[1] + "_" + i, h[2] + X[i], h[3] + Y[i], h[4], h[5], h[6], h[7], SwlPadArt.GROUND, h[8] + i); SwlPadArt.resize(u, h[0].sized[h[1]].now); /* as large as the text is by now */ if (seen != undefined) u._alpha = seen; under.push(u); } }
    function get text():String { return t.text; }
    function set text(s:String):Void { if (t.text == s) return; t.text = s; if (how != undefined && t.text != "") make(); for (var i:Number = 0; i < under.length; i++) under[i].text = s; }
    function get textColor():Number { return t.textColor; }
    function set textColor(c:Number):Void { t.textColor = c; }
    function get textWidth():Number { return t.textWidth; }
    function get _alpha():Number { return t._alpha; }
    function set _alpha(a:Number):Void { t._alpha = seen = a; for (var i:Number = 0; i < under.length; i++) under[i]._alpha = a; }
}
