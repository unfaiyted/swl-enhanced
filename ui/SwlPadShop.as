// Vendor window: opens by itself with the game's shop, shows the same shop object, and closes it through the game's own window.
import com.GameInterface.ShopInterface;
import com.GameInterface.Inventory;
import com.GameInterface.InventoryItem;
import com.Utils.ID32;
class SwlPadShop {
    static var W:Number = 600; static var H:Number = 486; static var BUY:Number = 0; static var SELL:Number = 1; static var BACK:Number = 2; static var TABS:Array = ["Buy", "Sell", "Buy back"];
    var mc:MovieClip; var host:SwlPadBar; var open:Boolean; var clock:MovieClip; var n:Number; var at:Number; var tries:Number; var seen:Boolean; var gone:Boolean; var parked:Boolean; var shop:ShopInterface; var old:ShopInterface; var sold:Inventory;
    var tab:Number; var tabs:Array; var list:SwlPadList; var money:SwlPadHint; var note:TextField; var name:TextField; var cost:SwlPadHint; var grade:TextField; var cell:Object; var info:SwlPadHint; var help:SwlPadHint; var sure:String; var sureAt:Number; var said:String; var picky:Boolean; var tip:Object; var still:Number; var shownAt:Number;

    function SwlPadShop(m:MovieClip, b:SwlPadBar) {
        mc = m; host = b; open = false; n = getTimer(); seen = gone = parked = picky = false; tab = BUY; tabs = []; sure = said = ""; still = 0; mc._visible = false; SwlPadArt.panel(mc, W, H, "Shop"); money = new SwlPadHint(mc, "money", 110, 13, W - 134, 14, "right", false, 0xFFD98A);
        tabs = SwlPadArt.strip(mc, "tab", 24, 44, 360, 5, TABS); note = SwlPadArt.text(mc, "note", 390, 48, W - 414, 13, "right", false, 0x8FA3BD);
        list = new SwlPadList(mc, "list", b, 22, 78, W - 48, 9, 30, 210, 14); SwlPadArt.box(mc, 24, 354, W - 48, 1, 0, 0x9FC7FF, 30);
        var k:MovieClip = SwlPadArt.clip(mc, "cell"); k._x = 24; k._y = 366; k._xscale = k._yscale = 130; SwlPadArt.box(k, 0, 0, SwlPadBar.SIZE, SwlPadBar.SIZE, 5, 0x1A212D, 80); var art:MovieClip = SwlPadArt.clip(k, "art"); var edge:MovieClip = SwlPadArt.clip(k, "edge"); cell = {mc:k, art:art, edge:edge, icon:undefined, path:"", colour:-1, count:SwlPadArt.text(k, "n", 0, SwlPadBar.SIZE - 18, SwlPadBar.SIZE - 3, 11, "right", true, 0xFFFFFF)};
        name = SwlPadArt.text(mc, "name", 92, 361, W - 116, 17, "left", true, 0xFFFFFF); cost = new SwlPadHint(mc, "cost", 94, 387, W - 118, 15, "left", false, 0xFFD98A); grade = SwlPadArt.text(mc, "grade", W - 154, 388, 130, 13, "right", false, 0xFFFFFF);
        info = new SwlPadHint(mc, "info", 94, 412, W - 118, 14, "left", false, 0xB4C2D6); help = new SwlPadHint(mc, "help", 14, H - 31, W - 28, 13, "center", false, 0x9FB2CC);
        sold = new Inventory(new ID32(_global.Enums.InvType.e_Type_GC_BuybackInventory, b.me.GetInstance())); ShopInterface.SignalOpenShop.Connect(onOpen, this);
        var self:SwlPadShop = this; clock = b.root.createEmptyMovieClip("shopclock", 41); clock.onEnterFrame = function() { self.tick(); }; // runs while we are hidden too
    }

