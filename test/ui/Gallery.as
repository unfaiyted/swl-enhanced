// All parts of docs/style.md on one sheet, for looking at (scene "style").
class Gallery {
    static function show():Void {
        var m:MovieClip = SwlPadArt.clip(_root, "gallery"); SwlPadArt.panel(m, 640, 430, "Every part of a window"); SwlPadArt.place(m, 640, 430);
        var tabs:Array = SwlPadArt.strip(m, "g", 22, 44, 290, 2, ["First", "Second", "Third"], "L1", "R1"); var i:Number; for (i = 0; i < 3; i++) SwlPadArt.lit(tabs[i], i == 1);
        SwlPadArt.heading(m, "h1", 22, 82, 290, "Heading"); SwlPadArt.group(m, 330, 82, 288, 130); SwlPadArt.heading(m, "h2", 338, 90, 272, "Heading in a group"); SwlPadArt.rule(m, 340, 200, 268, 1, 55);
        for (i = 0; i < 3; i++) { var b:MovieClip = SwlPadArt.button(m, "b" + i, 22 + i * 98, 112, 94, 28, ["Button", "Chosen", "Not now"][i]); SwlPadArt.lit(b, i == 1); SwlPadArt.able(b, i != 2); }
        var list:SwlPadList = new SwlPadList(m, "list", SwlPadBar.inst, 22, 152, 280, 4, 28, 70); var a:Array = []; for (i = 0; i < 9; i++) a.push({id:i, name:i == 1 ? "A name that is much too long for its row" : "Row " + (i + 1), value:String(i * 100), mark:i == 2, dim:i == 3}); list.set(a); list.sel = 1; list.draw();
        for (i = 0; i < 8; i++) { var s:SwlPadSlot = new SwlPadSlot(m, "s" + i, 344 + i * 33, 122, 70); s.dress(i == 7 ? -1 : [0xFFFFFF, 0x00FF16, 0x02B6FF, 0xD565F8, 0xF29F05, 0xE62738, 0xFFFFFF][i], i % 4, i == 7 ? 0 : SwlPadSlot.CUTS[i + 1]); s.pick._visible = i == 3; }
        var q:SwlPadSure = new SwlPadSure(m, "q", 22, 280, 596); q.yes("x"); q.show("Cross again: do something that cannot be undone"); var c:TextField;
        var T:Array = ["TEXT", "SOFT", "FAINT", "OFF", "GOLD", "COIN", "BAD", "GOOD"]; for (i = 0; i < T.length; i++) { c = SwlPadArt.text(m, "c" + i, 22 + i * 74, 318, 74, 14, "left", false, SwlPadArt[T[i]]); c.text = T[i]; }
        c = SwlPadArt.text(m, "short", 22, 344, 200, 14, "left", false, SwlPadArt.TEXT); SwlPadArt.short(c, "This sentence does not fit into its field at all"); var h:SwlPadHint = new SwlPadHint(m, "help", 14, 399, 612, 13, "center", false, SwlPadArt.SOFT); h.text = "Cross: choose     Square: other     Circle: back";
        flash.external.ExternalInterface.call("swllog", "GALLERY " + c.text + "|" + (c.textWidth <= 196) + "|" + m._alpha);
    }
}
