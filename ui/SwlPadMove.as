// Moving things on the screen with the mouse (docs/native.md): every display of the game and what is ours (SwlPadMovePart) gets a frame with its name. Drag it, turn the wheel or pull its corner for its size, right click to put it back; Undo, everything back, Done. Escape ends it.
// A clip of its own (SwlPadMove.swf), loaded by SwlPadSmall when somebody opens it and gone afterwards. It draws in the clip of SwlPadSmall, which has the game's fonts. Nothing is changed before something is moved.
// The game's own edit mode is on meanwhile, so that empty displays show a placeholder; but its own frames do not take the mouse: one hand moves things, and it is ours.
import com.GameInterface.DistributedValue;
import com.GameInterface.Game.Character;
class SwlPadMove {
    static var inst:SwlPadMove; static var left:Boolean; static var W:Number = 620; static var STEP:Number = 5; static var REACH:Number = 9;
    var host:Object; var mc:MovieClip; var ground:MovieClip; var field:MovieClip; var names:MovieClip; var box:MovieClip; var tall:Number; var line:TextField; var parts:Array; var sel:SwlPadMovePart; var held:Object; var past:Array; var due:Number; var before:Array; var ear:Object; var tick:Number; var dirty:Boolean; var over:Boolean; var chips:String; var said:String; var wide:Number; var high:Number; var fights:Boolean; var boxAt:Object; var turned:Array;
    // held: what the pressed button does: {t: the part, how: "move", "size" or "box"}; past: for Undo, a list of [part, what it was] each; due: when the last turn of the wheel is written down; before: what was there before it; boxAt: where the player has put our panel; turned: the step for Undo that the wheel has made last

    static function main(mc:MovieClip):Void {
        if (mc == undefined) mc = _root; left = false; mc.onLoad = function() { SwlPadMove.boot(); }; mc.onUnload = function() { SwlPadMove.inst.shut(); SwlPadMove.inst = undefined; }; mc.onEnterFrame = function() { if (SwlPadMove.inst == undefined) SwlPadMove.boot(); else SwlPadMove.inst.frame(); };
    }
    static function boot():Void { // nobody has asked: it was open when the game ended
        if (inst != undefined || left) return; var h:Object = _global.SwlPadSmall.inst; if (h.wants == undefined) { left = true; DistributedValue.SetDValue("SwlPadMove", false); return; } inst = new SwlPadMove(h); inst.open();
    }
    function SwlPadMove(h:Object) { host = h; tick = 0; past = []; chips = said = ""; dirty = over = false; }

    // ---- beginning and end ----
    function open():Void {
        host.move = this; SwlPadArt.chooseFonts(host.root); SwlPadArt.menus = host.num("HUD.MenuSize", 100); mc = host.root.createEmptyMovieClip("move", 16); mc.steady = true; ground = SwlPadArt.clip(mc, "ground"); field = SwlPadArt.clip(mc, "field"); names = SwlPadArt.clip(mc, "names"); box = SwlPadArt.clip(mc, "box");
        var self:SwlPadMove = this; ground.useHandCursor = false; ground.onPress = function() { self.down(_root._xmouse, _root._ymouse); }; ground.onRelease = ground.onReleaseOutside = function() { self.drop(); }; ground["onMousePress"] = function(b) { if (b == 2) self.home(_root._xmouse, _root._ymouse); }; // it takes every click, so none reaches the game
        ear = {onMouseMove:function() { self.drag(_root._xmouse, _root._ymouse); }, onMouseWheel:function(d) { self.wheel(d); }}; _global.Mouse.addListener(ear); host.dodging(); SwlPadPlaces.mode(true); quiet(true); SwlPadMovePart.desk().arrange(true); parts = SwlPadMovePart.all(host); for (var i:Number = 0; i < parts.length; i++) parts[i].id = i; host.pad.take(this); fights = fight(); look(); redraw();
    }
    function quiet(v:Boolean):Void { // the game's own frames: not to be dragged by themselves, and no wheel of their own
        var P:Array = SwlPadPlaces.PARTS; for (var i:Number = 0; i < P.length; i++) { var m:MovieClip = SwlPadPlaces.module(P[i][1]); if (m == undefined) continue; if (m.m_EditModeMask != undefined) m.m_EditModeMask.enabled = !v; if (v && m["onMouseWheel"] != still) m["onMouseWheel"] = still; } var g:MovieClip = SwlPadPlaces.module("MainMenu"); /* it does that for the minimap */ if (g.m_MinimapEditModeMask != undefined) g.m_MinimapEditModeMask.enabled = !v; if (v && g != undefined && g["onMouseWheel"] != still) g["onMouseWheel"] = still;
    }
    static function still():Void {}
    static function fight():Boolean { return Character.GetClientCharacter().IsInCombat() == true; }
    function end(done:Boolean):Void { // done: with our button; then it goes back to where it was opened
        if (over) return; drop(); write(); over = true; _global.Mouse.removeListener(ear); quiet(false); SwlPadPlaces.mode(SwlPadPlaces.module("MainMenu").m_LockIcon.m_Unlocked._visible == true); /* the game's own lock, if it was open */ if (host.dodge.trying) host.dodge.preview(false); SwlPadMovePart.desk().arrange(false); mc.removeMovieClip(); host.pad.let(this); inst = undefined; left = true; host.moved(done); DistributedValue.SetDValue("SwlPadMove", false);
    }
    // as a window of SwlPadSmallPad
    function shut():Void { end(false); }
    function press(b:Number):Void {} // buttons of a controller
    function deep():Boolean { return false; }
    function back():Void {}

