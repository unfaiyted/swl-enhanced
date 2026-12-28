// What each screen has for the mouse besides the lists, grids, tabs and buttons that SwlPadSpot finds by itself. Screens 1 to 14 here, the others in SwlPadSpots2.
// A place: {key, box or rect, chosen: it is the chosen one, pick: choose it, left, first: choose it before left, right, wheel, drag}. Without left a click chooses, and is Cross on what is chosen already.
class SwlPadSpots {
    static function on_(n:Number, h:SwlPadBar, s:Object, x:Number, y:Number):Object { // nothing else is open in the window
        var F:Function = n < 15 ? SwlPadSpots["s" + n] : SwlPadSpots2["s" + n]; return F == undefined ? undefined : F(h, s, x, y);
    }
    static function dead(n:Number, s:Object, o:Object):Boolean { return n == 7 && o == s.sets.parts || n == 24 && o == s.grid && s.form != undefined; } // only to be read, or not now
    static function redraw(n:Number, s:Object):Void { if (n == 27 && s.now != undefined) s.now.draw(); else if (n == 26) s.view.redraw(); else s.redraw(); }
    static function focus(n:Number, s:Object, o:Object, i:Number):Void { // the part of a window with this list or grid gets the cursor
        if (n == 16) { var p:Number = o == s.panes[0] ? 0 : 1; if (s.side != p && (o == s.panes[0] || o == s.panes[1])) s.step(p); } else if (n == 24 && (o == s.filters || o == s.found)) s.inList = o == s.found; else if (n == 27) { if (s.now != undefined) s.now.side = 1; else s.foot = false; }
    }
    static function sel(n:Number, s:Object, o:Object, i:Number):Boolean { // lists that only show where the cursor is. true: done
        if (n == 7 && s.page == 0) s.ask.no(); if (n != 6) return false; s.sure.no(); s.why = false; s.sel = o == s.areas ? s.groups[i].from : s.groups[s.list[s.sel].at].from + i; SwlPadSound.before(); s.redraw(); SwlPadSound.after(SwlPadMenu.DOWN); return true;
    }
    static function more(n:Number, s:Object):Boolean { return n == 2 ? !s.placing : n == 4 ? s.tab != SwlPadQuests.REPORTS && !s.asking : n == 7 ? s.page == 0 && !s.mode && s.sel < 10 || s.page == 2 : true; } // is Square a menu now?
    static function part(n:Number, s:Object, o:Object, i:Number, l:Object, x:Number, y:Number):Object { // values in a row that are changed in place
        if (n == 6 && o == s.areas) return {chosen:false}; var h:SwlPadBar = SwlPadBar.inst; var way:Number = -1; var v:TextField = l.val; var a:Object = v == undefined ? undefined : SwlPadSpot.area(l.mc, v._x, 0, v._width, o.rh - 2); var in_:Boolean = SwlPadSpot.within(a, x, y); var left:Boolean = a.xMin + a.xMax > 2 * x;
        if (n == 11 && in_ && SwlPadMap.ROWS[i][1] != undefined) way = SwlPadMap.ROWS[i][2] == undefined ? SwlPadMenu.CROSS : left ? SwlPadMenu.LEFT : SwlPadMenu.RIGHT;
        if (n == 24 && o == s.filters && i != 3) return {first:true, left:function() { h.press(SwlPadMenu.RIGHT); }, right:function() { h.mouse.spots.choose(n, s, s.filters, i); h.press(SwlPadMenu.LEFT); }}; /* the next value, and with the right button the one before */ if (way < 0) return undefined;
        return {half:way, first:true, left:function() { h.press(way); }};
    }
    // ---- for all of them ----
    static function many(k:String, a:Array, from:Number, most:Number, now:Number, x:Number, y:Number, bring:Function):Object { // clips, or things with a clip mc: number from + c each
        for (var c:Number = 0; c < a.length && from + c < most; c++) { var m:MovieClip = a[c].mc == undefined ? a[c] : a[c].mc; if (!SwlPadSpot.seen(m)) continue; var b:MovieClip = m.hot == undefined ? m : m.hot; if (m.ground != undefined) b = m.ground; if (!SwlPadSpot.hit(b, x, y)) continue; var i:Number = from + c; return {key:k + i + "/" + c, box:b, chosen:i == now, pick:function() { bring(i); }}; }
        return undefined;
    }
    static function steps(h:SwlPadBar, up:Number, down:Number):Function { return function(d:Number) { h.press(d > 0 ? up : down); }; } // the wheel where the cursor itself moves the rows
    static function text(s:Object, t:TextField, x:Number, y:Number, after:Function):Object { // the wheel scrolls a text: by the screen's own roll(lines) if it has one
        if (!t._visible || !SwlPadSpot.seen(t._parent) || !SwlPadSpot.within(SwlPadSpot.area(t._parent, t._x, t._y, t._width, t._height), x, y)) return undefined; return {key:"", wheel:function(d:Number) { if (typeof(s.roll) == "function") { s.roll(d > 0 ? -2 : 2); return; } t.scroll -= d > 0 ? 2 : -2; after(); }};
    }
    static function hotbar(h:SwlPadBar, s:Object, x:Number, y:Number, now:Boolean, before:Function):Object { // while something is put onto it, or it is arranged
        for (var i:Number = 0; i < 16; i++) if (SwlPadSpot.hit(h.slots[i].back, x, y)) { var k:Number = i; return {key:"h" + i, box:h.slots[i].back, chosen:now && h.cursor == i, pick:function() { before(); h.cursor = k; s.redraw(); }}; }
        for (var p:Number = 0; p < 4; p++) if (h.pages.mc._visible && SwlPadSpot.hit(h.pages.marks[p].mc, x, y)) { var to:Number = p; return {key:"p" + p, box:h.pages.marks[p].mc, left:function() { h.turn(to); s.redraw(); }}; }
        return undefined;
    }
    static function small(h:SwlPadBar, s:Object, m:MovieClip, x:Number, y:Number):Object { // a small window over the screen
        var o:Object = m.modal; if (o instanceof SwlPadSplit) { if (!SwlPadSpot.within(SwlPadSpot.area(m, 8, 88, SwlPadSplit.W - 16, 24), x, y)) return undefined; var at:Function = function(px:Number, py:Number) { o.set(Math.round((SwlPadSpot.local(m, px, py).x - 14) / (SwlPadSplit.W - 28) * o.size)); o.draw(); }; return {key:"split", rect:SwlPadSpot.area(m, 8, 90, SwlPadSplit.W - 16, 22), left:function() { at(x, y); }, drag:at}; }
        if (o instanceof SwlPadBuy) { var z:Object = many("buy", o.rows, o.top, o.ids.length, o.sel, x, y, function(i:Number) { o.no(); o.said = ""; o.sel = i; o.draw(); }); if (z != undefined) z.wheel = steps(h, SwlPadMenu.UP, SwlPadMenu.DOWN); return z; }
        return undefined;
    }

