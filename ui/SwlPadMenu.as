// Settings menu, driven entirely by the controller. Button numbers match kBtn in mapper.h.
class SwlPadMenu {
    static var W:Number = 680; static var H:Number = 420; static var ROWS:Number = 11; static var RH:Number = 27;
    static var UP:Number = 0; static var DOWN:Number = 1; static var LEFT:Number = 2; static var RIGHT:Number = 3; static var L1:Number = 8; static var R1:Number = 9; static var CROSS:Number = 12; static var SQUARE:Number = 14; static var TRIANGLE:Number = 15;
    var mc:MovieClip; var host:SwlPadBar; var open:Boolean; var page:Number; var row:Number; var top:Number; var pages:Array; var tabs:Array; var lines:Array; var note:SwlPadHint; var help:SwlPadHint; var big:TextField;
    var picking:String; var choices:Array; var back:Number; var thumb:MovieClip;

    function SwlPadMenu(m:MovieClip, b:SwlPadBar) {
        mc = m; host = b; open = false; page = 0; row = 0; top = 0; mc._visible = false; tabs = []; lines = []; picking = "";
        pages = [["Hotbar", undefined], ["Buttons", SwlPadCfg.BUTTONS], ["Look", SwlPadCfg.LOOK], ["HUD", SwlPadCfg.HUD], ["Quests", SwlPadCfg.QUESTS], ["Chat", SwlPadCfg.CHAT], ["Casts", SwlPadCfg.CAST], ["Targeting", SwlPadCfg.TARGET], ["Sticks", SwlPadCfg.STICKS], ["Addons", SwlPadCfg.ADDONS]];
        SwlPadArt.panel(mc, W, H, "Controller settings");
        SwlPadHint.line(mc, "hint", W - 222, 16, 200, 12, "right", false, 0x8FA3BD, "L1 / R1: change page");
        for (var i:Number = 0; i < pages.length; i++) tabs.push(SwlPadArt.tab(mc, "tab" + i, 20 + i * 64, 44, 62, pages[i][0]));
        for (var r:Number = 0; r < ROWS; r++) {
            var l:MovieClip = SwlPadArt.clip(mc, "row" + r); l._x = 20; l._y = 78 + r * RH; var h:MovieClip = SwlPadArt.clip(l, "hot"); SwlPadArt.box(h, 0, 0, W - 40, RH - 2, 6, 0x27415F, 100);
            var art:MovieClip = SwlPadArt.clip(l, "art"); art._x = 6; art._y = 2; art._xscale = art._yscale = 52;
            lines.push({mc:l, hot:h, art:art, key:new SwlPadHint(l, "k", 12, 3, 250, 14, "left", false, 0xE6EDF7), icon:undefined, path:"", name:SwlPadArt.text(l, "n", 12, 3, 340, 14, "left", false, 0xE6EDF7), val:SwlPadArt.text(l, "v", W - 330, 3, 278, 14, "right", true, 0xFFD98A)});
        }
        thumb = SwlPadArt.clip(mc, "thumb"); SwlPadArt.box(thumb, W - 14, 0, 4, 100, 2, 0x9FC7FF, 60);
        big = SwlPadArt.text(mc, "big", 30, 130, W - 60, 22, "center", true, 0xFFD98A);
        note = new SwlPadHint(mc, "note", 30, 172, W - 60, 14, "center", false, 0xC4D0E0);
        help = new SwlPadHint(mc, "help", 20, H - 32, W - 40, 13, "center", false, 0x9FB2CC);
    }
    function show(v:Boolean):Void {
        if (v == open) return; open = v; mc._visible = v; picking = "";
        if (v) { SwlPadArt.place(mc, W, H); go(page); } else { SwlPadCfg.flush(); host.edit(false); }
    }
    function go(p:Number):Void { page = (p + pages.length) % pages.length; row = 0; top = 0; picking = ""; host.edit(page == 0); redraw(); }
    function list():Array { return picking != "" ? choices : pages[page][1]; }

    // ---- choosing what a button or slot does ----
    function pick(key:String):Void {
        picking = key; back = row; host.scanBag(); choices = []; var i:Number; var now:String = SwlPadCfg.str(key).toUpperCase();
        for (i = 0; i < SwlPadCfg.ACTIONS.length; i++) choices.push([host.title(SwlPadCfg.ACTIONS[i][0]), SwlPadCfg.ACTIONS[i][0]]);
        var bag:Array = []; for (var k:String in host.items) bag.push(["Bag: " + host.items[k].item.m_Name, "ITEM" + host.items[k].id]);
        bag.sortOn(0); choices = choices.slice(0, 1).concat(bag, choices.slice(1));
        row = 0; for (i = 0; i < choices.length; i++) if (choices[i][1] == now) row = i;
        redraw();
    }
    function choose():Void {
        var key:String = picking; var v:String = choices[row][1]; picking = ""; row = back;
        if (page == 0) host.put(host.cursor, v); else SwlPadCfg.change(key, v);
        redraw();
    }

