// Settings menu, driven entirely by the controller. Button numbers match kBtn in mapper.h. What is shown where: SwlPadMenuRows.
class SwlPadMenu {
    static var W:Number = 700; static var H:Number = 496; static var ROWS:Number = 11; static var RH:Number = 29; static var TOP:Number = 80; static var RIGHT_:Number = 648; // where values end
    static var HOT:Number = 1; static var CARD:Number = 4; // lines that the chosen slot takes on the Hotbar tab
    static var UP:Number = 0; static var DOWN:Number = 1; static var LEFT:Number = 2; static var RIGHT:Number = 3; static var L1:Number = 8; static var R1:Number = 9; static var CROSS:Number = 12; static var SQUARE:Number = 14; static var TRIANGLE:Number = 15; static var L2:Number = 16; static var R2:Number = 17;
    static var FACES:Array = ["D-pad up", "D-pad right", "D-pad down", "D-pad left", "Triangle", "Circle", "Cross", "Square"]; // as SwlPadCfg.SLOTS
    var mc:MovieClip; var host:SwlPadBar; var open:Boolean; var page:Number; var row:Number; var top:Number; var pages:Array; var tabs:Array; var lines:Array; var help:SwlPadHint; var card:MovieClip; var slot:Object; var title:SwlPadHint; var tabRow:MovieClip; var bar:MovieClip; var about:SwlPadHint; var sure:SwlPadSure;
    var arranging:Boolean; var picking:String; var choices:Array; var from_:Number; var kept:Array; var was:Number; var wasAt:Number; var many:Number; var asked:Number; var undo:Object; var said:String; var leaving:Number;

