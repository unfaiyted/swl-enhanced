// PLACEHOLDER for the anima allocation page, which is built on another branch.
class SwlPadAnima {
    static var W:Number = 1000; static var H:Number = 560; var mc:MovieClip; var s:SwlPadSkills;
    function SwlPadAnima(m:MovieClip, o:SwlPadSkills) { mc = m; s = o; SwlPadArt.group(mc, 14, 4, W - 28, H - 12); SwlPadArt.text(mc, "t", 14, 260, W - 28, 16, "center", false, SwlPadArt.SOFT).text = "Anima allocation"; }
    function show(v:Boolean):Void { } function press(b:Number):Void { } function frame():Void { } function deep():Boolean { return false; } function back():Void { } function stop():Void { }
    function help():String { return s.host.help(["R3: the game's window"]); }
}
