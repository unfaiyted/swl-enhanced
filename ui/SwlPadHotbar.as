// The Hotbar window: a drawing of the cross hotbar to choose a slot on, what goes there (SwlPadPicker), and on a second tab how the bar on the screen looks. The drawing is the one place to look at: the bar itself is not marked, but shows every change at once if it has that page.
class SwlPadHotbar {
    static var SCREEN:Number = 34; static var W:Number = 760; static var H:Number = 496; static var MID:Number = 190; static var CARD:Number = 284; static var HIGH:Number = 112;
    var mc:MovieClip; var host:SwlPadBar; var open:Boolean; var made:Boolean; var page:Number; var tabs:Array; var tabRow:MovieClip; var title:SwlPadHint; var board:MovieClip; var cross:SwlPadCross; var card:MovieClip; var slot:Object; var paged:SwlPadHint; var look:SwlPadRows; var picker:SwlPadPicker; var picking:Boolean; var about:SwlPadHint; var sure:SwlPadSure; var help:SwlPadHint;
    var at:Number; var shown:Number; var carried:Number; var from:Number; var said:String; var undo:Object; var asked:Number; // at: the slot; shown: its page; carried, from: the slot that is being moved, and its page
    static function add(h:SwlPadBar):Void { var S:Array = h.screens; S[SCREEN] = new SwlPadHotbar(h.root.createEmptyMovieClip("hotbar", 51), h); S[35] = new SwlPadMenu(h.root.createEmptyMovieClip("padmenu", 53), h, 35); }
    static function again(h:SwlPadBar):Void { for (var n:Number = SCREEN; n < 38; n++) { h.screens[n].fit(); h.screens[n].redraw(); } } // a setting has changed
    function SwlPadHotbar(m:MovieClip, b:SwlPadBar) { mc = m; host = b; open = made = picking = false; page = at = shown = asked = 0; carried = -1; said = ""; mc._visible = false; }
    function make():Void {
        made = true; SwlPadArt.panel(mc, W, H, "Hotbar"); tabRow = SwlPadArt.clip(mc, "tabrow"); tabs = SwlPadArt.strip(tabRow, "tab", 20, 44, W - 40, 5, ["Assign", "Look"]); title = new SwlPadHint(mc, "title", 100, 12, W - 124, 15, "left", false, SwlPadArt.SOFT);
        board = SwlPadArt.clip(mc, "board"); SwlPadHint.line(board, "intro", 20, 78, W - 40, 14, "center", false, SwlPadArt.SOFT, "Hold L2 or R2 while you play: then every button does what you see on it here."); cross = new SwlPadCross(board, "cross", host, W / 2, MID, 122);
        paged = new SwlPadHint(board, "paged", 20, 252, W - 40, 13, "center", false, SwlPadArt.SOFT);
        card = SwlPadArt.clip(board, "card"); card._x = 20; card._y = CARD; SwlPadArt.plate(card, 0, 0, W - 40, HIGH, 3, 60); slot = new SwlPadSlot(card, "slot", 20, 21, 166, true); slot.dress(-1, undefined, 0); slot.word = SwlPadArt.text(card, "w", 20, 46, 70, 15, "center", true, SwlPadArt.TEXT);
        slot.key = new SwlPadHint(card, "k", 110, 12, 590, 15, "left", false, SwlPadArt.TEXT); slot.name = SwlPadArt.text(card, "n", 108, 34, 590, 19, "left", false, SwlPadArt.COIN); slot.note = new SwlPadHint(card, "note", 110, 64, 590, 14, "left", false, SwlPadArt.SOFT); slot.note.room = 46;
        look = new SwlPadRows(mc, "look", host, 20, 80, W - 40, SwlPadPicker.ROWS); look.where = "all of the hotbar's look"; look.L = SwlPadMenuRows.look();
        picker = new SwlPadPicker(mc, "picker", host, 46, W); SwlPadArt.rule(mc, 20, H - 90, W - 40, 1, 55); about = new SwlPadHint(mc, "about", 32, H - 82, W - 64, 14, "left", false, SwlPadArt.SOFT); about.room = 46; sure = new SwlPadSure(mc, "sure", 20, H - 80, W - 40, 32); help = new SwlPadHint(mc, "help", 14, H - 33, W - 28, 13, "center", false, SwlPadArt.SOFT);
    }
    function show(v:Boolean):Void {
        if (v == open) return; if (v && !made) make(); open = v; mc._visible = v; carried = -1; said = ""; undo = undefined; stop_(); if (!v) { SwlPadDiagram.left(host); SwlPadCfg.flush(); return; }
        host.scanBag(); SwlPadArt.place(mc, W, H); page = 0; at = host.cursor; shown = host.live; look.calm(); redraw();
    }
    function fit():Void { if (open) SwlPadArt.fit(mc, W, H); }
    function stop_():Void { picking = false; if (made) picker.close(); }
    function deep():Boolean { return picking || (page == 0 ? carried >= 0 || undo.all === false : look.deep()) || (open && SwlPadDiagram.leads()); }
    function back():Void { said = ""; if (picking) { stop_(); if (SwlPadDiagram.done(host)) return; } else if (page && look.deep()) look.calm(); else if (!page && carried >= 0) carried = -1; else if (!page && undo.all === false) undo = undefined; else if (SwlPadDiagram.leads()) { SwlPadDiagram.home(host); return; } redraw(); }

