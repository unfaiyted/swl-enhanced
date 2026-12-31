// The game's "Instant Purchase" for a controller: a list of item templates with picture, price and how many you have, shown at the left of whatever window opens it. Knows nothing about that window.
// Use: buy = new SwlPadBuy(mc, "buy", host, height); buy.show([template, ...], {fit:function(id):String, done:function(id), hand:function():Boolean, got:function():Boolean}). While buy.open pass on press(), frame() and draw(); deep() and back() for Circle; hide() and stop().
// got, if there is one, says that the purchase has done its work although nothing lies in the bags (an upgrade that is learned at once).
// What it sells can cost money: the currencies are sold for it. So nothing here is a guess. A price comes from the game or there is no sale; every sale is asked about, one at a time; the next one only after the game has answered this one, or half a minute of nothing.
import com.Utils.ID32;
class SwlPadBuy {
    static var W:Number = 350; static var ROWS:Number = 7; static var RH:Number = 49; static var CALM:Number = 450; // ms without Cross before another one counts: a held button that repeats, or a double press, is one press
    static var TEXTS:Number = 50201; static var SLOW:Number = 8000; static var GONE:Number = 30000; static var SAYS:Number = 3000; // the game's group of descriptions, by template; ms until we say that no answer came, until we take it for a no, and after a message of the game
    static var wait:Object; static var left:Number = -99999; // the purchase that has no answer yet, of all lists together; when one was asked for that nobody watches any more (the world was left)
    var mc:MovieClip; var host:SwlPadBar; var open:Boolean; var ids:Array; var offers:Array; var how:Object; var sel:Number; var top:Number; var rows:Array; var thumb:MovieClip; var clock:MovieClip; var heard:Boolean;
    var money:SwlPadHint; var about:SwlPadHint; var info:SwlPadHint; var help:SwlPadHint; var sure:SwlPadSure; var name:TextField; var asked:String; var said:String; var bad:Boolean; var crossAt:Number; var voidAt:Number; var H:Number; var logged:Boolean;

    function SwlPadBuy(p:MovieClip, n:String, b:SwlPadBar, h:Number) { // its place is set by the owner; h: at least 520
        mc = SwlPadArt.clip(p, n); mc.modal = this; host = b; H = h; mc.window = {w:W, h:H}; mc._visible = open = heard = logged = false; offers = []; ids = []; rows = []; sel = top = 0; crossAt = voidAt = -99999; asked = said = "";
        SwlPadArt.panel(mc, W, H, calm(SwlPadGear.ldb("MiscGUI", "InstantBuy_Title", "Instant purchase"))); ground(mc, W, H); money = new SwlPadHint(mc, "money", 170, 13, W - 190, 14, "right", false, SwlPadArt.COIN);
        for (var i:Number = 0; i < ROWS; i++) rows.push(row(i)); thumb = SwlPadArt.scroller(mc, "thumb", W - 11, 46, ROWS * RH - 4); var y:Number = 48 + ROWS * RH; SwlPadArt.group(SwlPadArt.clip(mc, "box"), 12, y, W - 24, H - 34 - y);
        name = SwlPadArt.text(mc, "name", 20, y + 4, W - 40, 15, "left", true, SwlPadArt.TEXT); about = new SwlPadHint(mc, "about", 22, y + 28, W - 44, 13, "left", false, SwlPadArt.SOFT); info = new SwlPadHint(mc, "info", 22, H - 56, W - 44, 13, "left", false, SwlPadArt.SOFT); info.room = 20;
        about.room = 42; sure = new SwlPadSure(mc, "sure", 12, H - 110, W - 24, 76); help = new SwlPadHint(mc, "help", 10, H - 28, W - 20, 13, "center", false, SwlPadArt.SOFT);
    }
    static function ground(m:MovieClip, w:Number, h:Number):Void { SwlPadArt.box(SwlPadArt.clip(m, "solid"), 1, 40, w - 2, h - 41, 5, SwlPadArt.GROUND, 75); } // below the title nothing of what is behind shows through: here one reads prices
    function row(i:Number):Object {
        var m:MovieClip = SwlPadArt.clip(mc, "row" + i); m._x = 12; m._y = 46 + i * RH; var w:Number = W - 28; SwlPadArt.plate(SwlPadArt.clip(m, "rest"), 0, 0, w, RH - 4, 3, 45); var hot:MovieClip = SwlPadArt.clip(m, "hot"); SwlPadArt.chosen(hot, 0, 0, w, RH - 4, 100);
        return {mc:m, hot:hot, slot:new SwlPadSlot(m, "slot", 7, 4, 88, true), name:SwlPadArt.text(m, "n", 52, 1, w - 58, 15, "left", false, SwlPadArt.TEXT), note:SwlPadArt.text(m, "t", 52, 22, 158, 13, "left", false, SwlPadArt.FAINT), price:new SwlPadHint(m, "p", w - 116, 21, 110, 15, "right", false, SwlPadArt.COIN)};
    }
    static function calm(s:String):String { return s.length > 2 && s == s.toUpperCase() ? s.charAt(0) + s.substr(1).toLowerCase() : s; } // the game writes many of its headings in capitals, our windows do not