    // ---- following the game's shop ----
    static function win():MovieClip { return _root["shopcontroller"]["m_Window"]; }
    function onOpen(s:ShopInterface):Void {
        drop(); release(); if (SwlPadCfg.num("Settings.OurShop") == 0) return;
        shop = s; at = n; tries = 0; seen = gone = false; tab = BUY; list.items = []; list.sel = list.top = 0; s.SignalCloseShop.Connect(onGone, this);
    }
    function onGone():Void { gone = true; } // handled in tick(): disconnecting inside a signal makes it skip the next listener, which may be the game's window
    function drop():Void { if (shop != undefined) { release(); old = shop; } shop = undefined; parked = false; hideTip(); }
    function release():Void { if (old != undefined) old.SignalCloseShop.Disconnect(onGone, this); old = undefined; }
    function tick():Void {
        n = getTimer(); release(); // time, not frames: the frame rate varies a lot
        var w:MovieClip = win();
        if (shop != undefined && (gone || (seen && w == undefined))) drop(); // walked away, or closed with the keyboard
        if (shop == undefined) { if (open) leave(); return; }
        if (w == undefined) { if (n - at > 2000) { SwlPadBar.say("shop: the game's window was not found, leaving it alone"); drop(); } return; }
        seen = true; if (open || parked) { w._visible = false; return; }
        if (tries < 3 && (tries == 0 || n - at >= 3000)) { tries++; at = n; host.request(9); } // again if the DLL missed it
    }
    function leave():Void { host.showScreen(0); SwlPadCfg.tap("NONE"); }
    function end():Void { // the same way out as Esc in the game's window, so the server is told and the window goes away
        var s:ShopInterface = shop; if (s == undefined) return; drop(); var w:MovieClip = win(); if (w != undefined) w._visible = true;
        var c:MovieClip = _root["shopcontroller"]; if (w != undefined && c["SlotCloseShop"] != undefined) c["SlotCloseShop"](); if (win() != undefined || w == undefined) s.CloseShop();
    }
    function show(v:Boolean):Void {
        if (v == open) return; open = v; mc._visible = v; sure = said = ""; hideTip();
        if (v) { parked = false; SwlPadArt.place(mc, W, H); still = 0; shownAt = n; redraw(); } else if (host.next == 10 && shop != undefined) parked = true; else end(); // a question from the game comes back here afterwards
    }
    function stop():Void { hideTip(); ShopInterface.SignalOpenShop.Disconnect(onOpen, this); if (win() != undefined) win()._visible = true; drop(); release(); clock.removeMovieClip(); }

    // ---- what is for sale ----
    static function count(v:Number):String { var s:String = String(v); var o:String = ""; while (s.length > 3) { o = "," + s.substr(s.length - 3) + o; s = s.substr(0, s.length - 3); } return s + o; }
    static function price(it:InventoryItem, sell:Boolean):Array { // [[currency, amount], ...]
        var o:Array = []; var a:Array = sell ? [it.m_TokenCurrencySellType1, it.m_TokenCurrencySellPrice1, it.m_TokenCurrencySellType2, it.m_TokenCurrencySellPrice2] : [it.m_TokenCurrencyType1, it.m_TokenCurrencyPrice1, it.m_TokenCurrencyType2, it.m_TokenCurrencyPrice2];
        for (var i:Number = 0; i < 4; i += 2) if (a[i] > 0 && a[i + 1] > 0) o.push([a[i], a[i + 1]]); return o;
    }
    static function told(p:Array):String { var o:Array = []; for (var i:Number = 0; i < p.length; i++) o.push(count(p[i][1]) + " " + SwlPadIcon.named(p[i][0])); return o.join("  +  "); } // the name too, so the picture gets learned
    function tag(p:Array):String { var o:Array = []; for (var i:Number = 0; i < p.length; i++) o.push((tab == BUY && have(p[i][0]) < p[i][1] ? "{#FF7A70}" : "{#}") + count(p[i][1]) + (p.length > 1 && !SwlPadIcon.ok("T" + p[i][0]) ? "" : " " + SwlPadIcon.coin(p[i][0]))); return o.join("    "); } // short, red where you have too little
    function wallet(now:Array):String { // what you have of every currency this vendor deals in, the chosen item's in full colour
        var c:Array = [_global.Enums.Token.e_Cash]; var i:Number; var j:Number; for (i = -1; i < shop.m_Items.length; i++) { var p:Array = i < 0 ? now : shop.m_Items[i] == undefined ? [] : price(shop.m_Items[i], false); for (j = 0; j < p.length && c.length < 6; j++) { var k:Number = 0; while (k < c.length && c[k] != p[j][0]) k++; if (k == c.length) c.push(p[j][0]); } }
        var o:Array = []; for (i = 0; i < c.length; i++) { var hot:Boolean = !now.length; for (j = 0; j < now.length; j++) if (now[j][0] == c[i]) hot = true; o.push((hot ? "{#}" : "{#8C8778}") + count(have(c[i])) + " " + SwlPadIcon.coin(c[i])); } return o.join("     ");
    }
    static function rarityName(it:InventoryItem):String { var e:Object = _global.Enums.ItemPowerLevel; var a:Array = [e.e_Superior, e.e_Enchanted, e.e_Rare, e.e_Epic, e.e_Legendary, e.e_Red]; var s:String; for (var i:Number = 0; i < 6; i++) if (a[i] != undefined && a[i] == it.m_Rarity) s = com.Utils.LDBFormat.LDBGetText("MiscGUI", "PowerLevel_" + (i + 1)); return s == undefined ? "" : s; }
    function have(t:Number):Number { var v:Number = Number(host.character.GetTokens(t)); return isNaN(v) ? 0 : v; }
    function afford(p:Array):Boolean { for (var i:Number = 0; i < p.length; i++) if (have(p[i][0]) < p[i][1]) return false; return true; }
    static function sellable(it:InventoryItem):Boolean { return it.m_CanBuy == undefined || it.m_CanBuy; } // undefined means there is no restriction
    static function precious(it:InventoryItem):Boolean { var e:Object = _global.Enums.ItemPowerLevel; var r:Number = it.m_Rarity; return r != undefined && (r == e.e_Enchanted || r == e.e_Rare || r == e.e_Epic || r == e.e_Legendary || r == e.e_Red); }
    function costly(p:Array):Boolean { for (var i:Number = 0; i < p.length; i++) if (p[i][0] != _global.Enums.Token.e_Cash || p[i][1] * 10 > have(p[i][0])) return true; return false; } // special currency, or over a tenth of the money
    function pages():Number { return shop.IsVendorSellOnly() ? 1 : 3; } // "sell only": the vendor sells and does not buy
    function gather():Array {
        var o:Array = []; var i:Number; var it:InventoryItem;
        if (tab == BUY) for (i = 0; i < shop.m_Items.length; i++) { it = shop.m_Items[i]; if (it == undefined) continue; var ok:Boolean = sellable(it) && it.m_CanUse != false && afford(price(it, false)); if (!picky || ok) add(o, it, "b"); }
        else { var inv:Inventory = tab == SELL ? host.bag : sold; for (i = 0; i < inv.GetMaxItems(); i++) { it = inv.GetItemAt(i); if (it != undefined && (tab == BACK || price(it, true).length)) add(o, it, tab == SELL ? "s" : "u", i); } }
        return o;
    }
    function add(o:Array, it:InventoryItem, k:String, pos:Number):Void {
        var p:Array = price(it, tab != BUY); var t:String = it.m_Name == undefined ? "..." : it.m_Name; if (pos == undefined) pos = it.m_InventoryPos; if (it.m_StackSize > 1) t += "  x" + it.m_StackSize; if (tab == BUY && it.m_MaxBuyLimit > 0) t += "  (" + it.m_BuyLimit + "/" + it.m_MaxBuyLimit + ")";
        o.push({id:k + pos, pos:pos, item:it, price:p, name:t, coins:tag(p), cost:told(p), colour:tab == BUY && it.m_CanUse == false ? 0xE08A80 : SwlPadBag.rarity(it), dim:tab == BUY && !sellable(it), icon:SwlPadBar.path(it.m_Icon)});
    }

