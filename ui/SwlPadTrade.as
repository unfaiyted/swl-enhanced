// Auction house: search and buy, sell from the bags, own sales, things bought, letters. Opens with the game's window, which stays hidden behind it, and closes that the way the game does.
import com.GameInterface.DistributedValue;
import com.GameInterface.Inventory;
import com.Utils.ID32;
class SwlPadTrade {
    static var W:Number = 760; static var H:Number = 510; static var VAR:String = "tradepost_window"; static var ME:Number = 24; static var WRITE:Number = 14; static var ASK:Number = 10; // screens: this one, the keyboard, a question of the game
    static var SEARCH:Number = 0; static var SELL:Number = 1; static var SALES:Number = 2; static var BOUGHT:Number = 3; static var MAIL:Number = 4; static var TABS:Array = ["Search", "Sell", "Your sales", "Bought", "Mail"];
    static var COLS:Number = 10; static var ROWS:Number = 6; static var CELL:Number = 47; static var PAGE:Number = 8; static var LABELS:Array = ["Category", "Kind", "Rarity", "Words", "Exact name", "Usable only", "Stack size", "Order"];
    var mc:MovieClip; var host:SwlPadBar; var open:Boolean; var clock:MovieClip; var n:Number; var at:Number; var tries:Number; var parked:Boolean; var given:Boolean; var seen:Boolean; var fresh:Boolean; var shownAt:Number;
    var tab:Number; var tabs:Array; var pages:Array; var money:SwlPadHint; var note:TextField; var frame_:MovieClip; var cell:Object; var name:TextField; var line:SwlPadHint; var grade:TextField; var info:SwlPadHint; var help:SwlPadHint; var tip:Object; var still:Number;
    var q:Object; var wait:Object; var said:String; var bad:Boolean; var actedAt:Number; // a question open, an answer of the server awaited, the last message
    var f:Object; var types:Array; var kinds:Array; var filters:SwlPadList; var found:SwlPadList; var all:Array; var inList:Boolean; var out:Boolean; var searchedAt:Number; var touched:Number; var count:TextField;
    var cells:Array; var thumb:MovieClip; var sel:Number; var top:Number; var form:Object; var boxes:Array; var sums:SwlPadHint; var last:Object; var held:Number; var heldAt:Number; var run:Number;
    var sales:Inventory; var bought:Inventory; var list:SwlPadList; var letters:SwlPadList; var ids:Array; var gone:Object; var body:TextField; var from:TextField; var shownText:String; var gifts:Array; var bar:MovieClip;

    function SwlPadTrade(m:MovieClip, b:SwlPadBar) {
        mc = m; host = b; open = parked = given = seen = inList = out = bad = false; fresh = true; n = at = getTimer(); tries = tab = sel = top = still = run = 0; actedAt = searchedAt = touched = heldAt = -99999; held = -1; said = ""; all = []; ids = []; gone = {}; last = {}; types = []; kinds = []; mc._visible = false;
        f = {type:0, kind:0, rare:0, words:"", exact:false, usable:false, stack:0, order:0};
        SwlPadArt.panel(mc, W, H, "Auction house"); money = new SwlPadHint(mc, "money", W - 324, 13, 300, 14, "right", false, 0xFFD98A); tabs = SwlPadArt.strip(mc, "tab", 24, 44, 570, 5, TABS); note = SwlPadArt.text(mc, "note", 600, 48, W - 624, 13, "right", false, 0x8FA3BD);
        pages = []; for (var p:Number = 0; p < 4; p++) pages.push(SwlPadArt.clip(mc, "page" + p));
        filters = new SwlPadList(pages[0], "filters", b, 22, 80, 268, LABELS.length, 30, 140, 14); count = SwlPadArt.text(pages[0], "count", 310, 80, 426, 13, "left", false, 0x8FA3BD); found = new SwlPadList(pages[0], "found", b, 304, 102, 430, PAGE, 30, 130, 14);
        buildSell(pages[1]); list = new SwlPadList(pages[2], "list", b, 22, 80, W - 48, 9, 30, 210, 14); buildMail(pages[3]);
        SwlPadArt.box(mc, 24, 366, W - 48, 1, 0, 0x9FC7FF, 30); frame_ = SwlPadArt.clip(mc, "asking"); SwlPadArt.box(frame_, 14, 370, W - 28, 100, 8, 0x4A3A10, 70); SwlPadArt.ring(frame_, 14, 370, W - 28, 100, 8, 2, 0xFFD24A, 90); frame_._visible = false;
        cell = makeCell(mc, "cell", 24, 380); cell.mc._xscale = cell.mc._yscale = 130; name = SwlPadArt.text(mc, "name", 92, 375, W - 270, 17, "left", true, 0xFFFFFF); grade = SwlPadArt.text(mc, "grade", W - 194, 378, 170, 13, "right", false, 0xFFFFFF);
        line = new SwlPadHint(mc, "line", 94, 401, W - 118, 15, "left", false, 0xFFD98A); info = new SwlPadHint(mc, "info", 94, 425, W - 118, 14, "left", false, 0xB4C2D6); help = new SwlPadHint(mc, "help", 14, H - 31, W - 28, 13, "center", false, 0x9FB2CC);
        var I:Object = _global.Enums.InvType; sales = make(I.e_Type_GC_TradepostContainer); bought = make(I.e_Type_GC_TradepostPurchaseContainer);
        var T:Object = SwlPadTradeData.api(); T.SignalSearchResult.Connect(onResults, this); T.SignalNewMail.Connect(onMail, this); T.SignalMailUpdated.Connect(onMail, this); T.SignalMailDeleted.Connect(onMailGone, this);
        var self:SwlPadTrade = this; clock = b.root.createEmptyMovieClip("tradeclock", 50); clock.onEnterFrame = function() { self.tick(); }; // runs while we are hidden too
    }
    function make(type:Number):Inventory { return new Inventory(new ID32(type, host.me.GetInstance())); }
    function makeCell(p:MovieClip, id:String, x:Number, y:Number):Object { // as in the bag window
        var k:MovieClip = SwlPadArt.clip(p, id); k._x = x; k._y = y; var S:Number = SwlPadBar.SIZE; SwlPadArt.box(k, 0, 0, S, S, 5, 0x1A212D, 80); var art:MovieClip = SwlPadArt.clip(k, "art"); var edge:MovieClip = SwlPadArt.clip(k, "edge"); var pick:MovieClip = SwlPadArt.clip(k, "pick"); SwlPadArt.ring(pick, -2, -2, S + 4, S + 4, 7, 3, 0xFFD24A, 100); pick._visible = false;
        return {mc:k, art:art, edge:edge, pick:pick, icon:undefined, path:"", colour:-1, count:SwlPadArt.text(k, "n", 0, S - 21, S - 3, 13, "right", true, 0xFFFFFF)};
    }
    function fill(k:Object, icon:String, size:Number, col:Number):Void { var S:Number = SwlPadBar.SIZE; host.setIcon(k, icon); k.count.text = size > 1 ? String(size) : ""; if (col != k.colour) { k.colour = col; k.edge.clear(); SwlPadArt.ring(k.edge, 0, 0, S, S, 5, col < 0 ? 1 : 2, col < 0 ? 0xFFFFFF : col, col < 0 ? 14 : 90); } }
    function buildSell(p:MovieClip):Void {
        cells = []; for (var c:Number = 0; c < COLS * ROWS; c++) cells.push(makeCell(p, "c" + c, 26 + (c % COLS) * CELL, 81 + Math.floor(c / COLS) * CELL)); thumb = SwlPadArt.clip(p, "thumb"); thumb._x = 498; SwlPadArt.box(thumb, 0, 0, 4, 100, 2, 0x9FC7FF, 60); boxes = [];
        for (var i:Number = 0; i < 2; i++) { var m:MovieClip = SwlPadArt.clip(p, "box" + i); m._x = 516; m._y = 81 + i * 52; SwlPadArt.box(m, 0, 0, 220, 46, 7, 0x1A212D, 90); var hot:MovieClip = SwlPadArt.clip(m, "hot"); SwlPadArt.box(hot, 0, 0, 220, 46, 7, 0x27415F, 100); SwlPadArt.ring(hot, 0, 0, 220, 46, 7, 2, 0xFFD24A, 90); boxes.push({mc:m, hot:hot, name:SwlPadArt.text(m, "t", 10, 4, 200, 13, "left", false, 0x9FB2CC), val:new SwlPadHint(m, "v", 10, 19, 200, 16, "right", true, 0xFFFFFF)}); }
        sums = new SwlPadHint(p, "sums", 518, 190, 218, 14, "left", false, 0xC4D0E0);
    }
    function buildMail(p:MovieClip):Void {
        letters = new SwlPadList(p, "letters", host, 22, 80, 318, 9, 30, 125, 14); from = SwlPadArt.text(p, "from", 358, 80, 378, 14, "left", true, 0xFFFFFF); body = SwlPadArt.text(p, "body", 358, 104, 366, 14, "left", false, 0xD3DCE8); body.multiline = body.wordWrap = true; body._height = 198; bar = SwlPadArt.clip(p, "bar"); bar._x = 731; SwlPadArt.box(bar, 0, 0, 3, 100, 1, 0x9FC7FF, 60); shownText = "";
        gifts = []; for (var i:Number = 0; i < 8; i++) gifts.push(makeCell(p, "gift" + i, 360 + i * CELL, 316));
    }

