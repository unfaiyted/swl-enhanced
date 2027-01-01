// Auction house: search and buy, sell from the bags, own sales, things bought, letters. Opens with the game's window, which stays hidden behind it, and closes that the way the game does.
import com.GameInterface.DistributedValue;
import com.GameInterface.Inventory;
import com.Utils.ID32;
class SwlPadTrade {
    static var W:Number = 760; static var H:Number = 510; static var VAR:String = "tradepost_window"; static var ME:Number = 24; static var WRITE:Number = 14; static var ASK:Number = 10; // screens: this one, the keyboard, a question of the game
    static var SEARCH:Number = 0; static var SELL:Number = 1; static var SALES:Number = 2; static var BOUGHT:Number = 3; static var MAIL:Number = 4; static var TABS:Array = ["Search", "Sell", "Your sales", "Bought", "Mail"];
    static var PAGE:Number = 8; static var LABELS:Array = ["Category", "Kind", "Rarity", "Words", "Exact name", "Usable only", "Stack size", "Order"];
    var mc:MovieClip; var host:SwlPadBar; var open:Boolean; var n:Number; var at:Number; var tries:Number; var parked:Boolean; var given:Boolean; var seen:Boolean; var fresh:Boolean; var shownAt:Number;
    var entry:Number; var tab:Number; var tabs:Array; var pages:Array; var money:SwlPadHint; var note:TextField; var detail:SwlPadDetail; var ask:SwlPadAsk; var verb:String; var help:SwlPadHint; var tip:Object; var still:Number;
    var wait:Object; var said:String; var bad:Boolean; var calm:Boolean; var actedAt:Number; // an answer of the server awaited, the last message
    var f:Object; var types:Array; var kinds:Array; var filters:SwlPadList; var found:SwlPadList; var all:Array; var inList:Boolean; var out:Boolean; var searchedAt:Number; var touched:Number; var count:TextField;
    var grid:SwlPadCells; var form:Object; var boxes:Array; var sums:SwlPadHint; var last:Object; var held:Number; var heldAt:Number; var run:Number;
    var storesAt:Number; var sales:Inventory; var bought:Inventory; var list:SwlPadList; var letters:SwlPadList; var ids:Array; var gone:Object; var body:TextField; var from:TextField; var shownText:String; var gifts:Array; var bar:MovieClip;

    function SwlPadTrade(m:MovieClip, b:SwlPadBar) {
        mc = m; host = b; open = parked = given = seen = inList = out = bad = false; fresh = true; n = at = getTimer(); tries = tab = still = run = 0; actedAt = searchedAt = touched = heldAt = -99999; held = -1; said = verb = ""; all = []; ids = []; gone = {}; last = {}; types = []; kinds = []; mc._visible = false;
        f = {type:0, kind:0, rare:0, words:"", exact:false, usable:false, stack:0, order:0};
        stores();
        var T:Object = SwlPadTradeData.api(); T.SignalSearchResult.Connect(onResults, this); T.SignalNewMail.Connect(onMail, this); T.SignalMailUpdated.Connect(onMail, this); T.SignalMailDeleted.Connect(onMailGone, this);
        SwlPadRota.add(b, "tradeclock", this, false);
    }
    var made:Boolean; function make():Void { // the parts of the window, when it is opened for the first time: the client goes through all there are, also hidden ones
        made = true; var b:SwlPadBar = host; SwlPadArt.panel(mc, W, H, "Auction house"); money = new SwlPadHint(mc, "money", W - 324, 13, 300, 14, "right", false, SwlPadArt.COIN); tabs = SwlPadArt.strip(mc, "tab", 24, 44, 570, 5, TABS); note = SwlPadArt.text(mc, "note", 600, 48, W - 624, 13, "right", false, SwlPadArt.FAINT);
        pages = []; for (var p:Number = 0; p < 4; p++) pages.push(SwlPadArt.clip(mc, "page" + p));
        filters = new SwlPadList(pages[0], "filters", b, 22, 80, 268, LABELS.length, 30, 140, 14); count = SwlPadArt.text(pages[0], "count", 310, 80, 426, 13, "left", false, SwlPadArt.FAINT); found = new SwlPadList(pages[0], "found", b, 304, 102, 430, PAGE, 30, 130, 14);
        buildSell(pages[1]); list = new SwlPadList(pages[2], "list", b, 22, 80, W - 48, 9, 30, 210, 14); buildMail(pages[3]);
        detail = new SwlPadDetail(mc, "detail", b, 14, 372, W - 28); ask = detail.ask; help = new SwlPadHint(mc, "help", 14, H - 31, W - 28, 13, "center", false, SwlPadArt.SOFT);
    }
    function stores():Void { var I:Object = _global.Enums.InvType; storesAt = getTimer(); sales = SwlPadCells.store(sales, I.e_Type_GC_TradepostContainer, host.me); bought = SwlPadCells.store(bought, I.e_Type_GC_TradepostPurchaseContainer, host.me); }
    function buildSell(p:MovieClip):Void {
        grid = new SwlPadCells(p, "grid", host, 26, 81, 10, 6, this); boxes = [];
        for (var i:Number = 0; i < 2; i++) { var m:MovieClip = SwlPadArt.clip(p, "box" + i); m._x = 516; m._y = 81 + i * 52; SwlPadArt.plate(m, 0, 0, 220, 46, 3, 100); var hot:MovieClip = SwlPadArt.clip(m, "hot"); SwlPadArt.chosen(hot, 0, 0, 220, 46, 100); boxes.push({mc:m, hot:hot, name:SwlPadArt.text(m, "t", 10, 4, 200, 13, "left", false, SwlPadArt.SOFT), val:new SwlPadHint(m, "v", 10, 19, 200, 16, "right", true, SwlPadArt.TEXT)}); }
        sums = new SwlPadHint(p, "sums", 518, 190, 218, 14, "left", false, SwlPadArt.SOFT);
    }
    function buildMail(p:MovieClip):Void {
        letters = new SwlPadList(p, "letters", host, 22, 80, 318, 9, 30, 125, 14); from = SwlPadArt.text(p, "from", 358, 80, 378, 14, "left", true, SwlPadArt.TEXT); body = SwlPadArt.text(p, "body", 358, 104, 366, 14, "left", false, SwlPadArt.SOFT); body.multiline = body.wordWrap = true; body._height = 198; bar = SwlPadArt.scroller(p, "bar", 731, 104, 198); shownText = "";
        gifts = []; for (var i:Number = 0; i < 8; i++) gifts.push(new SwlPadSlot(p, "gift" + i, 360 + i * SwlPadCells.STEP, 316));
    }