    function SwlPadMenu(m:MovieClip, b:SwlPadBar) {
        mc = m; host = b; open = false; page = row = top = 0; mc._visible = false; lines = []; picking = ""; said = ""; leaving = 0; arranging = true; kept = []; was = -1; many = 0; asked = 0; pages = SwlPadMenuRows.build(); SwlPadArt.panel(mc, W, H, "Controller settings");
        var names:Array = []; for (var i:Number = 0; i < pages.length; i++) { names.push(pages[i].name); kept.push(0); } tabRow = SwlPadArt.clip(mc, "tabrow"); tabs = SwlPadArt.strip(tabRow, "tab", 20, 44, W - 40, 5, names); title = new SwlPadHint(mc, "title", 32, 47, W - 60, 15, "left", true, SwlPadArt.TEXT);
        for (var r:Number = 0; r < ROWS; r++) lines.push(line(r));
        card = SwlPadArt.clip(mc, "card"); card._x = 20; card._y = TOP; SwlPadArt.plate(card, 0, 0, W - 40, CARD * RH - 10, 3, 60); var hot:MovieClip = SwlPadArt.clip(card, "hot"); SwlPadArt.chosen(hot, 0, 0, W - 40, CARD * RH - 10, 60);
        var art:MovieClip = SwlPadArt.clip(card, "art"); art._x = 18; art._y = 19; art._xscale = art._yscale = 7000 / SwlPadBar.SIZE; SwlPadArt.box(art, 0, 0, SwlPadBar.SIZE, SwlPadBar.SIZE, 5, SwlPadArt.CELL, 100); SwlPadArt.ring(art, 0, 0, SwlPadBar.SIZE, SwlPadBar.SIZE, 5, 1, SwlPadArt.LINE, 30);
        slot = {art:art, icon:undefined, path:"", key:new SwlPadHint(card, "k", 106, 12, 500, 14, "left", false, SwlPadArt.SOFT), name:SwlPadArt.text(card, "n", 104, 31, 530, 18, "left", false, SwlPadArt.COIN), note:new SwlPadHint(card, "note", 106, 62, 530, 14, "left", false, SwlPadArt.TEXT)};
        bar = SwlPadArt.scroller(mc, "bar", W - 15, TOP, ROWS * RH);
        SwlPadArt.rule(mc, 20, H - 90, W - 40, 1, 55); about = new SwlPadHint(mc, "about", 32, H - 82, W - 64, 14, "left", false, SwlPadArt.SOFT);
        sure = new SwlPadSure(mc, "sure", 20, H - 80, W - 40, 32);
        help = new SwlPadHint(mc, "help", 14, H - 33, W - 28, 13, "center", false, SwlPadArt.SOFT);
    }
    static function tri(m:MovieClip, x:Number, y:Number, d:Number):Void { m.lineStyle(); m.beginFill(SwlPadArt.LINE, 100); m.moveTo(x, y); m.lineTo(x - 7 * d, y - 5); m.lineTo(x - 7 * d, y + 5); m.lineTo(x, y); m.endFill(); }
    function line(r:Number):Object {
        var l:MovieClip = SwlPadArt.clip(mc, "row" + r); l._x = 20; l._y = TOP + r * RH; var R:Number = RIGHT_; var y:Number = (RH - 2) / 2; var hot:MovieClip = SwlPadArt.clip(l, "hot"); SwlPadArt.chosen(hot, 0, 0, W - 40, RH - 2, 100);
        var head:MovieClip = SwlPadArt.clip(l, "head"); head._y = 3; var words_:TextField = SwlPadArt.heading(head, "h", 0, 0, W - 40, "");
        var star:MovieClip = SwlPadArt.clip(l, "star"); SwlPadArt.box(star, 8, y - 3, 6, 6, 3, SwlPadArt.COIN, 100); var art:MovieClip = SwlPadArt.clip(l, "art"); art._y = 1; art._xscale = art._yscale = (RH - 4) / SwlPadBar.SIZE * 100;
        var arrows:MovieClip = SwlPadArt.clip(l, "arrows");
        var s:MovieClip = SwlPadArt.clip(l, "slider"); s._x = R - 216; SwlPadArt.box(s, 0, y - 3, 146, 6, 3, SwlPadArt.TRACK, 100); var fill:MovieClip = SwlPadArt.clip(s, "fill"); SwlPadArt.box(fill, 0, y - 3, 100, 6, 0, SwlPadArt.THUMB, 100); var tick:MovieClip = SwlPadArt.clip(s, "tick"); SwlPadArt.box(tick, -1, y - 7, 2, 14, 0, SwlPadArt.FAINT, 90); var knob:MovieClip = SwlPadArt.clip(s, "knob"); SwlPadArt.box(knob, -6, y - 6, 12, 12, 6, SwlPadArt.LINE, 100);
        var w:MovieClip = SwlPadArt.clip(l, "switch_"); w._x = R - 42; var off:MovieClip = SwlPadArt.clip(w, "off"); SwlPadArt.box(off, 0, y - 10, 42, 20, 10, SwlPadArt.TRACK, 100); var lit:MovieClip = SwlPadArt.clip(w, "lit"); SwlPadArt.box(lit, 0, y - 10, 42, 20, 10, SwlPadArt.TABON[0], 100); var dot:MovieClip = SwlPadArt.clip(w, "dot"); SwlPadArt.box(dot, 0, y - 8, 16, 16, 8, SwlPadArt.LINE, 100);
        return {mc:l, hot:hot, head:head, star:star, art:art, icon:undefined, path:"", arrows:arrows, slider:s, fill:fill, tick:tick, knob:knob, sw:w, lit:lit, dot:dot, key:new SwlPadHint(l, "k", 24, 4, 250, 14, "left", false, SwlPadArt.TEXT), name:SwlPadArt.text(l, "n", 22, 3, 390, 14, "left", false, SwlPadArt.TEXT), title:words_, val:SwlPadArt.text(l, "v", 0, 3, 10, 14, "right", false, SwlPadArt.COIN)};
    }
    function show(v:Boolean):Void {
        if (v == open) return; open = v; mc._visible = v; picking = ""; undo = undefined; said = ""; pages[pages.length - 1].rows = SwlPadMenuRows.addons();
        if (v) { SwlPadArt.place(mc, W, H); arranging = true; go(page); } else { kept[page] = row; SwlPadCfg.flush(); host.edit(false); }
    }
    function fit():Void { if (open) SwlPadArt.fit(mc, W, H); } // while its own size is being changed
    function go(p:Number):Void { if (open && page != p) kept[page] = row; page = (p + pages.length) % pages.length; picking = ""; undo = undefined; said = ""; top = 0; row = kept[page]; var L:Array = list(); if (!(row < L.length)) row = 0; if (L[row].head != undefined) row++; host.edit(slots()); redraw(); }
    function list():Array { if (picking != "") return choices; if (page == pages.length - 1) pages[page].rows = SwlPadMenuRows.addons(); return pages[page].rows; } // addons may come and go while the game runs
    function slots():Boolean { return page == HOT && arranging && picking == ""; } // the D-pad moves over the hotbar itself

