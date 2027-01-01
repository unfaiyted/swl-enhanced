// Controller bag window: browse, use or equip, move, split, and put items on the cross hotbar or make them quick items. The last page is the bag for mission items.
import com.GameInterface.InventoryItem;
class SwlPadBag {
    static var W:Number = 522; static var H:Number = 502; static var TABS:Array = ["All", "Usable", "Gear", "Other", "Mission"]; static var NONE:Array = ["No bags to show", "Nothing here that you can use", "No weapons, talismans or gadgets here", "Nothing else in your bags", "No mission items at the moment"]; static var MISSION:Number = 4;
    var mc:MovieClip; var host:SwlPadBar; var open:Boolean; var tab:Number; var tabs:Array; var grid:SwlPadCells; var moving:Object; var placing:Boolean; var about:Object; var said:String; var bad:Boolean; var calm:Boolean; // moving, about: {pos, kind} of what is carried, and of what the menu is about
    var detail:SwlPadDetail; var ask:SwlPadAsk; var help:SwlPadHint; var room:TextField; var money:SwlPadHint; var tip:Object; var still:Number; var pick:SwlPadPick; var split:SwlPadSplit; var more:SwlPadMore; var marks:Object; // marks: what is new, see SwlPadFresh

    function SwlPadBag(m:MovieClip, b:SwlPadBar) {
        mc = m; host = b; open = placing = bad = false; tab = 0; said = ""; still = 0; mc._visible = false;
    }
    var made:Boolean; function make():Void { // the parts of the window, when it is opened for the first time: the client goes through all there are, also hidden ones
        made = true; var b:SwlPadBar = host; SwlPadArt.panel(mc, W, H, "Bags"); room = SwlPadArt.text(mc, "room", 80, 15, 160, 13, "left", false, SwlPadArt.FAINT); money = new SwlPadHint(mc, "money", W - 282, 14, 258, 13, "right", false, SwlPadArt.COIN); tabs = SwlPadArt.strip(mc, "tab", 24, 44, W - 48, 5, TABS);
        grid = new SwlPadCells(mc, "grid", b, 27, 82, 10, 6, this); detail = new SwlPadDetail(mc, "detail", b, 14, 371, W - 28); ask = detail.ask; more = new SwlPadMore(b, ask); help = new SwlPadHint(mc, "help", 14, H - 31, W - 28, 13, "center", false, SwlPadArt.SOFT); pick = new SwlPadPick(mc, "pick", b, W - 12, H - 36); split = new SwlPadSplit(mc, "split", b, W - 12, H - 36);
    }
    function show(v:Boolean):Void {
        if (v == open) return; if (v && !made) make(); if (!v) { SwlPadFresh.take(host); marks = undefined; } open = v; mc._visible = v; settle(); say(""); hideTip(); split.drop(); if (v) { SwlPadArt.place(mc, W, H); SwlPadTipAt.room(mc, W, 1); still = 0; ask.touch(); mark(); redraw(); }
    }
    function bag():com.GameInterface.Inventory { // mission items have a bag of their own
        return tab == MISSION ? host.quest : host.bag;
    }
    function settle():Void { moving = undefined; if (placing) host.edit(false); placing = false; pick.hide(); ask.no(); }
    static function kind(it:Object):Number { // 2 gear, otherwise 0
        var t:Object = _global.Enums.ItemType; var y:Number = it.m_ItemType; return y == t.e_ItemType_Weapon || y == t.e_ItemType_Chakra || y == t.e_ItemType_Gadget || y == t.e_ItemType_AegisWeapon || y == t.e_ItemType_AegisShield || y == t.e_ItemType_AegisGeneric || y == t.e_ItemType_AegisSpecial ? 2 : 0;
    }
    function page(it:Object, pos:Number):Number { return kind(it) == 2 ? 2 : bag().CanAddItemToShortcuts(pos) ? 1 : 3; }
    function mark():Void { marks = SwlPadFresh.marks(host, bag()); }
    function gather():Array { // bag positions to show; "All" has the empty spaces too: between the things in the bag's own order, else after them
        var how:Number = order(); if (tab == 0 && how == 0) return undefined; var n:Number = bag().GetMaxItems(); var a:Array = []; var none:Array = []; for (var i:Number = 0; i < n; i++) { var it:Object = bag().GetItemAt(i); if (it == undefined && tab == 0) none.push(i); if (it != undefined && (tab == 0 || tab == MISSION || page(it, i) == tab)) a.push(i); }
        a = SwlPadCells.sorted(bag(), a, how == 0 ? 3 : how == 4 ? 1 : how); if (how != 4) return a.concat(none); var first:Array = []; var rest:Array = []; for (var j:Number = 0; j < a.length; j++) if (SwlPadFresh.has(marks, a[j], bag().GetItemAt(a[j]))) first.push(a[j]); else rest.push(a[j]); return first.concat(rest).concat(none);
    }
    static var ORDERS:Array = ["", ", by kind", ", by rarity", ", by name", ", new first"]; static function order():Number { return SwlPadCfg.num("HUD.BagSort"); } // 0: as things lie in the bag. Only the view is sorted, nothing is moved
    static function idOf(it:Object):Number { var id:Number = it.m_ACGItem.m_TemplateID0; return id > 0 && id < 1073741824 ? id : 0; }
    function still_(o:Object):Boolean { return o != undefined && SwlPadCells.kind(bag().GetItemAt(o.pos)) == o.kind; } // is it still there?
    function say(s:String, no:Boolean):Void { said = s; bad = no == true; calm = false; if (bad) SwlPadSound.play("refuse"); }
    function remark(s:String):Void { say(s); calm = true; } // nothing was done and nothing refused