    // ---- following the game's window ----
    static function win():MovieClip { return _root["tradepost"]["m_Window"]; }
    static function wanted():Boolean { return Boolean(DistributedValue.GetDValue(VAR, false)); }
    function typing():Boolean { return (host.shown == WRITE || (host.shown == 10 && host.screens[10].from == WRITE)) && host.write.goal.back == ME; }
    function rests():Boolean { return !open && !seen && !parked; } // see SwlPadRota
    function tick():Void {
        n = getTimer(); var w:MovieClip = win(); // time, not frames: the frame rate varies a lot
        if (w == undefined || !wanted()) { seen = given = parked = false; if (open || typing()) { host.showScreen(0); SwlPadCfg.tap("NONE"); } fresh = true; return; }
        if (!seen) { seen = true; at = n; tries = 0; } if (given || SwlPadCfg.num("Settings.OurTrade") == 0) return;
        if (parked && host.shown != ASK && host.shown != WRITE) { parked = false; tries = 0; } // answered, or left with Circle
        if (open || parked) { w._visible = false; if (n - storesAt > 1000 && !(SwlPadCells.live(sales) && SwlPadCells.live(bought))) stores(); return; }
        if (tries < 3 && (tries == 0 || n - at > 2999)) { tries++; at = n; host.request(ME); } // again if the DLL missed it
    }
    function show(v:Boolean):Void {
        if (v == open) return; if (v && !made) make(); open = v; mc._visible = v; ask.no(); ask.touch(); hideTip(); still = 0; var C:Object = _global.com.GameInterface.Chat.SignalShowFIFOMessage; var w:MovieClip = win();
        if (v) {
            if (fresh) { fresh = false; if (entry > -1) { tab = entry; list.items = []; list.sel = list.top = 0; } form = wait = undefined; say(""); all = []; out = inList = false; found.items = []; found.sel = found.top = 0; SwlPadTradeData.api().UpdateMail(); }
            sales = bought = undefined; stores(); entry = -1; C.Connect(onNews, this); parked = given = false; /* from the menu, after R3: ours once more */ SwlPadArt.place(mc, W, H); SwlPadTipAt.room(mc, W, 2); shownAt = n; if (!types.length) { types = SwlPadTradeData.types(); pickType(0); if (!types.length) SwlPadBar.say("trade: the game named no categories"); } redraw(); return;
        }
        C.Disconnect(onNews, this); if ((host.next == ASK || host.next == WRITE) && w != undefined) { parked = true; return; } // comes back afterwards
        fresh = true; out = false; wait = undefined; if (w != undefined) w._visible = true; if (!given && w != undefined) DistributedValue.SetDValue(VAR, false);
    }
    function stop():Void {
        hideTip(); SwlPadRota.end(this); if (win() != undefined) win()._visible = true; if (open) _global.com.GameInterface.Chat.SignalShowFIFOMessage.Disconnect(onNews, this);
        var T:Object = SwlPadTradeData.api(); T.SignalSearchResult.Disconnect(onResults, this); T.SignalNewMail.Disconnect(onMail, this); T.SignalMailUpdated.Disconnect(onMail, this); T.SignalMailDeleted.Disconnect(onMailGone, this);
    }