    // ---- the mouse ----
    static function in_(a:Object, x:Number, y:Number, r:Number):Boolean { return x >= a.xMin - r && x <= a.xMax + r && y >= a.yMin - r && y <= a.yMax + r; }
    function at(x:Number, y:Number):SwlPadMovePart { // what the pointer means: a name, a corner of the one that is chosen, or the smallest thing there, so that a small one on a large one can be reached
        var i:Number; if (sel != undefined && sel.seen && corner(sel, x, y)) return sel; for (i = 0; i < parts.length; i++) if (parts[i].seen && in_(parts[i].spot, x, y, 0)) return parts[i]; var best:SwlPadMovePart; var least:Number; for (i = 0; i < parts.length; i++) { var t:SwlPadMovePart = parts[i]; if (!t.seen || !in_(t.a, x, y, 3)) continue; var s:Number = (t.a.xMax - t.a.xMin) * (t.a.yMax - t.a.yMin); if (best == undefined || s < least) { best = t; least = s; } } return best;
    }
    function corner(t:SwlPadMovePart, x:Number, y:Number):Boolean { return t.scales() && Math.abs(x - (t.kind == "map" ? t.a.xMin : t.a.xMax)) <= REACH && Math.abs(y - t.a.yMax) <= REACH; } // the minimap hangs on its right edge
    function down(x:Number, y:Number):Void {
        if (held != undefined) drop(); /* let go outside of the game: nobody told us */ write(); var t:SwlPadMovePart = at(x, y); choose(t); if (t == undefined) return; if (corner(t, x, y)) { var c:Object = fixed(t); held = {t:t, how:"size", keep:t.keep(), from:Math.max(8, dist(c, x, y)), size:t.scale(), at:c}; } else { var o:Object = t.pos(); held = {t:t, how:"move", keep:t.keep(), x:x, y:y, ox:o.x, oy:o.y, a:t.area()}; }
    }
    static function dist(c:Object, x:Number, y:Number):Number { return Math.sqrt((x - c.x) * (x - c.x) + (y - c.y) * (y - c.y)); }
    static function fixed(t:SwlPadMovePart):Object { if (t.kind == "bar" || t.kind == "dodge") return t.pos(); return {x:t.kind == "map" ? t.a.xMax : t.a.xMin, y:t.a.yMin}; } // what stays where it is while the size changes
    function drag(x:Number, y:Number):Void {
        if (over) return; if (held == undefined) { if (!onBox(x, y)) choose(at(x, y)); return; } var h:Object = held; if (h.how == "box") { boxAt = {x:h.ox + x - h.x, y:h.oy + y - h.y}; stand(); return; }
        if (h.how == "size") { grow(h.t, h.size * dist(h.at, x, y) / h.from); if (h.t.scale() != h.size) h.moved = true; return; }
        var dx:Number = x - h.x; var dy:Number = y - h.y; if (!h.moved && Math.abs(dx) + Math.abs(dy) < 4) return; h.moved = true; var v:Object = Stage["visibleRect"]; var a:Object = h.a; if (h.t.kind != "map" && Math.abs((a.xMin + a.xMax) / 2 + dx - v.x - v.width / 2) < 7) dx = v.x + v.width / 2 - (a.xMin + a.xMax) / 2; // the middle holds a little
        h.t.put(h.ox + room(dx, a.xMin, a.xMax, v.x, v.x + v.width), h.oy + room(dy, a.yMin, a.yMax, v.y, v.y + v.height)); dirty = true;
    }
    static function room(d:Number, a:Number, b:Number, low:Number, high:Number):Number { return Math.max(Math.min(0, low - a), Math.min(Math.max(0, high - b), d)); } // as far as it stays on the screen. What stands over the edge already may only go in
    function grow(t:SwlPadMovePart, v:Number):Void { v = Math.max(50, Math.min(200, Math.round(v / STEP) * STEP)); if (v == t.scale()) return; t.size(v); if (t.p != undefined) quiet(true); dirty = true; }
    function inside(t:SwlPadMovePart):Void { // what has grown over the edge comes in again
        var a:Object = t.area(); var v:Object = Stage["visibleRect"]; var dx:Number = a.xMax > v.x + v.width ? v.x + v.width - a.xMax : 0; if (a.xMin + dx < v.x) dx = v.x - a.xMin; var dy:Number = a.yMax > v.y + v.height ? v.y + v.height - a.yMax : 0; if (a.yMin + dy < v.y) dy = v.y - a.yMin; if (Math.abs(dx) < 1 && Math.abs(dy) < 1) return; var o:Object = t.pos(); t.put(o.x + dx, o.y + dy);
    }
    function drop():Void { if (held != undefined) drag(_root._xmouse, _root._ymouse); /* the last bit of the way */ var h:Object = held; held = undefined; if (h == undefined || h.how == "box" || !h.moved) return; if (h.how == "size") inside(h.t); h.t.done(); remember([[h.t, h.keep]]); look(); redraw(); }
    function wheel(d:Number):Void {
        if (over || held != undefined || !(d != 0) || onBox(_root._xmouse, _root._ymouse) || covered()) return; var t:SwlPadMovePart = at(_root._xmouse, _root._ymouse); if (t != sel) { write(); choose(t); } if (t == undefined || !t.scales()) return; if (due == undefined) before = t.keep(); due = getTimer() + 500; unread(); grow(t, t.scale() + (d > 0 ? STEP : -STEP));
    }
    function unread():Void { var t:Number = getTimer() + 1500; var D:Object = SwlPadMovePart.desk(); if (host.waits < t) host.waits = t; if (D.waits < t) D.waits = t; } // the settings are not read again while something is moved or sized that is not written yet: the old value would come back
    function covered():Boolean { // a window of the game lies over it, and the wheel is meant for that. Its displays do not count, some of which are in a layer above ours
        var M:Object = _global.Mouse; if (M.getTopMostEntity == undefined) return false; var t:MovieClip = M.getTopMostEntity(_root._xmouse, _root._ymouse, false); if (t == undefined) return false; var L:Array = [mc, SwlPadPlaces.module("MainMenu")]; var i:Number; for (i = 0; i < parts.length; i++) if (parts[i].kind == "game") L.push(parts[i].module()); for (; t != undefined; t = t._parent) for (i = 0; i < L.length; i++) if (L[i] != undefined && t == L[i]) return false; return true;
    }
    function write():Void { if (due == undefined) return; due = undefined; inside(sel); sel.done(); if (turned == undefined || past[past.length - 1] != turned) { turned = [[sel, before]]; remember(turned); } before = undefined; look(); redraw(); } // turning the wheel is one step for Undo, until the pointer goes elsewhere
    function home(x:Number, y:Number):Void { if (held != undefined || over || onBox(x, y)) return; write(); var t:SwlPadMovePart = at(x, y); if (t == undefined) return; choose(t); var k:Array = t.keep(); t.home(); remember([[t, k]]); after(); }
    function remember(a:Array):Void { past.push(a); if (past.length > 50) past.shift(); }
    function undo():Void { write(); var a = past.pop(); if (a == undefined) return; for (var i:Number = a.length - 1; i >= 0; i--) a[i][0].back(a[i][1]); after(); }
    function all():Void { write(); var a:Array = []; var i:Number; for (i = 0; i < parts.length; i++) a.push([parts[i], parts[i].keep()]); for (i = 0; i < parts.length; i++) parts[i].home(); remember(a); after(); }
    function after():Void { quiet(true); look(); redraw(); }
    function choose(t:SwlPadMovePart):Void { if (t == sel) return; if (due != undefined) write(); turned = undefined; sel = t; dirty = true; }