    // ---- one step back ----
    function deep():Boolean { return open && (placing || moving != undefined || split.open || pick.open || ask.open()); }
    function back():Void { say(""); if (ask.open()) ask.no(); else if (split.open) split.hide(); else if (pick.open) pick.hide(); else settle(); still = 0; redraw(); }

    // ---- controller ----
    function press(b:Number):Void {
        var it:Object = grid.item(); if (SwlPadFresh.has(marks, grid.pos(), it)) SwlPadFresh.looked(it); press_(b); mark(); redraw();
    }
    function press_(b:Number):Void {
        ask.touch(); if (ask.look()) { say(SwlPadAsk.CHANGED, true); redraw(); return; } if (ask.press(b)) { still = 0; redraw(); return; } say("");
        if (placing) {
            if (host.arrange(b)) {} else if (b == SwlPadMenu.CROSS) { host.put(host.cursor, "ITEM" + about.id); settle(); say("Placed on the hotbar."); SwlPadSound.play("done"); } else if (b == SwlPadMenu.SQUARE) settle();
            redraw(); return;
        }
        if (split.open) { split.press(b); still = 0; heard(); redraw(); return; }
        if (pick.open && (b == SwlPadMenu.L1 || b == SwlPadMenu.R1)) pick.hide(); if (pick.open) { chosen(pick.press(b)); still = 0; redraw(); return; }
        if (b == SwlPadMenu.L1 || b == SwlPadMenu.R1) { tab = (tab + (b == SwlPadMenu.L1 ? TABS.length - 1 : 1)) % TABS.length; grid.sel = grid.top = 0; moving = undefined; } else if (b == SwlPadMenu.R2 && moving == undefined) { SwlPadCfg.change("HUD.BagSort", String((order() + 1) % 5)); grid.sel = grid.top = 0; } else if (b == SwlPadMenu.L2 && moving == undefined && tab != MISSION) { more.offer(host.bag, "bag"); extra(); } else if (!grid.move(b)) act(b);
        still = 0; hideTip(); redraw();
    }
    function act(b:Number):Void {
        var it:Object = grid.item(); var pos:Number = grid.pos(); if (moving != undefined && b == SwlPadMenu.SQUARE) { moving = undefined; return; } if (it == undefined && moving == undefined) return; if (!ask.steady(grid.key())) { say(SwlPadAsk.CHANGED, true); return; } if (split.busy()) { remark("One moment, the game is still splitting."); return; }
        if (moving != undefined) { var o:Object = moving; moving = undefined; if (pos == o.pos) return; if (!still_(o)) { say("What you were moving is not there any more.", true); return; } bag().AddItem(bag().GetInventoryID(), o.pos, pos); return; }
        if (b == SwlPadMenu.SQUARE) { menu(it, pos); return; } if (it.m_Locked == true) { say("This is locked at the moment.", true); return; } // the game's own bags leave locked things alone too
        if (b == SwlPadMenu.TRIANGLE) carry(pos); else if (b == SwlPadMenu.CROSS) use(it, pos);
    }
    function use(it:Object, pos:Number):Void {
        if (kind(it) != 2 && tab != MISSION) SwlPadOpened.begin(it, false); if (tab == MISSION || kind(it) != 2 || it.m_IsBoundToPlayer) { bag().UseItem(pos); return; } var self:SwlPadBag = this; var B:Object = bag(); ask.ask("Cross again: equip this, which may bind it to you", function():String { return SwlPadCells.sig(B.GetItemAt(pos)); }, function():Void { B.UseItem(pos); });
    }
    function carry(pos:Number):Void { if (tab != 0 || order() != 0) { say(tab != 0 ? "Moving works on the page All." : "Moving works in the bag's own order. {R2} changes the order.", true); return; } moving = {pos:pos, kind:SwlPadCells.kind(bag().GetItemAt(pos))}; }
    function menu(it:Object, pos:Number):Void { // what else can be done with it, beside its cell
        var a:Array = []; var x = it; var k:Number = SwlPadCraft.kind(x); var own:Boolean = tab != MISSION; var can:Boolean = bag().CanAddItemToShortcuts(pos); if (can && idOf(it)) a.push({id:"bar", name:"Put on the hotbar"}); if (own && k > 0) a.push({id:"craft", name:k == 5 ? "Use for crafting" : "Upgrade"}); if (tab == 0 && order() == 0) a.push({id:"move", name:"Move"}); if (own && it.m_StackSize > 1) a.push({id:"split", name:"Split"}); if (can) a.push({id:"quick", name:"Quick item..."}); if (SwlPadLinks.can(it)) a.push({id:"chat", name:"Show in chat"});
        if (!a.length) { say("There is nothing more to do with this.", true); return; } about = {pos:pos, kind:SwlPadCells.kind(it), id:idOf(it)}; var c:MovieClip = grid.clip(); pick.show(grid.mc._x + c._x + SwlPadBar.SIZE + 8, grid.mc._y + c._y, it.m_Name, a);
    }
    function chosen(k:String):Void {
        if (k == "" || k == undefined) return; if (!still_(about)) { say(SwlPadAsk.CHANGED, true); return; } var c:MovieClip = grid.clip();
        if (k == "quick") { pick.show(grid.mc._x + c._x + SwlPadBar.SIZE + 8, grid.mc._y + c._y, "Make it quick item", SwlPadQuick.rows(bag().GetInventoryID(), about.pos)); return; } if (k == "q9") { SwlPadQuick.off(bag().GetInventoryID(), about.pos); return; }
        if (k.length == 2 && k.charAt(0) == "q") { SwlPadQuick.put(Number(k.charAt(1)), bag().GetInventoryID(), about.pos, bag().GetItemAt(about.pos).m_Name); return; }
        if (k == "chat") { inChat(bag().GetItemAt(about.pos)); return; } if (k == "bar") { placing = true; host.edit(true); } else if (k == "move") carry(about.pos); else if (k == "craft") SwlPadCraft.start(bag(), about.pos); else if (k == "split") { split.start(bag(), about.pos, grid.mc._x + c._x + SwlPadBar.SIZE + 8, grid.mc._y + c._y); heard(); }
    }
    function inChat(it:Object):Void { if (it == undefined || deep()) return; var why:String = SwlPadLinks.share(host, it); say(why == "" ? "It is in your chat line. Write what you like and send it." : why, why != ""); redraw(); }
    function extra():Void { if (more.told != "") { say(more.told, more.bad); calm = more.calm; more.told = ""; } }
    function heard():Void { var s:String = split.told(); if (s != "") { said = s; bad = split.bad; calm = false; } }

