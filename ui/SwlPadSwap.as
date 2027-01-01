// Trading with another player: the game's window stays, the controller's choice is marked in it, and your bags are beside it. Confirming shows both sides first, and any change makes that worthless.
import com.GameInterface.Game.CharacterBase;
import com.GameInterface.Inventory;
class SwlPadSwap {
    static var W:Number = 326; static var H:Number = 584; static var CALM:Number = 1200; static var ANSWER:Number = 4000; // ms: both sides must have been still for so long before a confirmation counts; so long the game has to answer
    var host:SwlPadBar; var mc:MovieClip; var w:MovieClip; var left:Boolean; var side:Number; var at:MovieClip; var grid:SwlPadCells; var ticks:Array; var sum:MovieClip; var under:MovieClip; var head:TextField; var room:TextField; var detail:SwlPadDetail; var view:SwlPadAsk; var sure:SwlPadSure; var help:SwlPadHint; var lists:Array;
    var since:Number; var was:String; var movedAt:Number; var asked:String; var askedAt:Number; var agreed:String; var goneAt:Number; var wait:Object; var said:String; var bad:Boolean; var cash:Number; var put:Object; var mark:MovieClip; var drawn:String; var tip:Object; var still:Number; var linked:Boolean; var heard:Boolean; var sent:Object; var undoAt:Number; var told:String; // heard: the game has said that our confirmation stands; sent: what we asked of it and have no answer to yet; undoAt: when a confirmation was taken back because of a change; told: the state last written to the log

    function SwlPadSwap(p:MovieClip, b:SwlPadBar) {
        host = b; mc = SwlPadArt.clip(p, "swap"); left = linked = heard = bad = false; side = 1; since = movedAt = askedAt = goneAt = cash = still = undoAt = 0; was = asked = agreed = said = drawn = told = ""; put = {}; ticks = []; lists = []; mc._visible = false;
    }
    var made:Boolean; function make():Void { // the parts of the window, when it is opened for the first time: the client goes through all there are, also hidden ones
        made = true; var b:SwlPadBar = host; SwlPadArt.panel(mc, W, H, "Your bags"); head = mc["head"]; room = SwlPadArt.text(mc, "room", 140, 15, W - 164, 13, "right", false, SwlPadArt.FAINT); grid = new SwlPadCells(mc, "grid", b, 22, 50, 6, 8, this);
        for (var c:Number = 0; c < 48; c++) { var t:MovieClip = SwlPadArt.clip(grid.mc, "tick" + c); t._x = (c % 6) * SwlPadCells.STEP; t._y = Math.floor(c / 6) * SwlPadCells.STEP; SwlPadArt.box(t, 1, 1, 17, 17, 8, SwlPadArt.GROUND, 90); SwlPadDaily.tick_(t, "t", 10, 10, .9); ticks.push(t); } // for what is on the table
        sum = SwlPadArt.clip(mc, "sum"); SwlPadArt.heading(sum, "h0", 14, 48, W - 28, "You give"); under = SwlPadArt.clip(sum, "under"); SwlPadArt.heading(under, "h1", 14, 48, W - 28, "You receive"); for (var i:Number = 0; i < 2; i++) lists.push(new SwlPadList(sum, "l" + i, b, 14, 74, W - 36, 9, 20, 50, 13));
        detail = new SwlPadDetail(mc, "detail", b, 14, 430, W - 28); view = detail.ask; sure = new SwlPadSure(mc, "sure", 14, 508, W - 28); help = new SwlPadHint(mc, "help", 14, 540, W - 28, 13, "center", false, SwlPadArt.SOFT);
    }
    static function win():MovieClip { var m:MovieClip = _root["tradecontroller"]["m_TradeWindow"]; return m != undefined && m._parent != undefined && m["m_Content"]["m_ClientItemSlots"].length > 0 && m["m_Content"]["m_PartnerInventory"] != undefined ? m : undefined; }
    static function U():Object { return SwlPadCfg.lib("Utils", "AcceptTrade"); } // the client has all of these in UtilsBase; in Utils they are undefined, and calling them does nothing at all
    function c():MovieClip { return w["m_Content"]; }
    function find():Boolean {
        if (!linked && U().SignalPartnerCashUpdated != undefined) { linked = true; U().SignalPartnerCashUpdated.Connect(onCash, this); U().SignalTradeEnded.Connect(onEnd, this); } var m:MovieClip = win(); if (m == w) return w != undefined;
        if (w != undefined) { unmark(); hideTip(); } w = m; fresh(); if (w != undefined) { was = print(); movedAt = getTimer(); SwlPadBar.say("group: a trade began"); } return w != undefined;
    }
    function fresh():Void { left = heard = false; agreed = asked = said = told = ""; cash = goneAt = undoAt = 0; put = {}; wait = sent = undefined; }
    function onEnd(ok:Boolean):Void { // the game says whether it was done; it ends also when the other side cancels, walks away or is gone
        if (w == undefined) return; SwlPadBar.say("group: trade ended, " + (ok ? "done" : "cancelled")); unmark(); hideTip(); w = undefined; fresh(); if (SwlPadGroup.ours()) SwlPadPopup.message(ok ? "The trade is done." : "The trade was cancelled.");
    }
    function onCash(n:Number):Void { cash = n > 0 ? n : 0; }
    function stop():Void { if (linked) { U().SignalPartnerCashUpdated.Disconnect(onCash, this); U().SignalTradeEnded.Disconnect(onEnd, this); } hideTip(); unmark(); }
    function wants():Boolean { return !left && !SwlPadGroupGame.fight(); }
    function waits():Boolean { return w != undefined; }
    function begin():Void { if (!made) make(); since = getTimer(); still = 0; side = 1; asked = said = ""; at = undefined; left = false; mc._visible = true; place(); draw(); }
    function end(shut:Boolean):Void { unmark(); hideTip(); mc._visible = false; asked = ""; if (shut && w != undefined) { left = true; SwlPadBar.say("group: trade cancelled here"); U().AbortTrade(); } }

