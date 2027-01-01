// Vendor window: opens by itself with the game's shop, shows the same shop object, and closes it through the game's own window.
import com.GameInterface.ShopInterface;
import com.GameInterface.Inventory;
import com.GameInterface.InventoryItem;
import com.Utils.ID32;
class SwlPadShop {
    static var W:Number = 600; static var H:Number = 486; static var BUY:Number = 0; static var SELL:Number = 1; static var BACK:Number = 2; static var TABS:Array = ["Buy", "Sell", "Buy back"];
    var mc:MovieClip; var host:SwlPadBar; var open:Boolean; var n:Number; var at:Number; var tries:Number; var seen:Boolean; var gone:Boolean; var parked:Boolean; var given:Boolean; var shop:ShopInterface; var old:ShopInterface; var sold:Inventory;
    var tab:Number; var tabs:Array; var list:SwlPadList; var money:SwlPadHint; var note:TextField; var detail:SwlPadDetail; var ask:SwlPadAsk; var help:SwlPadHint; var said:String; var picky:Boolean; var tip:Object; var still:Number; var shownAt:Number;

    function SwlPadShop(m:MovieClip, b:SwlPadBar) {
        mc = m; host = b; open = false; n = getTimer(); seen = gone = parked = picky = given = false; tab = BUY; tabs = []; said = ""; still = 0; mc._visible = false;
        back_(); ShopInterface.SignalOpenShop.Connect(onOpen, this);
        SwlPadRota.add(b, "shopclock", this, false);
    }
    var made:Boolean; function make():Void { // the parts of the window: one window a frame soon after the start, see SwlPadLater, or at once when it is opened before that
        made = true; var b:SwlPadBar = host; SwlPadArt.panel(mc, W, H, "Shop"); money = new SwlPadHint(mc, "money", 110, 13, W - 134, 14, "right", false, SwlPadArt.COIN);
        tabs = SwlPadArt.strip(mc, "tab", 24, 44, 360, 5, TABS); note = SwlPadArt.text(mc, "note", 390, 48, W - 414, 13, "right", false, SwlPadArt.FAINT);
        list = new SwlPadList(mc, "list", b, 22, 78, W - 48, 9, 30, 210, 14); detail = new SwlPadDetail(mc, "detail", b, 14, 355, W - 28); ask = detail.ask; help = new SwlPadHint(mc, "help", 14, H - 31, W - 28, 13, "center", false, SwlPadArt.SOFT);
    }

    // ---- following the game's shop ----
    static function win():MovieClip { return _root["shopcontroller"]["m_Window"]; }
    function back_():Void { sold = SwlPadCells.store(undefined, _global.Enums.InvType.e_Type_GC_BuybackInventory, host.me); }
    function onOpen(s:ShopInterface):Void {
        if (SwlPadRest.asked) return;
        back_();
        drop(); release(); if (SwlPadCfg.num("Settings.OurShop") == 0) return;
        SwlPadRota.wake(); shop = s; at = n = getTimer(); tries = 0; seen = gone = false; tab = BUY; list.items = []; list.sel = list.top = 0; s.SignalCloseShop.Connect(onGone, this);
    }
    function onGone():Void { gone = true; } // handled in tick(): disconnecting inside a signal makes it skip the next listener, which may be the game's window
    function drop():Void { if (shop != undefined) { release(); old = shop; } shop = undefined; parked = given = false; hideTip(); }
    function release():Void { if (old != undefined) old.SignalCloseShop.Disconnect(onGone, this); old = undefined; }
    function rests():Boolean { return !open && shop == undefined && old == undefined; } // see SwlPadRota
    function tick():Void {
        n = getTimer(); release(); // time, not frames: the frame rate varies a lot
        var w:MovieClip = win();
        if (shop != undefined && (gone || (seen && w == undefined))) drop(); // walked away, or closed with the keyboard
        if (shop == undefined) { if (open) leave(); return; }
        if (w == undefined) { if (n - at > 2000) { SwlPadBar.say("shop: the game's window was not found, leaving it alone"); drop(); } return; }
        seen = true; if (given) return; if (open || parked) { w._visible = false; return; }
        if (tries < 3 && (tries == 0 || n - at > 2999)) { tries++; at = n; host.request(9); } // again if the DLL missed it
    }
    function leave():Void { host.showScreen(0); SwlPadCfg.tap("NONE"); }
    function hand():Void { var w:MovieClip = win(); if (w == undefined) return; given = true; w._visible = true; leave(); } // the game's own window, where things can be tried on; the trade goes on there until it is closed
    function end():Void { // the same way out as Esc in the game's window, so the server is told and the window goes away
        var s:ShopInterface = shop; if (s == undefined) return; drop(); var w:MovieClip = win(); if (w != undefined) w._visible = true;
        var c:MovieClip = _root["shopcontroller"]; if (w != undefined && c["SlotCloseShop"] != undefined) c["SlotCloseShop"](); if (win() != undefined || w == undefined) s.CloseShop();
    }
    function show(v:Boolean):Void {
        if (v == open) return; if (v && !made) make(); open = v; mc._visible = v; ask.no(); ask.touch(); said = ""; hideTip();
        if (v) { parked = false; SwlPadArt.place(mc, W, H); SwlPadTipAt.room(mc, W, 1); still = 0; shownAt = n; redraw(); } else if (host.next == 10 && shop != undefined) parked = true; else if (!given) end(); // a question from the game comes back here afterwards
    }
    function stop():Void { hideTip(); ShopInterface.SignalOpenShop.Disconnect(onOpen, this); if (win() != undefined) win()._visible = true; drop(); release(); SwlPadRota.end(this); }