    // Circle: out of a question, a slot that is being moved, or the list of actions; see SwlPadBar.deep
    function deep():Boolean { return picking != "" || host.carried >= 0 || undo.all === false; }
    function back():Void { said = ""; if (undo.all === false) undo = undefined; else if (host.carried >= 0) host.carried = -1; else if (picking != "") { picking = ""; row = from_; host.edit(slots()); } redraw(); }

    // ---- choosing what a button or slot does ----
    function pick(key:String):Void {
        picking = key; from_ = row; host.scanBag(); var i:Number; var now:String = SwlPadCfg.str(key).toUpperCase(); if (page == HOT) now = host.slots[host.cursor].key;
        var bag:Array = []; for (var k:String in host.items) bag.push({name:host.items[k].item.m_Name, act:"ITEM" + host.items[k].id}); bag.sortOn("name"); choices = SwlPadMenuRows.choices(bag);
        row = 0; for (i = 0; i < choices.length; i++) { if (choices[i].act != undefined && choices[i].name == undefined) choices[i].name = host.title(choices[i].act); if (choices[i].act == now) row = i; } top = row - 4; if (top < 0) top = 0; host.edit(page == HOT); redraw();
    }
    function choose(v:String):Void { var key:String = picking; picking = ""; row = from_; if (page == HOT) host.put(host.cursor, v); else SwlPadCfg.change(key, v); host.edit(slots()); redraw(); }