    // ---- the screens ----
    static function s1(h:SwlPadBar, s:Object, x:Number, y:Number):Object { // the settings
        var M:Object = SwlPadMenu; if (s.page == M.HOT && s.picking == "") { var back:Function = function() { s.said = ""; s.undo = undefined; if (!s.arranging) { s.arranging = true; h.edit(true); } }; var z:Object = hotbar(h, s, x, y, s.arranging, back); if (z != undefined && h.bar._visible) return z; if (SwlPadSpot.hit(s.card.hot, x, y)) return {key:"card", box:s.card.hot, chosen:s.arranging, pick:function() { back(); s.redraw(); }}; }
        var L:Array = s.list(); var from:Number = s.card._visible ? M.CARD : 0; var w:Function = s.slots() ? undefined : steps(h, M.UP, M.DOWN); if (SwlPadSpot.hit(s.bar, x, y) && s.bar._visible) return {key:"", wheel:w};
        for (var r:Number = from; r < M.ROWS; r++) {
            var l:Object = s.lines[r]; if (!l.mc._visible || !SwlPadSpot.hit(l.hot, x, y)) continue; var i:Number = s.top + r - from; var e:Object = L[i]; if (e.head != undefined) return {key:"", wheel:w};
            var o:Object = {key:"m" + i + "/" + r, box:l.hot, chosen:!s.slots() && s.row == i, wheel:w, pick:function() { s.undo = undefined; s.said = ""; if (s.slots()) { s.arranging = false; h.edit(false); } s.row = i; s.redraw(); }}; if (s.picking != "") return o;
            var k:String = s.kind(e); var p:Number = SwlPadSpot.local(l.mc, x, y).x; var R:Number = M.RIGHT_; if (k == "b" || k == "h") { if (p > R - 50) { o.first = true; o.left = function() { h.press(12); }; } }
            else if (k == "e" && p > R - 226) { var b:Number = p < R - 108 ? M.LEFT : M.RIGHT; o.key += b; o.rect = SwlPadSpot.area(l.mc, b == M.LEFT ? R - 226 : R - 108, 0, b == M.LEFT ? 118 : 118, M.RH - 2); o.first = true; o.left = function() { h.press(b); }; }
            else if (k == "n" && p > R - 226 && p < R - 60) { // the knob goes where the mouse is. How wide it is drawn is kept from the start, as "Size of our windows" changes just that
                var a:Object = SwlPadSpot.area(l.mc, R - 216, 0, 146, M.RH - 2); o.rect = SwlPadSpot.area(l.mc, R - 226, 0, 166, M.RH - 2); o.key += "s"; o.first = true; var q:Array = e.r; o.drag = function(px:Number, py:Number) { var v:Number = q[4] + Math.max(0, Math.min(1, (px - a.xMin) / (a.xMax - a.xMin))) * (q[5] - q[4]); v = Math.round((q[4] + Math.round((v - q[4]) / q[6]) * q[6]) * 100) / 100; v = Math.min(q[5], v); if (v == s.get_(e)) return; s.set(e, String(v)); h.applyConfig(); s.redraw(); }; o.left = function() { o.drag(x, y); }; }
            return o;
        }
        return undefined;
    }
    static function s2(h:SwlPadBar, s:Object, x:Number, y:Number):Object { return s.placing ? hotbar(h, s, x, y, true) : undefined; } // the bags
    static function s3(h:SwlPadBar, s:Object, x:Number, y:Number):Object { // the main menu
        var z:Object = many("t", s.tiles, s.top * SwlPadHub.COLS, SwlPadHub.ITEMS[s.page].length, s.sel, x, y, function(i:Number) { s.sure.no(); s.sel = i; s.redraw(); }); if (z != undefined && s.bar._visible) z.wheel = steps(h, SwlPadMenu.UP, SwlPadMenu.DOWN); return z;
    }
    static function s4(h:SwlPadBar, s:Object, x:Number, y:Number):Object { // the quests
        for (var c:Number = 0; c < s.cells.length && c < s.prizes.length; c++) if (SwlPadSpot.seen(s.cells[c].mc) && SwlPadSpot.hit(s.cells[c].ground, x, y)) { var i:Number = c; return {key:"p" + c, box:s.cells[c].ground, left:function() { s.look = i; s.still = 0; s.redraw(); }}; }
        return text(s, s.body, x, y, function() { s.moveBar(); });
    }
    static function s7(h:SwlPadBar, s:Object, x:Number, y:Number):Object { // the character
        if (s.page) return undefined; var F:Object = s.figure; var pick:Function = function(i:Number) { if (i < 10 && s.slots[i] == undefined) return; s.ask.no(); s.ask.touch(); s.say(""); s.mode = 0; s.sel = i; s.redraw(); }; var now:Number = s.mode ? -1 : s.sel;
        var z:Object = many("g", F.cells, 0, s.slots.length, now, x, y, pick); if (z == undefined) z = many("l", F.links, 10, 10 + F.links.length, now, x, y, pick); if (z == undefined) z = many("n", [F.title], SwlPadGearFigure.TITLE, 99, now, x, y, pick); return z;
    }
    static function s8(h:SwlPadBar, s:Object, x:Number, y:Number):Object { // abilities, passives and the anima
        var v:Object = s.view; var clean:Function = function() { s.forget(); s.placing = s.calm = false; s.said = ""; s.hideTip(); s.still = 0; }; if (s.page == 2) return anima(h, s.anima, x, y);
        for (var w:Number = 0; w < v.arms.length; w++) if (SwlPadSpot.seen(v.arms[w].mc) && SwlPadSpot.hit(v.arms[w].mc.cold, x, y)) { var to:Number = w; return {key:"w" + w, box:v.arms[w].mc.cold, wheel:steps(h, 16, 17), left:function() { if (to == s.weapon) return; clean(); s.turn(0, to - s.weapon); }}; }
        if (s.placing) { var z:Object = many("s", list(v.cells, "slot"), 0, s.slots(), s.slot, x, y, function(i:Number) { s.slot = i; s.redraw(); }); if (z != undefined) return z; }
        if (SwlPadSpot.seen(v.panel.act) && SwlPadSpot.hit(v.panel.act, x, y)) return {key:"act", box:v.panel.act, left:function() { h.press(12); }};
        var N:Array = []; var t:Object = s.tree(); for (var i:Number = 0; i < t.nodes.length; i++) N.push(t.nodes[i].spot.node); return many("n", N, 0, N.length, s.placing ? -1 : s.sel(), x, y, function(i:Number) { clean(); s.spots[s.page + "/" + s.weapon] = i; s.redraw(); });
    }
    static function list(a:Array, k:String):Array { var o:Array = []; for (var i:Number = 0; i < a.length; i++) o.push(a[i][k]); return o; }
    static function anima(h:SwlPadBar, a:Object, x:Number, y:Number):Object { // the marker goes to where the mouse is
        var v:Object = a.view; var S:Number = SwlPadAnimaView.SIDE; var X:Number = SwlPadAnimaView.CX - S / 2; var Y:Number = SwlPadAnimaView.TOP; if (SwlPadSpot.seen(v.go) && SwlPadSpot.hit(v.go, x, y)) return {key:"go", box:v.go, left:function() { h.press(12); }}; var H:Number = SwlPadAnimaMath.high(S); var p:Object = SwlPadSpot.local(v.mc, x, y);
        if (p.y < Y - 12 || p.y > Y + H + 12 || Math.abs(p.x - SwlPadAnimaView.CX) > (p.y - Y) / H * S / 2 + 14) return undefined; if (a.stuck() != "") return {key:"", rect:SwlPadSpot.area(v.mc, X, Y, S, H), left:function() { SwlPadSound.before(); a.refuse(a.stuck()); SwlPadSound.after(12); a.redraw(); }};
        var go:Function = function(px:Number, py:Number) { if (a.stuck() != "" || a.view.pick.open) return; var q:Object = SwlPadSpot.local(v.mc, px, py); a.forget(); a.said = ""; a.at = SwlPadAnimaMath.inside((q.x - X) / S, (q.y - Y) / S, 1); var n:Array = SwlPadAnimaMath.whole(SwlPadAnimaMath.shares(a.at.x, a.at.y, 1)); if (!SwlPadAnimaMath.same(n, a.now)) { a.now = n; a.part = SwlPadAnimaMath.ratio(n, a.part); a.look(); } a.redraw(); };
        return {key:"", rect:SwlPadSpot.area(v.mc, X, Y, S, H), left:function() { go(x, y); }, drag:go};
    }
    static function s10(h:SwlPadBar, s:Object, x:Number, y:Number):Object { // talks and questions, on the game's own windows
        var a:Object = s.ask; if (a.now != undefined) {
            var b:MovieClip = a.now.d.m_Window.m_Button; if (!SwlPadSpot.hit(b, x, y)) return undefined; var c:Object = SwlPadSpot.rect(b); var w:Number = (c.xMax - c.xMin) / a.count; var i:Number = Math.min(a.count - 1, Math.floor((x - c.xMin) / w)); return {key:"a" + i, rect:{xMin:c.xMin + i * w, xMax:c.xMin + i * w + w, yMin:c.yMin, yMax:c.yMax}, chosen:a.sel == i, pick:function() { a.sel = i; a.redraw(); }};
        }
        if (s.npc == undefined) return undefined; var g:Object = SwlPadTalk.gameWin(s.npc); var R:Array = s.rows(g); for (var r:Number = 0; r < R.length; r++) { var o:Object = R[r]; var m:MovieClip = SwlPadSpot.hit(o.box, x, y) ? o.box : o.clip; if (!SwlPadSpot.hit(m, x, y) || !SwlPadSpot.seen(m)) continue; return {key:"r" + o.k, box:m, chosen:s.cur == o.k, wheel:steps(h, SwlPadMenu.UP, SwlPadMenu.DOWN), pick:function() { s.pick(g, o); }}; }
        return undefined;
    }
    static function s13(h:SwlPadBar, s:Object, x:Number, y:Number):Object { // moving the HUD: the smallest part under the mouse, to be dragged
        if (SwlPadSpot.hit(s.box, x, y)) return undefined; var best:Number = -1; var least:Number = 1e12; for (var i:Number = 0; i < s.parts.length; i++) { var a:Object = s.area(s.parts[i]); if (!SwlPadSpot.within(a, x, y)) continue; var z:Number = (a.xMax - a.xMin) * (a.yMax - a.yMin); if (z < least) { least = z; best = i; } } if (best < 0) return undefined;
        var p:Array = s.parts[best]; var r:Object = s.area(p); var lx:Number = x; var ly:Number = y; var far:Boolean = false; var ox:Number = r.xMin - x; var oy:Number = r.yMin - y; var note:Boolean = s.note(p);
        return {key:"p" + best, rect:r, left:function() { if (s.sel == best) return; SwlPadSound.before(); s.sel = best; s.redraw(); SwlPadSound.after(SwlPadMenu.DOWN); }, wheel:function(d:Number) { if (s.sel != best) return; s.size(p, d > 0 ? 5 : -5); s.redraw(); }, drag:function(px:Number, py:Number) {
            if (!far && Math.abs(px - x) + Math.abs(py - y) < 4) return; far = true; var b:Object = s.area(p); var dx:Number = Math.round(note ? px - lx : px + ox - b.xMin); var dy:Number = Math.round(note ? py - ly : py + oy - b.yMin); if (!dx && !dy) return; lx += dx; ly += dy; s.move(p, dx, dy); s.redraw();
        }};
    }
    static function up(a:Array):Array { var o:Array = []; for (var i:Number = 0; i < a.length; i++) o.push(a[i].hot._parent); return o; }
    static function s14(h:SwlPadBar, s:Object, x:Number, y:Number):Object { // the keyboard: a click on a key types it
        var o:Object = many("k", up(s.keys), 0, s.keys.length, -1, x, y, function(i:Number) { s.row = Math.floor(i / 10); s.col = i % 10; }); if (o == undefined) o = many("l", up(s.low), 0, s.low.length, -1, x, y, function(i:Number) { s.row = 4; s.col = i * 2; }); if (o == undefined) return undefined;
        var bring:Function = o.pick; o.pick = undefined; o.left = function() { bring(); h.press(12); }; return o;
    }
}