    // ---- following the game's window ----
    static function win():MovieClip { return _root["tradepost"]["m_Window"]; }
    static function wanted():Boolean { return Boolean(DistributedValue.GetDValue(VAR, false)); }
    function typing():Boolean { return host.shown == WRITE && host.write.goal.back == ME; }
    function tick():Void {
        n = getTimer(); var w:MovieClip = win(); // time, not frames: the frame rate varies a lot
        if (w == undefined || !wanted()) { seen = given = parked = false; if (open || typing()) { host.showScreen(0); SwlPadCfg.tap("NONE"); } fresh = true; return; }
        if (!seen) { seen = true; at = n; tries = 0; } if (given || SwlPadCfg.num("Settings.OurTrade") == 0) return;
        if (parked && host.shown != ASK && host.shown != WRITE) { parked = false; tries = 0; } // answered, or left with Circle
        if (open || parked) { w._visible = false; return; }
        if (tries < 3 && (tries == 0 || n - at >= 3000)) { tries++; at = n; host.request(ME); } // again if the DLL missed it
    }
    function show(v:Boolean):Void {
        if (v == open) return; open = v; mc._visible = v; q = undefined; hideTip(); still = 0; var C:Object = _global.com.GameInterface.Chat.SignalShowFIFOMessage; var w:MovieClip = win();
        if (v) {
            if (fresh) { fresh = false; form = wait = undefined; say(""); all = []; out = inList = false; found.items = []; found.sel = found.top = 0; SwlPadTradeData.api().UpdateMail(); }
            C.Connect(onNews, this); parked = false; SwlPadArt.place(mc, W, H); shownAt = n; if (!types.length) { types = SwlPadTradeData.types(); pickType(0); if (!types.length) SwlPadBar.say("trade: the game named no categories"); } redraw(); return;
        }
        C.Disconnect(onNews, this); if ((host.next == ASK || host.next == WRITE) && w != undefined) { parked = true; return; } // comes back afterwards
        fresh = true; out = false; wait = undefined; if (w != undefined) w._visible = true; if (!given && w != undefined) DistributedValue.SetDValue(VAR, false);
    }
    function stop():Void {
        hideTip(); clock.removeMovieClip(); if (win() != undefined) win()._visible = true; if (open) _global.com.GameInterface.Chat.SignalShowFIFOMessage.Disconnect(onNews, this);
        var T:Object = SwlPadTradeData.api(); T.SignalSearchResult.Disconnect(onResults, this); T.SignalNewMail.Disconnect(onMail, this); T.SignalMailUpdated.Disconnect(onMail, this); T.SignalMailDeleted.Disconnect(onMailGone, this);
    }