    // ---- what is on the table ----
    function inv(p:Number):Inventory { return p ? c()["m_PartnerInventory"] : c()["m_ClientInventory"]; }
    function slots(p:Number):Array { return c()[p ? "m_PartnerItemSlots" : "m_ClientItemSlots"]; }
    function goods(p:Number):Array { var o:Array = []; var v:Inventory = inv(p); var n:Number = slots(p).length; for (var i:Number = 0; i < n; i++) { var it:Object = v.GetItemAt(i); if (it != undefined) o.push({pos:i, it:it}); } return o; }
    static function mark_(e:Object):String { var a:Object = e.it.m_ACGItem; return [e.pos, a.m_TemplateID0, a.m_TemplateID1, a.m_TemplateID2, a.m_Level, a.m_Seed, e.it.m_Name, e.it.m_StackSize, e.it.m_Rarity, e.it.m_Rank, e.it.m_XP, e.it.m_Pips, e.it.m_GlyphRank, e.it.m_SignetRank].join(":"); } // two things that differ in any of this are not the same thing
    function one(p:Number):Array { var g:Array = goods(p); var o:Array = []; for (var i:Number = 0; i < g.length; i++) o.push(mark_(g[i])); return o; }
    function print():String { return one(0).join("|") + "#" + one(1).join("|") + "#" + cash; }
    function mineOk():Boolean { return c()["m_HasAcceptedTrade"] == true; }
    function theirsOk():Boolean { return c()["m_PartnerAccepted"]._visible == true; }
    function held():Boolean { return mineOk() || sent.yes == true; } // confirmed, or on its way: both sides stay in view, and only taking it back or cancelling is left
    function state():String { return "ours " + goods(0).length + ", theirs " + goods(1).length + ", money " + (cash > 0 ? "yes" : "no") + ", we " + (mineOk() ? "confirmed" : "not") + ", they " + (theirsOk() ? "confirmed" : "not"); } // for the log: no names, no amounts
    function send(yes:Boolean):Void { // the game answers by SignalClientCharAccepted and its opposite, which its window keeps in m_HasAcceptedTrade
        var u:Object = U(); SwlPadBar.say("group: trade, asking the game to " + (yes ? "confirm" : "take back") + ", " + state() + (u.AcceptTrade == undefined ? ", but it has no such function" : "")); if (yes) u.AcceptTrade(); else u.NoLongerAcceptTrade();
    }
    function answer(n:Number):Void { // what became of what we asked
        var s:String = state(); if (s != told) { told = s; SwlPadBar.say("group: trade, " + s); }
        if (undoAt > 0 && n - undoAt > 1500) { undoAt = 0; if (mineOk()) { undoAt = n; send(false); } } // our confirmation was still on its way when the offer changed
        if (sent == undefined) return; var yes:Boolean = sent.yes;
        if (mineOk() == yes) { sent = undefined; still = 0; if (!yes) say("Taken back. You can change your offer."); else { said = ""; SwlPadSound.play("done"); } }
        else if (n - sent.at > ANSWER) { sent = undefined; SwlPadBar.say("group: trade, no answer to that"); say(yes ? "The game did not confirm the trade. Look at both sides and try again." : "The game did not take it back. Try again.", true); }
    }
    static function fewer(now:String, then:String):Boolean { // only things taken away, as happens when a trade goes through
        var a:Array = now.split("#"); var b:Array = then.split("#"); for (var p:Number = 0; p < 2; p++) { var x:Array = a[p] == "" ? [] : a[p].split("|"); var y:String = "|" + b[p] + "|"; for (var i:Number = 0; i < x.length; i++) if (y.indexOf("|" + x[i] + "|") < 0) return false; } return true;
    }
    function watch_():Void { // every frame, also while the pad is elsewhere: a confirmation holds only for exactly what was shown
        var n:Number = getTimer(); var now:String = print(); if (now != was) { was = now; movedAt = n; still = 0; if (asked != "" && now != asked) { asked = ""; view.lost(); say(SwlPadAsk.CHANGED, true); } } if (wait != undefined) { if (now != wait.was) wait = undefined; else if (n - wait.at > 1800) { wait = undefined; say("The game did not take that.", true); } }
        answer(n); if (agreed == "") return; if (mineOk()) heard = true; else if (heard) { lost(now != agreed ? "The offer changed, so your confirmation was taken back." : "The game took your confirmation back. Look at the offer again."); return; } if (now == agreed) { goneAt = 0; return; }
        if (heard && theirsOk() && fewer(now, agreed) && (goneAt == 0 || n - goneAt < 1000)) { if (goneAt == 0) goneAt = n; return; } // both agreed: it is most likely going through right now
        send(false); undoAt = n; lost("The offer changed, so your confirmation was taken back.");
    }
    function lost(why:String):Void { agreed = ""; heard = false; goneAt = 0; sent = undefined; say(why, true); SwlPadBar.say("group: trade, the confirmation is gone"); SwlPadPopup.message(why); }