    // ---- what the game says ----
    static function shop():Object { return _global.com.GameInterface.ShopInterface; }
    function read(id:Number):Object { // an offer as it is now. why: a reason not to sell it, "" if there is none
        var o:Object = {id:id, n:0, type:0, why:""}; var it:Object = SwlPadCraftFacts.make(id); o.item = it; o.name = it.m_Name == undefined ? "" : SwlPadQuestData.plain(it.m_Name); var p = it.m_TokenCurrencyPrice1; var t = it.m_TokenCurrencyType1;
        if (typeof(p) == "number" && p > 0 && p < 1e9 && Math.floor(p) == p) o.n = p; if (typeof(t) == "number" && t > 0) o.type = t;
        if (it == undefined || o.name == "" || it.m_ACGItem.m_TemplateID0 != id || !o.n || !o.type || it.m_TokenCurrencyPrice2 > 0) o.why = "The game does not tell the price here."; // two prices at once: the game's function for this takes only one
        else if (it.m_CanBuy == false) o.why = "This is not for sale to you."; else if (have(o.type) == undefined) o.why = "It cannot be seen here how much you can spend."; o.off = it.m_Discount > 0 ? it.m_Discount : 0; return o;
    }
    function have(t:Number):Number { var v = host.character.GetTokens(t); if (typeof(v) != "number" || !(v >= 0)) return undefined; return v; }
    function owned(id:Number):Number { var c:Number = 0; var most:Number = host.bag.GetMaxItems(); for (var i:Number = 0; i < most; i++) { var it:Object = host.bag.GetItemAt(i); if (it.m_ACGItem.m_TemplateID0 == id) c += it.m_StackSize > 0 ? it.m_StackSize : 1; } return c; }
    static function amount(n:Number, t:Number):String { return SwlPadQuestData.number(n) + " " + SwlPadIcon.coin(t); }
    static function key(o:Object):String { return o.id + "|" + o.name + "|" + o.n + "|" + o.type; } // what a question is about
    static function allowed():Boolean { return _global.com.GameInterface.Game.Character.GetClientCharacter().CanReceiveItems() == true; } // the game locks all of this until its tutorial is done
    static function locked():String { return SwlPadGear.ldb("GenericGUI", "InstantPurchaseLocked", "Instant purchase is locked until you finish the tutorial."); }

    // ---- opening and closing ----
    function show(list:Array, o:Object):Void { // what fits comes first, otherwise the game's order. The order stays as it is while the list is open
        how = o; ids = []; var i:Number; for (var k:Number = 0; k < 2; k++) for (i = 0; i < list.length; i++) if ((fit(list[i]) != "") == (k == 0)) ids.push(list[i]);
        sel = top = 0; said = asked = ""; bad = false; sure.no(); crossAt = getTimer(); open = mc._visible = true; load(); draw();
    }
    function hide():Void { if (!open) return; open = mc._visible = false; sure.no(); asked = ""; offers = []; }
    function stop():Void { if (wait.by == this) left = wait.at; settle(); hide(); }
    function fit(id:Number):String { var s:String = how.fit(id); return s == undefined ? "" : s; } // what the owner says about it: "" if it is of no use there now
    function load():Void { var i:Number; offers = []; for (i = 0; i < ids.length; i++) offers.push(read(ids[i])); if (!logged) for (i = 0; i < offers.length; i++) if (offers[i].why != "") { logged = true; SwlPadBar.say("buy: " + ids[i] + " cannot be sold here: price " + offers[i].item.m_TokenCurrencyPrice1 + ", currency " + offers[i].item.m_TokenCurrencyType1); break; } }
    function deep():Boolean { return asked != ""; }
    function back():Boolean { if (!deep()) return false; no(); said = ""; return true; } // false: there was no question, so the list itself is to be closed
    function no():Void { asked = ""; sure.no(); }