    // ---- messages, questions, answers of the server ----
    function say(s:String, no:Boolean):Void { said = s; bad = no == true; }
    function onNews(s:String):Void { if (wait != undefined || n - actedAt < 3000) { s = SwlPadQuestData.plain(s); if (s == "") return; if (wait != undefined) wait.heard = s; else if (bad) say(s, true); } } // the game's own message says why better than we can
    function ask(text:String, verb:String, danger:Boolean, act:Function):Void { q = {text:text, verb:verb, danger:danger, act:act, at:n}; say(""); }
    function begin(kind:String, o:Object):Void { if (o == undefined) o = {}; o.kind = kind; o.at = actedAt = n; wait = o; say(""); }
    function end(s:String, no:Boolean):Void { wait = undefined; still = 0; hideTip(); say(s, no); }
    function fail(s:String):Void { end(wait.heard == undefined ? s : wait.heard, true); }
    function balance():Number { var v:Number = Number(host.character.GetTokens(SwlPadTradeData.coin())); return isNaN(v) ? 0 : v; }
    function have(t:Number):Number { var v:Number = Number(host.character.GetTokens(t)); return isNaN(v) ? 0 : v; }
    function member():Boolean { return host.character["IsMember"]() == true; }
    static function idOf(it:Object):Number { return it.m_ACGItem.m_TemplateID0; }
    static function size(it:Object):Number { return it.m_StackSize > 0 ? it.m_StackSize : 1; }
    static function same(it:Object, w:Object):Boolean { return it != undefined && idOf(it) == w.id && size(it) == w.size && it.m_Name == w.name; }
    function watchIt():Void { // has the last thing we asked for happened?
        if (wait == undefined) return; var w:Object = wait; var late:Boolean = n - w.at > 6000; var m:Object;
        if (w.kind == "buy") { if (SwlPadTradeData.used(bought) > w.was || balance() < w.money) end("Bought. It waits on the page Bought."); else if (late) fail("The game has not answered. Look at the page Bought before you try again."); }
        else if (w.kind == "split") { var part:Object = host.bag.GetItemAt(w.to); if (part != undefined && idOf(part) == w.id && size(part) == w.amount) offer(w.to, part, w.price); else if (late) fail("The game did not split the stack. Nothing was put up for sale."); }
        else if (w.kind == "sell") { if (!same(host.bag.GetItemAt(w.pos), w)) { form = undefined; end("Up for sale. You find it on the page Your sales."); } else if (late) fail("The game did not take it. It is still in your bags."); }
        else if (w.kind == "back") { if (sales.GetItemAt(w.pos) == undefined) end(SwlPadTradeData.used(host.bag) > w.bag ? "Taken back. It is in your bags." : SwlPadTradeData.used(bought) > w.was ? "Taken back. It waits on the page Bought." : "Taken back. Look on the page Bought or in your mail."); else if (late) fail("The game did not take it back."); }
        else if (w.kind == "take") { if (bought.GetItemAt(w.pos) == undefined) end("It is in your bags now."); else if (late) fail("The game did not hand it over."); }
        else if (w.kind == "gift") { m = letter(w.key); if (m == undefined || !SwlPadTradeData.full(m)) end("Taken."); else if (late) fail("The game did not hand everything over. Is there room in your bags?"); }
        else if (w.kind == "delete") { if (letter(w.key) == undefined) end("Deleted."); else if (late) fail("The game did not delete it."); }
    }

    // ---- searching and buying ----
    function pickType(d:Number):Void { var c:Number = types.length; if (!c) return; f.type = (f.type + d + c) % c; f.kind = 0; kinds = SwlPadTradeData.kinds(types[f.type]); }
    function start():Void {
        if (SwlPadTradeData.closed()) { say("The auction house is closed at the moment.", true); return; } if (out && n - searchedAt < 15000) { say("Still searching."); return; }
        if (n - searchedAt < 2000) { say("The auction house takes one search every two seconds. Try again."); return; } // the game's own window waits as long
        if (!types.length) { types = SwlPadTradeData.types(); pickType(0); } if (!SwlPadTradeData.search(f, types[f.type], kinds[f.kind])) { SwlPadBar.say("trade: a search is not possible, categories " + types.length); say("The game does not take a search right now. R3: the game's window", true); return; }
        out = true; searchedAt = touched = n; all = []; found.items = []; found.sel = found.top = 0; say("");
    }
    function onResults():Void {
        if (!out) return; out = false; if (!open && !parked) return; say(""); // closed in the meantime
        all = SwlPadTradeData.results(host.character.GetName()); arrange(); if (tab == SEARCH && touched <= searchedAt && found.items.length) { inList = true; still = 0; shownAt = n; } redraw(); // a press on its way is not for the first offer
    }
    function arrange():Void {
        var a:Array = []; for (var i:Number = 0; i < all.length; i++) { var e:Object = all[i]; if (f.usable && e.item.m_CanUse != true) continue; e.coins = coins(e.price); e.colour = e.item.m_CanUse == false ? 0xE08A80 : rare(e.item); e.dim = e.mine; a.push(e); }
        SwlPadTradeData.sort(a, f.order); found.set(a);
    }
    function coins(p:Array):String { var o:Array = []; for (var i:Number = 0; i < p.length; i++) o.push((have(p[i][0]) < p[i][1] ? "{#FF7A70}" : "{#}") + SwlPadShop.count(p[i][1]) + " " + SwlPadIcon.coin(p[i][0])); return o.join("  "); }
    function hindrance(e:Object):String { // why this cannot be bought
        if (e.mine) return "This is your own offer."; if (!e.price.length) return "The game names no price for this."; for (var i:Number = 0; i < e.price.length; i++) { var gap:Number = e.price[i][1] - have(e.price[i][0]); if (gap > 0) return "You need " + SwlPadShop.count(gap) + " " + SwlPadIcon.coin(e.price[i][0]) + " more."; }
        var room:Number = bought.GetMaxItems(); if (room > 0 && SwlPadTradeData.used(bought) >= room) return "The page Bought is full. Take something out of it first."; return "";
    }
    function buy():Void {
        var e:Object = found.current(); if (e == undefined) return; if (busy()) return; var no:String = hindrance(e); if (no != "") { say(no, true); return; } var self:SwlPadTrade = this;
        ask("Buy " + e.item.m_Name + (e.size > 1 ? " (" + e.size + " pieces)" : "") + " for " + SwlPadShop.told(e.price) + "?" + (e.item.m_CanUse == false ? " You cannot use it." : ""), "buy it", false, function() { self.pay(e); });
    }
    function pay(e:Object):Void {
        var no:String = hindrance(e); if (no != "") { say(no, true); return; } begin("buy", {was:SwlPadTradeData.used(bought), money:balance()}); var r = SwlPadTradeData.api().BuyItem(e.offer, e.search);
        if (r === false) { fail("The game refused. Perhaps somebody else was faster: search again."); return; } SwlPadTradeData.forget(e); for (var i:Number = 0; i < all.length; i++) if (all[i] == e) { all.splice(i, 1); break; } arrange(); if (!found.items.length) inList = false; // gone from the list at once, so it cannot be paid for twice
    }
    function busy():Boolean { if (wait == undefined) return false; say("One moment, the game is still working on the last thing."); return true; }