    // ---- drawing ----
    function shade(pos:Number):Number { return moving.pos == pos ? 45 : 100; }
    function redraw():Void {
        if (!open) return; for (var t:Number = 0; t < TABS.length; t++) SwlPadArt.lit(tabs[t], t == tab); grid.draw(bag(), true, gather()); ask.saw(grid.key()); SwlPadArt.label(room, SwlPadCells.room(bag()) + (marks.n > 0 ? ", " + marks.n + " new" + (order() == 4 ? " first" : ORDERS[order()]) : ORDERS[order()]));
        var s:Object = placing ? bag().GetItemAt(about.pos) : moving != undefined ? bag().GetItemAt(moving.pos) : grid.item(); var plain:Boolean = !placing && moving == undefined; var a:Array = []; if (plain && s.m_StackSize > 1) a.push(s.m_StackSize + " in this stack."); if (plain && kind(s) == 2 && s.m_IsBoundToPlayer == false) a.push("Not bound to you yet."); if (plain && onBar(idOf(s))) a.push("On your hotbar."); var q:Number = plain && s != undefined ? SwlPadQuick.of(bag().GetInventoryID(), grid.pos()) : -1; if (q > -1) a.push("Quick item " + (q + 1) + ".");
        detail.show(s, s == undefined ? (grid.most ? "Empty space" : NONE[tab]) : s.m_Name, SwlPadDetail.quality(s), plain && s.m_TokenCurrencySellType1 > 0 && s.m_TokenCurrencySellPrice1 > 0 ? "Sells for  " + SwlPadShop.count(s.m_TokenCurrencySellPrice1) + " " + SwlPadIcon.coin(s.m_TokenCurrencySellType1) : "",
            placing ? "Choose a hotbar slot below. Whatever is there is replaced." : moving != undefined ? "Go to the space where it should go." : a.join("  "), said, bad, undefined, calm);
        var T:Object = _global.Enums.Token; var c:Array = [T.e_Cash, T.e_Premium_Token]; var o:Array = []; for (var m:Number = 0; m < 2; m++) { var v:Number = Number(host.character.GetTokens(c[m])); if (c[m] != undefined && !isNaN(v)) o.push(SwlPadShop.count(v) + " " + SwlPadIcon.coin(c[m])); } money.text = o.join("     ");
        help.text = split.open || pick.open ? "" : ask.open() ? host.helpAsk(ask.now.words.text.indexOf("slots for") > 0 ? "buy" : "equip") : host.help(placing ? ["Cross: place", "D-pad: choose a slot", "L2 / R2: page"] : moving != undefined ? ["Cross: put down"] : tab == MISSION ? (s == undefined ? [] : ["Cross: use", "Square: more", "R2: sort"]) : s == undefined ? ["L2: more slots", "R2: sort"] : ["Cross: use / equip", "Square: more", tab == 0 && order() == 0 ? "Triangle: move" : "", "L2: more slots", "R2: sort"]);
    }
    function onBar(id:Number):Boolean { return id > 0 && SwlPadCfg.onBar("ITEM" + id) > 0; }
    static function rarity(it:Object):Number { return SwlPadSlot.frameOf(it); }

