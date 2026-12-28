// Controller bag window: browse, use or equip, move, and put items on the cross hotbar.
import com.GameInterface.InventoryItem;
class SwlPadBag {
    static var COLS:Number = 10; static var ROWS:Number = 6; static var CELL:Number = 47; static var W:Number = 522; static var H:Number = 476;
    var mc:MovieClip; var host:SwlPadBar; var open:Boolean; var tab:Number; var sel:Number; var top:Number; var tabs:Array; var cells:Array; var list:Array; var moving:Number; var placing:Boolean; var said:String;
    var name:TextField; var info:TextField; var help:SwlPadHint; var room:TextField; var money:SwlPadHint; var worth:SwlPadHint; var thumb:MovieClip; var tip:Object; var still:Number; var pick:SwlPadPick;
    static var TABS:Array = ["All", "Usable", "Gear", "Other"];

    function SwlPadBag(m:MovieClip, b:SwlPadBar) {
        mc = m; host = b; open = false; tab = 0; sel = 0; top = 0; tabs = []; cells = []; list = []; moving = -1; placing = false; said = ""; still = 0; mc._visible = false;
        SwlPadArt.panel(mc, W, H, "Bags"); room = SwlPadArt.text(mc, "room", 80, 15, 160, 13, "left", false, 0x8FA3BD); money = new SwlPadHint(mc, "money", W - 282, 14, 258, 13, "right", false, 0xFFD98A);
        tabs = SwlPadArt.strip(mc, "tab", 24, 44, W - 48, 5, TABS);
        for (var c:Number = 0; c < COLS * ROWS; c++) {
            var k:MovieClip = SwlPadArt.clip(mc, "c" + c); k._x = 27 + (c % COLS) * CELL; k._y = 82 + Math.floor(c / COLS) * CELL; var S:Number = SwlPadBar.SIZE;
            SwlPadArt.box(k, 0, 0, S, S, 5, 0x1A212D, 80); var art:MovieClip = SwlPadArt.clip(k, "art"); var edge:MovieClip = SwlPadArt.clip(k, "edge");
            var pick:MovieClip = SwlPadArt.clip(k, "pick"); SwlPadArt.ring(pick, -2, -2, S + 4, S + 4, 7, 3, 0xFFD24A, 100);
            cells.push({mc:k, art:art, edge:edge, pick:pick, icon:undefined, path:"", colour:-1, count:SwlPadArt.text(k, "n", 0, S - 21, S - 3, 13, "right", true, 0xFFFFFF)});
        }
        thumb = SwlPadArt.clip(mc, "thumb"); SwlPadArt.box(thumb, W - 14, 0, 4, 100, 2, 0x9FC7FF, 60);
        name = SwlPadArt.text(mc, "name", 24, 372, W - 48, 17, "left", true, 0xFFFFFF); info = SwlPadArt.text(mc, "info", 24, 399, W - 48, 14, "left", false, 0xB4C2D6);
        worth = new SwlPadHint(mc, "worth", W - 204, 399, 180, 14, "right", false, 0xB4C2D6);
        help = new SwlPadHint(mc, "help", 14, H - 31, W - 28, 13, "center", false, 0x9FB2CC); pick = new SwlPadPick(mc, "pick", b, W - 12, H - 36);
    }
    function show(v:Boolean):Void {
        if (v == open) return; open = v; mc._visible = v; moving = -1; placing = false; said = ""; host.edit(false); hideTip(); pick.hide();
        if (v) { SwlPadArt.place(mc, W, H); still = 0; redraw(); }
    }
    function kind(it:InventoryItem, pos:Number):Number { // 1 usable, 2 gear, 3 other
        var t:Object = _global.Enums.ItemType; var y:Number = it.m_ItemType;
        if (y == t.e_ItemType_Weapon || y == t.e_ItemType_Chakra || y == t.e_ItemType_Gadget || y == t.e_ItemType_AegisWeapon || y == t.e_ItemType_AegisShield || y == t.e_ItemType_AegisGeneric || y == t.e_ItemType_AegisSpecial) return 2;
        return host.bag["CanAddItemToShortcuts"](pos) ? 1 : 3;
    }
    function gather():Void { // bag positions to show; "All" keeps the bag's own order and its empty spaces
        list = []; var n:Number = host.bag.GetMaxItems(); var used:Number = 0; var found:Array = [];
        for (var i:Number = 0; i < n; i++) { var it:InventoryItem = host.bag.GetItemAt(i); if (it != undefined) used++; if (tab == 0) list.push(i); else if (it != undefined && kind(it, i) == tab) found.push({name:it.m_Name, pos:i}); }
        if (tab != 0) { found.sortOn("name"); for (var f:Number = 0; f < found.length; f++) list.push(found[f].pos); }
        room.text = used + " of " + n + " used"; if (sel >= list.length) sel = Math.max(0, list.length - 1);
    }
    function current():InventoryItem { return list.length ? host.bag.GetItemAt(list[sel]) : undefined; }
    static function idOf(it:InventoryItem):Number { var id:Number = it.m_ACGItem.m_TemplateID0; return id > 0 && id < 1073741824 ? id : 0; }