    // ---- selling ----
    function unsellable(it:Object):String { return it == undefined ? "" : it.m_IsBoundToPlayer ? "This is bound to you and cannot be sold here." : ""; }
    function choose():Void {
        var it:Object = host.bag.GetItemAt(sel); if (it == undefined || busy()) return; var no:String = unsellable(it); if (no != "") { say(no, true); return; } if (SwlPadTradeData.closed()) { say("The auction house is closed at the moment.", true); return; }
        var was:Number = last["t" + idOf(it)]; form = {pos:sel, id:idOf(it), name:it.m_Name, size:size(it), amount:size(it), price:was > 0 ? was : SwlPadTradeData.LEAST, row:0}; hideTip();
    }
    function add(d:Number):Void { if (form.row == 0) form.price = Math.max(SwlPadTradeData.LEAST, Math.min(SwlPadTradeData.MOST, form.price + d)); else form.amount = Math.max(1, Math.min(form.size, form.amount + d)); }
    function nudge(b:Number):Void { if (b == held && n - heldAt < 170) run++; else run = 0; held = b; heldAt = n; add((b == SwlPadMenu.LEFT ? -1 : 1) * (run > 40 ? 100 : run > 14 ? 10 : 1)); } // faster the longer it is held
    function typed(s:String):Void { var d:String = ""; for (var i:Number = 0; i < s.length; i++) if (s.charCodeAt(i) >= 48 && s.charCodeAt(i) <= 57) d += s.charAt(i); var v:Number = parseInt(d, 10); if (form == undefined || isNaN(v)) return; if (form.row == 0) form.price = 0; else form.amount = 0; add(v); redraw(); }
    function refusal():String { // why this cannot be put up for sale
        var room:Number = sales.GetMaxItems(); if (room > 0 && SwlPadTradeData.used(sales) >= room) return "All " + room + " places for your sales are taken."; var fee:Number = SwlPadTradeData.fee(form.price, member()); if (fee > balance()) return "You cannot pay the fee: " + SwlPadTradeData.sum(fee);
        if (form.amount < form.size && !(host.bag["GetFirstFreeItemSlot"]() >= 0)) return "Selling a part of a stack needs a free space in your bags."; return "";
    }
    function confirm():Void {
        if (busy()) return; var no:String = refusal(); if (no != "") { say(no, true); return; } var self:SwlPadTrade = this; var o:Object = form; var price:Number = o.price; var amount:Number = o.amount;
        ask("Put " + (amount > 1 ? amount + " " : "") + o.name + " up for " + SwlPadTradeData.long(price) + (amount > 1 ? " altogether" : "") + "? The fee of " + SwlPadTradeData.sum(SwlPadTradeData.fee(price, member())) + " is paid now.", "sell it", false, function() { self.sell(o, price, amount); });
    }
    function sell(o:Object, price:Number, amount:Number):Void {
        var it:Object = host.bag.GetItemAt(o.pos); if (!same(it, o)) { form = undefined; say("That item is not there any more.", true); return; } var no:String = refusal(); if (no != "") { say(no, true); return; } last["t" + o.id] = price;
        if (amount >= o.size) { offer(o.pos, it, price); return; } var to:Number = host.bag["GetFirstFreeItemSlot"](); begin("split", {to:to, id:o.id, amount:amount, price:price}); if (host.bag["SplitItem"](host.bag.GetInventoryID(), o.pos, to, amount) === false) fail("The game did not split the stack. Nothing was put up for sale."); // the auction house only takes whole stacks
    }
    function offer(pos:Number, it:Object, price:Number):Void {
        var p:Object = SwlPadTradeData.priced(price); var T:Object = SwlPadTradeData.api(); if (p == undefined || T.SellItem == undefined) { SwlPadBar.say("trade: selling is not as expected"); end("Selling does not work here. R3: the game's window", true); return; }
        begin("sell", {pos:pos, id:idOf(it), size:size(it), name:it.m_Name}); if (T.SellItem(host.bag.GetInventoryID(), pos, p) === false) fail("The game refused. It is still in your bags.");
    }

