// Is your dodge ready? The bar of the controller's screen; what it does is in SwlPadDodgeBar.
class SwlPadDodge extends SwlPadDodgeBar {
    var host:SwlPadBar;
    function SwlPadDodge(m:MovieClip, b:SwlPadBar) { super(m); host = b; }
    function num(k:String):Number { return SwlPadCfg.num(k); }
    function me():Object { return host.character; }
    function button():String { return SwlPadKeys.button("SHIFT"); }
    function away():Boolean { return host.frames.open; }
    function every():Boolean { return host.tick % 8 == 5; }
    function say(s:String):Void { SwlPadBar.say(s); }
    function place():Void { var v:Object = Stage["visibleRect"]; mc._x = v.x + v.width / 2 + SwlPadCfg.at("Dodge.X"); mc._y = v.y + v.height + SwlPadCfg.at("Dodge.Y"); mc._xscale = mc._yscale = SwlPadCfg.size("Dodge"); SwlPadPlaces.inside(mc, LEFT, -11, W, 22); }
}
