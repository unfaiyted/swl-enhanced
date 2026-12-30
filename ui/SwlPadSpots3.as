// What the settings and the Hotbar window have for the mouse; see SwlPadSpots.
class SwlPadSpots3 {
    static function s1(h:SwlPadBar, s:Object, x:Number, y:Number):Object { if (s.picking != undefined) return picker(h, s, x, y); var z:Object = groups(h, s.side, x, y, function(g:Number) { s.turn(g); }); return z != undefined ? z : rows(h, s, s.rows, x, y); }
    static function s35(h:SwlPadBar, s:Object, x:Number, y:Number):Object { return s1(h, s, x, y); }
    static function s34(h:SwlPadBar, s:Object, x:Number, y:Number):Object { // the hotbar
        if (s.picking) return picker(h, s, x, y); if (s.page) return rows(h, s, s.look, x, y); var c:SwlPadCross = s.cross;
        for (var i:Number = 0; i < 16; i++) if (SwlPadSpot.hit(c.slots[i].back, x, y)) { var k:Number = i; return {key:"h" + i, box:c.slots[i].back, chosen:s.at == i, pick:function() { s.said = ""; s.undo = undefined; s.at = k; s.redraw(); }, wheel:SwlPadSpots.steps(h, SwlPadMenu.L2, SwlPadMenu.R2)}; }
        for (var p:Number = 0; p < 4; p++) if (SwlPadSpot.hit(c.marks[p].mc, x, y)) { var to:Number = p; return {key:"p" + p, box:c.marks[p].hot, left:function() { s.said = ""; s.undo = undefined; s.shown = to; s.redraw(); }}; }
        return undefined;
    }
    static function groups(h:SwlPadBar, o:SwlPadSide, x:Number, y:Number, turn:Function):Object { // the column at the left
        if (!SwlPadSpot.seen(o.mc)) return undefined; for (var g:Number = 0; g < o.groups.length; g++) if (SwlPadSpot.hit(o.cells[g].hot, x, y)) { var to:Number = g; return {key:"g" + g, box:o.cells[g].hot, left:function() { if (to != o.now) turn(to); }, wheel:SwlPadSpots.steps(h, SwlPadMenu.L1, SwlPadMenu.R1)}; } return undefined;
    }
    static function picker(h:SwlPadBar, s:Object, x:Number, y:Number):Object { // the list itself is found by SwlPadSpot
        var o:SwlPadPicker = s.picker; var z:Object = groups(h, o.side, x, y, function(g:Number) { o.enter2(g); s.redraw(); }); if (z != undefined || !o.grid._visible) return z;
        z = SwlPadSpots.many("c", o.cells, o.top * SwlPadPicker.COLS, o.items().length, o.sel, x, y, function(i:Number) { o.sel = i; s.redraw(); }); if (z != undefined) z.wheel = SwlPadSpots.steps(h, SwlPadMenu.UP, SwlPadMenu.DOWN); return z;
    }
    static function rows(h:SwlPadBar, s:Object, o:SwlPadRows, x:Number, y:Number):Object { // settings: a switch, the arrows of a choice and a slider are changed in place
        var M:Object = SwlPadMenu; var w:Function = SwlPadSpots.steps(h, M.UP, M.DOWN); if (SwlPadSpot.hit(o.bar, x, y) && o.bar._visible) return {key:"", wheel:w};
        for (var r:Number = 0; r < o.rows; r++) {
            var l:Object = o.lines[r]; if (!l.mc._visible || !SwlPadSpot.hit(l.hot, x, y)) continue; var i:Number = o.top + r; var e:Object = o.L[i]; if (e.head != undefined) return {key:"", wheel:w};
            var z:Object = {key:"m" + i + "/" + r, box:l.hot, chosen:o.row == i, wheel:w, pick:function() { o.calm(); o.row = i; s.redraw(); }};
            var k:String = SwlPadRows.kind(e); var p:Number = SwlPadSpot.local(l.mc, x, y).x; var R:Number = o.R; if (k == "b" || k == "h") { if (p > R - 50) { z.first = true; z.left = function() { h.press(12); }; } }
            else if (k == "e" && p > R - o.slide - 80) { var b:Number = p < R - 35 - o.slide / 2 ? M.LEFT : M.RIGHT; z.key += b; z.rect = SwlPadSpot.area(l.mc, b == M.LEFT ? R - o.slide - 80 : R - 35 - o.slide / 2, 0, o.slide / 2 + 45, SwlPadRows.RH - 2); z.first = true; z.left = function() { h.press(b); }; }
            else if (k == "n" && p > R - o.slide - 80 && p < R - 60) { // the knob goes where the mouse is. How wide it is drawn is kept from the start, as "Size of all menus" changes just that
                var a:Object = SwlPadSpot.area(l.mc, R - o.slide - 70, 0, o.slide, SwlPadRows.RH - 2); z.rect = SwlPadSpot.area(l.mc, R - o.slide - 80, 0, o.slide + 20, SwlPadRows.RH - 2); z.key += "s"; z.first = true; var q:Array = e.r; z.drag = function(px:Number, py:Number) { var v:Number = q[4] + Math.max(0, Math.min(1, (px - a.xMin) / (a.xMax - a.xMin))) * (q[5] - q[4]); v = Math.round((q[4] + Math.round((v - q[4]) / q[6]) * q[6]) * 100) / 100; v = Math.min(q[5], v); if (v == o.get_(e)) return; o.set(e, String(v)); h.applyConfig(); s.redraw(); }; z.left = function() { z.drag(x, y); }; }
            return z;
        }
        return undefined;
    }
}