    function press(b:Number):Void {
        if (b == L1 || b == R1) { go(page + (b == L1 ? -1 : 1)); return; }
        if (page == 0 && picking == "") {
            if (b == UP) host.moveCursor(0, -1); else if (b == DOWN) host.moveCursor(0, 1); else if (b == LEFT) host.moveCursor(-1, 0); else if (b == RIGHT) host.moveCursor(1, 0);
            else if (b == CROSS) host.pickOrDrop(); else if (b == SQUARE) { host.carried = -1; pick(SwlPadCfg.slotKey(host.cursor)); return; }
            else if (b == TRIANGLE) { host.carried = -1; host.put(host.cursor, "NONE"); }
            redraw(); return;
        }
        var L:Array = list(); var n:Number = L.length; if (n == 0) return;
        if (b == UP) row = (row + n - 1) % n; else if (b == DOWN) row = (row + 1) % n;
        else if (picking != "") { if (b == CROSS) { choose(); return; } else if (b == SQUARE) { picking = ""; row = back; } else if (b == LEFT) row = Math.max(0, row - ROWS); else if (b == RIGHT) row = Math.min(n - 1, row + ROWS); }
        else adjust(L[row], b);
        redraw();
    }
    function adjust(r:Array, b:Number):Void {
        var key:String = r[1]; var v:Number = SwlPadCfg.num(key); var d:Number = b == LEFT ? -1 : 1;
        if (b == SQUARE) { SwlPadCfg.change(key, String(r[3])); host.applyConfig(); return; }
        if (b != LEFT && b != RIGHT && b != CROSS) return;
        if (r[2] == "k") { if (b == CROSS) pick(key); return; }
        if (r[2] == "n") { if (b == CROSS) return; v = Math.max(r[4], Math.min(r[5], Math.round((v + d * r[6]) * 100) / 100)); }
        else if (r[2] == "e") v = (v + d + r[4].length) % r[4].length;
        else v = v != 0 ? 0 : 1;
        SwlPadCfg.change(key, String(v)); host.applyConfig();
    }
    function value(r:Array):String {
        if (r[2] == "k") return host.title(SwlPadCfg.str(r[1]).toUpperCase());
        var v:Number = SwlPadCfg.num(r[1]); if (r[2] == "h") return v != 0 ? "Shown" : "Hidden"; if (r[2] == "b") return v == 0 ? "Off" : r[8] == 2 ? "Stopped by an error" : "On";
        return r[2] == "e" ? r[4][v] : "<  " + v + r[7] + "  >";
    }
    function redraw():Void {
        if (!open) return;
        var L:Array = list(); var n:Number = L == undefined ? 0 : L.length; var bars:Boolean = L == undefined;
        if (row < top) top = row; if (row >= top + ROWS) top = row - ROWS + 1; if (top > Math.max(0, n - ROWS)) top = Math.max(0, n - ROWS);
        for (var t:Number = 0; t < tabs.length; t++) SwlPadArt.lit(tabs[t], t == page);
        for (var i:Number = 0; i < ROWS; i++) {
            var l:Object = lines[i]; var r:Array = L[top + i]; l.mc._visible = r != undefined; if (r == undefined) continue;
            l.hot._visible = top + i == row; var pic:Boolean = picking == "" && SwlPadHint.known(r[0]); l.name.text = pic ? "" : r[0]; l.key.text = pic ? r[0] : ""; l.val.text = picking != "" ? "" : value(r);
            host.setIcon(l, picking != "" ? SwlPadBar.path(host.look(host.describe(r[1])).icon) : ""); l.name._x = picking != "" ? 36 : 12; l.name._width = picking != "" ? 500 : 250;
        }
        thumb._visible = n > ROWS; thumb._yscale = 100 * ROWS * RH * ROWS / n / 100; thumb._y = 78 + (ROWS * RH) * top / n;
        big._visible = note.visible = bars || n == 0; if (n == 0 && !bars) { big.text = "No addons found"; note.text = "Addons go in the game folder, in swlpad\\addons."; }
        if (bars) {
            big.text = host.title(host.slots[host.cursor].key);
            note.text = host.carried >= 0 ? "Moving " + host.title(host.slots[host.carried].key) + ".\nGo to another slot and press Cross to put it there. If that slot is in use, the two swap." : "The yellow frame on the hotbar below shows the selected slot.\nMove it with the D-pad or left stick.";
        }
        help.text = picking != "" ? "Cross: choose     Square: back     Left / Right: jump a page     Circle: close" : bars ? "Cross: " + (host.carried >= 0 ? "put down" : "move") + "     Square: choose what goes here     Triangle: empty     Circle: close"
            : page == 1 || L[row][2] == "k" ? "Cross: change     Square: default     Circle: close" : "Left / Right: change     Square: default     Circle: close";
    }
    function frame():Void { if (open && host.tick % 30 == 0 && page == 0) redraw(); }
}