    // ---- what is there ----
    function look():Boolean { // true: something is another than before
        var s:String = ""; for (var i:Number = 0; i < parts.length; i++) { var t:SwlPadMovePart = parts[i]; if (t.kind == "bar" && t.row() == undefined) { t.box.removeMovieClip(); t.tag.removeMovieClip(); parts.splice(i--, 1); if (sel == t) sel = undefined; continue; } t.seen = t.look() || t.asked == true; t.a = t.area(); t.ex = t.seen ? t.example() : ""; if (t.seen) s += i + t.ex + " " + Math.round(t.a.xMin) + " " + Math.round(t.a.yMin) + " " + Math.round(t.a.xMax) + " " + Math.round(t.a.yMax) + ","; else if (sel == t) sel = undefined; if (t.kind == "dodge" && host.dodge.trying != t.seen) host.dodge.preview(t.seen); if (t.kind == "button") host.button.mc._visible = t.seen; }
        if (s == said) return false; said = s; return true;
    }
    function frame():Void {
        tick++; if (over) return; if (held != undefined || due != undefined) unread(); if (due != undefined && getTimer() > due) write(); var f:Boolean = fight(); if (f && !fights) { _global.com.GameInterface.Chat.SignalShowFIFOMessage.Emit("A fight: what you have moved is kept", 0); shut(); return; } fights = f;
        var v:Object = Stage["visibleRect"]; if (v.width != wide || v.height != high) { held = undefined; due = undefined; turned = undefined; before = undefined; past = []; /* places of another screen: the game has put its own displays back by itself */ look(); redraw(); return; } if (tick % 10 == 0 && held == undefined && due == undefined) { quiet(true); if (look()) { redraw(); return; } } if (dirty) { dirty = false; for (var i:Number = 0; i < parts.length; i++) if (parts[i].seen) { if (parts[i] == sel) sel.a = sel.area(); draw(parts[i]); } tell(); }
    }