    // ---- messages, questions, answers of the server ----
    function say(s:String, no:Boolean):Void { said = s; bad = no == true; calm = false; if (bad) SwlPadSound.play("refuse"); }
    function remark(s:String):Void { say(s); calm = true; } // nothing was done and nothing refused
    function onNews(s:String):Void { if (wait != undefined || n - actedAt < 3000) { s = SwlPadQuestData.plain(s); if (s == "") return; if (wait != undefined) wait.heard = s; else if (bad) say(s, true); } } // the game's own message says why better than we can
    function question(words:String, v:String, about:Function, act:Function):Void { say(""); verb = v; ask.ask(words, about, act); } // v: what Cross does, for the help line
    function begin(kind:String, o:Object):Void { if (o == undefined) o = {}; o.kind = kind; o.at = actedAt = n; wait = o; say(""); }
    function end(s:String, no:Boolean):Void { wait = undefined; still = 0; hideTip(); say(s, no); if (!bad) SwlPadSound.play("done"); }
    function fail(s:String):Void { end(wait.heard == undefined ? s : wait.heard, true); }
    function balance():Number { var v:Number = Number(host.character.GetTokens(SwlPadTradeData.coin())); return isNaN(v) ? 0 : v; }
    function have(t:Number):Number { var v:Number = Number(host.character.GetTokens(t)); return isNaN(v) ? 0 : v; }
    function member():Boolean { return host.character["IsMember"]() == true; }
    static function idOf(it:Object):Number { return it.m_ACGItem.m_TemplateID0; }
    static function size(it:Object):Number { return SwlPadCells.size(it); }
    static function same(it:Object, w:Object):Boolean { return it != undefined && SwlPadCells.sig(it) == w.sig; } // w.sig: how it looked when it was chosen
    function watchIt():Void { // has the last thing we asked for happened?
        if (wait == undefined) return; var w:Object = wait; var late:Boolean = n - w.at > 6000; var m:Object;
        if (w.kind == "buy") { if (SwlPadTradeData.used(bought) > w.was || balance() < w.money) end("Bought. It waits on the page Bought."); else if (late) fail("The game has not answered. Look at the page Bought before you try again."); }
        else if (w.kind == "split") { var part:Object = host.bag.GetItemAt(w.to); if (part != undefined && idOf(part) == w.id && size(part) == w.amount && part.m_Name == w.name) { if (form != undefined) { form.pos = w.to; form.sig = SwlPadCells.sig(part); form.size = form.amount = w.amount; } /* from here on it is about the new stack, also if the game refuses it */ offer(w.to, part, w.price); } else if (late) fail("The game did not split the stack. Nothing was put up for sale."); }
        else if (w.kind == "sell") { if (!same(host.bag.GetItemAt(w.pos), w)) { form = undefined; end("Up for sale. You find it on the page Your sales."); } else if (late) fail("The game did not take it. It is still in your bags."); }
        else if (w.kind == "back") { if (sales.GetItemAt(w.pos) == undefined) end(SwlPadTradeData.used(host.bag) > w.bag ? "Taken back. It is in your bags." : SwlPadTradeData.used(bought) > w.was ? "Taken back. It waits on the page Bought." : "Taken back. Look on the page Bought or in your mail."); else if (late) fail("The game did not take it back."); }
        else if (w.kind == "take") { if (bought.GetItemAt(w.pos) == undefined) end("It is in your bags now."); else if (late) fail("The game did not hand it over."); }
        else if (w.kind == "gift") { m = letter(w.key); if (m == undefined || !SwlPadTradeData.full(m)) end("Taken."); else if (late) fail("The game did not hand everything over. Is there room in your bags?"); }
        else if (w.kind == "delete") { if (letter(w.key) == undefined) end("Deleted."); else if (late) fail("The game did not delete it."); }
    }

