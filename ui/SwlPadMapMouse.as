// The mouse on the map window: moving and resizing it, dragging and zooming the map, clicks on markers, rows, tabs and the line of help. The same for a pointer of the game (Flash tells) and while you aim (SwlPadMouse asks spot()). See docs/map.md.
class SwlPadMapMouse {
    static var EDGE:Number = 3; static var STILL:Number = 5; // a press that moves less than this many pixels is a click
    static var KEYS:Object = {Cross:12, Square:14, Triangle:15, L1:8, R1:9, L2:16, R2:17, L3:6, R3:7}; // the buttons in the line of help that do something at once
    var map:SwlPadMapWin; var host:SwlPadBar; var drag:String; var live:Boolean; var held:Boolean; var dx:Number; var dy:Number; var ax:Number; var ay:Number; var travelled:Number; var lastX:Number; var lastY:Number; var hover:Boolean; var away:Boolean; var named:Boolean; var used:Boolean; var rawX:Number; var rawY:Number; var wheel_:Object; // drag: what is held; live: held while you aim, so nobody tells when it is let go; held: seen held since; ax, ay: where on the map it was pressed; away: the mouse has moved the map off you; named: a name is shown; used: the mouse was moved over the window after the last press of the controller
    function SwlPadMapMouse(m:SwlPadMapWin, b:SwlPadBar) {
        map = m; host = b; drag = ""; live = hover = away = named = used = false; travelled = 0; var self:SwlPadMapMouse = this; var all:Array = [m.head.grab, m.mc.grip, m.view.all, m.foot, m.side, m.keys[0], m.keys[1]];
        for (var i:Number = 0; i < all.length; i++) { var c:MovieClip = all[i]; c.useHandCursor = false; c.onPress = function() { if (!self.host.mouse.live) self.spot(_root._xmouse, _root._ymouse).left(); }; c.onRelease = c.onReleaseOutside = function() { if (!self.live) self.drop(true); }; }
        m.head.shut.onRelease = function() { if (!self.host.mouse.live) self.map.close(); };
        wheel_ = {onMouseWheel:function(d) { if (!SwlPadRest.asked && !self.host.mouse.live && self.inside()) self.spot(_root._xmouse, _root._ymouse).wheel(d > 0 ? 1 : -1); }}; _global.Mouse.addListener(wheel_);
    }
    function stop():Void { _global.Mouse.removeListener(wheel_); hush(); }
    function at(c:MovieClip):Object { return host.mouse.at(c); }
    function inside():Boolean { // the mouse is over the window, and none of our other windows is over that
        var L:Boolean = host.mouse.live; if (!map.open || (!L && !SwlPadLog.pointer())) return false; var p:Object = at(map.mc); if (p.x < 0 || p.x > map.W || p.y < 0 || p.y > map.H) return false;
        var s:Number = host.shown; return !(L && s > 0 && s != 18 && SwlPadMouse.on_(host.screens[s].mc, host.mouse.x, host.mouse.y));
    }