    // The game's own item tooltip, beside the window, once the selection rests for a moment.
    function showTip():Void {
        var T:Object = _global.com.GameInterface.Tooltip; if (T.TooltipManager == undefined || T.TooltipDataProvider == undefined || grid.item() == undefined) return;
        var d:Object = T.TooltipDataProvider.GetInventoryItemTooltip(bag().GetInventoryID(), grid.pos()); if (d == undefined) return;
        tip = SwlPadTipAt.beside(SwlPadLinks.stay(T.TooltipManager.GetInstance().ShowTooltip(mc, T.TooltipInterface.e_OrientationHorizontal, 0, SwlPadGuide.item(d))), mc, W, H);
    }
    function hideTip():Void { if (tip != undefined) tip.Close(); tip = undefined; }
    function frame():Void {
        still++; if (marks.n > 0 && host.tick % 2 == 0) grid.pulse(62 + 38 * Math.cos(getTimer() / 260)); split.frame(); var q:Object = SwlPadQuick.news(); if (q != undefined) { say(q.text, q.bad); if (!q.bad) SwlPadSound.play("done"); redraw(); } if (more.frame()) { extra(); redraw(); } var was:String = ask.seen; if (split.news != "") { if (split.lost) { split.lost = false; ask.lost(); } heard(); redraw(); } if (ask.look()) { say(SwlPadAsk.CHANGED, true); redraw(); } if (still == 9 && !deep()) showTip(); if (host.tick % 60 == 24) mark(); if (host.tick % 12 == 0) redraw(); if (was != ask.seen) { hideTip(); still = 0; } // the tooltip belongs to what was there before
    }
}