    // ---- searching and buying ----
    function pickType(d:Number):Void { var c:Number = types.length; if (!c) return; f.type = (f.type + d + c) % c; f.kind = 0; kinds = SwlPadTradeData.kinds(types[f.type]); }
    function start():Void {
        if (SwlPadTradeData.closed()) { say("The auction house is closed at the moment.", true); return; } if (out && n - searchedAt < 15000) { remark("Still searching."); return; }
        if (n - searchedAt < 2000) { remark("The auction house takes one search every two seconds. Try again."); return; } // the game's own window waits as long
        if (!types.length) { types = SwlPadTradeData.types(); pickType(0); } if (!SwlPadTradeData.search(f, types[f.type], kinds[f.kind])) { SwlPadBar.say("trade: a search is not possible, categories " + types.length); say("The game does not take a search right now. R3: the game's window", true); return; }
        out = true; searchedAt = touched = n; all = []; found.items = []; found.sel = found.top = 0; say("");
    }
    function onResults():Void {
        if (!out) return; out = false; if (!open && !parked) return; say(""); // closed in the meantime
        all = SwlPadTradeData.results(host.character.GetName()); arrange(); if (tab == SEARCH && touched <= searchedAt && found.items.length) { inList = true; still = 0; shownAt = n; } redraw(); // a press on its way is not for the first offer
    }
    function arrange():Void {
        var a:Array = []; for (var i:Number = 0; i < all.length; i++) { var e:Object = all[i]; if (f.usable && e.item.m_CanUse != true) continue; e.coins = coins(e.price); e.colour = e.item.m_CanUse == false ? SwlPadArt.BAD : rare(e.item); e.dim = e.mine; a.push(e); }
        SwlPadTradeData.sort(a, f.order); found.set(a);
    }
    function coins(p:Array):String { var o:Array = []; for (var i:Number = 0; i < p.length; i++) o.push((have(p[i][0]) < p[i][1] ? "{#" + SwlPadArt.BAD.toString(16) + "}" : "{#}") + SwlPadShop.count(p[i][1]) + " " + SwlPadIcon.coin(p[i][0])); return o.join("  "); }
    function hindrance(e:Object):String { // why this cannot be bought
        if (e.mine) return "This is your own offer."; if (!e.price.length) return "The game names no price for this."; for (var i:Number = 0; i < e.price.length; i++) { var gap:Number = e.price[i][1] - have(e.price[i][0]); if (gap > 0) return "You need " + SwlPadShop.count(gap) + " " + SwlPadIcon.coin(e.price[i][0]) + " more."; }
        var room:Number = bought.GetMaxItems(); if (room > 0 && SwlPadTradeData.used(bought) >= room) return "The page Bought is full. Take something out of it first."; return "";
    }
    function buy():Void {
        var e:Object = found.current(); if (e == undefined || busy()) return; var no:String = hindrance(e); if (no != "") { say(no, true); return; } var self:SwlPadTrade = this;
        question("Cross again: buy " + e.item.m_Name + (e.size > 1 ? " (" + e.size + " pieces)" : "") + " for " + SwlPadShop.told(e.price) + (e.item.m_CanUse == false ? ", though you cannot use it" : ""), "buy", function():String { return self.found.current() == e ? self.key() : ""; }, function():Void { self.pay(e); });
    }
    function pay(e:Object):Void {
        var no:String = hindrance(e); if (no != "") { say(no, true); return; } begin("buy", {was:SwlPadTradeData.used(bought), money:balance()}); var r = SwlPadTradeData.api().BuyItem(e.offer, e.search);
        if (r === false) { fail("The game refused. Perhaps somebody else was faster: search again."); return; } SwlPadTradeData.forget(e); for (var i:Number = 0; i < all.length; i++) if (all[i] == e) { all.splice(i, 1); break; } arrange(); if (!found.items.length) inList = false; // gone from the list at once, so it cannot be paid for twice
    }
    function busy():Boolean { if (wait == undefined) return false; remark("One moment, the game is still working on the last thing."); return true; }

    // ---- selling ----
    function unsellable(it:Object):String { return it == undefined ? "" : it.m_IsBoundToPlayer ? "This is bound to you and cannot be sold here." : ""; }
    function choose():Void {
        var it:Object = grid.item(); var pos:Number = grid.pos(); if (it == undefined || busy()) return; var no:String = unsellable(it); if (no != "") { say(no, true); return; } if (SwlPadTradeData.closed()) { say("The auction house is closed at the moment.", true); return; }
        var was:Number = last["t" + idOf(it)]; form = {pos:pos, id:idOf(it), sig:SwlPadCells.sig(it), name:it.m_Name, size:size(it), amount:size(it), price:was > 0 ? Math.max(SwlPadTradeData.LEAST, Math.min(SwlPadTradeData.MOST, Math.round(was * size(it)))) : SwlPadTradeData.LEAST, row:0}; hideTip();
    }
    function add(d:Number):Void { if (form.row == 0) form.price = Math.max(SwlPadTradeData.LEAST, Math.min(SwlPadTradeData.MOST, form.price + d)); else form.amount = Math.max(1, Math.min(form.size, form.amount + d)); }
    function nudge(b:Number):Void { if (b == held && n - heldAt < 170) run++; else run = 0; held = b; heldAt = n; add((b == SwlPadMenu.LEFT ? -1 : 1) * (run > 40 ? 100 : run > 14 ? 10 : 1)); } // faster the longer it is held
    function typed(s:String):Void { var d:String = ""; for (var i:Number = 0; i < s.length; i++) if (s.charCodeAt(i) >= 48 && s.charCodeAt(i) <= 57) d += s.charAt(i); var v:Number = parseInt(d, 10); if (form == undefined || isNaN(v)) return; if (form.row == 0) form.price = 0; else form.amount = 0; add(v); redraw(); }
    function refusal():String { // why this cannot be put up for sale
        var room:Number = sales.GetMaxItems(); if (room > 0 && SwlPadTradeData.used(sales) >= room) return "All " + room + " places for your sales are taken."; var fee:Number = SwlPadTradeData.fee(form.price, member()); if (fee > balance()) return "You cannot pay the fee: " + SwlPadTradeData.sum(fee);
        if (form.amount < form.size && SwlPadCells.free(host.bag) < 0) return "Selling a part of a stack needs a free space in your bags."; return "";
    }
    function confirm():Void {
        if (busy()) return; var no:String = refusal(); if (no != "") { say(no, true); return; } var self:SwlPadTrade = this; var o:Object = form; var price:Number = o.price; var amount:Number = o.amount;
        question("Cross again: put " + (amount > 1 ? amount + " " : "") + o.name + " up for " + SwlPadTradeData.long(price) + (amount > 1 ? " altogether" : "") + ". The fee of " + SwlPadTradeData.sum(SwlPadTradeData.fee(price, member())) + " is paid now", "put it up", function():String { return self.form == o ? [SwlPadCells.sig(self.host.bag.GetItemAt(o.pos)), o.price, o.amount, SwlPadTradeData.fee(price, self.member())].join("/") : ""; }, function():Void { self.sell(o, price, amount); });
    }
    function sell(o:Object, price:Number, amount:Number):Void {
        var it:Object = host.bag.GetItemAt(o.pos); if (!same(it, o)) { form = undefined; say("That item is not there any more.", true); return; } var no:String = refusal(); if (no != "") { say(no, true); return; } last["t" + o.id] = price / amount; // for one piece
        if (amount >= o.size) { offer(o.pos, it, price); return; } var to:Number = SwlPadCells.free(host.bag); begin("split", {to:to, id:o.id, name:o.name, amount:amount, price:price}); if (host.bag.SplitItem(host.bag.GetInventoryID(), o.pos, to, amount) === false) fail("The game did not split the stack. Nothing was put up for sale."); // the auction house only takes whole stacks
    }
    function offer(pos:Number, it:Object, price:Number):Void {
        var p:Object = SwlPadTradeData.priced(price); var T:Object = SwlPadTradeData.api(); if (p == undefined || T.SellItem == undefined) { SwlPadBar.say("trade: selling is not as expected"); end("Selling does not work here. R3: the game's window", true); return; }
        begin("sell", {pos:pos, sig:SwlPadCells.sig(it)}); if (T.SellItem(host.bag.GetInventoryID(), pos, p) === false) fail("The game refused. It is still in your bags.");
    }

