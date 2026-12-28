// A few words beside the mouse: what it points at. One for all, above everything. See SwlPadMouse and SwlPadMapMouse.
class SwlPadMouseTag {
    static var mc:MovieClip; static var said:String;
    static function show(s:String, px:Number, py:Number):Void { // px, py: the mouse, in _root
        if (s == undefined || s == "") { hide(); return; } if (mc._parent == undefined) { mc = SwlPadBar.inst.root.createEmptyMovieClip("mousetag", 79); SwlPadArt.clip(mc, "ground"); SwlPadArt.text(mc, "t", 8, 3, 340, 14, "left", true, SwlPadArt.TEXT); said = ""; }
        if (s != said) { said = s; SwlPadArt.short(mc.t, s); mc.wide = Math.min(356, mc.t.textWidth + 22); SwlPadArt.wipe(mc.ground); SwlPadArt.glass(mc.ground, 0, 0, mc.wide, 27, 5, 95); }
        var v:Object = Stage["visibleRect"]; var k:Number = SwlPadArt.scale(356, 27); mc._xscale = mc._yscale = k * 100; var p:Object = {x:px, y:py}; mc._parent.globalToLocal(p); var w:Number = mc.wide * k; // left of it where there is no room, and never under the pointer
        mc._x = p.x + 18 + w > v.x + v.width - 4 ? Math.max(v.x + 4, p.x - w - 8) : p.x + 18; mc._y = Math.min(v.y + v.height - 27 * k - 4, p.y + 14); mc._visible = true;
    }
    static function hide():Void { if (mc._visible) mc._visible = false; }
}