    // ---- buttons ----
    function refuse(s:String):Void { said = s; bad = true; SwlPadSound.play("refuse"); }
    function press(b:Number):Void {
        var n:Number = getTimer(); if (b == SwlPadMenu.CROSS) { var gap:Number = n - crossAt; crossAt = n; if (gap < CALM || n - voidAt < SwlPadAsk.AFTER) return; cross(); draw(); return; }
        no(); if (wait == undefined || b != SwlPadMenu.SQUARE) said = ""; var most:Number = ids.length;
        if (b == SwlPadMenu.UP) sel = (sel + most - 1) % most; else if (b == SwlPadMenu.DOWN) sel = (sel + 1) % most; else if (b == 7) hand(); if (open) draw();
    }
    function cross():Void {
        var o:Object = read(ids[sel]); offers[sel] = o; var k:String = key(o); if (asked != "" && asked != k) { lost(); return; } // never by an old price
        if (wait != undefined || getTimer() - left < GONE) { refuse("One moment, the last purchase is not answered yet."); no(); return; } if (o.why != "") { refuse(o.why); no(); return; } if (!allowed()) { refuse(locked()); no(); return; } if (shop().BuyItemTemplate == undefined) { refuse("The game does not sell here."); no(); return; }
        var h:Number = have(o.type); if (h < o.n) { refuse("You need " + amount(o.n - h, o.type) + " more."); no(); return; } if (!(host.bag.GetFirstFreeItemSlot() > -1)) { refuse("Your bags are full."); no(); return; }
        said = ""; asked = k; if (!sure.yes(k)) return; no(); go(o, h);
    }
    function lost():Void { no(); voidAt = getTimer(); refuse(SwlPadAsk.CHANGED); }
    function hand():Void { // the same list in the game's own window
        if (wait != undefined) { refuse("One moment, the last purchase is not answered yet."); return; } if (shop().SignalOpenInstantBuy == undefined) { refuse("The game's own window is not there."); return; } var a:Array = ids.slice(); if (how.hand() == false) { said = ""; return; } hide(); shop().SignalOpenInstantBuy.Emit(a);
    }

    // ---- the purchase: asked for once, then we look whether it really happened ----
    function go(o:Object, money:Number):Void {
        wait = {id:o.id, name:o.name, n:o.n, type:o.type, had:owned(o.id), money:money, at:getTimer(), by:this}; said = ""; var self:SwlPadBuy = this; clock = SwlPadArt.clip(host.root, "buyclock"); clock.onEnterFrame = function() { if (!self.host.gone()) self.look(); }; // goes on after the list is closed
        var C:Object = _global.com.GameInterface.Chat.SignalShowFIFOMessage; if (C != undefined) { heard = true; C.Connect(onNews, this); } SwlPadBar.say("buy: asked for one " + o.id + " at " + o.n + " of currency " + o.type); shop().BuyItemTemplate(o.id, o.type, o.n);
    }
    function onNews(s:String):Void { if (wait.by != this) return; s = SwlPadQuestData.plain(s); if (s != "" && wait.news == undefined) { wait.news = s; wait.newsAt = getTimer(); } } // often why it said no; what counts is what you have
    function settle():Void { if (wait.by == this) wait = undefined; if (heard) _global.com.GameInterface.Chat.SignalShowFIFOMessage.Disconnect(onNews, this); heard = false; clock.removeMovieClip(); clock = undefined; }
    function look():Void {
        var w:Object = wait; if (w.by != this) { settle(); return; } var n:Number = getTimer() - w.at; var paid:Boolean = have(w.type) < w.money;
        if (owned(w.id) > w.had || how.got() == true) { settle(); said = "Bought: " + w.name + "."; bad = false; SwlPadSound.play("done"); if (open) { draw(); how.done(w.id); } return; }
        if (!paid && w.news != undefined && getTimer() - w.newsAt > SAYS) { settle(); end("Not bought. " + w.news, w); return; }
        if (n > GONE) { settle(); end(paid ? "Paid, but it is not in your bags. Look there and in your mail." : "The game did not answer. Nothing was paid.", w); return; }
        if (n > SLOW && !w.slow) { w.slow = true; SwlPadBar.say("buy: no answer yet"); said = paid ? "Paid, but it has not arrived yet." : "No answer yet. Nothing was paid so far."; bad = true; if (open) draw(); }
    }
    function end(s:String, w:Object):Void { SwlPadBar.say("buy: " + w.id + " did not arrive, " + w.money + " before, " + have(w.type) + " now"); refuse(s); if (open) draw(); else SwlPadPopup.message(s); }