    // ---- buttons ----
    function press(b:Number):Void {
        var M:Object = SwlPadMenu; said = ""; if (b != M.TRIANGLE) undo = undefined;
        if (picking) { var v:String = picker.press(b); if (v != undefined) { stop_(); put(at, shown, v); said = v == "NONE" ? SwlPadActions.buttons(at) + ":  empty now." : SwlPadActions.name(host, v) + " is on " + SwlPadActions.buttons(at) + ", page " + (shown + 1) + "."; host.refresh(); SwlPadSound.play("done"); if (SwlPadDiagram.done(host)) return; } }
        else if (b == M.L1 || b == M.R1) { page = 1 - page; carried = -1; look.calm(); }
        else if (page) look.press(b);
        else if (b < 4) { host.cursor = at; host.moveCursor(b == M.LEFT ? -1 : b == M.RIGHT ? 1 : 0, b == M.UP ? -1 : b == M.DOWN ? 1 : 0); at = host.cursor; }
        else if (b == M.L2 || b == M.R2) shown = (shown + (b == M.L2 ? 3 : 1)) % 4;
        else if (b == M.SQUARE) { if (carried >= 0) carried = -1; else if (key() == "NONE") { said = "There is nothing to move here."; SwlPadSound.play("refuse"); } else { carried = at; from = shown; } }
        else if (b == M.CROSS) { if (carried >= 0) drop(); else { picking = true; picker.open_(key(), SwlPadCfg.def(SwlPadCfg.slotKey(at, shown))); } }
        else if (b == M.TRIANGLE && carried < 0) standard();
        redraw();
    }
    function peek():Void { said = ""; picking = true; picker.open_(key(), SwlPadCfg.def(SwlPadCfg.slotKey(at, shown))); redraw(); } // as Cross; for SwlPadStageLook
    function key():String { return SwlPadCfg.slot(at, shown); }
    function put(i:Number, p:Number, k:String):Void { SwlPadCfg.change(SwlPadCfg.slotKey(i, p), k); if (p == SwlPadCfg.page) host.assign(host.slots[i], k); }
    function drop():Void { // the two swap
        if (carried != at || from != shown) { var a:String = SwlPadCfg.slot(carried, from); var b:String = key(); put(at, shown, a); put(carried, from, b); host.refresh(); said = SwlPadActions.name(host, a) + (b == "NONE" ? " is here now." : " and " + SwlPadActions.name(host, b) + " have changed places."); SwlPadSound.play("done"); } carried = -1;
    }
    // Triangle: this slot as it comes with the mod. Again: this page. And again: everything as it was before that.
    function standard():Void {
        var t:Number = getTimer(); if (undo != undefined && t - asked < 350) return; asked = t; var i:Number; var a:Array = []; if (undo.all) { for (i = 0; i < 16; i++) if (undo.old[i] != undefined) put(i, shown, undo.old[i]); undo = undefined; said = "The page is as it was before."; host.refresh(); return; }
        var mine:String = key(); if (undo == undefined) put(at, shown, SwlPadCfg.def(SwlPadCfg.slotKey(at, shown))); else a = undo.old; /* what this slot had before the first press is undone as well */ var n:Number = 0; for (i = 0; i < 16; i++) { var d:String = SwlPadCfg.def(SwlPadCfg.slotKey(i, shown)); if (SwlPadCfg.slot(i, shown) != d) { n++; a[i] = SwlPadCfg.slot(i, shown); if (undo != undefined) put(i, shown, d); } } host.refresh();
        if (undo != undefined) { undo = {all:true, old:a}; said = "Done.   Triangle again: undo it"; SwlPadSound.play("done"); } else if (!n && mine != key()) { undo = {all:true, old:[]}; undo.old[at] = mine; said = "Done.   Triangle again: undo it"; SwlPadSound.play("done"); } else if (!n) said = "All of page " + (shown + 1) + " is at its default."; else { undo = {all:false, old:[]}; undo.old[at] = mine; said = "Triangle again: all of page " + (shown + 1) + (shown ? " empty, as at the start" : " back to default") + " (" + n + (n == 1 ? " slot)" : " slots)"); SwlPadSound.play("ask"); }
    }