    // ---- what is there ----
    static function rect(c:MovieClip, x:Number, y:Number, w:Number, h:Number):Object { var a:Object = {x:x, y:y}; var b:Object = {x:x + w, y:y + h}; c.localToGlobal(a); c.localToGlobal(b); return {xMin:a.x, yMin:a.y, xMax:b.x, yMax:b.y}; }
    function spot(px:Number, py:Number):Object {
        var m:SwlPadMapWin = map; var p:Object = {x:px, y:py}; m.mc.globalToLocal(p); if (!m.open || p.x < 0 || p.y < 0 || p.x > m.W || p.y > m.H) return undefined; var self:SwlPadMapMouse = this;
        if (m.big && m.goals.pick.open) return pick(px, py); if (m.big && p.x >= EDGE + m.VW) return rows(px, py);
        if (!m.big) { if (p.y < SwlPadMapWin.HEAD) return top(p); if (p.x > m.W - 18 && p.y > m.H - 18) return holds("size", px, py); }
        var h:Object = help(px, py); if (h != undefined) return h; var o:Object = holds("pan", px, py); var q:Object = {x:px, y:py}; m.view.globalToLocal(q); o.wheel = function(n:Number) { self.zoom(n, q.x, q.y); }; o.right = function() { self.home(); };
        var k:Object = m.near(q.x, q.y); if (k != undefined) { o.key = k.id; if (m.focused) { o.name = k.name; if (k.kind[1] != "none") o.rect = rect(m.view, k.mc._x - 14, k.mc._y - 14, 28, 28); } } return o; // without the pad, the lower edge has the name and the map its own ring
    }
    function holds(n:String, px:Number, py:Number):Object { var self:SwlPadMapMouse = this; var f:Function = function(x:Number, y:Number) { if (self.drag == "" && self.map.open) self.grab(n, x, y); }; return {key:"", left:function() { f(px, py); }, drag:f}; } // the rest of a drag is done in always(), whoever began it
    function top(p:Object):Object { // the head: L1, the filter, R1, the cross; all else moves the window
        var m:SwlPadMapWin = map; var self:SwlPadMapMouse = this; if (m.head.shut._visible && p.x >= m.head.shut._x) return {key:"shut", box:m.head.shut, left:function() { self.map.close(); }};
        if (m.head.look._visible && p.x >= m.head.look._x && p.x < m.head.look._x + 22) return {key:"look", box:m.head.look, name:m.face.plain() ? "Painted map" : "The minimap's map", left:function() { self.map.face.flip(); }};
        if (m.focused) for (var i:Number = 0; i < 2; i++) { var b:Object = m.keys[i].getBounds(m.mc); if (p.x >= b.xMin && p.x <= b.xMax) return key(i ? "R1" : "L1", m.keys[i]); } if (m.focused && p.x > m.filterName._x && p.x < m.keys[1]._x) return key("R1", m.keys[1]);
        var g:Object = {x:p.x, y:p.y}; m.mc.localToGlobal(g); return holds("move", g.x, g.y);
    }
    function key(n:String, box:MovieClip):Object { var self:SwlPadMapMouse = this; return {key:n, box:box, left:function() { self.push(n); }}; }
    function push(n:String):Void { // like that button of the controller
        SwlPadSound.before(); if (n == "Circle") { if (map.big) map.back(); else map.close(); } else map.press(KEYS[n]); SwlPadSound.after(n == "Circle" ? SwlPadBar.CIRCLE : KEYS[n]); used = true;
    }
    function help(px:Number, py:Number):Object { // the part of the line of help under the mouse: its pictures and its words
        var h:SwlPadHint = map.hint; if (!map.foot._visible || h.text == "") return undefined; var p:Object = {x:px, y:py}; h.mc.globalToLocal(p); var n:Number = -1; var parts:Array = h.text.split("     "); var a:Object = undefined; var hit:Boolean = false; var line:Number = 22;
        for (var i:Number = 0; i <= h.count; i++) {
            var c:MovieClip = h.mc["p" + i]; if (i == 0 || i == h.count || c.lead) { if (hit) break; n++; a = undefined; } if (i == h.count) return undefined; if (a == undefined) a = {x0:c._x, y0:c._y, x1:c._x + c.wide, y1:c._y + line}; else { a.x0 = Math.min(a.x0, c._x); a.x1 = Math.max(a.x1, c._x + c.wide); a.y1 = c._y + line; }
            if (p.x >= c._x - 6 && p.x <= c._x + c.wide + 6 && p.y >= c._y && p.y < c._y + line) hit = true;
        }
        var w:String = parts[n]; var b:Number = SwlPadMapHelp.click(w); if (b != undefined) { var self:SwlPadMapMouse = this; return {key:w, rect:rect(h.mc, a.x0 - 4, a.y0 - 1, a.x1 - a.x0 + 8, a.y1 - a.y0), left:function() { SwlPadSound.before(); self.map.press(b); SwlPadSound.after(b); self.used = true; }}; } var e:Number = w.indexOf(":"); var one:Array = w.substring(0, e).split(" / "); var name:String = one[p.x < (a.x0 + 24) ? 0 : one.length - 1]; if (e < 0 || (KEYS[name] == undefined && name != "Circle")) return undefined; var o:Object = key(name); o.rect = rect(h.mc, a.x0 - 4, a.y0 - 1, a.x1 - a.x0 + 8, a.y1 - a.y0); return o; // "L2 / R2": the first picture is L2, all else R2
    }
    static function line(l:SwlPadList, px:Number, py:Number):Number { // the number of the row there, or -1
        var p:Object = {x:px, y:py}; l.mc.globalToLocal(p); var r:Number = Math.floor(p.y / l.rh); return p.x < 0 || p.x > l.lines[0].hot._width || r < 0 || r >= l.rows || l.items[l.top + r] == undefined ? -1 : l.top + r;
    }
    function rows(px:Number, py:Number):Object { // the goals: a click goes there, on the chosen one it is Cross
        var g:SwlPadMapGoals = map.goals; var self:SwlPadMapMouse = this; var o:Object = {key:"", wheel:function(n:Number) { g.step(n > 0 ? -1 : 1); }}; var i:Number = line(g.list, px, py); if (i < 0) return o; var r:Object = g.rows[i]; o.key = "row" + r.id; o.box = g.list.lines[i - g.list.top].hot;
        o.rect = rect(g.list.mc, 0, (i - g.list.top) * g.list.rh, o.box._width, g.list.rh - 2); delete o.box; o.left = function() { if (g.current() == r) self.map.cross_(); else g.go(r); }; return o;
    }
    function pick(px:Number, py:Number):Object { // the small menu: one of its rows, or beside it to leave it
        var k:SwlPadPick = map.goals.pick; var m:SwlPadMapWin = map; var i:Number = line(k.list, px, py); if (i < 0) return {key:"", left:function() { if (!SwlPadMouse.on_(k.mc, px, py)) m.back(); }};
        return {key:"pick" + i, rect:rect(k.list.mc, 0, (i - k.list.top) * k.list.rh, k.list.lines[0].hot._width, k.list.rh - 2), left:function() { k.list.sel = i; m.press(SwlPadMenu.CROSS); }};
    }