    // ---- own sales and things bought ----
    function rows(v:Inventory, k:String):Array {
        var o:Array = []; var most:Number = v.GetMaxItems(); for (var i:Number = 0; i < most; i++) { var it:Object = v.GetItemAt(i); if (it == undefined) continue; var p:Object = k == "s" ? SwlPadTradeData.api().GetItemSalePrice(i) : undefined; var t:Number = p.m_TokenType1; o.push({id:k + i, pos:i, item:it, name:(it.m_Name == undefined ? "..." : it.m_Name) + (it.m_StackSize > 1 ? "  x" + it.m_StackSize : ""), icon:SwlPadBar.path(it.m_Icon), edge:SwlPadSlot.frameOf(it), line:it.m_ColorLine, colour:rare(it), price:p, coins:p == undefined ? "" : SwlPadShop.count(p.m_TokenType1_Amount) + " " + SwlPadIcon.coin(t > 0 ? t : SwlPadTradeData.coin())}); }
        return o;
    }
    function takeBack():Void {
        var e:Object = list.current(); if (e == undefined || busy()) return; var self:SwlPadTrade = this; var w:Object = {sig:SwlPadCells.sig(e.item)};
        question("Cross again: end this sale and take " + e.item.m_Name + " back", "take back", function():String { return self.tab + SwlPadCells.sig(self.sales.GetItemAt(e.pos)) + SwlPadTradeData.api().GetItemSalePrice(e.pos).m_TokenType1_Amount; }, function():Void { if (!SwlPadTrade.same(self.sales.GetItemAt(e.pos), w)) { self.say("That sale has changed. Look again.", true); return; } self.begin("back", {pos:e.pos, bag:SwlPadTradeData.used(self.host.bag), was:SwlPadTradeData.used(self.bought)}); if (SwlPadTradeData.api().CancelSellItem(e.pos) === false) self.fail("The game refused."); });
    }
    function claimable():Boolean { var T:Object = SwlPadTradeData.api(); return T.CanClaimTradepostPurchase == undefined || T.CanClaimTradepostPurchase() != false; }
    static function far():String { return SwlPadTradeData.game("Tradepost", "PurchaseClaimRestricted", "Without patron status you can take these out only at an auction house in the world."); }
    function claim():Void {
        var e:Object = list.current(); if (e == undefined || busy()) return; if (!claimable()) { say(far(), true); return; } var to:Number = SwlPadCells.free(host.bag); if (to < 0) { say("Your bags are full.", true); return; }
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
        var e:Object = letters.current(); if (e == undefined) return; var m:Object = e.mail; if (!m.m_IsRead) { m.m_IsRead = true; SwlPadTradeData.api().MarkAsRead(m.m_MailId); SwlPadTop.mail.other(); return; } // the server sends no word of it, so the game's window marks it by itself too
        if (!SwlPadTradeData.full(m)) { remark("There is nothing in this letter to take."); return; } if (busy()) return; var c:Number = SwlPadTradeData.holds(m); var room:Number = host.bag.GetMaxItems() - SwlPadTradeData.used(host.bag); if (c > room) { say(room > 0 ? "Your bags have room for " + room + ", this letter holds " + c + ". Make room first." : "Your bags are full.", true); return; }
        begin("gift", {key:e.key}); SwlPadTradeData.api().GetMailItems(m.m_MailId);
    }
    function throwAway():Void {
        var e:Object = letters.current(); if (e == undefined || busy()) return; var self:SwlPadTrade = this; var fat:Boolean = SwlPadTradeData.full(e.mail);
        question(fat ? "Cross again: delete this letter and lose " + SwlPadTradeData.inside(e.mail) + " in it for good" : "Cross again: delete this letter", fat ? "delete it with everything" : "delete", function():String { var m:Object = self.letter(e.key); return m == undefined || self.letters.current().key != e.key ? "" : SwlPadTradeData.full(m) + SwlPadTradeData.inside(m); }, function():Void { var m:Object = self.letter(e.key); if (m == undefined) return; self.begin("delete", {key:e.key}); SwlPadTradeData.api().DeleteMail(m.m_MailId); });
    }