    // ---- own sales and things bought ----
    function rows(v:Inventory, k:String):Array {
        var o:Array = []; var most:Number = v.GetMaxItems(); for (var i:Number = 0; i < most; i++) { var it:Object = v.GetItemAt(i); if (it == undefined) continue; var p:Object = k == "s" ? SwlPadTradeData.api().GetItemSalePrice(i) : undefined; var t:Number = p.m_TokenType1; o.push({id:k + i, pos:i, item:it, name:(it.m_Name == undefined ? "..." : it.m_Name) + (it.m_StackSize > 1 ? "  x" + it.m_StackSize : ""), icon:SwlPadBar.path(it.m_Icon), colour:rare(it), price:p, coins:p == undefined ? "" : SwlPadShop.count(p.m_TokenType1_Amount) + " " + SwlPadIcon.coin(t > 0 ? t : SwlPadTradeData.coin())}); }
        return o;
    }
    function takeBack():Void {
        var e:Object = list.current(); if (e == undefined || busy()) return; var self:SwlPadTrade = this; var w:Object = {id:idOf(e.item), size:size(e.item), name:e.item.m_Name};
        ask("End the sale of " + e.item.m_Name + " and take it back?", "take it back", false, function() { if (!SwlPadTrade.same(self.sales.GetItemAt(e.pos), w)) { self.say("That sale has changed. Look again.", true); return; } self.begin("back", {pos:e.pos, bag:SwlPadTradeData.used(self.host.bag), was:SwlPadTradeData.used(self.bought)}); if (SwlPadTradeData.api().CancelSellItem(e.pos) === false) self.fail("The game refused."); });
    }
    function claimable():Boolean { var T:Object = SwlPadTradeData.api(); return T.CanClaimTradepostPurchase == undefined || T.CanClaimTradepostPurchase() != false; }
    static function far():String { return SwlPadTradeData.game("Tradepost", "PurchaseClaimRestricted", "Without patron status you can take these out only at an auction house in the world."); }
    function claim():Void {
        var e:Object = list.current(); if (e == undefined || busy()) return; if (!claimable()) { say(far(), true); return; } var to:Number = host.bag["GetFirstFreeItemSlot"](); if (!(to >= 0)) { say("Your bags are full.", true); return; }
        begin("take", {pos:e.pos}); var r = host.bag.AddItem(bought.GetInventoryID(), e.pos, to); var good:Number = _global.Enums.InventoryAddItemResponse.e_AddItem_Success; if (good != undefined && r != undefined && r != good) SwlPadBar.say("trade: taking out answered " + r); // may still be on its way: the space itself tells
    }

    // ---- letters ----
    function onMail(id:Number):Void { var k:String = SwlPadTradeData.key(id); delete gone["k" + k]; for (var i:Number = 0; i < ids.length; i++) if (ids[i] == k) return; ids.push(k); }
    function onMailGone(id:Number):Void { gone["k" + SwlPadTradeData.key(id)] = true; }
    function letter(k:String):Object { return gone["k" + k] ? undefined : SwlPadTradeData.api().m_Mail[k]; }
    function mails():Array {
        var o:Array = []; var got:Object = {}; var all_:Object = SwlPadTradeData.api().m_Mail; var keys:Array = ids.concat(); for (var k:String in all_) keys.push(k);
        for (var i:Number = 0; i < keys.length; i++) { var m:Object = letter(keys[i]); if (got["k" + keys[i]] || m.m_MailId == undefined) continue; got["k" + keys[i]] = true; var c:Number = SwlPadTradeData.holds(m); var fat:Boolean = SwlPadTradeData.full(m);
            o.push({id:"m" + keys[i], key:keys[i], mail:m, sent:m.m_SendTime, name:m.m_SenderName == undefined || m.m_SenderName == "" ? "Auction house" : m.m_SenderName, mark:!m.m_IsRead, dim:m.m_IsRead && !fat, coins:(c ? c + (c == 1 ? " item" : " items") : "") + (c && m.m_Money > 0 ? " + " : "") + (m.m_Money > 0 ? SwlPadIcon.coin(m.m_MoneyType > 0 ? m.m_MoneyType : SwlPadTradeData.coin()) : "")}); }
        o.sort(function(x:Object, y:Object):Number { return x.sent > y.sent ? -1 : x.sent < y.sent ? 1 : x.id < y.id ? -1 : 1; }); return o;
    }
    function openMail():Void {
        var e:Object = letters.current(); if (e == undefined) return; var m:Object = e.mail; if (!m.m_IsRead) { m.m_IsRead = true; SwlPadTradeData.api().MarkAsRead(m.m_MailId); return; } // the server sends no word of it, so the game's window marks it by itself too
        if (!SwlPadTradeData.full(m)) { say("There is nothing in this letter to take."); return; } if (busy()) return; var c:Number = SwlPadTradeData.holds(m); var room:Number = host.bag.GetMaxItems() - SwlPadTradeData.used(host.bag); if (c > room) { say(room > 0 ? "Your bags have room for " + room + ", this letter holds " + c + ". Make room first." : "Your bags are full.", true); return; }
        begin("gift", {key:e.key}); SwlPadTradeData.api().GetMailItems(m.m_MailId);
    }
    function throwAway():Void {
        var e:Object = letters.current(); if (e == undefined || busy()) return; var self:SwlPadTrade = this; var fat:Boolean = SwlPadTradeData.full(e.mail);
        ask(fat ? "This letter still holds " + SwlPadTradeData.inside(e.mail) + ". Delete it, and lose that for good?" : "Delete this letter?", fat ? "delete it with everything" : "delete it", fat, function() { var m:Object = self.letter(e.key); if (m == undefined) return; if (SwlPadTradeData.full(m) != fat) { self.say("This letter has changed. Look again.", true); return; } self.begin("delete", {key:e.key}); SwlPadTradeData.api().DeleteMail(m.m_MailId); });
    }

