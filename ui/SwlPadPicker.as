// Choosing what a slot or a button does: the groups at the left (L1 / R1), what is in one of them at the right. Used by the Hotbar window and by the buttons in the settings.
class SwlPadPicker {
    static var SIDE:Number = 196; static var ROWS:Number = 11; static var COLS:Number = 9; static var LINES:Number = 6; static var last:String = ""; // last: the group that was open last
    var mc:MovieClip; var host:SwlPadBar; var side:SwlPadSide; var list:SwlPadList; var grid:MovieClip; var cells:Array; var bar:MovieClip; var head:TextField; var label:TextField; var there:SwlPadHint; var groups:Array; var group:Number; var sel:Number; var top:Number; var now:String; var std:String;
    function SwlPadPicker(p:MovieClip, n:String, b:SwlPadBar, y:Number, w:Number) { // w: of the window
        mc = SwlPadArt.clip(p, n); mc._y = y; mc._visible = false; host = b; groups = []; group = sel = top = 0; var x:Number = 20 + SIDE + 14; var wide:Number = w - x - 26;
        side = new SwlPadSide(mc, "side", 20, 0, SIDE, SwlPadActions.MOST, "Kind"); head = SwlPadArt.heading(mc, "head", x, 1, wide, ""); list = new SwlPadList(mc, "list", b, x, 32, wide, ROWS, 29, 150, 14);
        grid = SwlPadArt.clip(mc, "grid"); grid._x = x; grid._y = 36; cells = []; for (var i:Number = 0; i < COLS * LINES; i++) cells.push(new SwlPadSlot(grid, "c" + i, 4 + (i % COLS) * 50, Math.floor(i / COLS) * 47)); bar = SwlPadArt.scroller(grid, "bar", wide + 4, 0, LINES * 47 - 5);
        label = SwlPadArt.text(grid, "n", 2, LINES * 47 + 1, wide - 160, 16, "left", false, SwlPadArt.COIN); there = new SwlPadHint(grid, "there", wide - 160, LINES * 47 + 3, 154, 14, "right", false, SwlPadArt.SOFT);
    }
    function open_(key:String, def:String):Void { // key: what is there now; def: what is there by default
        now = key; std = def; groups = SwlPadActions.groups(host); group = 0; sel = top = 0; var g:Number; for (g = 0; g < groups.length; g++) if (groups[g].name == last) group = g;
        for (g = 0; g < groups.length; g++) for (var i:Number = 0; i < groups[g].items.length; i++) { var e:Object = groups[g].items[i]; e.mark = e.act == key; if (e.mark) { group = g; sel = i; } } enter(sel); mc._visible = true;
    }
    function close():Void { mc._visible = false; }
    function enter(i:Number):Void { var G:Object = groups[group]; last = G.name; sel = i; top = 0; list.items = []; list.sel = i; list.top = Math.max(0, i - 5); if (!G.grid) list.set(G.items); }
    function items():Array { return groups[group].items; }
    function current():Object { return items()[groups[group].grid ? sel : list.sel]; }
    function press(b:Number):String { // the action that was chosen, or undefined
        var M:Object = SwlPadMenu; var G:Object = groups[group]; if (b == M.L1 || b == M.R1) { enter2(side.step(b, groups.length, group)); return undefined; }
        if (b == M.CROSS) return current().act; if (b == M.SQUARE) return "NONE"; if (b == M.TRIANGLE) return std; var n:Number = G.items.length;
        if (!G.grid) { if (b == M.L2 || b == M.R2) { if (n > ROWS) { list.sel = Math.max(0, Math.min(n - 1, list.sel + (b == M.L2 ? 1 - ROWS : ROWS - 1))); list.draw(); } } else list.move(b); return undefined; }
        if (b == M.LEFT) sel = Math.max(0, sel - 1); else if (b == M.RIGHT) sel = Math.min(n - 1, sel + 1); else if (b == M.UP) { if (sel >= COLS) sel -= COLS; } else if (b == M.DOWN) { if (sel + COLS < n) sel += COLS; else if (Math.floor(sel / COLS) < Math.floor((n - 1) / COLS)) sel = n - 1; } else if (b == M.L2) sel = Math.max(0, sel - COLS * LINES); else if (b == M.R2) sel = Math.min(n - 1, sel + COLS * LINES); return undefined;
    }
    function enter2(g:Number):Void { group = g; var i:Number = 0; var a:Array = items(); for (var k:Number = 0; k < a.length; k++) if (a[k].mark) i = k; enter(i); } // another group: at its first, or at what is there now
    function long_():Boolean { return items().length > (groups[group].grid ? COLS * LINES : ROWS); }
    function draw():Void {
        var G:Object = groups[group]; side.draw(groups, group); if (head.text != G.name) SwlPadArt.label(head, G.name); list.mc._visible = !G.grid; grid._visible = G.grid == true; if (!G.grid) { list.draw(); return; }
        var row:Number = Math.floor(sel / COLS); if (row < top) top = row; if (row >= top + LINES) top = row - LINES + 1; for (var c:Number = 0; c < cells.length; c++) { var s:SwlPadSlot = cells[c]; var i:Number = top * COLS + c; var e:Object = G.items[i]; s.mc._visible = e != undefined; if (e == undefined) continue; s.item(host, e.it); s.count.text = e.left > 1 ? String(e.left) : ""; s.pick._visible = i == sel; }
        SwlPadArt.slide(bar, top, LINES, Math.ceil(G.items.length / COLS)); SwlPadArt.short(label, current().name); there.text = where();
    }
    function where():String { var c:Object = current(); return c.mark ? "here now" : c.coins == undefined ? "" : c.coins; }
    function about():String { var c:Object = current(); return c == undefined ? "" : SwlPadActions.about(host, c.act); }
    function helps():Array { return ["Cross: put it here", now == "NONE" ? "" : "Square: leave it empty", std != now && std != "NONE" ? "Triangle: " + SwlPadActions.name(host, std) : "", long_() ? "L2 / R2: further" : ""]; }
}