    // ---- drawing ----
    function frame():Void { // of the owner, while the list is open
        if (host.tick % 6) return; if (asked != "") { offers[sel] = read(ids[sel]); if (key(offers[sel]) != asked || offers[sel].why != "" || !(have(offers[sel].type) >= offers[sel].n)) { lost(); draw(); return; } }
        if (host.tick % 30 == 0) for (var i:Number = 0; i < offers.length; i++) if (offers[i].why != "") offers[i] = read(ids[i]); /* the client may only just be loading it */ if (host.tick % 12 == 0) draw();
    }
    function draw():Void {
        if (!open) return; if (sel < top) top = sel; if (sel > top + ROWS - 1) top = sel - ROWS + 1; var e:Object = offers[sel]; var h:Number = have(e.type); var i:Number;
        for (i = 0; i < ROWS; i++) {
            var r:Object = rows[i]; var o:Object = offers[top + i]; r.mc._visible = o != undefined; if (o == undefined) continue; var on_:Boolean = top + i == sel; r.hot._visible = on_; r.slot.item(host, o.item); SwlPadArt.short(r.name, o.name == "" ? "..." : o.name); r.name.textColor = o.item == undefined ? SwlPadArt.FAINT : on_ ? SwlPadArt.TEXT : SwlPadSlot.frameOf(o.item);
            var f:String = fit(o.id); var c:Number = owned(o.id); SwlPadArt.label(r.note, f != "" ? (c ? "Fits,  you have " + c : "Fits your item") : c ? "You have " + c : ""); r.note.textColor = f != "" ? SwlPadArt.GOOD : on_ ? SwlPadArt.SOFT : SwlPadArt.FAINT;
            r.price.text = !o.n || !o.type ? "price unknown" : (o.off ? "{#" + SwlPadArt.GOOD.toString(16) + "}-" + o.off + " %{#}  " : "") + amount(o.n, o.type); r.price.textColor = !o.n || !o.type ? SwlPadArt.SOFT : have(o.type) < o.n ? SwlPadArt.BAD : SwlPadArt.COIN;
        }
        SwlPadArt.slide(thumb, top, ROWS, offers.length); money.text = e.type && h != undefined ? amount(h, e.type) : "";
        var q:Boolean = sure.asks(asked); SwlPadArt.short(name, e.name); name.textColor = SwlPadSlot.frameOf(e.item); about.text = q ? "" : text(e.id); var s:String = said; if (s == "" && wait != undefined) s = "Waiting for the game..."; var calm_:Boolean = s == ""; if (calm_) s = e.why != "" ? e.why : h < e.n ? "You need " + amount(e.n - h, e.type) + " more." : fit(e.id) != "" ? fit(e.id) : how.fit == undefined ? "" : "Of no use for what lies there now.";
        info.text = q ? "" : s; info.textColor = !calm_ && said != "" ? (bad ? SwlPadArt.BAD : SwlPadArt.GOOD) : e.why != "" || h < e.n ? SwlPadArt.BAD : fit(e.id) != "" && calm_ ? SwlPadArt.GOOD : SwlPadArt.SOFT;
        sure.show(q ? "Cross again: buy one " + e.name + " for " + SwlPadQuestData.number(e.n) + " " + SwlPadIcon.named(e.type, e.type == _global.Enums.Token.e_Gold_Bullion_Token ? SwlPadGear.ldb("Tokens", "Token201_Plural", "Marks of Favour") : undefined) + ".\nYou have " + amount(h, e.type) + ",  " + amount(h - e.n, e.type) + " will be left." : "");
        var can:Boolean = e.why == "" && !(h < e.n) && wait == undefined; help.text = q ? host.helpAsk("buy") : host.help([can ? "Cross: buy" : "", shop().SignalOpenInstantBuy == undefined || wait != undefined ? "" : "R3: the game's window", "Circle: back"]);
    }
    static function text(id:Number):String { return SwlPadQuestData.plain(_global.com.Utils.LDBFormat.LDBGetText(TEXTS, id)).split("&nbsp;").join(" "); } // what the game writes about it
}
