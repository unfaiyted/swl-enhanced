// The chat's keyboard, writing into a computer of the game instead of the chat.
class SwlPadWorldWrite extends SwlPadWrite {
    var to_:Object; static var HINTS:Array = ["help", "help2"];
    function SwlPadWorldWrite(m:MovieClip, b:SwlPadBar, o:Object) {
        super(m, b); to_ = o; m["head"].text = "Write"; m["from"].removeMovieClip(); m["next"].removeMovieClip(); for (var i:Number = 0; i < 2; i++) m[HINTS[i]].removeMovieClip();
        SwlPadHint.line(m, "helpa", 10, SwlPadWrite.H - 48, SwlPadWrite.W - 20, 13, "center", false, 0x9FB2CC, "Cross: type   Square: delete   Triangle: space   R2: send   L2: shift"); SwlPadHint.line(m, "helpb", 10, SwlPadWrite.H - 28, SwlPadWrite.W - 20, 13, "center", false, 0x9FB2CC, "Circle: back to the words on the screen");
    }
    function start(s:String):Void { text = s; row = 1; col = 0; upper = signs = false; show(true); var v:Object = Stage["visibleRect"]; mc._y = v.y + v.height - SwlPadWrite.H * mc._yscale / 100 - 12; } // at the bottom, so the computer's text stays readable
    function choose(d:Number):Void {}
    function ready():Void {}
    function send():Void { if (text != "") to_.written(text, true); }
    function redraw():Void { super.redraw(); to.text = ""; }
}
