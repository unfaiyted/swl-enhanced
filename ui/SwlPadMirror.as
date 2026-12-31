// Looking at yourself in the dressing room: where the camera goes (the DLL places it, see src/dress.h), the strip of help beside your character, the mouse on you, and our window put away.
class SwlPadMirror {
    static var ALL:Number = 0; static var HEAD:Number = 1; static var TOP:Number = 2; static var LEGS:Number = 3; static var FEET:Number = 4; static var BACK:Number = 5; static var NAMES:Array = ["all of you", "head", "upper body", "legs", "feet", "back"];
    static var OF:Array = [1, 1, 1, 2, 2, 2, 2, 3, 4, 0, 0, 0, 5]; static var EACH:Number = 70; static var ONLY:Number = 9; static var THEIRS:Number = 1000000; static var H:Number = 30; // which part belongs to a kind of clothing, in the client's order; ms between two lines about the mouse; "only the side"
    static function of(slot:Number):Number { return OF[slot] == undefined ? ALL : OF[slot]; } // your looks, and what the client may get one day: all of you
    var mc:MovieClip; var owner:SwlPadWardrobe; var host:SwlPadBar; var ground:MovieClip; var name:TextField; var tone:TextField; var help2:SwlPadHint; var part:Number; var told:Number; var alone:Boolean; var on_:Boolean; var turn:Number; var up:Number; var zoom:Number; var saidAt:Number; var fromX:Number; var fromY:Number; var room:Number; var drawn:String; var hand:Boolean;
    function SwlPadMirror(p:MovieClip, w:SwlPadWardrobe, b:SwlPadBar) { // behind the window
        owner = w; host = b; mc = p; alone = on_ = false; part = ALL; told = -1; turn = up = zoom = saidAt = 0; drawn = ""; ground = SwlPadArt.clip(mc, "ground"); name = SwlPadArt.text(mc, "name", 0, 0, 100, 16, "center", true, SwlPadArt.TEXT); tone = SwlPadArt.text(mc, "tone", 0, 0, 100, 14, "center", false, SwlPadArt.SOFT); help2 = new SwlPadHint(mc, "help2", 0, 0, 100, 13, "center", false, SwlPadArt.SOFT);
    }
    // ---- the camera ----
    function side():Number { // how far right of the middle you stand, in hundredths of half the height of the screen: in the middle of what our window leaves free
        if (alone) return 0; var s:Object = Stage["visibleRect"]; var m:MovieClip = owner.mc; var x:Number = m._x + SwlPadWardrobe.W * m._xscale / 100; return Math.max(0, Math.min(300, Math.round((x - s.x) / s.height * 100)));
    }
    function look(p:Number):Void { part = p; told = 1; owner.dirty |= SwlPadWardrobe.STRIP; } // goes out in the next frame
    function tell(v:Number):Void { if (host.opening > 0) SwlPadCfg.steps("view", host.opening, v); }
    function end(stays:Boolean):Void { if (on_) tell(stays ? THEIRS : 0); on_ = false; told = -1; turn = up = zoom = 0; alone = false; }
    function next():Void { look((part + 1) % NAMES.length); }
    function hide(v:Boolean):Void { alone = v; told = Math.max(told, 0); owner.win._visible = !v; drawn = ""; draw(); }
    function frame():Void {
        var n:Number = getTimer(); if (!(host.opening > 0) || n - saidAt < EACH) return; if (told >= 0) { tell(1 + (told > 0 || !on_ ? part : ONLY) + 10 * side()); on_ = true; told = -1; saidAt = n; return; }
        var t:Number = Math.max(-900, Math.min(900, Math.round(turn))); var u:Number = Math.max(-450, Math.min(450, Math.round(up))); var z:Number = Math.max(-40, Math.min(40, zoom)); if (t == 0 && u == 0 && z == 0) return; turn -= t; up -= u; zoom = 0; saidAt = n; SwlPadCfg.steps("move", host.opening, (t + 1000) * 100000 + (u + 500) * 100 + z + 50);
    }
    // ---- the mouse: on everything that is not our window ----
    function spot(x:Number, y:Number):Object {
        if (!alone && SwlPadMouse.on_(owner.shape, x, y) || SwlPadMouse.on_(help2.mc, x, y)) return undefined; var self:SwlPadMirror = this; var s:Object = Stage["visibleRect"];
        return {key:"", wheel:function(d:Number) { self.zoom += d; }, left:function() { self.fromX = x; self.fromY = y; }, right:function() { self.hide(!self.alone); }, drag:function(px:Number, py:Number) { self.turn -= (px - self.fromX) / s.height * 270; self.up += (py - self.fromY) / s.height * 100; self.fromX = px; self.fromY = py; }};
    }
    // ---- the strip ----
    function draw():Void {
        hand = host.hand == true; var s:Object = Stage["visibleRect"]; var m:MovieClip = owner.mc; var k:Number = m._xscale / 100; var from:Number = alone ? (s.x - m._x) / k : SwlPadWardrobe.W; var to:Number = (s.x + s.width - m._x) / k; var w:Number = Math.min(620, to - from - 24); var x:Number = from + (to - from - w) / 2; var q:Object = owner.low.what();
        var h:String = (hand ? "Drag, wheel: turn and zoom" : "Right stick: turn, up and down     L2 / R2: zoom") + "     L3: " + NAMES[(part + 1) % NAMES.length] + (alone ? "     Touchpad: the window" : "     Touchpad: only you"); var d:String = h + w + x + (alone ? q.name + q.tone : ""); if (d == drawn) return; drawn = d;
        help2.w = w - 20; mc._x = x; help2.mc._x = 10; help2.text = ""; help2.text = h; var high:Number = help2.rows * 21 + 11 + (alone ? 44 : 0); var y:Number = (s.y + s.height - m._y) / k - high - 16; mc._y = y; mc["boxed"] = {w:w, h:high}; help2.mc._y = 6 + (alone ? 44 : 0); name._visible = tone._visible = alone;
        if (alone) { name._x = tone._x = 10; name._width = tone._width = w - 20; name._y = 4; tone._y = 25; SwlPadArt.short(name, q.name); SwlPadArt.short(tone, q.tone); } SwlPadArt.wipe(ground); SwlPadArt.glass(ground, 0, 0, w, high, 6, 80);
    }
}
