// The real mouse on our own displays. While you aim the client keeps it to itself, so the DLL tells us in state.xml (f) where it is and what it does; while the game shows a pointer, Flash tells us as usual.
import com.GameInterface.Game.*; import com.Utils.ID32;
class SwlPadMouse {
    var host:SwlPadBar; var live:Boolean; var x:Number; var y:Number; var held:Boolean; var lefts:Number; var rights:Number; var notches:Number; var said:String; var mark:MovieClip; var over:String; var spots:SwlPadSpot; var hold:Object; var mini:SwlPadMiniMouse; var shown:Number; var taken:Array; var px:Number; var py:Number; // spots: in our windows; hold: what was pressed there and wants to hear of every movement; taken: the windows that send us clicks while there is a pointer, px, py: where it was
    function SwlPadMouse(b:SwlPadBar) { host = b; live = held = false; x = y = 0; said = over = ""; mark = b.root.createEmptyMovieClip("mousemark", 78); hotbar(b); spots = new SwlPadSpot(b); mini = new SwlPadMiniMouse(b); shown = 0; taken = []; var self:SwlPadMouse = this; if (_global.Mouse.addListener != undefined) { wheel = {onMouseWheel:function(d) { if (self.mine()) self.turn(d > 0 ? 1 : -1); }}; _global.Mouse.addListener(wheel); } }
    var wheel:Object; function stop():Void { if (wheel != undefined) _global.Mouse.removeListener(wheel); wheel = undefined; } // else every change of the way of playing would leave one behind, and with it all of this UI
    function take(m:MovieClip):Void { var self:SwlPadMouse = this; m.useHandCursor = false; m.onPress = function() { if (SwlPadLog.pointer()) self.press(_root._xmouse, _root._ymouse, false); }; m.onRelease = m.onReleaseOutside = function() { if (!self.live) self.let(); }; m["onMousePress"] = function(b) { if (b == 2 && SwlPadLog.pointer()) self.press(_root._xmouse, _root._ymouse, true); }; } // handlers also make the client send clicks here instead of into the world
    function hotbar(b:SwlPadBar):Void { for (var i:Number = 0; i < 16; i++) take(b.slots[i].back); for (var p:Number = 0; p < 4; p++) { var m:MovieClip = b.pages.marks[p].mc; SwlPadArt.target(m, -8, -8, 16, 16); take(m); } } // each ground by itself: in the client, handlers of a clip count for what is drawn into that clip, not into those inside it. The party's rows do the same when they are made
    function at(m:MovieClip):Object { if (!live) return {x:m._xmouse, y:m._ymouse}; var p:Object = {x:x, y:y}; m.globalToLocal(p); return p; }
    function window():Void { // another one is open: its clicks, and no mark that belonged to the last
        shown = host.shown; hold = undefined; if (over.substr(0, 4) == "spot") { over = "-"; hover(); } if (shown == 0 || shown == 15 || shown == 18 || shown == SwlPadFrames.SCREEN || shown == SwlPadNotes.SCREEN || taken[shown]) return; taken[shown] = true; take(host.screens[shown].mc);
    }
    function mine():Boolean { return !live && host.shown > 0 && host.shown != 18 && SwlPadLog.pointer() && under(_root._xmouse, _root._ymouse).kind == "spot"; } // the pointer of the game stands on something in a window of ours
    function pointer():Void { // the same marks and pulling with the pointer of the game
        if (live || shown == 18 || !(shown > 0) && over == "" || !SwlPadLog.pointer()) return; var nx:Number = _root._xmouse; var ny:Number = _root._ymouse; if (nx == px && ny == py) return; px = x = nx; py = y = ny; if (hold != undefined) hold.drag(x, y); hover();
    }
    function told(f:String):Void {
        if (host.shown != shown) window(); if (!SwlPadRota.aims) { pointer(); mini.pointer(); } if (f == said) return; var a:Array = f == undefined ? [] : f.split(","); if (f == undefined || a.length != 8) { said = ""; if (live) { live = false; let(); hover(); } return; }
        said = f; for (var i:Number = 0; i < 8; i++) a[i] = parseInt(a[i], 10); var v:Object = Stage["visibleRect"]; live = true; x = v.x + v.width * a[0] / 10000; y = v.y + v.height * a[1] / 10000;
        var l:Boolean = lefts != undefined && a[3] != lefts && a[3] > 0; var r:Boolean = rights != undefined && a[4] != rights && a[4] > 0; var w:Number = notches == undefined ? 0 : a[5] - notches; lefts = a[3]; rights = a[4]; notches = a[5]; // the first sight of a counter only sets the baseline
        if (l || r) { var nx:Number = x; var ny:Number = y; x = v.x + v.width * a[6] / 10000; y = v.y + v.height * a[7] / 10000; press(x, y, r && !l); x = nx; y = ny; } if (w) turn(w); var h:Boolean = a[2] == 1; if (hold != undefined && h) hold.drag(x, y); if (held && !h || l && !h) let(); held = h; hover();
    }
    function let():Void { held = false; hold = undefined; host.log.dragging = false; }
    static function on_(m:MovieClip, x:Number, y:Number):Boolean { if (m == undefined || !m._visible) return false; var b:Object = m.getBounds(_root); return x >= b.xMin && x < b.xMax && y >= b.yMin && y < b.yMax; }
    // What is there: {kind, i, box}. Nothing where a window of ours lies over it.
    function under(px:Number, py:Number):Object {
        var i:Number; var s:Number = host.shown; var z:Object = spots.find(px, py); if (z != undefined) { z.steps = !z.whole; return ours(z); } if (s > 0 && SwlPadTrack.covered(s) && on_(host.screens[s].mc, px, py)) return undefined; z = s > 0 && s != 18 && on_(host.screens[s].mc, px, py) ? undefined : host.map.spot(px, py); if (z != undefined) return ours(z); if (host.map.open && on_(host.map.mc, px, py)) return undefined;
        var L:SwlPadLog = host.log; if (L.mc._visible) { var p:Object = {x:px, y:py}; L.mc.globalToLocal(p); if (p.x >= 0 && p.x < L.W && p.y >= 0 && p.y < L.H) return {kind:"chat", x:p.x, y:p.y}; }
        if (host.bar._visible && !host.editing) { for (i = 0; i < 16; i++) if (on_(host.slots[i].back, px, py)) return {kind:"slot", i:i, box:host.slots[i].back}; if (host.pages.mc._visible) for (i = 0; i < 4; i++) if (on_(host.pages.marks[i].mc, px, py)) return {kind:"page", i:i, box:host.pages.marks[i].mc}; }
        if (host.party.mc._visible) for (i = 0; i < host.party.rows.length; i++) if (on_(host.party.rows[i].mc["back"], px, py) && !host.party.list[i].fake) return {kind:"party", i:i, box:host.party.rows[i].mc["back"]};
        var T:SwlPadTrack = host.tracker; if (T.mc._visible && T.body != undefined) { var q:Object = {x:px, y:py}; T.body.globalToLocal(q); for (i = 0; i < T.spans.length; i++) { var o:Object = T.spans[i]; if (q.y >= o.y0 && q.y < o.y1 && q.x >= SwlPadTrack.W - T.col - T.broad - 6 && q.x < SwlPadTrack.W + 4) return {kind:"quest", i:o.n, span:o}; } }
        if (on_(host.frames.me.back, px, py) && host.frames.me.mc._visible) return {kind:"me", box:host.frames.me.back}; if (live && !(s > 0 && on_(host.screens[s].mc, px, py))) { z = mini.spot(px, py); if (z != undefined) return ours(z); } return undefined;
    }
    function ours(z:Object):Object { return {kind:"spot", i:z.key, box:z.box, spot:z}; } // {key, box or rect, left, right, wheel, drag, name}: what a window says of a place
    function press(px:Number, py:Number, right:Boolean):Void {
        var self:SwlPadMouse = this; if (host.shown > 0) spots.look(); var u:Object = under(px, py); var L:SwlPadLog = host.log; if (L.typing && !(u.kind == "chat")) SwlPadLog.say("chatfocus", "leave"); if (u == undefined) { L.shut(); return; } if (u.kind != "chat") L.shut();
        if (u.kind == "spot") { spots.click(u.spot, right, function() { if (!right && u.spot.drag != undefined) self.hold = u.spot; }); return; }
        if (right) { if (u.kind == "party") person(host.party.list[u.i].id); return; }
        if (u.kind == "chat") L.down(u.x, u.y); else if (u.kind == "slot") slot(host.slots[u.i]); else if (u.kind == "page") act("PAGE" + (u.i + 1)); else if (u.kind == "party") host.target.choose(host.party.list[u.i].id); else if (u.kind == "me") host.target.choose(Character.GetClientCharID()); else if (u.kind == "quest") host.tracker.click(u.i);
    }
    function person(id:ID32):Void { host.target.choose(id); host.target.use(5); } // chosen, and their menu, as with Square
    static function act(key:String):Void { SwlPadCfg.seq++; _global.com.GameInterface.LogBase.Warning("SwlPad", "act " + SwlPadCfg.seq + " " + key); }
    function slot(s:Object):Void { // like its button. While a pointer is up, abilities go the way of the game's own bar: the key of the basic attack is a mouse button
        if (s.kind == "empty") return; s.push = 1; host.awake = true; if (s.kind == "spell" && SwlPadLog.pointer()) Shortcut.UseShortcut(s.pos); else act(s.key);
    }
    function turn(d:Number):Void { var u:Object = under(x, y); if (u.kind == "chat") host.log.scroll((d > 0 ? 3 : -3) * Math.abs(d) * host.log.step1()); else if (u.kind == "spot" && !u.spot.steps) u.spot.wheel(d); else if (u.kind == "spot") for (var i:Number = Math.min(8, Math.abs(d)); i > 0; i--) u.spot.wheel(d > 0 ? 1 : -1); }
    function hover():Void { // a fine light line around what a click would reach
        var u:Object = (live || SwlPadLog.pointer() && host.shown > 0) && hold == undefined ? under(x, y) : undefined; if (!live && u.kind != "spot") u = undefined; SwlPadMouseTag.show(u.spot.name, x, y); var k:String = u == undefined || u.kind == "chat" || u.spot.key === "" || (u.kind == "slot" && host.slots[u.i].kind == "empty") ? "" : u.kind + u.i; if (k == over) return; over = k; SwlPadArt.wipe(mark); if (k == "") return;
        var b:Object; if (u.span != undefined) { b = {}; var p:Object = {x:SwlPadTrack.W - host.tracker.col - host.tracker.broad - 8, y:u.span.y0 - 2}; var q:Object = {x:SwlPadTrack.W + 4, y:u.span.y1 + 1}; host.tracker.body.localToGlobal(p); host.tracker.body.localToGlobal(q); b.xMin = p.x; b.yMin = p.y; b.xMax = q.x; b.yMax = q.y; } else if (u.spot.rect != undefined) b = u.spot.rect; else b = u.box.getBounds(_root);
        var c:Object = {x:b.xMin, y:b.yMin}; mark.globalToLocal(c); var e:Object = {x:b.xMax, y:b.yMax}; mark.globalToLocal(e); SwlPadArt.ring(mark, c.x, c.y, e.x - c.x, e.y - c.y, 4, 2, SwlPadArt.LINE, 80);
    }
}