    // ---- what is for sale ----
    static function count(v:Number):String { return SwlPadQuestData.number(v); }
    static function price(it:InventoryItem, sell:Boolean):Array { // [[currency, amount], ...]
        var o:Array = []; var a:Array = sell ? [it.m_TokenCurrencySellType1, it.m_TokenCurrencySellPrice1, it.m_TokenCurrencySellType2, it.m_TokenCurrencySellPrice2] : [it.m_TokenCurrencyType1, it.m_TokenCurrencyPrice1, it.m_TokenCurrencyType2, it.m_TokenCurrencyPrice2];
        for (var i:Number = 0; i < 4; i += 2) if (a[i] > 0 && a[i + 1] > 0) o.push([a[i], a[i + 1]]); return o;
    }
    static function told(p:Array):String { var o:Array = []; for (var i:Number = 0; i < p.length; i++) o.push(count(p[i][1]) + " " + SwlPadIcon.named(p[i][0])); return o.join("  +  "); } // the name too, so the picture gets learned
    function tag(p:Array):String { var o:Array = []; for (var i:Number = 0; i < p.length; i++) o.push((tab == BUY && have(p[i][0]) < p[i][1] ? "{#" + SwlPadArt.BAD.toString(16) + "}" : "{#}") + count(p[i][1]) + (p.length > 1 && !SwlPadIcon.ok("T" + p[i][0]) ? "" : " " + SwlPadIcon.coin(p[i][0]))); return o.join("    "); } // short, red where you have too little
    function wallet(now:Array):String { // what you have of every currency this vendor deals in, the chosen item's in full colour
        var c:Array = [_global.Enums.Token.e_Cash]; var i:Number; var j:Number; for (i = -1; i < shop.m_Items.length; i++) { var p:Array = i < 0 ? now : shop.m_Items[i] == undefined ? [] : price(shop.m_Items[i], false); for (j = 0; j < p.length && c.length < 6; j++) { var k:Number = 0; while (k < c.length && c[k] != p[j][0]) k++; if (k == c.length) c.push(p[j][0]); } }
        var o:Array = []; for (i = 0; i < c.length; i++) { var hot:Boolean = !now.length; for (j = 0; j < now.length; j++) if (now[j][0] == c[i]) hot = true; o.push((hot ? "{#}" : "{#" + SwlPadArt.FAINT.toString(16) + "}") + count(have(c[i])) + " " + SwlPadIcon.coin(c[i])); } return o.join("     ");
    }
    static function rarityName(it:InventoryItem):String { var e:Object = _global.Enums.ItemPowerLevel; var a:Array = [e.e_Superior, e.e_Enchanted, e.e_Rare, e.e_Epic, e.e_Legendary, e.e_Red]; var s:String; for (var i:Number = 0; i < 6; i++) if (a[i] != undefined && a[i] == it.m_Rarity) s = com.Utils.LDBFormat.LDBGetText("MiscGUI", "PowerLevel_" + (i + 1)); return s == undefined ? "" : s; }
    function have(t:Number):Number { var v:Number = Number(host.character.GetTokens(t)); return isNaN(v) ? 0 : v; }
    function afford(p:Array):Boolean { for (var i:Number = 0; i < p.length; i++) if (have(p[i][0]) < p[i][1]) return false; return true; }
    static function sellable(it:InventoryItem):Boolean { return it.m_CanBuy == undefined || it.m_CanBuy; } // undefined means there is no restriction
    static function precious(it:InventoryItem):Boolean { var e:Object = _global.Enums.ItemPowerLevel; var r:Number = it.m_Rarity; return r != undefined && (r == e.e_Enchanted || r == e.e_Rare || r == e.e_Epic || r == e.e_Legendary || r == e.e_Red); }
    static function valued(it:Object):Boolean { var k:Number = SwlPadCraft.kind(it); return it.m_HasRemovablePrefix == true || it.m_HasRemovableSuffix == true || (k > 0 && k < 5 && (it.m_XP > 1 || it.m_Rank > 1 || SwlPadCraftFacts.inSet(it))); } // work has gone into it, or a saved build needs it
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
        o.push({id:k + pos, pos:pos, item:it, price:p, name:t, coins:tag(p), cost:told(p), colour:tab == BUY && it.m_CanUse == false ? SwlPadArt.BAD : SwlPadBag.rarity(it), dim:tab == BUY && !sellable(it), icon:SwlPadBar.path(it.m_Icon), edge:SwlPadSlot.frameOf(it), line:it.m_ColorLine});
    }

    // ---- one step back ----
    function deep():Boolean { return open && ask.open(); }
    function back():Void { ask.no(); said = ""; redraw(); }

    // ---- controller ----
    function key(e:Object):String { return e == undefined ? "" : tab + e.id + SwlPadCells.sig(e.item) + e.cost; } // the thing, its place and its price
    function no(s:String):Void { said = s; SwlPadSound.play("refuse"); }
    function press(b:Number):Void {
        if (shop == undefined || (b == SwlPadMenu.CROSS && n - shownAt < 350)) return; // not the press that opened the shop
        ask.touch(); if (ask.look()) { no(SwlPadAsk.CHANGED); redraw(); return; } if (ask.press(b)) { redraw(); return; } said = "";
        if (b == 7) { hand(); return; } if (b == SwlPadMenu.L1 || b == SwlPadMenu.R1) { var c:Number = pages(); tab = (tab + (b == SwlPadMenu.L1 ? c - 1 : 1)) % c; list.items = []; list.sel = list.top = 0; }
        else if (b == SwlPadMenu.TRIANGLE) { if (tab == BUY) picky = !picky; }
        else if (b == SwlPadMenu.LEFT || b == SwlPadMenu.RIGHT) { list.sel = Math.max(0, Math.min(list.items.length - 1, list.sel + (b == SwlPadMenu.LEFT ? -list.rows : list.rows))); }
        else if (b == SwlPadMenu.CROSS) { trade(); redraw(); return; } else list.move(b);
        still = 0; hideTip(); redraw();
    }
    static function verb(t:Number):String { return t == BUY ? "buy" : t == SELL ? "sell" : "buy back"; }
    static function all(it:Object):String { return it.m_StackSize > 1 ? " all " + it.m_StackSize : " this"; }
    function now():Object { list.set(gather()); return list.current(); }
    function trade():Void {
        var e:Object = now(); if (e == undefined) return; var it:InventoryItem = e.item; var k:String = key(e); if (!ask.steady(k)) { no(SwlPadAsk.CHANGED); return; }
        if (tab == BUY && !sellable(it)) { no("This vendor does not sell this to you."); return; } if (tab == BUY && !afford(e.price)) { no("You cannot afford this."); return; }
        if (!(tab == BUY ? costly(e.price) || it.m_CanUse == false : tab == BACK ? costly(e.price) : precious(it) || valued(it))) { go(e); return; } var self:SwlPadShop = this;
        ask.ask("Cross again: " + verb(tab) + (tab == BUY && !(it.m_StackSize > 1) ? " this" : all(it)) + (e.price.length ? " for " + tag(e.price) + "{#}" : "") + (tab == BUY && it.m_CanUse == false ? ", though you cannot use it" : ""), function():String { return self.key(self.now()); }, function():Void { self.go(self.list.current()); });
    }
    function go(e:Object):Void { // e has just been looked up
        if (shop == undefined || (tab == BUY && !afford(e.price))) return; hideTip(); still = 0; SwlPadSound.play("done");
        if (tab == BUY) shop.BuyItem(e.pos); else if (tab == SELL) shop.SellItem(host.bag.GetInventoryID(), e.pos); else shop["UndoSell"](e.pos); // the declaration leaves out the position the game passes
    }
    function redraw():Void {
        if (!open || shop == undefined) return; if (tab > pages() - 1) { tab = BUY; ask.lost(); list.items = []; list.sel = list.top = 0; } var e:Object = now(); ask.saw(key(e)); tabs["ends"][0]._visible = tabs["ends"][1]._visible = pages() > 1; for (var t:Number = 0; t < 3; t++) { tabs[t]._visible = t < pages(); SwlPadArt.lit(tabs[t], t == tab); }
        var it:InventoryItem = e.item; money.text = wallet(e == undefined ? [] : e.price); SwlPadArt.label(note, tab != BUY ? "" : picky ? "What you can use and afford" : list.items.length + " items"); note.textColor = picky ? SwlPadArt.TEXT : SwlPadArt.FAINT;
        var why:Array = []; if (e != undefined && tab == BUY) { if (!sellable(it)) why.push("Not for sale to you."); else for (var i:Number = 0; i < e.price.length; i++) { var gap:Number = e.price[i][1] - have(e.price[i][0]); if (gap > 0) why.push("You need " + count(gap) + " " + SwlPadIcon.coin(e.price[i][0]) + " more."); } if (it.m_CanUse == false) why.push("You cannot use this."); }
        var s:String = why.join("  "); if (s != "") s = SwlPadDetail.red(s); if (tab == BUY && it.m_MaxBuyLimit > 0) s += (s == "" ? "" : "  ") + "Limit " + it.m_BuyLimit + " / " + it.m_MaxBuyLimit + "."; else if (tab != BUY && it.m_StackSize > 1) s = it.m_StackSize + " in this stack.";
        detail.show(it, e == undefined ? (tab == BUY ? (picky ? "Nothing here that you can use and afford" : "Nothing for sale") : tab == SELL ? "Nothing in your bags that this vendor buys" : "Nothing sold here yet") : it.m_Name == undefined ? "..." : it.m_Name, SwlPadDetail.quality(it), e == undefined ? "" : e.cost == "" ? "Free" : (tab == SELL ? "You get  " : "Costs  ") + e.cost, s, said, true);
        help.text = ask.open() ? host.helpAsk(verb(tab)) : host.help([e == undefined ? "" : "Cross: " + verb(tab), tab == BUY ? "Triangle: " + (picky ? "show everything" : "only what I can use and afford") : "", "R3: the game's window"]);
    }
    function showTip():Void { // the game's own tooltip, as in the bag window
        var T:Object = _global.com.GameInterface.Tooltip; var e:Object = list.current(); if (T.TooltipManager == undefined || T.TooltipDataProvider == undefined || e == undefined) return;
        var d:Object = tab == BUY ? T.TooltipDataProvider.GetACGItemTooltip(e.item.m_ACGItem, e.item.m_Rank) : T.TooltipDataProvider.GetInventoryItemTooltip(tab == SELL ? host.bag.GetInventoryID() : sold.GetInventoryID(), e.pos); if (d != undefined) tip = SwlPadTipAt.beside(SwlPadLinks.stay(T.TooltipManager.GetInstance().ShowTooltip(mc, T.TooltipInterface.e_OrientationHorizontal, 0, SwlPadGuide.item(d))), mc, W, H);
    }
    function hideTip():Void { if (tip != undefined) tip.Close(); tip = undefined; }
    function frame():Void {
        still++; if (still == 9 && shop != undefined && !ask.open()) showTip(); if (host.tick % 6 == 0 && ask.look()) { no(SwlPadAsk.CHANGED); redraw(); }
        if (host.tick % 12 == 0) { var was:String = ask.seen; redraw(); if (was != ask.seen) { hideTip(); still = 0; } } // the list moved under the selection
    }
}