    // ---- one step back ----
    function deep():Boolean { return open && (ask.open() || form != undefined || (tab == SEARCH && inList)); }
    function back():Void {
        if (wait == undefined) say(""); if (ask.open()) ask.no(); else if (form != undefined) { if (!busy()) form = undefined; } else inList = false; still = 0; hideTip(); redraw();
    }
    // ---- controller ----
    function press(b:Number):Void {
        if (b == SwlPadMenu.CROSS && n - shownAt < 350) return; if (b != SwlPadMenu.CROSS) touched = n; // not the press that opened the window
        ask.touch(); if (ask.look()) { say(SwlPadAsk.CHANGED, true); redraw(); return; } if (ask.press(b)) { still = 0; hideTip(); redraw(); return; }
        if (b == 7) { given = true; host.showScreen(0); SwlPadCfg.tap("NONE"); return; } if (wait == undefined) say(""); if (b == SwlPadMenu.CROSS && form == undefined && (tab != SEARCH || inList) && ask.seen != "" && !ask.steady(key())) { say(SwlPadAsk.CHANGED, true); redraw(); return; }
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
        if (!grid.move(b) && b == SwlPadMenu.CROSS) choose();
    }
    function inForm(b:Number):Void {
        if (b == SwlPadMenu.SQUARE) { if (wait == undefined) form = undefined; } else if (wait != undefined) say(""); else if (b == SwlPadMenu.UP || b == SwlPadMenu.DOWN) { if (form.size > 1) form.row = 1 - form.row; }
        else if (b == SwlPadMenu.LEFT || b == SwlPadMenu.RIGHT) nudge(b); else if (b == SwlPadMenu.L1) add(-10); else if (b == SwlPadMenu.R1) add(10); else if (b == 16) add(-100); else if (b == 17) add(100); else if (b == SwlPadMenu.CROSS) confirm();
        else if (b == SwlPadMenu.TRIANGLE) host.write.ask(form.row == 0 ? "Price" : "Amount", "Done", String(form.row == 0 ? form.price : form.amount), 9, ME, typed, this);
    }

