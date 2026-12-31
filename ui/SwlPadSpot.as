// What the real mouse finds in an open window of ours: rows, places of a grid, tabs, the buttons drawn in the help, and what SwlPadSpots knows of each screen. Everything goes the way of the controller: a click is a press of its button, after the cursor was brought there by such a press if it was elsewhere.
// find() gives {key, box or rect, left, right, wheel, drag}, all functions optional. key "": the ground of the window, or a part that is not marked: nothing happens there and nothing behind it hears of it. A screen may have a spot(px, py) of its own that answers the same; it is asked first.
class SwlPadSpot {
    static var HINTS:Object = {help:1, help2:1, helpa:1, helpb:1, h1:1, h2:1, h3:1, keys:1, t:1, w:1, k:1, sub:1, words:1, hint:1}; // the hints that name what can be pressed now, not those that only talk of a button
    static var SKIP:Object = {slot:1, art:1, icon:1, pic:1, face:1, ground:1, paper:1, bar:1, hot:1, tri:1, ring:1, rules:1, sign:1}; // nothing to press in there
    static var CODES:Object; static var MORE:Object = {s2:1, s4:1, s7:1, s8:1, s16:1, s25:1, s26:1}; // screens where Square opens a small menu for what is chosen
    var host:SwlPadBar; var screen:Number; var at:Number; var found:Array; var came:Number;
    function SwlPadSpot(b:SwlPadBar) {
        host = b; screen = 0; at = 0; came = -99999; found = []; var M:Object = SwlPadMenu;
        CODES = {}; var N:Array = ["D-pad up", M.UP, "D-pad down", M.DOWN, "D-pad left", M.LEFT, "D-pad right", M.RIGHT, "Cross", M.CROSS, "Circle", 13, "Square", M.SQUARE, "Triangle", M.TRIANGLE, "L1", M.L1, "R1", M.R1, "L2", M.L2, "R2", M.R2, "L3", 6, "R3", 7, "Touchpad", 11, "Options", 4]; for (var i:Number = 0; i < N.length; i += 2) CODES[N[i]] = N[i + 1];
    }

    // ---- places ----
    static function rect(m:MovieClip):Object { return m.getBounds(_root); }
    static function within(b:Object, x:Number, y:Number):Boolean { return b != undefined && x >= b.xMin && x < b.xMax && y >= b.yMin && y < b.yMax; }
    static function hit(m:MovieClip, x:Number, y:Number):Boolean { return m != undefined && within(rect(m), x, y); }
    static function seen(m:MovieClip):Boolean { if (m == undefined || m._parent == undefined) return false; for (var c:MovieClip = m; c != undefined && c != _root; c = c._parent) if (!c._visible || !(c._alpha > 0)) return false; return true; }
    static function local(m:MovieClip, x:Number, y:Number):Object { var p:Object = {x:x, y:y}; m.globalToLocal(p); return p; }
    static function area(m:MovieClip, x:Number, y:Number, w:Number, h:Number):Object { var a:Object = {x:x, y:y}; var b:Object = {x:x + w, y:y + h}; m.localToGlobal(a); m.localToGlobal(b); return {xMin:Math.min(a.x, b.x), yMin:Math.min(a.y, b.y), xMax:Math.max(a.x, b.x), yMax:Math.max(a.y, b.y)}; }