    function press(b:Number):Void {
        said = "";
        if (placing) {
            if (b == SwlPadMenu.UP) host.moveCursor(0, -1); else if (b == SwlPadMenu.DOWN) host.moveCursor(0, 1); else if (b == SwlPadMenu.LEFT) host.moveCursor(-1, 0); else if (b == SwlPadMenu.RIGHT) host.moveCursor(1, 0);
            else if (b == SwlPadMenu.CROSS) { host.put(host.cursor, "ITEM" + idOf(current())); placing = false; host.edit(false); said = "Placed on the hotbar."; }
            else if (b == SwlPadMenu.SQUARE) { placing = false; host.edit(false); }
            redraw(); return;
        }
        if (pick.open && (b == SwlPadMenu.L1 || b == SwlPadMenu.R1)) pick.hide(); if (pick.open) { chosen(pick.press(b)); still = 0; redraw(); return; }
        var n:Number = list.length;
        if (b == SwlPadMenu.L1 || b == SwlPadMenu.R1) { tab = (tab + (b == SwlPadMenu.L1 ? 3 : 1)) % 4; sel = 0; top = 0; moving = -1; }
        else if (b == SwlPadMenu.LEFT) { if (sel > 0) sel--; } else if (b == SwlPadMenu.RIGHT) { if (sel < n - 1) sel++; }
        else if (b == SwlPadMenu.UP) { if (sel >= COLS) sel -= COLS; } else if (b == SwlPadMenu.DOWN) { if (sel + COLS < n) sel += COLS; else if (Math.floor(sel / COLS) < Math.floor((n - 1) / COLS)) sel = n - 1; }
        else act(b);
        still = 0; hideTip(); redraw();
    }
    function act(b:Number):Void {
        var it:InventoryItem = current(); var pos:Number = list[sel];
        if (moving >= 0) {
            if ((b == SwlPadMenu.CROSS || b == SwlPadMenu.TRIANGLE) && pos != moving) host.bag.AddItem(host.bag.GetInventoryID(), moving, pos);
            moving = -1; return;
        }
        if (it == undefined) return;
        if (b == SwlPadMenu.CROSS) { host.bag.UseItem(pos); cells[sel - top * COLS].mc._alpha = 40; }
        else if (b == SwlPadMenu.TRIANGLE) { if (tab == 0) moving = pos; else said = "Moving works on the All page."; }
        else if (b == SwlPadMenu.SQUARE) menu(it, pos);
    }
    function menu(it:InventoryItem, pos:Number):Void { // what else can be done with it, beside its cell
        var a:Array = []; if (host.bag["CanAddItemToShortcuts"](pos) && idOf(it)) a.push({id:"bar", name:"Put on the hotbar"}); if (SwlPadCraft.kind(it) > 0) a.push({id:"craft", name:SwlPadCraft.kind(it) == 5 ? "Use for crafting" : "Upgrade"}); if (tab == 0) a.push({id:"move", name:"Move"});
        if (!a.length) { said = "There is nothing more to do with this."; return; } var c:MovieClip = cells[sel - top * COLS].mc; pick.show(c._x + SwlPadBar.SIZE + 8, c._y, it.m_Name, a);
    }
    function chosen(k:String):Void { if (k == "bar") { placing = true; host.edit(true); } else if (k == "move") moving = list[sel]; else if (k == "craft") SwlPadCraft.start(host.bag, list[sel]); }
    function redraw():Void {
        if (!open) return; gather(); var row:Number = Math.floor(sel / COLS); if (row < top) top = row; if (row >= top + ROWS) top = row - ROWS + 1;
        for (var t:Number = 0; t < 4; t++) SwlPadArt.lit(tabs[t], t == tab);
        for (var c:Number = 0; c < cells.length; c++) {
            var k:Object = cells[c]; var i:Number = top * COLS + c; k.mc._visible = i < list.length; if (!k.mc._visible) continue;
            var it:InventoryItem = host.bag.GetItemAt(list[i]); host.setIcon(k, it == undefined ? "" : SwlPadBar.path(it.m_Icon)); k.count.text = it != undefined && it.m_StackSize > 1 ? String(it.m_StackSize) : "";
            var col:Number = it == undefined ? -2 : rarity(it); if (col != k.colour) { k.colour = col; k.edge.clear(); SwlPadArt.ring(k.edge, 0, 0, SwlPadBar.SIZE, SwlPadBar.SIZE, 5, col < 0 ? 1 : 2, col < 0 ? 0xFFFFFF : col, col < 0 ? 14 : 90); }
            k.pick._visible = i == sel; k.mc._alpha = moving == list[i] ? 45 : 100;
        }
        var rows:Number = Math.ceil(list.length / COLS); thumb._visible = rows > ROWS; thumb._yscale = ROWS * CELL * ROWS / rows; thumb._y = 82 + ROWS * CELL * top / rows;
        var s:InventoryItem = moving >= 0 ? host.bag.GetItemAt(moving) : current(); name.text = s == undefined ? (list.length ? "Empty space" : "Nothing here") : s.m_Name; name.textColor = s == undefined ? 0x8FA3BD : rarity(s);
        info.text = said != "" ? said : placing ? "Choose a hotbar slot below. Whatever is there is replaced." : moving >= 0 ? "Go to the space where it should go." : s == undefined ? "" : (s.m_StackSize > 1 ? s.m_StackSize + " in this stack.  " : "") + (onBar(idOf(s)) ? "On your hotbar." : "");
        var t:Object = _global.Enums.Token; var c:Array = [t.e_Cash, t.e_Premium_Token]; var o:Array = []; for (var m:Number = 0; m < 2; m++) { var v:Number = Number(host.character.GetTokens(c[m])); if (c[m] != undefined && !isNaN(v)) o.push(SwlPadQuestData.number(v) + " " + SwlPadIcon.coin(c[m])); } money.text = o.join("     ");
        worth.text = s == undefined || said != "" || placing || moving >= 0 || !(s.m_TokenCurrencySellType1 > 0 && s.m_TokenCurrencySellPrice1 > 0) ? "" : "Sells for " + SwlPadQuestData.number(s.m_TokenCurrencySellPrice1) + " " + SwlPadIcon.coin(s.m_TokenCurrencySellType1);
        help.text = placing ? "D-pad: pick a slot     Cross: place     Square: back" : moving >= 0 ? "Cross: put down     Square: cancel" : pick.open ? "" : "Cross: use / equip     Square: more     Triangle: move     Circle: close";
    }
    function onBar(id:Number):Boolean { for (var i:Number = 0; i < 16; i++) if (id > 0 && SwlPadCfg.slot(i) == "ITEM" + id) return true; return false; }
    static function rarity(it:InventoryItem):Number { var c:Number = _global.com.Utils.Colors.GetItemRarityColor(it.m_Rarity); return c == undefined ? 0xFFFFFF : c; }

    // The game's own item tooltip, beside the window, once the selection rests for a moment.
    function showTip():Void {
        var T:Object = _global.com.GameInterface.Tooltip; if (T.TooltipManager == undefined || T.TooltipDataProvider == undefined || current() == undefined) return;
        var d:Object = T.TooltipDataProvider.GetInventoryItemTooltip(host.bag.GetInventoryID(), list[sel]); if (d == undefined) return;
        tip = T.TooltipManager.GetInstance().ShowTooltip(mc, T.TooltipInterface.e_OrientationHorizontal, 0, d);
    }
    function hideTip():Void { if (tip != undefined) tip.Close(); tip = undefined; }
    function frame():Void { still++; if (still == 9 && !placing && moving < 0 && !pick.open) showTip(); if (host.tick % 12 == 0) redraw(); }
}