    // ---- drawing ----
    function redraw():Void {
        if (over) return; dirty = false; var v:Object = Stage["visibleRect"]; if (v.width != wide || v.height != high) { wide = v.width; high = v.height; SwlPadArt.wipe(ground); SwlPadArt.box(ground, v.x, v.y, v.width, v.height, 0, SwlPadArt.GROUND, 22); boxAt = undefined; chips = ""; } panel(); places(); for (var i:Number = 0; i < parts.length; i++) draw(parts[i]); tell();
    }
    function draw(t:SwlPadMovePart):Void { // its frame, and its name where places() has put it
        if (!t.seen) { if (t.box != undefined) { t.box.removeMovieClip(); t.tag.removeMovieClip(); t.box = t.tag = undefined; t.drawn = ""; } return; } if (t.box == undefined) { t.box = field.createEmptyMovieClip("b" + t.id, 10 + t.id); label(t); } var a:Object = t.a; var on_:Boolean = t == sel; var w:Number = a.xMax - a.xMin; var h:Number = a.yMax - a.yMin; t.box._x = a.xMin; t.box._y = a.yMin; t.tag._x = a.xMin + t.dx; t.tag._y = a.yMin + t.dy;
        var s:String = Math.round(w) + " " + Math.round(h) + " " + on_ + " " + Math.round(t.dx) + " " + Math.round(t.dy) + t.ex; if (s == t.drawn) return; t.drawn = s; SwlPadArt.wipe(t.box); example(t, w, h); SwlPadArt.box(t.box, 0, 0, w, h, 3, SwlPadArt.GROUND, on_ ? 45 : 28); SwlPadArt.ring(t.box, 0, 0, w, h, 3, on_ ? 2 : 1, SwlPadArt.LINE, on_ ? 100 : 60); t.tag._alpha = on_ ? 100 : 88;
        if (on_ && t.scales()) SwlPadArt.box(t.box, t.kind == "map" ? -4 : w - 5, h - 5, 9, 9, 2, SwlPadArt.LINE, 100); // the corner to pull
        var x:Number = t.dx + t.wide / 2; var y:Number = t.dy + t.high / 2; if (x < 0 || x > w || y < 0 || y > h) { t.box.lineStyle(1, SwlPadArt.LINE, on_ ? 90 : 50); t.box.moveTo(Math.max(0, Math.min(w, x)), Math.max(0, Math.min(h, y))); t.box.lineTo(x, y); t.box.lineStyle(undefined); } // a name beside it: a line says whose it is
    }
    function example(t:SwlPadMovePart, w:Number, h:Number):Void { // what stands there when the game has something to show
        var c:MovieClip = t.box["ex"]; if (t.ex == "") { if (c != undefined) c.removeMovieClip(); return; } if (c == undefined) c = t.box.createEmptyMovieClip("ex", 1); var s:String = t.ex + Math.round(w) + " " + Math.round(h); if (c.of == s) return; c.of = s; SwlPadExample.draw(c, t.kind == "game" ? t.p[2] : "", t.ex, w, h);
    }
    function label(t:SwlPadMovePart):Void { t.tag = names.createEmptyMovieClip("n" + t.id, 10 + t.id); var k:Number = SwlPadArt.scale() * letters(); t.tag._xscale = t.tag._yscale = k * 100; var f:TextField = SwlPadArt.text(t.tag, "t", 6, 0, 260, 12, "left", false, SwlPadArt.TEXT); f.text = t.name; var w:Number = f.textWidth + 16; var g:MovieClip = t.tag.createEmptyMovieClip("g", -5); SwlPadArt.box(g, 0, 0, w, 20, 3, SwlPadArt.GROUND, 90); SwlPadArt.ring(g, 0, 0, w, 20, 3, 1, SwlPadArt.LINE, 35); t.wide = w * k; t.high = 20 * k; }
    function letters():Number { return host.num("HUD.TextSize", 100) / 100; } // all of it grows with the letters, as there is not much else here
    static function meet(a:Object, b:Object):Boolean { return a.xMin < b.xMax && b.xMin < a.xMax && a.yMin < b.yMax && b.yMin < a.yMax; }
    function places():Void { // where the names stand: in the middle if they fit, otherwise close by, never one over another, under our panel or off the screen
        var v:Object = Stage["visibleRect"]; var L:Array = []; var i:Number; for (i = 0; i < parts.length; i++) { var p:SwlPadMovePart = parts[i]; if (!p.seen) continue; if (p.tag == undefined) { p.box = field.createEmptyMovieClip("b" + p.id, 10 + p.id); p.drawn = ""; label(p); } L.push(p); p.room = (p.a.xMax - p.a.xMin) * (p.a.yMax - p.a.yMin); } L.sortOn("room", Array.NUMERIC); var full:Array = [boxArea()]; var top:Object; for (i = 0; i < L.length; i++) if (L[i].kind == "game" && L[i].p[1] == "Compass") { top = L[i]; full.push(top.a); } // that one lies in a layer of the game above ours: a name on it would not be seen
        for (i = 0; i < L.length; i++) { var t:SwlPadMovePart = L[i]; var a:Object = t.a; var w:Number = t.wide; var h:Number = t.high; var x:Number = (a.xMin + a.xMax - w) / 2; var y:Number = (a.yMin + a.yMax - h) / 2; var j:Number; var C:Array = []; if (a.yMax - a.yMin >= h && t != top && t.ex == "") C.push([x, y], [a.xMin + 2, a.yMin + 2], [a.xMax - w - 2, a.yMax - h - 2]); C.push([x, a.yMin - h - 3], [x, a.yMax + 3], [a.xMin - w - 4, y], [a.xMax + 4, y]); for (j = 1; j < 16; j++) C.push([x, a.yMin - 3 - h - j * (h + 2)], [x, a.yMax + 3 + j * (h + 2)], [x - w / 2 - 20, a.yMin - 3 - j * (h + 2)], [x + w / 2 + 20, a.yMin - 3 - j * (h + 2)]);
            var r:Object; for (j = 0; j < C.length; j++) { var px:Number = Math.max(v.x + 2, Math.min(v.x + v.width - w - 2, C[j][0])); var py:Number = Math.max(v.y + 2, Math.min(v.y + v.height - h - 2, C[j][1])); r = {xMin:px, yMin:py, xMax:px + w, yMax:py + h}; var ok:Boolean = true; for (var n:Number = 0; n < full.length && ok; n++) if (meet(r, full[n])) ok = false; if (ok) break; } full.push(r); t.spot = r; t.dx = r.xMin - a.xMin; t.dy = r.yMin - a.yMin; }
    }

