// The settings: tabs, and the rows of one of them (SwlPadRows). What is shown where: SwlPadMenuRows. Button numbers match kBtn in mapper.h.
class SwlPadMenu {
    static var W:Number = 760; static var H:Number = 496; static var TOP:Number = 80;
    static var UP:Number = 0; static var DOWN:Number = 1; static var LEFT:Number = 2; static var RIGHT:Number = 3; static var L1:Number = 8; static var R1:Number = 9; static var CROSS:Number = 12; static var SQUARE:Number = 14; static var TRIANGLE:Number = 15; static var L2:Number = 16; static var R2:Number = 17;
    static var FACES:Array = ["D-pad up", "D-pad right", "D-pad down", "D-pad left", "Triangle", "Circle", "Cross", "Square"]; // as SwlPadCfg.SLOTS
    var mc:MovieClip; var host:SwlPadBar; var open:Boolean; var made:Boolean; var page:Number; var pages:Array; var kept:Array; var tabs:Array; var tabRow:MovieClip; var title:SwlPadHint; var rows:SwlPadRows; var picker:SwlPadPicker; var picking:Object; var about:SwlPadHint; var sure:SwlPadSure; var help:SwlPadHint; // picking: the row whose button is being given something to do
    function SwlPadMenu(m:MovieClip, b:SwlPadBar) { mc = m; host = b; open = made = false; page = 0; mc._visible = false; kept = []; pages = SwlPadMenuRows.build(); }
    function make():Void { // the parts of the window: one window a frame soon after the start, see SwlPadLater, or at once when it is opened before that
        made = true; SwlPadArt.panel(mc, W, H, "Controller settings"); var names:Array = []; for (var i:Number = 0; i < pages.length; i++) names.push(pages[i].name); tabRow = SwlPadArt.clip(mc, "tabrow"); tabs = SwlPadArt.strip(tabRow, "tab", 20, 44, W - 40, 5, names); title = new SwlPadHint(mc, "title", 220, 12, W - 244, 15, "left", false, SwlPadArt.SOFT);
        rows = new SwlPadRows(mc, "rows", host, 20, TOP, W - 40, SwlPadPicker.ROWS); rows.where = "everything on this tab"; var self:SwlPadMenu = this; rows.pick = function(e:Object) { self.pick(e); }; picker = new SwlPadPicker(mc, "picker", host, 46, W);
        SwlPadArt.rule(mc, 20, H - 90, W - 40, 1, 55); about = new SwlPadHint(mc, "about", 32, H - 82, W - 64, 14, "left", false, SwlPadArt.SOFT); about.room = 46; sure = new SwlPadSure(mc, "sure", 20, H - 80, W - 40, 32); help = new SwlPadHint(mc, "help", 14, H - 33, W - 28, 13, "center", false, SwlPadArt.SOFT);
    }
    function show(v:Boolean):Void {
        if (v == open) return; if (v && !made) make(); open = v; mc._visible = v; stop_(); if (!v) { kept[page] = rows.row; SwlPadCfg.flush(); return; } SwlPadArt.place(mc, W, H); turn(page);
    }
    function fit():Void { if (open) SwlPadArt.fit(mc, W, H); } // while its own size is being changed
    function turn(p:Number):Void { if (page != p) kept[page] = rows.row; page = p; rows.show(pages[p].rows, kept[p] > 0 ? kept[p] : 0); redraw(); }

    // Circle: out of a question or the list of actions; see SwlPadBar.deep
    function deep():Boolean { return picking != undefined || rows.deep(); }
    function back():Void { if (picking != undefined) stop_(); else rows.calm(); redraw(); }
    function stop_():Void { picking = undefined; picker.close(); }
    function pick(e:Object):Void { picking = e; picker.open_(SwlPadCfg.str(e.key).toUpperCase(), SwlPadMenuRows.def(e.r)); }
    function press(b:Number):Void {
        if (picking != undefined) { var v:String = picker.press(b); if (v != undefined) { SwlPadCfg.change(picking.key, v); stop_(); } } else if (b == L1 || b == R1) { turn((page + (b == L1 ? pages.length - 1 : 1)) % pages.length); return; } else rows.press(b);
        redraw();
    }
    function redraw():Void {
        if (!open) return; var p:Boolean = picking != undefined; tabRow._visible = rows.mc._visible = !p; title.visible = p; for (var t:Number = 0; t < tabs.length; t++) SwlPadArt.lit(tabs[t], t == page);
        if (!p) { rows.draw(); rows.foot(about, sure); help.text = host.help(rows.helps()); return; }
        title.text = "What does it do?     " + picking.name + ":"; picker.draw(); sure.key = ""; sure.show(""); about.visible = true; about.textColor = SwlPadArt.SOFT; about.text = picker.about(); help.text = host.help(picker.helps());
    }
    function frame():Void {}
}