    // ---- controller ----
    function press(b:Number):Void {
        if (shop == undefined || (b == SwlPadMenu.CROSS && n - shownAt < 350)) return; // not the press that opened the shop
        var asked:String = sure; var when:Number = sureAt; sure = said = "";
        if (b == SwlPadMenu.L1 || b == SwlPadMenu.R1) { var c:Number = pages(); tab = (tab + (b == SwlPadMenu.L1 ? c - 1 : 1)) % c; list.items = []; list.sel = list.top = 0; }
        else if (b == SwlPadMenu.TRIANGLE) { if (tab == BUY) picky = !picky; }
        else if (b == SwlPadMenu.LEFT || b == SwlPadMenu.RIGHT) { list.sel = Math.max(0, Math.min(list.items.length - 1, list.sel + (b == SwlPadMenu.LEFT ? -list.rows : list.rows))); }
        else if (b == SwlPadMenu.CROSS) { trade(asked, when); redraw(); return; }
        else if (b != SwlPadMenu.SQUARE) list.move(b); // Square only takes back a question
        still = 0; hideTip(); redraw();
    }
    function trade(asked:String, when:Number):Void {
        list.set(gather()); var e:Object = list.current(); if (e == undefined) return; var it:InventoryItem = e.item; var key:String = e.id + it.m_Name;
        if (tab == BUY && !sellable(it)) { said = "This vendor does not sell this to you."; return; } if (tab == BUY && !afford(e.price)) { said = "You cannot afford this."; return; }
        if (tab == BUY ? costly(e.price) || it.m_CanUse == false : tab == BACK ? costly(e.price) : precious(it)) if (asked != key) { sure = key; sureAt = n; return; } else if (n - when < 250) { sure = key; sureAt = when; return; } // a double press is not an answer
        hideTip(); still = 0;
        if (tab == BUY) shop.BuyItem(e.pos); else if (tab == SELL) shop.SellItem(host.bag.GetInventoryID(), e.pos); else shop["UndoSell"](e.pos); // the declaration leaves out the position the game passes
    }
    function redraw():Void {
        if (!open || shop == undefined) return; if (tab >= pages()) tab = BUY; list.set(gather()); tabs["ends"][0]._visible = tabs["ends"][1]._visible = pages() > 1; for (var t:Number = 0; t < 3; t++) { tabs[t]._visible = t < pages(); SwlPadArt.lit(tabs[t], t == tab); }
        var e:Object = list.current(); var it:InventoryItem = e.item; var asking:Boolean = e != undefined && sure == e.id + it.m_Name; if (!asking) sure = ""; var verb:String = tab == BUY ? "buy" : tab == SELL ? "sell" : "buy back"; money.text = wallet(e == undefined ? [] : e.price); note.text = tab != BUY ? "" : picky ? "What you can use and afford" : list.items.length + " items"; note.textColor = picky ? 0xFFD24A : 0x8FA3BD;
        name.text = e == undefined ? (tab == BUY ? (picky ? "Nothing here you can use and afford" : "Nothing for sale") : tab == SELL ? "Nothing this vendor would buy" : "Nothing sold yet") : it.m_Name == undefined ? "..." : it.m_Name; name.textColor = e == undefined ? 0x8FA3BD : SwlPadBag.rarity(it); name._x = e == undefined ? 24 : 92;
        cell.mc._visible = e != undefined; if (e != undefined) { host.setIcon(cell, e.icon); cell.count.text = it.m_StackSize > 1 ? String(it.m_StackSize) : ""; if (name.textColor != cell.colour) { cell.colour = name.textColor; cell.edge.clear(); SwlPadArt.ring(cell.edge, 0, 0, SwlPadBar.SIZE, SwlPadBar.SIZE, 5, 2, cell.colour, 90); } }
        grade.text = e == undefined ? "" : rarityName(it) + (it.m_Rank > 1 ? "   Level " + it.m_Rank : ""); grade.textColor = name.textColor; cost.text = e == undefined ? "" : e.cost == "" ? "Free" : (tab == SELL ? "You get  " : "Costs  ") + e.cost;
        var why:Array = []; if (e != undefined && tab == BUY) { if (!sellable(it)) why.push("Not for sale to you."); else for (var i:Number = 0; i < e.price.length; i++) { var gap:Number = e.price[i][1] - have(e.price[i][0]); if (gap > 0) why.push("You need " + count(gap) + " " + SwlPadIcon.coin(e.price[i][0]) + " more."); } if (it.m_CanUse == false) why.push("You cannot use this."); }
        var no:Boolean = why.length > 0; if (tab == BUY && it.m_MaxBuyLimit > 0) why.push("Limit " + it.m_BuyLimit + " / " + it.m_MaxBuyLimit + "."); info.text = said != "" ? said : asking ? "Press Cross again to " + verb + " this" + (tab == BUY && it.m_CanUse == false ? ", though you cannot use it." : ".") : why.join("  ");
        info.textColor = asking ? 0xFFD24A : said != "" || no ? 0xFF9A8A : 0xB4C2D6;
        help.text = (e == undefined ? "" : "Cross: " + verb + "     ") + (asking ? "Square: no     " : "") + (tab == BUY ? "Triangle: " + (picky ? "show everything" : "only what I can use and afford") + "     " : "") + "Circle: leave";
    }
    function showTip():Void { // the game's own tooltip, as in the bag window
        var T:Object = _global.com.GameInterface.Tooltip; var e:Object = list.current(); if (T.TooltipManager == undefined || T.TooltipDataProvider == undefined || e == undefined) return;
        var d:Object = tab == BUY ? T.TooltipDataProvider.GetACGItemTooltip(e.item.m_ACGItem, e.item.m_Rank) : T.TooltipDataProvider.GetInventoryItemTooltip(tab == SELL ? host.bag.GetInventoryID() : sold.GetInventoryID(), e.pos); if (d != undefined) tip = T.TooltipManager.GetInstance().ShowTooltip(mc, T.TooltipInterface.e_OrientationHorizontal, 0, d);
    }
    function hideTip():Void { if (tip != undefined) tip.Close(); tip = undefined; }
    function frame():Void { still++; if (still == 9 && shop != undefined) showTip(); if (host.tick % 12 == 0) { var was:String = list.current().id + list.current().item.m_Name; redraw(); if (was != list.current().id + list.current().item.m_Name) { hideTip(); still = 0; } } } // the list moved under the selection
}
