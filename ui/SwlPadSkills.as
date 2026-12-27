class SwlPadSkills {
    static var W:Number = 760; static var H:Number = 476;
    var mc:MovieClip; var host:SwlPadBar; var open:Boolean;
    function SwlPadSkills(m:MovieClip, b:SwlPadBar) { mc = m; host = b; open = false; mc._visible = false; SwlPadArt.panel(mc, W, H, "Abilities"); }
    function show(v:Boolean):Void { if (v == open) return; open = v; mc._visible = v; if (v) SwlPadArt.place(mc, W, H); }
    function press(b:Number):Void {}
    function frame():Void {}
    function stop():Void {} // disconnect game signals here: the UI can be reloaded at any time
}