    // ---- drawing ----
    function key():String { // what is under the cursor
        if (tab == SELL) return "g" + grid.key(); var e:Object = tab == SEARCH ? (inList ? found.current() : undefined) : tab == MAIL ? letters.current() : list.current(); return e == undefined ? "" : tab + e.id + (tab == MAIL ? "" : SwlPadCells.kind(tab == SALES ? sales.GetItemAt(e.pos) : tab == BOUGHT ? bought.GetItemAt(e.pos) : e.item) + "/" + e.total);
    }
    function show_(it:Object, title:String, right:String, second:String, third:String, colour:Number):Void { detail.show(it, title, right, second, wait != undefined ? "One moment..." : third, said, bad, colour, calm); }
    function shade(p:Number, it:Object):Number { return unsellable(it) != "" ? 35 : form != undefined && p != form.pos ? 55 : 100; }
    static function rare(it):Number { return SwlPadBag.rarity(it); }
    static function worth(it:Object):String { return SwlPadDetail.quality(it); }
    function redraw():Void {
        if (!open) return; money.text = "You have  " + SwlPadTradeData.long(balance()); for (var t:Number = 0; t < 5; t++) SwlPadArt.lit(tabs[t], t == tab); tabs["ends"][0]._visible = tabs["ends"][1]._visible = form == undefined;
        pages[0]._visible = tab == SEARCH; pages[1]._visible = tab == SELL; pages[2]._visible = tab == SALES || tab == BOUGHT; pages[3]._visible = tab == MAIL; note.text = ""; var h:Array = tab == SEARCH ? drawSearch() : tab == SELL ? drawSell() : tab == MAIL ? drawMail() : drawList(); ask.saw(key());
        if (form == undefined) h.push("R3: the game's window"); help.text = ask.open() ? host.helpAsk(verb) : host.help(h);
    }
    function shownKind():String { return kinds[f.kind].name; }
    function drawSearch():Array {
        var i:Number; var R:Array = ["Any"]; for (i = 1; i < 7; i++) R.push(SwlPadTradeData.game("MiscGUI", "PowerLevel_" + i, "Level " + i)); var least:Number = SwlPadTradeData.STACKS[f.stack]; var vals:Array = [types.length ? types[f.type].name : "none yet", kinds.length ? shownKind() : "All", R[f.rare], f.words == "" ? "-" : f.words, f.exact ? "Yes" : "No", f.usable ? "Yes" : "No", least ? least + " or more" : "Any", SwlPadTradeData.ORDERS[f.order]];
        var o:Array = []; for (i = 0; i < LABELS.length; i++) o.push({id:i, name:LABELS[i], value:vals[i], vcolour:i == 0 || i == 7 || (vals[i] != "Any" && vals[i] != "All" && vals[i] != "No" && vals[i] != "-") ? SwlPadArt.TEXT : SwlPadArt.FAINT}); filters.cold = inList; found.cold = !inList; filters.set(o); for (i = 0; i < LABELS.length; i++) filters.fit(filters.lines[i].val, vals[i]);
        found.draw(); filters.mc._alpha = inList ? 70 : 100; found.mc._alpha = inList ? 100 : 80;
        var c:Number = found.items.length; var slow:Boolean = out && n - searchedAt >= 15000; SwlPadArt.label(count, out ? (slow ? "No answer so far. You can search again." : "Searching...") : searchedAt < 0 ? "Choose what you look for, then search." : c ? c + (c == 1 ? " offer" : " offers") + ", page " + (Math.floor(found.sel / PAGE) + 1) + " of " + Math.ceil(c / PAGE) : all.length ? "Nothing among " + all.length + " offers that you can use." : fresh || searchedAt < shownAt ? "Choose what you look for, then search." : "No offers found.");
        if (!inList) { show_(undefined, "What are you looking for?", "", "", filters.sel == 3 ? "Part of the name, written with the keyboard on the screen." : filters.sel == 5 ? "Hides offers you cannot use yet, among those already found too." : "Cross: search. Nothing is searched before that.", SwlPadArt.TEXT);
            return [filters.sel == 3 ? "Cross: write" : "Cross: search", c ? "Square: to the offers" : "", "Triangle: clear", filters.sel == 3 ? "" : "Left / Right: change"]; }
        var e:Object = found.current(); if (e == undefined) { inList = false; return drawSearch(); } var no:String = hindrance(e); show_(e.item, e.name, worth(e.item), "Costs  " + SwlPadShop.told(e.price) + (e.size > 1 ? "   (" + SwlPadShop.count(Math.round(e.each)) + " each)" : ""), (no != "" ? SwlPadDetail.red(no) + "  " : "") + (e.item.m_CanUse == false ? "You cannot use this.  " : "") + "From " + e.seller + ", " + SwlPadTradeData.days(e.left) + ".");
        return ["Cross: buy", "Triangle: order", "Left / Right: page"];
    }
    function drawSell():Array {
        if (form != undefined && wait == undefined && !same(host.bag.GetItemAt(form.pos), form)) { form = undefined; ask.lost(); say("That item is not there any more.", true); }
        grid.draw(host.bag, true); SwlPadArt.label(note, SwlPadCells.room(host.bag)); var it:Object = grid.item(); var on_:Boolean = form != undefined; var price:Number = form.price;
        boxes[0].mc._visible = on_; boxes[1].mc._visible = on_ && form.size > 1; boxes[0].name.text = form.size > 1 ? "Price for all of them together" : "Price"; boxes[1].name.text = "Amount, of " + form.size; if (on_) { boxes[0].val.text = SwlPadTradeData.sum(price); boxes[1].val.text = String(form.amount); boxes[0].hot._visible = form.row == 0; boxes[1].hot._visible = form.row == 1; }
        var places:String = SwlPadTradeData.used(sales) + " of " + sales.GetMaxItems(); sums.mc._y = !on_ ? 86 : form.size > 1 ? 194 : 142;
        sums.text = !on_ ? "Choose something from your bags.\n \nFaded things are bound to you and cannot be sold.\n \nPlaces for sales in use:\n" + places : "Fee, paid now:\n" + SwlPadDetail.white(SwlPadTradeData.sum(SwlPadTradeData.fee(price, member()))) + "\nYou get when it is sold:\n" + SwlPadDetail.white(SwlPadTradeData.sum(SwlPadTradeData.gain(price, member()))) + (form.size > 1 && form.amount > 1 ? "\nPer piece:\n" + SwlPadDetail.white(SwlPadTradeData.sum(Math.round(price / form.amount))) : "");
        if (it == undefined) { show_(undefined, grid.most ? "Empty space" : "No bags to show", "", "", ""); return []; } var no:String = unsellable(it); show_(it, it.m_Name, worth(it), it.m_StackSize > 1 ? it.m_StackSize + " in this stack." : "", no != "" ? no : on_ ? (refusal() != "" ? SwlPadDetail.red(refusal()) : "Hold Left / Right to go faster. Lowest price: " + SwlPadTradeData.sum(SwlPadTradeData.LEAST)) : "");
        return on_ ? ["Cross: sell", "Triangle: type it", "L1 / R1: 10", "L2 / R2: 100", "Left / Right: 1"] : no != "" ? [] : ["Cross: set a price"];
    }
    function drawList():Array {
        var mine:Boolean = tab == SALES; list.set(rows(mine ? sales : bought, mine ? "s" : "b")); var most:Number = (mine ? sales : bought).GetMaxItems(); SwlPadArt.label(note, list.items.length + (most > 0 ? " of " + most : "") + " places"); var e:Object = list.current(); var free:Boolean = claimable();
        if (e == undefined) { show_(undefined, mine ? "You have nothing up for sale" : "Nothing is waiting here", "", "", mine ? "Choose something from your bags on the page Sell." : "What you buy waits here until you take it into your bags."); return []; }
        var p:Object = e.price; show_(e.item, e.name, worth(e.item), mine ? (p.m_TokenType1_Amount > 0 ? "For sale at  " + SwlPadTradeData.long(p.m_TokenType1_Amount) : "") : "", mine ? "The money comes by mail once it is sold." : free ? "" : SwlPadDetail.red(far())); return [mine ? "Cross: take back" : free ? "Cross: take it" : ""];
    }
    function roll(d:Number):Boolean { if (tab != MAIL || !SwlPadScroll.field(body, d)) return false; var see:Number = body.bottomScroll - body.scroll + 1; SwlPadArt.slide(bar, body.scroll - 1, see, body.maxscroll + see - 1); return true; }
    function drawMail():Array {
        var a:Array = mails(); letters.set(a); var unread:Number = 0; for (var i:Number = 0; i < a.length; i++) if (a[i].mark) unread++; SwlPadArt.label(note, unread ? unread + " not read" : a.length + (a.length == 1 ? " letter" : " letters")); var e:Object = letters.current(); var m:Object = e.mail; var read:Boolean = m.m_IsRead == true; var things:Array = SwlPadTradeData.things(m);
        for (var g:Number = 0; g < gifts.length; g++) { gifts[g].mc._visible = things[g] != undefined; if (things[g] != undefined) { host.setIcon(gifts[g], SwlPadBar.path(things[g])); gifts[g].dress(SwlPadArt.FAINT, undefined, 0); } }
        letters.fit(from, e == undefined ? "" : e.name); var txt:String = e == undefined ? "" : read ? SwlPadQuestData.plain(m.m_MessageBody).split("\r\n").join("\n").split("\r").join("\n") : "Not read yet."; if (e.id + txt != shownText) { shownText = e.id + txt; body.text = txt; body.scroll = 1; } body.textColor = read ? SwlPadArt.SOFT : SwlPadArt.FAINT;
        var over:Number = body.maxscroll; var see:Number = body.bottomScroll - body.scroll + 1; SwlPadArt.slide(bar, body.scroll - 1, see, over > 1 ? over + see - 1 : see);
        if (e == undefined) { show_(undefined, "No letters", "", "", "To write one, use the game's window."); return []; } var fat:Boolean = SwlPadTradeData.full(m); show_(undefined, e.name, SwlPadTradeData.date(m.m_SendTime), fat ? "Holds  " + SwlPadTradeData.inside(m) : "", SwlPadTradeData.days(m.m_TimeLeft) + (m.m_IsSendByTradepost ? "." : ".  To answer, use the game's window."), SwlPadArt.TEXT);
        return [!read ? "Cross: read" : fat ? "Cross: take everything" : "", "Triangle: delete", over > 1 ? "Right stick: scroll" : ""];
    }