    // ---- drawing ----
    function redraw():Void {
        if (!open) return; for (var t:Number = 0; t < 2; t++) SwlPadArt.lit(tabs[t], t == page); tabRow._visible = !picking; board._visible = page == 0 && !picking; look.mc._visible = page == 1; title.visible = picking;
        if (page) { look.draw(); look.foot(about, sure); help.text = host.help(look.helps()); return; }
        if (picking) { title.text = "What goes here?     " + SwlPadActions.hold(at) + (shown ? "  (page " + (shown + 1) + ")" : ""); picker.draw(); sure.key = ""; sure.show(""); about.visible = true; about.textColor = SwlPadArt.SOFT; about.text = picker.about(); help.text = host.help(picker.helps()); return; }
        cross.draw(shown, at, carried >= 0 && from == shown ? carried : -1); var on_:Boolean = SwlPadCfg.num("Settings.BarPages") != 0; paged.text = "Page " + (shown + 1) + " of 4.     " + (on_ ? "In play: R1 + " + ["Triangle", "Circle", "Cross", "Square"][shown] + ":" : shown ? "The pages are switched off, see Look." : "");
        var k:String = key(); var c:Boolean = carried >= 0; var moving:String = c ? SwlPadCfg.slot(carried, from) : ""; slot.key.text = SwlPadActions.hold(at); host.setIcon(slot, SwlPadBar.path(host.look(host.describe(c ? moving : k)).icon)); slot.mc._alpha = c ? 60 : 100; var w:String = c ? host.describe(moving).caption : cross.slots[at].name.text; SwlPadArt.label(slot.word, slot.path != "" || w == undefined ? "" : w); /* never cut */
        SwlPadArt.short(slot.name, c ? "Moving: " + SwlPadActions.name(host, moving) : SwlPadActions.name(host, k)); slot.note.text = c ? "Go to another slot, on any page, and press Cross: to put it there.\n" + (k == "NONE" || (carried == at && from == shown) ? "" : SwlPadActions.name(host, k) + " is here now. The two would change places.") : SwlPadActions.about(host, k);
        var ask:Boolean = undo != undefined; sure.key = ask ? said : ""; sure.show(ask ? said : ""); about.visible = !ask; about.textColor = said != "" ? SwlPadArt.GOOD : SwlPadArt.SOFT; about.text = said != "" ? said : k == "NONE" && !c ? "Press Cross: and choose something for this slot: an ability, an item, a mount, a window ..." : "";
        help.text = host.help(c ? ["Cross: put it here", "Square: do not move it", "L2 / R2: page"] : ["Cross: choose what goes here", k == "NONE" ? "" : "Square: move it", "Triangle: default", "L2 / R2: page"]);
    }
    function frame():Void { if (open && host.tick % 30 == 0 && !picking && page == 0) redraw(); } // names and pictures may come later, and quick items change
    function stop():Void {}
}