    // ---- holding and letting go ----
    function grab(n:String, px:Number, py:Number):Void { drag = n; live = host.mouse.live; held = false; var p:Object = {x:px, y:py}; map.mc.globalToLocal(p); dx = p.x; dy = p.y; var q:Object = {x:px, y:py}; map.view.globalToLocal(q); ax = q.x; ay = q.y; travelled = 0; }
    function drop(ok:Boolean):Void { // ok: not if the mouse was lost meanwhile
        var n:String = drag; drag = ""; live = false; var v:Object = Stage["visibleRect"]; var m:SwlPadMapWin = map; if (n == "") return;
        if (n == "move") { SwlPadCfg.change("Map.X", String(Math.round(m.mc._x - v.x))); SwlPadCfg.change("Map.Y", String(Math.round(m.mc._y - v.y))); } else if (n == "size") { var f:Number = m.mc._xscale / 100; SwlPadCfg.change("Map.Width", String(Math.round(m.W * f))); SwlPadCfg.change("Map.Height", String(Math.round(m.H * f))); }
        else if (ok && travelled < STILL) m.click(ax, ay);
    }
    function dragging():Void {
        var m:SwlPadMapWin = map; var c:MovieClip = m.mc; var v:Object = Stage["visibleRect"]; var p:Object = at(c); var a:Number = p.x - dx; var b:Number = p.y - dy; if (!a && !b) return; travelled += Math.abs(a) + Math.abs(b);
        var f:Number = c._xscale / 100; if (drag == "move") { c._x = Math.max(v.x, Math.min(v.x + v.width - m.W * f, c._x + a * f)); c._y = Math.max(v.y, Math.min(v.y + v.height - m.H * f, c._y + b * f)); return; }
        if (drag == "size") m.size(Math.max(260 / Math.min(1, f), Math.min((v.x + v.width - c._x) / f, m.W + a)), Math.max(180 / Math.min(1, f), Math.min((v.y + v.height - c._y) / f, m.H + b))); else { if (travelled < STILL) return; var o:Object = cursor(); m.pan(-a, -b); away = true; cursor(o); } dx = p.x; dy = p.y;
    }
    function zoom(n:Number, x:Number, y:Number):Void { var o:Object = cursor(); map.follow = false; map.goal = undefined; away = true; map.zoom(Math.pow(1.2, n), x, y, !map.big); cursor(o); }
    function cursor(o:Object):Object { // the controller's cursor stays on its place in the world: first asked for, then given back
        var m:SwlPadMapWin = map; if (o == undefined) return {x:m.cx + (m.x - m.VW / 2) / m.k, z:m.cz - (m.y - m.VH / 2) / m.k}; m.x = Math.max(0, Math.min(m.VW, m.sx(o.x))); m.y = Math.max(0, Math.min(m.VH, m.sy(o.z))); return o;
    }
    function home():Void { away = false; map.goals.at = ""; if (map.big) map.look(map.px, map.pz); else map.press(KEYS.R3); } // back to you

    // ---- every frame, while the window is open ----
    function always():Void {
        if (drag != "") { if (live && !host.mouse.live) drop(false); else if (live && !host.mouse.held) { if (held) dragging(); drop(true); } else { held = true; dragging(); } }
        var m:SwlPadMapWin = map; var mine:Boolean = inside(); var p:Object = at(m.mc); var rx:Number = host.mouse.live ? host.mouse.x : _root._xmouse; var ry:Number = host.mouse.live ? host.mouse.y : _root._ymouse; if (!mine) used = false; else if (rawX != undefined && (rx != rawX || ry != rawY)) used = true; rawX = rx; rawY = ry; // not by its place in the window, which may itself move
        if (mine && (p.x != lastX || p.y != lastY)) { hover = true; if (!m.focused) { var q:Object = at(m.view); m.x = Math.max(0, Math.min(m.VW, q.x)); m.y = Math.max(0, Math.min(m.VH, q.y)); } else if (!host.mouse.live) { var o:Object = drag == "" ? spot(_root._xmouse, _root._ymouse) : undefined; named = o.name != undefined; SwlPadMouseTag.show(o.name, _root._xmouse, _root._ymouse); } } else if (!mine) { hover = false; if (named) hush(); }
        lastX = p.x; lastY = p.y; if (away && !m.focused && !hover && drag == "" && getTimer() - m.moved < 300) { away = false; if (SwlPadCfg.num("Map.Follow") != 0) m.follow = true; } // you walk on: it goes along again
    }
    function hush():Void { named = false; SwlPadMouseTag.hide(); }
}
