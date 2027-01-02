// A menu for settings: its categories at the left (SwlPadSide), the rows of one of them at the right (SwlPadRows). There are two: "Settings" (screen 1), and "Controller" (35) for what only the controller needs. What is shown where: SwlPadMenuRows. Button numbers match kBtn in mapper.h.
class SwlPadMenu {
    static var W:Number = 760; static var H:Number = 496; static var TOP:Number = 78;
    static var UP:Number = 0; static var DOWN:Number = 1; static var LEFT:Number = 2; static var RIGHT:Number = 3; static var L1:Number = 8; static var R1:Number = 9; static var CROSS:Number = 12; static var SQUARE:Number = 14; static var TRIANGLE:Number = 15; static var L2:Number = 16; static var R2:Number = 17;
    static var FACES:Array = ["D-pad up", "D-pad right", "D-pad down", "D-pad left", "Triangle", "Circle", "Cross", "Square"]; // as SwlPadCfg.SLOTS
    var mc:MovieClip; var host:SwlPadBar; var open:Boolean; var made:Boolean; var page:Number; var pages:Array; var kept:Array; var side:SwlPadSide; var head:TextField; var screen:Number; var title:SwlPadHint; var rows:SwlPadRows; var picker:SwlPadPicker; var picking:Object; var about:SwlPadHint; var sure:SwlPadSure; var help:SwlPadHint; var seen:SwlPadTry; // seen: shows what a setting changes. picking: the row whose button is being given something to do
    function SwlPadMenu(m:MovieClip, b:SwlPadBar, n:Number) { mc = m; host = b; screen = n; open = made = false; page = 0; mc._visible = false; kept = []; seen = new SwlPadTry(m, b); }
    function make():Void { // the parts of the window: one window a frame soon after the start, see SwlPadLater, or at once when it is opened before that
        made = true; pages = SwlPadMenuRows.build(screen); SwlPadArt.panel(mc, W, H, screen == 1 ? "Settings" : "Controller"); title = new SwlPadHint(mc, "title", screen == 1 ? 116 : 136, 12, W - 160, 15, "left", false, SwlPadArt.SOFT); var x:Number = 34 + SwlPadPicker.SIDE; var wide:Number = W - x - 26; // as in SwlPadPicker
        side = new SwlPadSide(mc, "side", 20, 46, SwlPadPicker.SIDE, SwlPadActions.MOST, ""); head = SwlPadArt.heading(mc, "kind", x, 47, wide, ""); rows = new SwlPadRows(mc, "rows", host, x, TOP, wide, SwlPadPicker.ROWS); var self:SwlPadMenu = this; rows.pick = function(e:Object) { self.pick(e); }; picker = new SwlPadPicker(mc, "picker", host, 46, W);
        SwlPadArt.rule(mc, 20, H - 90, W - 40, 1, 55); about = new SwlPadHint(mc, "about", 32, H - 82, W - 64, 14, "left", false, SwlPadArt.SOFT); about.room = 46; sure = new SwlPadSure(mc, "sure", 20, H - 80, W - 40, 32); help = new SwlPadHint(mc, "help", 14, H - 33, W - 28, 13, "center", false, SwlPadArt.SOFT);
    }
    function show(v:Boolean):Void {
        if (v == open) return; if (v && !made) make(); open = v; mc._visible = v; stop_(); if (!v) { SwlPadDiagram.left(host); seen.row(undefined); kept[page] = rows.row; SwlPadCfg.flush(); return; } SwlPadArt.place(mc, W, H); turn(page);
    }
    function fit():Void { if (open) { var ox:Number = mc._x; var oy:Number = mc._y; var k:Number = mc._xscale; SwlPadArt.fit(mc, W, H); seen.again(ox, oy, k); } } // while its own size is being changed
    function turn(p:Number):Void { if (page != p) kept[page] = rows.row; page = p; rows.where = "all of \"" + pages[p].name + "\""; rows.show(pages[p].rows, kept[p] > 0 ? kept[p] : 0); redraw(); }

    // Circle: out of a question or the list of actions; see SwlPadBar.deep
    function deep():Boolean { return picking != undefined || rows.deep() || (open && SwlPadDiagram.leads()); }
    function back():Void { if (picking != undefined) { stop_(); if (SwlPadDiagram.done(host)) return; } else if (rows.deep()) rows.calm(); else if (SwlPadDiagram.leads()) { SwlPadDiagram.home(host); return; } redraw(); }
    // For the picture of the controller: a category by its name, and what one button does, at once
    function name_(s:String):Void { for (var p:Number = 0; p < pages.length; p++) if (pages[p].name == s) turn(p); }
    function change(key:String):Void { for (var p:Number = 0; p < pages.length; p++) for (var r:Number = 0; r < pages[p].rows.length; r++) if (pages[p].rows[r].key == key) { kept[p] = r; if (page == p) rows.row = r; turn(p); pick(rows.L[rows.row]); redraw(); return; } }
    function stop_():Void { picking = undefined; picker.close(); }
    function pick(e:Object):Void { picking = e; picker.open_(SwlPadCfg.str(e.key).toUpperCase(), SwlPadMenuRows.def(e.r)); }
    function press(b:Number):Void {
        if (picking != undefined) { var v:String = picker.press(b); if (v != undefined) { SwlPadCfg.change(picking.key, v); stop_(); if (SwlPadDiagram.done(host)) return; } } else if (b == L1 || b == R1) { turn(side.step(b, pages.length, page)); return; } else rows.press(b);
        redraw();
    }
    function redraw():Void {
        if (!open) return; var p:Boolean = picking != undefined; seen.row(p ? undefined : rows.L[rows.row].key); side.mc._visible = head._visible = rows.mc._visible = !p; var v:String = SwlPadCfg.values["About.version"]; title.visible = p || v != undefined;
        if (!p) { title.text = "version " + v; side.draw(pages, page); if (head.text != pages[page].head) SwlPadArt.label(head, pages[page].head); rows.draw(); rows.foot(about, sure); help.text = host.help(rows.helps()); return; }
        title.text = "What does it do?     " + picking.name + ":"; picker.draw(); sure.key = ""; sure.show(""); about.visible = true; about.textColor = SwlPadArt.SOFT; about.text = picker.about(); help.text = host.help(picker.helps());
    }
    function frame():Void { seen.frame(); }
}