    // ---- controller ----
    function press(b:Number):Void {
        if (b == SwlPadMenu.CROSS && n - shownAt < 350) return; if (b != SwlPadMenu.CROSS) touched = n; var was:Object = q; q = undefined; // not the press that opened the window
        if (was != undefined) { if (b == SwlPadMenu.CROSS) { if (n - was.at < 250) q = was; else { was.act(); still = 0; hideTip(); } redraw(); return; } if (b == SwlPadMenu.SQUARE) { redraw(); return; } } // a double press is not an answer
        if (b == 7) { given = true; host.showScreen(0); SwlPadCfg.tap("NONE"); return; } if (wait == undefined) say("");
        if (form != undefined) inForm(b); else if (b == SwlPadMenu.L1 || b == SwlPadMenu.R1) { tab = (tab + (b == SwlPadMenu.L1 ? 4 : 1)) % 5; list.items = []; list.sel = list.top = 0; }
        else if (tab == SEARCH) { if (inList) inFound(b); else inFilters(b); } else if (tab == SELL) inBags(b);
        else if (tab == MAIL) { if (b == SwlPadMenu.CROSS) openMail(); else if (b == SwlPadMenu.TRIANGLE) throwAway(); else if (b == SwlPadMenu.LEFT) body.scroll -= 5; else if (b == SwlPadMenu.RIGHT) body.scroll += 5; else letters.move(b); }
        else if (b == SwlPadMenu.CROSS) { if (tab == SALES) takeBack(); else claim(); } else list.move(b);
        still = 0; hideTip(); redraw();
    }
    function inFilters(b:Number):Void {
        var r:Number = filters.sel; var d:Number = b == SwlPadMenu.LEFT ? -1 : b == SwlPadMenu.RIGHT ? 1 : 0; if (b == SwlPadMenu.TRIANGLE) { f.kind = f.rare = f.stack = 0; f.words = ""; f.exact = f.usable = false; arrange(); } else if (b == SwlPadMenu.SQUARE) { if (found.items.length) inList = true; }
        else if (b == SwlPadMenu.CROSS) { if (r == 3) host.write.ask("Words to search for", "Done", f.words, 60, ME, gotWords, this); else start(); }
        else if (!d) filters.move(b); else if (r == 0) pickType(d); else if (r == 1 && kinds.length) f.kind = (f.kind + d + kinds.length) % kinds.length; else if (r == 2) f.rare = (f.rare + d + 7) % 7; else if (r == 4) f.exact = !f.exact; else if (r == 5) { f.usable = !f.usable; arrange(); } else if (r == 6) f.stack = (f.stack + d + SwlPadTradeData.STACKS.length) % SwlPadTradeData.STACKS.length; else if (r == 7) order(d);
    }
    function gotWords(s:String):Void { while (s.charAt(0) == " ") s = s.substr(1); while (s.charAt(s.length - 1) == " ") s = s.substr(0, s.length - 1); f.words = s; redraw(); }
    function order(d:Number):Void { var c:Number = SwlPadTradeData.ORDERS.length; f.order = (f.order + d + c) % c; arrange(); }
    function inFound(b:Number):Void {
        if (b == SwlPadMenu.SQUARE) inList = false; else if (b == SwlPadMenu.CROSS) buy(); else if (b == SwlPadMenu.TRIANGLE) { order(1); found.sel = 0; found.draw(); }
        else if (b == SwlPadMenu.LEFT || b == SwlPadMenu.RIGHT) { found.sel = Math.max(0, Math.min(found.items.length - 1, found.sel + (b == SwlPadMenu.LEFT ? -PAGE : PAGE))); found.top = Math.floor(found.sel / PAGE) * PAGE; } else found.move(b);
    }
    function inBags(b:Number):Void {
        var most:Number = host.bag.GetMaxItems(); if (b == SwlPadMenu.LEFT) { if (sel > 0) sel--; } else if (b == SwlPadMenu.RIGHT) { if (sel < most - 1) sel++; } else if (b == SwlPadMenu.UP) { if (sel >= COLS) sel -= COLS; }
        else if (b == SwlPadMenu.DOWN) { if (sel + COLS < most) sel += COLS; else if (Math.floor(sel / COLS) < Math.floor((most - 1) / COLS)) sel = most - 1; } else if (b == SwlPadMenu.CROSS) choose();
    }
    function inForm(b:Number):Void {
        if (b == SwlPadMenu.SQUARE) { if (wait == undefined) form = undefined; } else if (wait != undefined) say(""); else if (b == SwlPadMenu.UP || b == SwlPadMenu.DOWN) { if (form.size > 1) form.row = 1 - form.row; }
        else if (b == SwlPadMenu.LEFT || b == SwlPadMenu.RIGHT) nudge(b); else if (b == SwlPadMenu.L1) add(-10); else if (b == SwlPadMenu.R1) add(10); else if (b == 16) add(-100); else if (b == 17) add(100); else if (b == SwlPadMenu.CROSS) confirm();
        else if (b == SwlPadMenu.TRIANGLE) host.write.ask(form.row == 0 ? "Price" : "Amount", "Done", String(form.row == 0 ? form.price : form.amount), 9, ME, typed, this);
    }