    function press(b:Number):Void {
        var t:Number = getTimer(); many = b == was && t - wasAt < 170 ? many + 1 : 0; was = b; wasAt = t; if (b != CROSS || t - leaving > 15000) leaving = 0; if (b != TRIANGLE) undo = undefined; said = "";
        if (b == L1 || b == R1) { go(page + (b == L1 ? -1 : 1)); return; }
        var L:Array = list(); var n:Number = L.length;
        if (slots()) {
            if (host.arrange(b)) {} else if (b == DOWN) { arranging = false; row = 1; top = 0; host.edit(false); }
            else if (b == CROSS) host.pickOrDrop(); else if (b == SQUARE) { host.carried = -1; pick(SwlPadCfg.slotKey(host.cursor)); return; }
            else if (b == TRIANGLE) { host.carried = -1; host.put(host.cursor, "NONE"); }
            redraw(); return;
        }
        if (n == 0) return; if (b == UP && page == HOT && picking == "" && row <= 1) { arranging = true; host.edit(true); redraw(); return; } if (b == UP || b == DOWN) step(b == UP ? -1 : 1, L); else if (b == L2 || b == R2) jump(b == L2 ? -1 : 1, L);
        else if (picking != "") { if (b == CROSS) { choose(L[row].act); return; } if (b == TRIANGLE) { choose(page == HOT ? SwlPadCfg.def(picking) : SwlPadMenuRows.def(pages[page].rows[from_].r)); return; } if (b == SQUARE) { picking = ""; row = from_; host.edit(slots()); } }
        else if (b == TRIANGLE) standard(L); else adjust(L[row], b);
        redraw();
    }
    function step(d:Number, L:Array):Void { var n:Number = L.length; for (var i:Number = 0; i < n; i++) { row = (row + d + n) % n; if (L[row].head == undefined) return; } }
    function jump(d:Number, L:Array):Void { // to the next or previous heading; on the Hotbar tab the slots come before the first one
        var H_:Array = []; var at:Number = -1; for (var i:Number = 0; i < L.length; i++) if (L[i].head != undefined) { if (i < row) at = H_.length; H_.push(i); } if (!H_.length) return; at = at < 0 && d < 0 ? H_.length - 1 : at + d;
        if (page == HOT && picking == "" && (at < 0 || at >= H_.length)) { arranging = true; host.edit(true); return; } row = H_[(at + H_.length) % H_.length] + 1; top = row - 1;
    }
    // ---- values ----
    function kind(e:Object):String { return e.link != undefined ? "@" : e.names != undefined ? "e" : e.r[2]; }
    function names(e:Object):Array { return e.names != undefined ? e.names : e.r[4]; }
    function get_(e:Object):Number { // displays of the game that our file does not mention are as the game has them
        var r:Array = e.r; if (SwlPadCfg.values[r[1]] != undefined || (r[2] != "h" && r[2] != "b") || !(r[4] instanceof Array) || !r[4].length) return SwlPadCfg.values[r[1]] == undefined ? Number(SwlPadMenuRows.def(r)) : SwlPadCfg.num(r[1]); return com.GameInterface.DistributedValue.GetDValue(r[4][0]) ? 1 : 0;
    }
    function changed(e:Object):Boolean { if (e.r == undefined || SwlPadCfg.values[e.key] == undefined) return false; var d:String = SwlPadMenuRows.def(e.r); return e.r[2] == "k" ? SwlPadCfg.str(e.key).toUpperCase() != d.toUpperCase() : Math.abs(SwlPadCfg.num(e.key) - Number(d)) > .001; }
    function set(e:Object, v:String):Void { SwlPadCfg.change(e.key, v); }
    function adjust(e:Object, b:Number):Void {
        if (b != LEFT && b != RIGHT && b != CROSS) return; var k:String = kind(e); if (k == "@") { if (b == CROSS && e.link > 0) host.showScreen(e.link); else if (b == CROSS && e.link == -3) { if (leaving > 0 && getTimer() - leaving > 350) SwlPadMode.go(host); else { leaving = getTimer(); said = SwlPadMode.ASK; SwlPadSound.play("ask"); } } else if (b == CROSS && e.link == -2) { host.tip.again(); said = SwlPadCfg.num("Settings.Tips") != 0 ? "All tips will be shown again." : "They will be shown again once \"Show button tips\" is on."; SwlPadSound.play("done"); } else if (b == CROSS) { said = SwlPadData.mark(host); SwlPadSound.play(SwlPadData.works() ? "done" : "refuse"); } return; } if (k == "k") { if (b == CROSS) pick(e.key); return; }
        var r:Array = e.r; var v:Number = get_(e); var d:Number = b == LEFT ? -1 : 1;
        if (k == "n") { if (b == CROSS) return; var most:Number = Math.floor((r[5] - r[4]) / r[6] / 14); var fast:Number = many > 24 ? 10 : many > 12 ? 5 : many > 5 ? 2 : 1; if (fast > most) fast = most > 1 ? most : 1; v = Math.max(r[4], Math.min(r[5], Math.round((v + d * r[6] * fast) * 100) / 100)); } // held longer it goes faster
        else if (k == "e") { var n:Number = names(e).length; v = (v + d + n) % n; }
        else { if (r[8] == 3 && v != 0 && b != LEFT) { r[8] = 1; set(e, "1"); host.applyConfig(); return; } var to:Number = b == CROSS ? (v != 0 ? 0 : 1) : b == RIGHT ? 1 : 0; if (to == v) return; v = to; }
        set(e, String(v)); host.applyConfig();
    }
    // Triangle: this row back to its default. Again: the whole tab. And again: everything as it was before that.
    function standard(L:Array):Void {
        var t:Number = getTimer(); var i:Number; if (undo != undefined && t - asked < 350) return; asked = t; var e:Object = L[row]; var where:String = page == HOT ? "all of the hotbar's look" : "everything on this tab";
        if (undo.all) { for (i = 0; i < undo.old.length; i++) set(undo.old[i].e, undo.old[i].v); undo = undefined; said = "Everything is as it was before."; host.applyConfig(); return; }
        if (undo == undefined) { if (changed(e)) { set(e, SwlPadMenuRows.def(e.r)); host.applyConfig(); } var n:Number = 0; for (i = 0; i < L.length; i++) if (changed(L[i])) n++; if (!n) { said = page == HOT ? "The hotbar looks as it does by default." : "Everything on this tab is at its default."; return; } undo = {all:false}; said = "Triangle again: " + where + " back to default (" + n + (n == 1 ? " change)" : " changes)"); SwlPadSound.play("ask"); return; }
        var old:Array = []; for (i = 0; i < L.length; i++) if (changed(L[i])) { old.push({e:L[i], v:SwlPadCfg.str(L[i].key)}); set(L[i], SwlPadMenuRows.def(L[i].r)); } undo = {all:true, old:old}; said = "Done.   Triangle again: undo it"; SwlPadSound.play("done"); host.applyConfig();
    }
    function words(e:Object, v:String):String { // a value as the player reads it
        var k:String = kind(e); if (k == "k") return host.title(v.toUpperCase()); if (k == "@") return ""; var n:Number = Number(v); if (k == "h") return n != 0 ? "Shown" : "Hidden"; if (k == "b") return n == 0 ? "Off" : "On"; return k == "e" ? (names(e)[n] == undefined ? "?" : names(e)[n]) : v + (e.r[7] == undefined ? "" : e.r[7]);
    }