    // ---- our panel: what one can do, what is not there now, Undo, everything back, Done ----
    function boxArea():Object { var k:Number = box._xscale / 100; return {xMin:box._x - 4, yMin:box._y - 4, xMax:box._x + W * k + 4, yMax:box._y + tall * k + 4}; }
    function onBox(x:Number, y:Number):Boolean { return in_(boxArea(), x, y, 0); }
    function stand():Void { var v:Object = Stage["visibleRect"]; var k:Number = SwlPadArt.scale(W * letters(), tall * letters()) * letters(); box._xscale = box._yscale = k * 100; var p:Object = boxAt == undefined ? {x:v.x + (v.width - W * k) / 2, y:v.y + v.height * .3} : boxAt; box._x = Math.round(Math.max(v.x, Math.min(v.x + v.width - W * k, p.x))); box._y = Math.round(Math.max(v.y, Math.min(v.y + v.height - tall * k, p.y))); }
    function panel():Void { // built anew when what is not there has changed
        var s:String = "-"; var i:Number; for (i = 0; i < parts.length; i++) if (!parts[i].seen || parts[i].asked) s += i + (parts[i].asked ? "+" : "") + ","; if (s == chips) { light(); return; } chips = s; SwlPadArt.wipe(box); for (var n:String in box) if (box[n] instanceof MovieClip) box[n].removeMovieClip(); else if (box[n] instanceof TextField) box[n].removeTextField();
        var self:SwlPadMove = this; var back_:MovieClip = SwlPadArt.clip(box, "back"); SwlPadArt.text(box, "title", 16, 9, W - 32, 15, "left", true, SwlPadArt.TEXT).text = "Move things on the screen"; SwlPadArt.text(box, "how", 16, 33, W - 32, 13, "left", false, SwlPadArt.SOFT).text = "Drag a frame. Wheel or corner: its size. Right click: back to its place."; line = SwlPadArt.text(box, "line", 16, 54, W - 32, 13, "left", false, SwlPadArt.COIN); var y:Number = 82;
        if (s != "-") { SwlPadArt.text(box, "none", 16, y, W - 32, 12, "left", false, SwlPadArt.FAINT).text = "Not on the screen now. Click one to see an example and place it:"; y += 22; var x:Number = 16; for (i = 0; i < parts.length; i++) { var t:SwlPadMovePart = parts[i]; if (t.seen && !t.asked) continue; var b:MovieClip = chip(t, i); var w:Number = b.wide; if (x + w > W - 14) { x = 16; y += 26; } b._x = x; b._y = y; x += w + 5; } y += 32; }
        key("undo", 16, y, 110, "Undo", function() { self.undo(); }); key("all", 134, y, 160, "Everything back", function() { self.all(); }); key("done", W - 126, y, 110, "Done", function() { self.end(true); }); tall = y + 40; SwlPadArt.glass(back_, 0, 0, W, tall, 5, 94); back_.useHandCursor = false;
        back_.onPress = function() { self.held = {how:"box", x:_root._xmouse, y:_root._ymouse, ox:self.box._x, oy:self.box._y}; }; back_.onRelease = back_.onReleaseOutside = function() { self.drop(); self.look(); self.redraw(); }; stand(); light();
    }
    function chip(t:SwlPadMovePart, i:Number):MovieClip {
        var self:SwlPadMove = this; var b:MovieClip = SwlPadArt.clip(box, "chip" + i); var f:TextField = SwlPadArt.text(b, "t", 8, 0, 260, 12, "left", false, t.asked ? SwlPadArt.TEXT : SwlPadArt.SOFT); f.text = t.name + (t.kind != "game" && t.kind != "text" ? " (switched off)" : ""); b.wide = f.textWidth + 20; SwlPadArt.target(b, 0, 0, b.wide, 21); var g:MovieClip = b.createEmptyMovieClip("g", -5); SwlPadArt.plate(g, 0, 0, b.wide, 21, 3, t.asked ? 100 : 60); if (t.asked) SwlPadArt.ring(g, 0, 0, b.wide, 21, 3, 1, SwlPadArt.LINE, 90); b.onPress = function() { self.write(); t.asked = t.asked != true; self.look(); if (t.asked) self.sel = t; self.redraw(); }; return b;
    }
    function key(n:String, x:Number, y:Number, w:Number, s:String, f:Function):Void { var b:MovieClip = SwlPadArt.button(box, n, x, y, w, 26, s); b.onPress = f; b.onRollOver = function() { SwlPadArt.lit(b, true); }; b.onRollOut = b.onReleaseOutside = b.onDragOut = function() { SwlPadArt.lit(b, false); }; }
    function light():Void { box["undo"]._alpha = past.length ? 100 : 45; }
    function tell():Void { var s:String = sel == undefined ? "" : sel.name + (sel.scales() ? "     size " + Math.round(sel.scale()) + " %" : ""); if (line.text != s) line.text = s; }
}