    // ---- drawing ----
    function detail(it:Object, title:String, right:String, second:String, third:String, colour:Number):Void {
        cell.mc._visible = it != undefined; name._x = it == undefined ? 24 : 92; line.mc._x = info.mc._x = it == undefined ? 26 : 94; if (it != undefined) fill(cell, SwlPadBar.path(it.m_Icon), it.m_StackSize, rare(it));
        list.fit(name, title); name.textColor = colour != undefined ? colour : it == undefined ? 0x8FA3BD : rare(it); grade.text = right; grade.textColor = it == undefined ? 0x8FA3BD : rare(it); line.text = second; frame_._visible = q != undefined;
        info.text = q != undefined ? q.text : said != "" ? said : wait != undefined ? "One moment..." : third; info.textColor = q != undefined ? (q.danger ? 0xFF9A8A : 0xFFD24A) : said != "" && bad ? 0xFF9A8A : 0xB4C2D6;
    }
    static function rare(it):Number { return SwlPadBag.rarity(it); }
    static function worth(it:Object):String { var x = it; return it == undefined ? "" : SwlPadShop.rarityName(x) + (it.m_Rank > 1 ? "   Level " + it.m_Rank : ""); }
    function redraw():Void {
        if (!open) return; money.text = "You have  " + SwlPadTradeData.long(balance()); for (var t:Number = 0; t < 5; t++) SwlPadArt.lit(tabs[t], t == tab); tabs["ends"][0]._visible = tabs["ends"][1]._visible = form == undefined;
        pages[0]._visible = tab == SEARCH; pages[1]._visible = tab == SELL; pages[2]._visible = tab == SALES || tab == BOUGHT; pages[3]._visible = tab == MAIL; note.text = ""; var h:String = tab == SEARCH ? drawSearch() : tab == SELL ? drawSell() : tab == MAIL ? drawMail() : drawList();
        help.text = q != undefined ? "Cross: " + q.verb + "     Square: no" : h + (form != undefined ? "" : "R3: the game's window     ") + "Circle: close";
    }
    function shownKind():String { return kinds[f.kind].name; }
    function drawSearch():String {
        var i:Number; var R:Array = ["Any"]; for (i = 1; i < 7; i++) R.push(SwlPadTradeData.game("MiscGUI", "PowerLevel_" + i, "Level " + i)); var least:Number = SwlPadTradeData.STACKS[f.stack]; var vals:Array = [types.length ? types[f.type].name : "none yet", kinds.length ? shownKind() : "All", R[f.rare], f.words == "" ? "-" : f.words, f.exact ? "Yes" : "No", f.usable ? "Yes" : "No", least ? least + " or more" : "Any", SwlPadTradeData.ORDERS[f.order]];
        var o:Array = []; for (i = 0; i < LABELS.length; i++) o.push({id:i, name:LABELS[i], value:vals[i], vcolour:i > 0 && i < 7 && vals[i] != "Any" && vals[i] != "All" && vals[i] != "No" && vals[i] != "-" ? 0xFFD24A : undefined}); filters.set(o); for (i = 0; i < LABELS.length; i++) filters.fit(filters.lines[i].val, vals[i]);
        found.draw(); if (inList) filters.lines[filters.sel - filters.top].hot._visible = false; else if (found.items.length) found.lines[found.sel - found.top].hot._visible = false; filters.mc._alpha = inList ? 70 : 100; found.mc._alpha = inList ? 100 : 80;
        var c:Number = found.items.length; var slow:Boolean = out && n - searchedAt >= 15000; count.text = out ? (slow ? "No answer so far. You can search again." : "Searching...") : searchedAt < 0 ? "Choose what you look for, then search." : c ? c + (c == 1 ? " offer" : " offers") + ", page " + (Math.floor(found.sel / PAGE) + 1) + " of " + Math.ceil(c / PAGE) : all.length ? "Nothing among " + all.length + " offers that you can use." : fresh || searchedAt < shownAt ? "Choose what you look for, then search." : "No offers found.";
        if (!inList) { detail(undefined, "What are you looking for?", "", "", filters.sel == 3 ? "Part of the name, written with the keyboard on the screen." : filters.sel == 5 ? "Hides offers you cannot use yet, among those already found too." : "Nothing is searched until you press Cross.", 0xFFFFFF);
            return (filters.sel == 3 ? "Cross: write     " : "Cross: search     Left / Right: change     ") + (c ? "Square: to the offers     " : "") + "Triangle: clear     "; }
        var e:Object = found.current(); if (e == undefined) { inList = false; return drawSearch(); } var no:String = hindrance(e); detail(e.item, e.name, worth(e.item), "Costs  " + SwlPadShop.told(e.price) + (e.size > 1 ? "   (" + SwlPadShop.count(Math.round(e.each)) + " each)" : ""), (no != "" ? "{#FF9A8A}" + no + "{#}  " : "") + (e.item.m_CanUse == false ? "You cannot use this.  " : "") + "From " + e.seller + ", " + SwlPadTradeData.days(e.left) + ".");
        return "Cross: buy     Left / Right: page     Triangle: order     Square: back to the search     ";
    }
    function drawSell():String {
        var most:Number = host.bag.GetMaxItems(); if (!(most > 0)) most = 0; if (sel >= most) sel = Math.max(0, most - 1); var row:Number = Math.floor(sel / COLS); if (row < top) top = row; if (row >= top + ROWS) top = row - ROWS + 1; var it:Object = host.bag.GetItemAt(sel);
        if (form != undefined && wait == undefined && !same(host.bag.GetItemAt(form.pos), form)) { form = undefined; q = undefined; say("That item is not there any more.", true); } var used:Number = 0; for (var u:Number = 0; u < most; u++) if (host.bag.GetItemAt(u) != undefined) used++; note.text = used + " of " + most + " used";
        for (var c:Number = 0; c < cells.length; c++) { var k:Object = cells[c]; var i:Number = top * COLS + c; k.mc._visible = i < most; if (i >= most) continue; var x = host.bag.GetItemAt(i); fill(k, x == undefined ? "" : SwlPadBar.path(x.m_Icon), x.m_StackSize, x == undefined ? -2 : rare(x)); k.pick._visible = i == sel; k.mc._alpha = unsellable(x) != "" ? 35 : form != undefined && i != form.pos ? 55 : 100; }
        var lines:Number = Math.ceil(most / COLS); thumb._visible = lines > ROWS; thumb._yscale = ROWS * CELL * ROWS / lines; thumb._y = 81 + ROWS * CELL * top / lines; var on_:Boolean = form != undefined; var price:Number = form.price;
        boxes[0].mc._visible = on_; boxes[1].mc._visible = on_ && form.size > 1; boxes[0].name.text = form.size > 1 ? "Price for all of them together" : "Price"; boxes[1].name.text = "Amount, of " + form.size; if (on_) { boxes[0].val.text = SwlPadTradeData.sum(price); boxes[1].val.text = String(form.amount); boxes[0].hot._visible = form.row == 0; boxes[1].hot._visible = form.row == 1; }
        var places:String = SwlPadTradeData.used(sales) + " of " + sales.GetMaxItems(); sums.mc._y = !on_ ? 86 : form.size > 1 ? 194 : 142;
        sums.text = !on_ ? "Choose something from your bags.\n \nFaded things are bound to you and cannot be sold.\n \nPlaces for sales in use:\n" + places : "Fee, paid now:\n{#FFFFFF}" + SwlPadTradeData.sum(SwlPadTradeData.fee(price, member())) + "{#}\nYou get when it is sold:\n{#FFFFFF}" + SwlPadTradeData.sum(SwlPadTradeData.gain(price, member())) + "{#}" + (form.size > 1 && form.amount > 1 ? "\nPer piece:\n{#FFFFFF}" + SwlPadTradeData.sum(Math.round(price / form.amount)) + "{#}" : "");
        if (it == undefined) { detail(undefined, most ? "Empty space" : "No bags to show", "", "", ""); return ""; } var no:String = unsellable(it); detail(it, it.m_Name, worth(it), it.m_StackSize > 1 ? it.m_StackSize + " in this stack" : "", no != "" ? no : on_ ? (refusal() != "" ? "{#FF9A8A}" + refusal() : "Hold Left / Right to go faster. Lowest price: " + SwlPadTradeData.sum(SwlPadTradeData.LEAST)) : "");
        return on_ ? "Left / Right: 1     L1 / R1: 10     L2 / R2: 100     Triangle: type it     Cross: sell     Square: back     " : no != "" ? "" : "Cross: set a price     ";
    }
    function drawList():String {
        var mine:Boolean = tab == SALES; list.set(rows(mine ? sales : bought, mine ? "s" : "b")); var most:Number = (mine ? sales : bought).GetMaxItems(); note.text = list.items.length + (most > 0 ? " of " + most : "") + " places"; var e:Object = list.current(); var free:Boolean = claimable();
        if (e == undefined) { detail(undefined, mine ? "You have nothing up for sale" : "Nothing is waiting here", "", "", mine ? "Choose something from your bags on the page Sell." : "What you buy waits here until you take it into your bags."); return ""; }
        var p:Object = e.price; detail(e.item, e.name, worth(e.item), mine ? (p.m_TokenType1_Amount > 0 ? "For sale at  " + SwlPadTradeData.long(p.m_TokenType1_Amount) : "") : "", mine ? "The money comes by mail once it is sold." : free ? "" : "{#FF9A8A}" + far()); return mine ? "Cross: take back     " : free ? "Cross: take it     " : "";
    }
    function drawMail():String {
        var a:Array = mails(); letters.set(a); var unread:Number = 0; for (var i:Number = 0; i < a.length; i++) if (a[i].mark) unread++; note.text = unread ? unread + " not read" : a.length + (a.length == 1 ? " letter" : " letters"); var e:Object = letters.current(); var m:Object = e.mail; var read:Boolean = m.m_IsRead == true; var things:Array = SwlPadTradeData.things(m);
        for (var g:Number = 0; g < gifts.length; g++) { gifts[g].mc._visible = things[g] != undefined; if (things[g] != undefined) fill(gifts[g], SwlPadBar.path(things[g]), 1, -2); }
        letters.fit(from, e == undefined ? "" : e.name); var txt:String = e == undefined ? "" : read ? SwlPadQuestData.plain(m.m_MessageBody).split("\r\n").join("\n").split("\r").join("\n") : "Not read yet."; if (e.id + txt != shownText) { shownText = e.id + txt; body.text = txt; body.scroll = 1; } body.textColor = read ? 0xD3DCE8 : 0x8FA3BD;
        var over:Number = body.maxscroll; bar._visible = over > 1; if (over > 1) { var see:Number = body.bottomScroll - body.scroll + 1; bar._yscale = 198 * see / (over + see - 1); bar._y = 104 + (198 - bar._yscale) * (body.scroll - 1) / (over - 1); }
        if (e == undefined) { detail(undefined, "No letters", "", "", "Writing letters is in the game's own window: R3: open it"); return ""; } var fat:Boolean = SwlPadTradeData.full(m); detail(undefined, e.name, SwlPadTradeData.date(m.m_SendTime), fat ? "Holds  " + SwlPadTradeData.inside(m) : "", SwlPadTradeData.days(m.m_TimeLeft) + (m.m_IsSendByTradepost ? "" : ".  To answer, use the game's window."), 0xFFFFFF);
        return (!read ? "Cross: read     " : fat ? "Cross: take everything     " : "") + "Triangle: delete     " + (over > 1 ? "Left / Right: scroll     " : "");
    }