    // The game's own tooltip, with what is worn in that place beside it, as the game's window shows it.
    function showTip():Void {
        var G:Object = _global.com.GameInterface.Tooltip; var P:Object = G.TooltipDataProvider; if (G.TooltipManager == undefined || P == undefined || form != undefined || ask.open() || tab == MAIL) return; var e:Object = tab == SEARCH ? (inList ? found.current() : undefined) : list.current(); var v:Object = tab == SELL ? host.bag : tab == SALES ? sales : bought; var pos:Number = tab == SELL ? grid.pos() : e.pos;
        if (tab == SEARCH ? e == undefined : v.GetItemAt(pos) == undefined) return; var d:Object = tab == SEARCH ? P.GetACGItemTooltip(e.item.m_ACGItem, e.item.m_Rank) : P.GetInventoryItemTooltip(v.GetInventoryID(), pos); if (d == undefined) return;
        var other:Array = []; var worn:ID32 = new ID32(_global.Enums.InvType.e_Type_GC_WeaponContainer, 0); for (var i:Number = 0; i < d.m_CurrentlyEquippedItems.length; i++) { var w:Object = tab == SEARCH ? P.GetInventoryItemTooltipCompareACGItem(worn, d.m_CurrentlyEquippedItems[i], e.item.m_ACGItem) : P.GetInventoryItemTooltipCompareInventoryItem(worn, d.m_CurrentlyEquippedItems[i], v.GetInventoryID(), pos); if (w != undefined) { w.m_IsEquipped = true; other.push(w); } }
        tip = SwlPadTipAt.beside(SwlPadLinks.stay(G.TooltipManager.GetInstance().ShowTooltip(mc, G.TooltipInterface.e_OrientationHorizontal, 0, SwlPadGuide.item(d), other)), mc, W, H);
    }
    function hideTip():Void { if (tip != undefined) tip.Close(); tip = undefined; }
    function frame():Void {
        var was:Object = wait; var k:String = ask.seen; watchIt(); if (host.tick % 6 == 0 && ask.look()) { say(SwlPadAsk.CHANGED, true); redraw(); } still++; if (still == 9 && wait == undefined) showTip(); if (was != wait || host.tick % 12 == 0) redraw(); if (k != ask.seen) { hideTip(); still = 0; }
    }
}