    // ---- looking ----
    function look():Void { // once for each window, and again now and then, as some build parts of theirs anew
        screen = host.shown; at = host.tick; found = []; if (screen > 0 && screen != 18) walk(host.screens[screen].mc, 0, undefined);
    }
    function walk(m:MovieClip, deep:Number, modal:MovieClip):Void {
        for (var n:String in m) {
            var c:Object = m[n]; if (typeof(c) != "movieclip" || c._parent != m) continue; var in_:MovieClip = modal; if (c.modal != undefined && typeof(c.modal) != "movieclip") { in_ = MovieClip(c); found.push({k:"modal", mc:c}); }
            if (c.hint instanceof SwlPadHint) { if (HINTS[n]) found.push({k:"hint", mc:c, o:c.hint, modal:in_}); continue; }
            if (c.list instanceof SwlPadList) { found.push({k:"list", mc:c, o:c.list, modal:in_}); continue; } if (c.cells instanceof SwlPadCells) { found.push({k:"cells", mc:c, o:c.cells, modal:in_}); continue; }
            if (c.tabs instanceof Array) { found.push({k:"tabs", mc:c, modal:in_}); continue; } if (typeof(c.btn) == "string") { found.push({k:"key", mc:c, modal:in_}); continue; }
            if (deep < 6 && !SKIP[n]) walk(MovieClip(c), deep + 1, in_);
        }
    }
    function modal():MovieClip { for (var i:Number = 0; i < found.length; i++) if (found[i].k == "modal" && seen(found[i].mc)) return found[i].mc; return undefined; } // the small window that has the buttons now
    function find(px:Number, py:Number, again:Boolean):Object {
        var n:Number = host.shown; if (!(n > 0) || n == 18) return undefined; var s:Object = host.screens[n]; if (s.mc != undefined && !s.mc._visible) return undefined; if (typeof(s.spot) == "function") { var own:Object = s.spot(px, py); if (own.key != undefined) { own.whole = true; return own; } } // whole: all notches of the wheel at once, ours take them one by one. The map (18) is asked by SwlPadMouse, as it is also there beside the game
        if (again || n != screen || host.tick - at > 45 || host.tick < at) look(); var top:MovieClip = modal(); var z:Object = press(px, py, top); if (z != undefined) return z;
        if (top != undefined) { z = SwlPadSpots.small(host, s, top, px, py); if (z == undefined) z = rows(px, py, top, s, n); if (z != undefined) return done(z, n, s); if (hit(top, px, py)) return {key:""}; }
        else { z = SwlPadSpots.on_(n, host, s, px, py); if (z == undefined) z = rows(px, py, undefined, s, n); if (z != undefined) return done(z, n, s); }
        if (!ground(n, s, px, py)) return undefined; var g:Object = {key:""}; if (s.roll != undefined) g.wheel = function(d:Number) { s.roll(d > 0 ? -2 : 2); }; return g; // roll(lines): a screen with a long text
    }
    static function ground(n:Number, s:Object, x:Number, y:Number):Boolean { return n == 13 || (n != 5 && n != 10 && n != 15 && n != 17 && n != 75 && SwlPadMouse.on_(s.mc, x, y)); } // while the HUD is moved, nothing of it is to be used; the others are signs beside something else
    function press(x:Number, y:Number, top:MovieClip):Object { // a drawn button: one press of it, wherever it stands
        for (var i:Number = 0; i < found.length; i++) { var e:Object = found[i]; if (e.k != "hint" && e.k != "key") continue; if (e.mc.btn == undefined && e.k == "key" || !hit(e.mc, x, y) || !seen(e.mc)) continue; if ((screen == 1 || screen == 34 || screen == 35) && e.mc._name == "k" || top != undefined && e.modal != top && hit(top, x, y)) continue; /* the names of buttons that can be set up, and what lies behind a small window */ var z:Object = e.k == "hint" ? word(e.o, x, y) : key(e.mc.btn, e.mc, rect(e.mc), x, y, true); if (z != undefined) return z; }
        return undefined;
    }
    function word(h:SwlPadHint, x:Number, y:Number):Object { // the picture of a button reaches as far as the words behind it
        var at_:MovieClip; var all:Object; var high:Number = h.size * 1.6;
        for (var i:Number = 0; i <= h.count; i++) {
            var m:MovieClip = h.mc["p" + i]; if (m == undefined || m.btn != undefined || m.lead) { if (at_ != undefined && within(all, x, y)) return key(at_.btn, at_, all, x, y, false); at_ = undefined; if (m.btn != undefined) { at_ = m; all = area(h.mc, m._x, m._y, m.wide, high); } continue; } if (at_ == undefined) continue;
            var b:Object = area(h.mc, m._x - h.size * .4, m._y, m.wide + h.size * .4, high); all.xMin = Math.min(all.xMin, b.xMin); all.xMax = Math.max(all.xMax, b.xMax); all.yMax = Math.max(all.yMax, b.yMax);
        }
        return undefined;
    }
    function key(name:String, m:MovieClip, all:Object, x:Number, y:Number, alone:Boolean):Object { // a cross stands for several buttons: the half or arm that is meant
        var b:Object = rect(m); var dx:Number = x - (b.xMin + b.xMax) / 2; var dy:Number = y - (b.yMin + b.yMax) / 2; var on_:Boolean = within(b, x, y);
        if (name == "Left / Right") name = on_ && dx < 0 ? "D-pad left" : "D-pad right"; else if (name == "Up / Down") name = on_ && dy < 0 ? "D-pad up" : "D-pad down"; else if (name == "D-pad") { if (!on_) return undefined; name = Math.abs(dx) > Math.abs(dy) ? (dx < 0 ? "D-pad left" : "D-pad right") : dy < 0 ? "D-pad up" : "D-pad down"; all = b; }
        var self:SwlPadSpot = this; var code:Number = CODES[name]; if (code == undefined) return undefined; return {key:"b" + name + Math.round(all.xMin) + "," + Math.round(all.yMin), name_:name, rect:all, left:function() { self.button(code); }};
    }
    function button(b:Number):Void { // as if it came from the controller. Circle and Options are the DLL's there
        if (b != 13 && b != 4) { host.press(b); return; } host.tip.gone(); if (b == 13 && host.deep()) { SwlPadBar.presses_++; SwlPadSound.before(); host.screens[host.shown].back(); SwlPadSound.after(13); } else { host.showScreen(0); SwlPadCfg.tap("NONE"); }
    }
    function rows(x:Number, y:Number, top:MovieClip, s:Object, n:Number):Object {
        for (var i:Number = 0; i < found.length; i++) { var e:Object = found[i]; if (e.modal != top || e.k == "hint" || e.k == "key" || e.k == "modal" || !seen(e.mc)) continue; var z:Object = e.k == "tabs" ? tab(e, x, y) : e.k == "list" ? row(e.o, x, y, s, n) : cell(e.o, x, y, s, n); if (z != undefined) return z; }
        return undefined;
    }
    // Tabs, by the buttons at their ends: so a page that the window skips or refuses is skipped or refused here too
    static function lit(T:Array):Number { for (var i:Number = 0; i < T.length; i++) if (T[i].hot._visible && T[i]._visible) return i; return -1; }
    function tab(e:Object, x:Number, y:Number):Object {
        var T:Array = e.mc.tabs; for (var i:Number = 0; i < T.length; i++) if (T[i]._visible && hit(T[i].hot, x, y)) { var to:Number = i; var self:SwlPadSpot = this; var o:Object = {key:"t" + i, box:T[i].hot, tab:i}; if (lit(T) != i) o.left = function() { self.turn(e, to); }; return o; }
        return undefined;
    }
    function turn(e:Object, to:Number):Void {
        var name:String = e.mc._name; var n:Number = host.shown; for (var k:Number = 0; k < 12; k++) {
            if (e.mc._parent == undefined) { look(); for (var i:Number = 0; i < found.length; i++) if (found[i].k == "tabs" && found[i].mc._name == name) e = found[i]; if (e.mc._parent == undefined) return; } // drawn anew by the last press
            var c:Number = lit(e.mc.tabs); if (c == to || c < 0) return; host.press(CODES[to > c ? e.mc.to : e.mc.from]); if (host.shown != n || (e.mc._parent != undefined && lit(e.mc.tabs) == c)) return;
        }
    }
    function row(o:SwlPadList, x:Number, y:Number, s:Object, n:Number):Object {
        var self:SwlPadSpot = this; var w:Function = function(d:Number) { o.roll(d > 0 ? -2 : 2); }; for (var r:Number = 0; r < o.rows; r++) {
            var l:Object = o.lines[r]; if (!l.mc._visible || !hit(l.hot, x, y)) continue; var i:Number = o.top + r; if (o.items[i] == undefined) break; if (o.items[i].head != undefined || SwlPadSpots.dead(n, s, o)) return {key:"", wheel:w};
            var z:Object = SwlPadSpots.part(n, s, o, i, l, x, y); if (z == undefined) z = {}; z.key = "r" + o.mc._name + i + "/" + r + (z.half == undefined ? "" : z.half); if (z.rect == undefined) z.box = l.hot; z.chosen = z.chosen !== false && l.hot._visible && o.sel == i; z.wheel = w; z.own = true; z.pick = function() { self.choose(n, s, o, i); }; return z;
        }
        return hit(o.bar, x, y) && o.bar._visible ? {key:"", wheel:w} : undefined;
    }
    function choose(n:Number, s:Object, o:SwlPadList, i:Number):Void { // onto the row beside it, and from there with the D-pad, so that the window does all that belongs to it
        SwlPadSpots.focus(n, s, o, i); var was:Number = o.sel; if (was == i && o.lines[i - o.top].hot._visible) return; if (SwlPadSpots.sel(n, s, o, i)) return; var c:Number = o.items.length; if (c < 2) { SwlPadSpots.redraw(n, s); return; } var by:Number = i > 0 ? i - 1 : i + 1; var b:Number = i > 0 ? SwlPadMenu.DOWN : SwlPadMenu.UP;
        for (var k:Number = 0; k < 2; k++) { o.sel = by; host.press(b); if (host.shown != n || o.sel != by) return; } o.sel = was; o.draw(); // it did not want to
    }
    function cell(o:SwlPadCells, x:Number, y:Number, s:Object, n:Number):Object {
        var self:SwlPadSpot = this; var w:Function = function(d:Number) { if (o.roll(d > 0 ? -1 : 1)) SwlPadSpots.redraw(n, s); }; for (var c:Number = 0; c < o.slots.length; c++) {
            var l:SwlPadSlot = o.slots[c]; var i:Number = o.top * o.cols + c; if (i >= o.most) break; if (!l.mc._visible || !hit(l.ground, x, y)) continue; if (SwlPadSpots.dead(n, s, o)) return {key:"", wheel:w};
            return {key:"c" + o.mc._name + i + "/" + c, box:l.ground, chosen:l.pick._visible, wheel:w, own:true, pick:function() { self.place(n, s, o, i); }};
        }
        return hit(o.mc, x, y) ? {key:"", wheel:w} : undefined;
    }
    function place(n:Number, s:Object, o:SwlPadCells, i:Number):Void {
        SwlPadSpots.focus(n, s, o, i); var was:Number = o.sel; if (was == i) { SwlPadSpots.redraw(n, s); if (o.slots[i - o.top * o.cols].pick._visible || o.most < 2) return; }
        var by:Number; var b:Number; if (i % o.cols) { by = i - 1; b = SwlPadMenu.RIGHT; } else if (i + 1 < o.most) { by = i + 1; b = SwlPadMenu.LEFT; } else { by = i - o.cols; b = SwlPadMenu.DOWN; } if (by < 0) return;
        for (var k:Number = 0; k < 2; k++) { o.sel = by; host.press(b); if (host.shown != n || o.sel != by) return; } o.sel = was; SwlPadSpots.redraw(n, s);
    }
    // What a place still lacks: a click chooses it, or is Cross if it is chosen. The right button brings up what else can be done with it, where the window has that
    function done(z:Object, n:Number, s:Object):Object {
        if (z.pick == undefined) return z; var self:SwlPadSpot = this; var first:Function = function() { if (z.chosen) return; if (z.own) { z.pick(); return; } SwlPadBar.presses_++; self.host.tip.gone(); SwlPadSound.before(); z.pick(); SwlPadSound.after(SwlPadMenu.DOWN); };
        if (z.left == undefined) z.left = function() { if (z.chosen) self.host.press(SwlPadMenu.CROSS); else first(); }; else if (z.first) { var then:Function = z.left; z.left = function() { first(); then(); }; }
        if (z.right == undefined && MORE["s" + n] && SwlPadSpots.more(n, s) && modal() == undefined) z.right = function() { first(); if (self.host.shown != n) return; if (n == 2 && Key.isDown(Key.CONTROL)) s.inChat(s.grid.item()); else self.host.press(SwlPadMenu.SQUARE); }; return z; // Ctrl: as in the game's own bags
    }
    // ---- a click. The other half of a double click must not reach what the first one opened ----
    function click(z:Object, right:Boolean, taken:Function):Void { // taken: called if it counts
        if (getTimer() - came < 350) return; taken(); var n:Number = host.shown; var m:MovieClip = modal(); if (right) z.right(); else z.left(); if (host.shown == n) { host.tellDeep(); look(); if (modal() != m) came = getTimer(); }
    }
}