    // The game's own tooltip, with what is worn in that place beside it, as the game's window shows it.
    function showTip():Void {
        var G:Object = _global.com.GameInterface.Tooltip; var P:Object = G.TooltipDataProvider; if (G.TooltipManager == undefined || P == undefined || form != undefined || q != undefined || tab == MAIL) return; var e:Object = tab == SEARCH ? (inList ? found.current() : undefined) : list.current(); var v:Object = tab == SELL ? host.bag : tab == SALES ? sales : bought; var pos:Number = tab == SELL ? sel : e.pos;
        if (tab == SEARCH ? e == undefined : v.GetItemAt(pos) == undefined) return; var d:Object = tab == SEARCH ? P.GetACGItemTooltip(e.item.m_ACGItem, e.item.m_Rank) : P.GetInventoryItemTooltip(v.GetInventoryID(), pos); if (d == undefined) return;
        var other:Array = []; var worn:ID32 = new ID32(_global.Enums.InvType.e_Type_GC_WeaponContainer, 0); for (var i:Number = 0; i < d.m_CurrentlyEquippedItems.length; i++) { var w:Object = tab == SEARCH ? P.GetInventoryItemTooltipCompareACGItem(worn, d.m_CurrentlyEquippedItems[i], e.item.m_ACGItem) : P.GetInventoryItemTooltipCompareInventoryItem(worn, d.m_CurrentlyEquippedItems[i], v.GetInventoryID(), pos); if (w != undefined) { w.m_IsEquipped = true; other.push(w); } }
        tip = G.TooltipManager.GetInstance().ShowTooltip(mc, G.TooltipInterface.e_OrientationHorizontal, 0, d, other);
    }
    function hideTip():Void { if (tip != undefined) tip.Close(); tip = undefined; }
    function frame():Void { var was:Object = wait; watchIt(); still++; if (still == 9 && wait == undefined) showTip(); if (was != wait || host.tick % 12 == 0) redraw(); }
}