    function say(s:String, no:Boolean):Void { said = s; bad = no == true; if (bad) SwlPadSound.play("refuse"); }

    // ---- one step back: from the question to choosing. Otherwise Circle ends the trade, as Esc does in the game's window ----
    function deep():Boolean { return w != undefined && asked != ""; }
    function back():Void { asked = said = ""; still = 0; draw(); }

    // ---- controller ----
    function parts():Array { // what can be marked in the game's window
        var o:Array = []; for (var p:Number = 0; p < 2; p++) { var a:Array = slots(p); for (var i:Number = 0; i < a.length; i++) { var m:MovieClip = a[i].GetSlotMC(); if (m != undefined) o.push({m:m, p:p, pos:i}); } } o.push({m:c()["m_AcceptButton"], k:"yes"}, {m:c()["m_AbortButton"], k:"no"}); return o;
    }
    function here():Object { var a:Array = parts(); for (var i:Number = 0; i < a.length; i++) if (a[i].m == at) return a[i]; at = a[0].m; return a[0]; }
    function go(b:Number):Boolean { // to the nearest one in that direction
        var h:Object = SwlPadPrompt.middle(here().m); var a:Array = parts(); var best:MovieClip; var score:Number = 1e9; var up:Boolean = b == SwlPadMenu.UP || b == SwlPadMenu.DOWN;
        for (var i:Number = 0; i < a.length; i++) { if (a[i].m == at) continue; var m:Object = SwlPadPrompt.middle(a[i].m); var x:Number = m.x - h.x; var y:Number = m.y - h.y; var d:Number = b == SwlPadMenu.UP ? -y : b == SwlPadMenu.DOWN ? y : b == SwlPadMenu.LEFT ? -x : x; var o:Number = Math.abs(up ? x : y); if (d > 6 && (up || o < 20) && d + o * 2 < score) { score = d + o * 2; best = a[i].m; } }
        if (best == undefined) return false; at = best; return true;
    }
    function press(b:Number):Void {
        if (getTimer() - since < 400 || w == undefined) return; still = 0; hideTip(); view.touch(); var shown:String = asked; asked = said = ""; if (held()) { if (b == SwlPadMenu.TRIANGLE) ask(); draw(); return; }
        if (shown != "") { if (b == SwlPadMenu.CROSS) confirm(shown); draw(); return; } // any other button: back to choosing
        if (view.press(b)) { say(SwlPadAsk.CHANGED, true); draw(); return; } if (b == SwlPadMenu.TRIANGLE) { ask(); draw(); return; }
        if (b == SwlPadMenu.CROSS && !view.steady(key())) { say(SwlPadAsk.CHANGED, true); draw(); return; }
        if (side == 1) { if (grid.move(b, true)) {} else if (b == SwlPadMenu.LEFT) side = 0; else if (b == SwlPadMenu.CROSS) give(); }
        else if (b == SwlPadMenu.CROSS) use(here()); else if (b == SwlPadMenu.UP || b == SwlPadMenu.DOWN || b == SwlPadMenu.LEFT || b == SwlPadMenu.RIGHT) { if (!go(b) && b == SwlPadMenu.RIGHT) side = 1; }
        if (b == SwlPadMenu.L1 || b == SwlPadMenu.R1) side = 1 - side; draw();
    }
    function key():String { if (side == 1) return grid.key(); var e:Object = here(); return e.k != undefined ? e.k + mineOk() : e.p + "/" + e.pos + "/" + SwlPadCells.sig(inv(e.p).GetItemAt(e.pos)); } // what is marked, on either side
    function offered(pos:Number):Boolean { // things stay in the bag until the trade is done; this only knows what was put in with the controller
        var e:Object = put["p" + pos]; if (e == undefined || SwlPadCells.kind(host.bag.GetItemAt(pos)) != e.kind) return false; var it:Object = inv(0).GetItemAt(e.slot); if (it != undefined && it.m_Name == e.name) return true; if (getTimer() - e.at > 1800) delete put["p" + pos]; return false;
    }
    function free():Boolean { if (mineOk()) { say("You have confirmed. {Triangle} takes that back.", true); return false; } if (wait != undefined || sent != undefined) return false; return true; }
    function give():Void {
        var sel:Number = grid.pos(); var it:Object = grid.item(); if (it == undefined || !free()) return; if (offered(sel)) { say("This is on the table already.", true); return; } if (it.m_IsBoundToPlayer == true) { say("This is bound to you and cannot be traded.", true); return; }
        var v:Inventory = inv(0); var slot:Number = v.GetFirstFreeItemSlot(); if (!(slot > -1 && slot < slots(0).length)) { say("There is no room left on the table.", true); return; } wait = {was:print(), at:getTimer()}; put["p" + sel] = {slot:slot, name:it.m_Name, kind:SwlPadCells.kind(it), at:getTimer()}; SwlPadSound.play("done"); v.AddItem(host.bag.GetInventoryID(), sel, slot);
    }
    function use(e:Object):Void {
        if (e.k == "yes") { ask(); return; } if (e.k == "no") { SwlPadBar.say("group: trade cancelled here"); U().AbortTrade(); return; } if (e.p == 1 || inv(0).GetItemAt(e.pos) == undefined || !free()) return;
        for (var k:String in put) if (put[k].slot == e.pos) delete put[k]; wait = {was:print(), at:getTimer()}; host.bag.AddItem(inv(0).GetInventoryID(), e.pos, Math.max(0, host.bag.GetFirstFreeItemSlot())); // as a right click in the game's window; with full bags as its bag does it, since the thing never left
    }
    function loading():Boolean { for (var p:Number = 0; p < 2; p++) { var g:Array = goods(p); for (var i:Number = 0; i < g.length; i++) if (g[i].it.m_Name == undefined || g[i].it.m_Name == "") return true; } return false; }
    function ask():Void { // both sides at a glance; the second press comes from here
        if (sent != undefined) return; if (mineOk()) { agreed = ""; heard = false; sent = {yes:false, at:getTimer()}; send(false); return; } if (wait != undefined) return; if (loading()) { say("The game is still fetching what is on the table.", true); return; }
        if (goods(0).length + goods(1).length == 0 && cash == 0) { say("There is nothing on the table yet.", true); return; } asked = print(); askedAt = getTimer(); SwlPadSound.play("ask"); lists[0].sel = lists[1].sel = 0;
    }
    function confirm(shown:String):Void {
        var n:Number = getTimer(); var now:String = print(); if (now != shown) { say(SwlPadAsk.CHANGED, true); return; } if (n - askedAt < 700 || n - movedAt < CALM) { asked = shown; return; } // a double press, or one meant for what was there a moment ago
        agreed = now; heard = false; goneAt = undoAt = 0; sent = {yes:true, at:n}; send(true);
    }

