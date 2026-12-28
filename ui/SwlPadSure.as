// "Press again": one look, one delay and one behaviour for everything that costs something or cannot be undone. A golden bar with the question and the button.
// In press(): if (!sure.yes(key)) return; do it. key names what is asked about, so a changed selection asks again. Any other button: sure.no().
class SwlPadSure {
    static var DELAY:Number = 350; // ms; a double press is not an answer
    var mc:MovieClip; var words:SwlPadHint; var key:String; var at:Number;
    function SwlPadSure(p:MovieClip, n:String, x:Number, y:Number, w:Number, h:Number) { // h: 26 for one line, more for a longer question
        if (h == undefined) h = 26; mc = SwlPadArt.clip(p, n); mc._x = x; mc._y = y; mc._visible = false; key = ""; SwlPadArt.box(mc, 0, 0, w, h, 3, 0x1A1408, 100);
        SwlPadArt.fade(mc, 0, 0, w, h, false, [SwlPadArt.GOLD, SwlPadArt.GOLD], [46, 14], [0, 255]); SwlPadArt.path(mc, 0, 0, w, h, 3); mc.endFill(); SwlPadArt.ring(mc, .5, .5, w - 1, h - 1, 3, 1, SwlPadArt.GOLD, 90);
        words = new SwlPadHint(mc, "t", 10, h < 40 ? (h - 24) / 2 : 9, w - 20, 14, "left", false, SwlPadArt.TEXT);
    }
    function yes(k:String):Boolean { if (key != k || k == "") { key = k; at = getTimer(); SwlPadSound.play("ask"); return false; } if (getTimer() - at < DELAY) return false; no(); return true; }
    function no():Void { key = ""; mc._visible = false; }
    function asks(k:String):Boolean { return k != "" && key == k; }
    function show(s:String):Void { words.text = s; mc._visible = key != ""; } // call it in redraw(); hides itself when nothing is asked
}
