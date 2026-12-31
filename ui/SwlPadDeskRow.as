// One hotbar for mouse and keyboard: its slots in columns, the names of their keys, and the clicks while the game shows its pointer. What is in the slots is a matter of SwlPadAction, where it stands of SwlPadDesk.
import com.GameInterface.Game.CharacterBase;
class SwlPadDeskRow {
    static var STEP:Number = 46; static var GAP:Number = 4; var n:Number; var host:SwlPadDesk; var mc:MovieClip; var slots:Array; var made:String; var cols:Number; var lines:Number; var x:Number; var y:Number; var k:Number; var edge:MovieClip; // x, y: its middle on the screen
    function SwlPadDeskRow(i:Number, h:SwlPadDesk) { n = i; host = h; slots = []; x = y = 0; k = 1; }
    function remove():Void { mc.removeMovieClip(); mc = undefined; slots = []; made = undefined; }
    static function clamp(v:Number, a:Number, b:Number):Number { return isNaN(v) ? b : Math.max(a, Math.min(b, Math.round(v))); }
    function config():Boolean { // true: its slots are new ones
        var c:Number = clamp(host.num("Count", n), 1, SwlPadDesk.WIDE); cols = Math.min(c, clamp(host.num("Cols", n), 1, SwlPadDesk.WIDE)); lines = Math.ceil(c / cols); var s:String = c + " " + cols; var fresh:Boolean = s != made; if (fresh) { remove(); make(c); made = s; } names(); return fresh;
    }
    function make(c:Number):Void {
        mc = host.field.createEmptyMovieClip("row" + n, 10 + n); var self:SwlPadDeskRow = this; var W:Number = width_(); var H:Number = height_(); for (var i:Number = 0; i < c; i++) { var s:Object = host.acts.make(mc, i, -W / 2 + SwlPadAction.SIZE / 2 + (i % cols) * STEP, -H / 2 + SwlPadAction.SIZE / 2 + Math.floor(i / cols) * STEP); s.at = n * SwlPadDesk.WIDE + i; slots.push(s); }
        mc.useHandCursor = false; mc.onPress = function() { if (self.pointer()) self.host.press(_root._xmouse, _root._ymouse, false); }; mc.onRelease = mc.onReleaseOutside = function() { if (!self.host.live && self.host.held) { self.host.move(_root._xmouse, _root._ymouse); self.host.let(false); } }; mc["onMousePress"] = function(b) { if (b == 2 && self.pointer()) self.host.press(_root._xmouse, _root._ymouse, true); }; // as in SwlPadMouse.take
    }
    function pointer():Boolean { return !host.live && !CharacterBase.IsInReticuleMode(); }
    function width_():Number { return cols * STEP - GAP; }
    function height_():Number { return lines * STEP - GAP; }
    function tall():Number { return height_() * k; }
    function scale():Void { k = SwlPadArt.scale() * clamp(host.num("Size", n), 50, 200) / 100; mc._xscale = mc._yscale = k * 100; }
    function put(px:Number, py:Number):Void { var v:Object = Stage["visibleRect"]; var w:Number = width_() * k / 2; var h:Number = height_() * k / 2; x = Math.max(v.x + Math.min(w, v.width / 2), Math.min(v.x + v.width - Math.min(w, v.width / 2), px)); y = Math.max(v.y + Math.min(h, v.height / 2), Math.min(v.y + v.height - Math.min(h, v.height / 2), py)); mc._x = x; mc._y = y; } // never off the screen
    function names():Void { // the key of each slot, small at its lower right. One field and a dark ground: these stand there all the time
        var show:Boolean = host.num("Names") != 0; for (var i:Number = 0; i < slots.length; i++) { var s:Object = slots[i]; var t:String = show && host.act(s.at) != "NONE" ? SwlPadDesk.pretty(host.keyOf(s.at)) : ""; write(s, t); }
    }
    static function write(s:Object, t:String):Void { // also for the drawing in the window
        if (s.word === t) return; s.word = t; if (s.label != undefined) { s.label.removeMovieClip(); s.label = undefined; } if (t == "") return;
        var m:MovieClip = s.mc.createEmptyMovieClip("label", 9); s.label = m; var f:TextField = SwlPadArt.text(m, "t", 0, 0, 60, 11, "left", true, SwlPadArt.TEXT); f.text = t; var w:Number = Math.min(SwlPadAction.SIZE - 2, f.textWidth + 6); f._xscale = 100 * Math.min(1, (w - 2) / (f.textWidth + 4)); var g:MovieClip = m.createEmptyMovieClip("g", -5); SwlPadArt.box(g, 0, 2, w, 13, 3, 0x05070A, 82); m._x = SwlPadAction.SIZE - w - 1; m._y = SwlPadAction.SIZE - 16;
    }
    function inside(px:Number, py:Number):Boolean { return Math.abs(px - x) <= width_() * k / 2 && Math.abs(py - y) <= height_() * k / 2; }
    function under(px:Number, py:Number):Object { if (!inside(px, py)) return undefined; var c:Number = Math.floor((px - x + width_() * k / 2) / (STEP * k)); var r:Number = Math.floor((py - y + height_() * k / 2) / (STEP * k)); return c < cols ? slots[r * cols + c] : undefined; } // reckoned, not asked: with sixty slots that is much cheaper than looking at each
    function frame_(v:Boolean):Void { // while the hotbars are moved about: which one it is
        if (edge != undefined) edge.removeMovieClip(); edge = undefined; if (!v) return; edge = mc.createEmptyMovieClip("frame", 40); var W:Number = width_(); var H:Number = height_(); SwlPadArt.box(edge, -W / 2 - 3, -H / 2 - 3, W + 6, H + 6, 4, SwlPadArt.BAR[1], 35); SwlPadArt.ring(edge, -W / 2 - 3, -H / 2 - 3, W + 6, H + 6, 4, 2, SwlPadArt.LINE, 90); var b:Number = Math.min(W, 104); var m:MovieClip = edge.createEmptyMovieClip("name", 5); SwlPadArt.box(m, -b / 2, -15, b, 30, 4, SwlPadArt.GROUND, 95); SwlPadArt.ring(m, -b / 2, -15, b, 30, 4, 1, SwlPadArt.LINE, 60); SwlPadArt.text(m, "t", -b / 2, -14, b, 17, "center", true, SwlPadArt.TEXT).text = b < 100 ? String(n + 1) : "Hotbar " + (n + 1); // on a ground of its own, or it cannot be read over the pictures
    }
}