    // ---- drawing ----
    function place():Void { // beside the game's window, where there is room
        var b:Object = SwlPadGroupGame.bounds(w["m_Background"] != undefined ? w["m_Background"] : w, mc._parent); if (b == undefined) return; var v:Object = Stage["visibleRect"]; var k:Number = SwlPadArt.scale(W, H); mc._xscale = mc._yscale = k * 100; var x:Number = b.xMax + 10; if (x + W * k > v.x + v.width - 4) x = b.xMin - 10 - W * k; mc._x = Math.max(v.x + 4, x); mc._y = Math.max(v.y + 4, Math.min(v.y + v.height * .79 - H * k, b.yMin));
    }
    function unmark():Void { mark.removeMovieClip(); mark = undefined; drawn = ""; }
    function draw():Void {
        if (w == undefined) return; var ok:Boolean = mineOk(); var h:Boolean = held(); var q:Boolean = asked != "" || h; grid.mc._visible = room._visible = detail.mc._visible = !q; sum._visible = q; SwlPadArt.label(head, ok ? "You have confirmed" : h ? "Confirming..." : q ? "Confirm this trade?" : "Your bags"); var e:Object = side == 0 ? here() : undefined; var mk:String = side == 0 && !q ? String(at) : "";
        if (mk != drawn || (mk != "" && mark._parent == undefined)) { unmark(); if (mk != "") mark = SwlPadGroupGame.ring(c(), at, true); drawn = mk; }
        if (q) { // SwlPadSure's bar, with a stricter answer: see confirm()
            for (var p:Number = 0; p < 2; p++) table(p); if (h) { sure.key = "held"; sure.show(!ok ? "Waiting for the game..." : theirsOk() ? "Both sides have confirmed." : "Waiting for the other side..."); help.text = host.help([ok ? "Triangle: change the offer" : "", "Circle: cancel the trade"]); return; } sure.key = asked; sure.show(getTimer() - movedAt < CALM ? "Something just moved. One moment..." : goods(1).length || cash > 0 ? "Cross again: trade this" : "Cross again: give this for nothing!"); help.text = host.helpAsk("trade"); return;
        }
        sure.no(); bag(); view.saw(key()); var it:Object = side == 1 ? grid.item() : e.k == undefined ? inv(e.p).GetItemAt(e.pos) : undefined; var mine:Boolean = it != undefined; var bound:Boolean = it.m_IsBoundToPlayer == true;
        var words:String = wait != undefined || sent != undefined ? "One moment..." : theirsOk() ? "The other side has confirmed." : side == 0 && e.p == 1 && it != undefined ? "The other side gives this." + many(it) : it == undefined ? "" : bound ? "Bound to you, cannot be traded." : many(it).substr(1);
        detail.show(it, e.k == "yes" ? "Confirm the trade" : e.k == "no" ? "Cancel the trade" : it == undefined ? "Empty space" : it.m_Name, SwlPadDetail.quality(it), "", words, said, bad, e.k != undefined ? SwlPadArt.TEXT : undefined);
        help.text = host.help([side == 1 ? (mine && !bound && !offered(grid.pos()) ? "Cross: offer it" : "") : e.k != undefined ? "Cross: " + (e.k == "no" ? "cancel the trade" : "look and confirm") : e.p == 0 && mine ? "Cross: take it back" : "", "Triangle: confirm", "L1 / R1: " + (side ? "the table" : "your bags"), "Circle: cancel the trade"]);
    }
    static function many(it:Object):String { return it.m_StackSize > 1 ? " " + it.m_StackSize + " in this stack." : ""; }
    function table(p:Number):Void {
        var g:Array = goods(p); var o:Array = []; for (var i:Number = 0; i < g.length; i++) { var x = g[i].it; o.push({id:g[i].pos, name:x.m_Name, value:x.m_StackSize > 1 ? "x" + x.m_StackSize : "", colour:SwlPadBag.rarity(x), icon:SwlPadBar.path(x.m_Icon), edge:SwlPadSlot.frameOf(x), line:x.m_ColorLine}); } if (p == 1 && cash > 0) o.unshift({id:-2, name:"Money", value:SwlPadQuestData.number(cash)}); if (!o.length) o.push({id:-1, name:"Nothing", dim:true});
        var L:SwlPadList = lists[p]; if (o.length > L.rows) o = o.slice(0, L.rows - 1).concat([{id:-3, name:"and " + (o.length - L.rows + 1) + " more, see the window", colour:SwlPadArt.TEXT}]); if (p == 0) { under._y = o.length * 20 + 42; lists[1].mc._y = 74 + under._y; } L.sel = 0; L.items = o; L.cold = true; L.draw();
    }
    function shade(pos:Number, it:Object):Number { return it.m_IsBoundToPlayer == true || (it != undefined && offered(pos)) ? 40 : 100; }
    function bag():Void { SwlPadArt.label(room, SwlPadCells.room(host.bag)); grid.draw(host.bag, side == 1); grid.mc._alpha = side == 1 ? 100 : 70; for (var i:Number = 0; i < ticks.length; i++) { var p:Number = grid.top * grid.cols + i; ticks[i]._visible = p < grid.most && host.bag.GetItemAt(p) != undefined && offered(p); } }
    function showTip():Void { // the game's own, for what is marked
        var T:Object = _global.com.GameInterface.Tooltip; if (T.TooltipManager == undefined || T.TooltipDataProvider == undefined) return; var e:Object = side == 0 ? here() : undefined; if (e.k != undefined) return; var v:Inventory = side == 1 ? host.bag : inv(e.p); var pos:Number = side == 1 ? grid.pos() : e.pos; if (v.GetItemAt(pos) == undefined) return;
        var d:Object = T.TooltipDataProvider.GetInventoryItemTooltip(v.GetInventoryID(), pos); if (d != undefined) tip = SwlPadTipAt.beside(SwlPadLinks.stay(T.TooltipManager.GetInstance().ShowTooltip(mc, T.TooltipInterface.e_OrientationHorizontal, 0, SwlPadGuide.item(d))), mc, W, H);
    }
    function hideTip():Void { if (tip != undefined) tip.Close(); tip = undefined; }
    function tick():Void { still++; if (still == 9 && asked == "" && !held()) showTip(); if (host.tick % 6 == 0) { var k:String = view.seen; place(); draw(); if (k != view.seen) { hideTip(); still = 0; } } }
}