    // ---- drawing ----
    function redraw():Void {
        if (!open) return; var L:Array = list(); var n:Number = L.length; var from:Number = page == HOT && picking == "" ? CARD : 0; var rows:Number = ROWS - from; var here:Boolean = !slots();
        if (!(row >= 0 && row < n)) row = 0; if (L[row].head != undefined && row + 1 < n) row++; if (row < top) top = row; if (row == top && row > 0 && L[row - 1].head != undefined) top = row - 1; if (row >= top + rows - 1) top = row - rows + 2; if (top > n - rows) top = n - rows; if (!(top >= 0)) top = 0;
        tabRow._visible = picking == ""; title.visible = picking != ""; for (var t:Number = 0; t < tabs.length; t++) SwlPadArt.lit(tabs[t], t == page);
        for (var i:Number = 0; i < ROWS; i++) { var e:Object = i < from ? undefined : L[top + i - from]; lines[i].mc._visible = e != undefined; if (e != undefined) draw(lines[i], e, here && top + i - from == row); lines[i].mc._alpha = here ? 100 : 60; }
        bar._y = TOP + from * RH; SwlPadArt.slide(bar, top, rows, n, rows * RH);
        card._visible = from > 0; if (from > 0) drawCard(); if (picking != "") title.text = (page == HOT ? slotName(host.cursor) : L.length && from_ >= 0 ? pages[page].rows[from_].name + ":" : "") + "  what should it do?";
        var c:Object = L[row]; var s:String = n == 0 ? "" : !here ? "" : picking != "" ? "Now: " + host.title(page == HOT ? host.slots[host.cursor].key : SwlPadCfg.str(picking).toUpperCase()) : c.about == "@" ? "Only while \"Choose targets with the D-pad\" is on, see Controls." : c.about;
        if (n == 0) s = "No addons found. They go into the folder swlpad\\addons in the game folder."; else if (here && picking == "") { if (kind(c) == "e" && c.names == SwlPadMenuRows.OURS && s == "") s = "Our window is made for the controller. The game's own is used with the pointer."; if (kind(c) == "k" && s == "") s = "What this button does while no trigger is held."; if (c.r[8] == 2) s = "{#FF8A7A}Stopped by an error.{#} See swlpad.log in the game folder."; if (c.r[8] == 3) s = "{#FFD98A}Kept off{#} because the game ended early twice in a row. Cross turns it on again."; if (changed(c)) s += (s == "" ? "" : "\n") + "{#FFD98A}Changed.{#} The default is: " + words(c, SwlPadMenuRows.def(c.r)); }
        else if (!here) s = "The yellow frame on the hotbar shows the chosen slot. Page 1 to 4: in play R1 + Triangle: / Circle: / Cross: / Square:. Below the lowest slot is the look of the hotbar.";
        var told:Boolean = c.link < 0 && said != ""; sure.key = told ? "" : said; sure.show(said); about.visible = sure.key == ""; about.text = told ? said : s; about.textColor = !told ? SwlPadArt.SOFT : c.link == -2 || c.link == -3 || SwlPadData.works() ? SwlPadArt.GOOD : SwlPadArt.BAD;
        var k:String = kind(c); help.text = host.help(picking != "" ? ["Cross: choose", "Triangle: default", "L2 / R2: next group"] : !here ? ["Cross: " + (host.carried >= 0 ? "put down" : "move"), "Square: choose what goes here", "Triangle: empty", "L2 / R2: page"]
            : n == 0 ? [] : [c.link == -3 ? "Cross: switch" : c.link == -2 ? "Cross: show them again" : c.link < 0 ? "Cross: leave a mark" : k == "@" ? "Cross: open" : k == "k" ? "Cross: choose" : "Left / Right: change", k == "@" ? "" : "Triangle: default", groups(L) > 1 || page == HOT ? "L2 / R2: next group" : ""]);
    }
    static function groups(L:Array):Number { var n:Number = 0; for (var i:Number = 0; i < L.length; i++) if (L[i].head != undefined) n++; return n; }
    static function slotName(i:Number):String { return "Page " + (SwlPadCfg.page + 1) + ",  " + (i < 8 ? "L2" : "R2") + " + " + FACES[i % 8] + ":"; }
    function drawCard():Void {
        var s:Object = host.slots[host.cursor]; var c:Boolean = host.carried >= 0; card.hot._visible = arranging; card._alpha = arranging ? 100 : 55; slot.key.text = slotName(host.cursor); slot.name.text = host.title(s.key); host.setIcon(slot, SwlPadBar.path(host.look(host.describe(s.key)).icon)); slot.icon._alpha = 100;
        slot.key.mc._y = c || s.kind == "empty" ? 12 : 24; slot.name._y = slot.key.mc._y + 20; slot.note.text = c ? "Moving " + host.title(SwlPadCfg.slot(host.carried, host.from)) + ". Go to another slot and press\nCross to put it there. If that slot is in use, the two swap." : s.kind == "empty" ? "Nothing here yet." : "";
    }
    function draw(l:Object, e:Object, on_:Boolean):Void {
        var head:Boolean = e.head != undefined; l.hot._visible = on_; l.head._visible = head; l.title._visible = head; l.star._visible = false; l.name._visible = !head; l.key.visible = false; l.arrows._visible = l.slider._visible = l.sw._visible = l.art._visible = l.val._visible = false; if (head) { l.title.text = e.head; return; }
        if (picking != "") { var p:String = SwlPadBar.path(host.look(host.describe(e.act)).icon); host.setIcon(l, p); l.art._visible = p != ""; l.art._x = 22; l.name._x = 54; l.name._width = 560; SwlPadArt.short(l.name, e.name); l.star._visible = e.act == (page == HOT ? host.slots[host.cursor].key : SwlPadCfg.str(picking).toUpperCase()); return; }
        var k:String = kind(e); var pic:Boolean = k == "k" && SwlPadHint.known(e.name); l.key.visible = pic; l.name._visible = !pic; if (pic) l.key.text = e.name; else { l.name._x = 22; l.name._width = 390; SwlPadArt.short(l.name, e.name); } l.star._visible = changed(e); var R:Number = RIGHT_; var v:Number = k == "@" || k == "k" ? 0 : get_(e);
        if (k == "@") { l.arrows._visible = true; one(l.arrows, false, on_); return; }
        l.val._visible = true; l.val.textColor = k == "b" || k == "h" ? SwlPadArt.FAINT : SwlPadArt.COIN;
        if (k == "n") { var r:Array = e.r; var f:Number = (v - r[4]) / (r[5] - r[4]); if (!(f >= 0)) f = 0; if (f > 1) f = 1; var d:Number = (Number(SwlPadMenuRows.def(r)) - r[4]) / (r[5] - r[4]); l.slider._visible = true; l.fill._xscale = 146 * f; l.knob._x = 146 * f; l.knob._xscale = l.knob._yscale = 100; l.tick._x = 146 * d; place(l.val, R - 62, 64); l.val.text = words(e, String(v)); }
        else if (k == "b" || k == "h") { l.sw._visible = true; var lit:Boolean = v != 0 && e.r[8] != 3; l.lit._visible = lit; l.dot._x = lit ? 24 : 2; place(l.val, R - 206, 156); l.val.text = e.r[8] == 2 && v != 0 ? "Stopped" : e.r[8] == 3 && v != 0 ? "Kept off" : words(e, String(v)); }
        else if (k == "e") { l.arrows._visible = true; one(l.arrows, true, on_); place(l.val, R - 200, 190); SwlPadArt.short(l.val, words(e, String(v))); var w:Number = l.val.textWidth; l.val._x = R - 108 + w / 2 - 188; }
        else { var i:String = SwlPadBar.path(host.look(host.describe(SwlPadCfg.str(e.key).toUpperCase())).icon); place(l.val, 128, R - 128); SwlPadArt.short(l.val, words(e, SwlPadCfg.str(e.key))); l.val._x = 124 + l.val.textWidth - l.val._width; host.setIcon(l, i); l.art._visible = i != ""; l.art._x = 90; }
    }
    static function place(t:TextField, x:Number, w:Number):Void { t._x = x; t._width = w; }
    static function one(a:MovieClip, both:Boolean, on_:Boolean):Void { SwlPadArt.wipe(a); if (both) tri(a, RIGHT_ - 216, (RH - 2) / 2, -1); tri(a, RIGHT_, (RH - 2) / 2, 1); a._alpha = on_ ? 100 : 35; }
    function frame():Void { if (open && host.tick % 30 == 0 && (page == HOT || page == pages.length - 1)) redraw(); }
}
