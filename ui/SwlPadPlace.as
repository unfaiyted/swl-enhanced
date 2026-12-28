// While an ability waits for its place on the ground: what the buttons do, above the hotbar and the bars there. The DLL sees the circle and handles the buttons (src/place.h, a in state.xml).
class SwlPadPlace {
    var host:SwlPadBar; var mc:MovieClip; var up:Boolean;
    function SwlPadPlace(m:MovieClip, b:SwlPadBar) { mc = m; host = b; up = mc._visible = false; }
    function told(v:Boolean):Void { if (v == up) return; up = v; if (v && mc.ground == undefined) build(); look(); }
    function build():Void {
        var g:MovieClip = SwlPadArt.clip(mc, "ground"); var h:SwlPadHint = SwlPadHint.line(mc, "hint", -200, -12, 400, 15, "center", true, 0xFFFFFF, "Cross: place it     Circle: cancel"); var w:Number = 0; for (var i:Number = 0; i < h.count; i++) w = Math.max(w, h.mc["p" + i]._x + h.mc["p" + i].wide - 200);
        SwlPadArt.box(g, -w - 16, -17, w * 2 + 32, 34, 17, 0x101318, 92); SwlPadArt.ring(g, -w - 16, -17, w * 2 + 32, 34, 17, 1, 0xFFFFFF, 35);
    }
    function look():Void { // also when a window opens or closes over it
        var v:Boolean = up && host.shown == 0 && !host.hand; if (v == mc._visible && !v) return; mc._visible = v; var b:MovieClip = host.bar; mc._x = b._x; mc._xscale = mc._yscale = Math.max(90, b._yscale); mc._y = b._y - (SwlPadBar.TALL / 2 + 76) * b._yscale / 100;
    }
}
