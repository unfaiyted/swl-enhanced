// Trading with another player: the game's window stays, the controller's choice is marked in it, and your bags are beside it. Confirming shows both sides first, and any change makes that worthless.
import com.GameInterface.Game.CharacterBase;
import com.GameInterface.Inventory;
class SwlPadSwap {
    static var COLS:Number = 6; static var ROWS:Number = 8; static var CELL:Number = 47; static var W:Number = 326; static var H:Number = 544; static var CALM:Number = 1200; // ms both sides must have been still before a confirmation counts
    var host:SwlPadBar; var mc:MovieClip; var w:MovieClip; var left:Boolean; var side:Number; var sel:Number; var top:Number; var at:MovieClip; var cells:Array; var grid:MovieClip; var sum:MovieClip; var thumb:MovieClip; var head:TextField; var room:TextField; var name:TextField; var info:SwlPadHint; var help:SwlPadHint; var lists:Array;
    var since:Number; var was:String; var movedAt:Number; var asked:String; var askedAt:Number; var agreed:String; var goneAt:Number; var wait:Object; var said:String; var cash:Number; var put:Object; var mark:MovieClip; var drawn:String; var tip:Object; var still:Number; var linked:Boolean; var heard:Boolean; // heard: the game has said that our confirmation stands

    function SwlPadSwap(p:MovieClip, b:SwlPadBar) {
        host = b; mc = SwlPadArt.clip(p, "swap"); left = linked = heard = false; side = 1; sel = top = since = movedAt = askedAt = goneAt = cash = still = 0; was = asked = agreed = said = drawn = ""; put = {}; cells = []; lists = []; mc._visible = false; var S:Number = SwlPadBar.SIZE;
        SwlPadArt.panel(mc, W, H, "Your bags"); head = mc["head"]; room = SwlPadArt.text(mc, "room", 140, 15, W - 164, 13, "right", false, 0x8FA3BD); grid = SwlPadArt.clip(mc, "grid"); grid._x = 22; grid._y = 44;
        for (var c:Number = 0; c < COLS * ROWS; c++) {
            var k:MovieClip = SwlPadArt.clip(grid, "c" + c); k._x = (c % COLS) * CELL; k._y = Math.floor(c / COLS) * CELL; SwlPadArt.box(k, 0, 0, S, S, 5, 0x1A212D, 80); var art:MovieClip = SwlPadArt.clip(k, "art"); var edge:MovieClip = SwlPadArt.clip(k, "edge"); var tick:MovieClip = SwlPadArt.clip(k, "tick"); SwlPadArt.box(tick, 1, 1, 17, 17, 8, 0x0A0C10, 90); SwlPadDaily.tick_(tick, "t", 10, 10, .9);
            var pick:MovieClip = SwlPadArt.clip(k, "pick"); SwlPadArt.ring(pick, -2, -2, S + 4, S + 4, 7, 3, 0xFFD24A, 100); cells.push({mc:k, art:art, edge:edge, pick:pick, tick:tick, icon:undefined, path:"", colour:-1, count:SwlPadArt.text(k, "n", 0, S - 20, S - 3, 13, "right", true, 0xFFFFFF)});
        }
        thumb = SwlPadArt.clip(grid, "thumb"); SwlPadArt.box(thumb, COLS * CELL + 2, 0, 4, 100, 2, 0x9FC7FF, 60);
        sum = SwlPadArt.clip(mc, "sum"); for (var i:Number = 0; i < 2; i++) { SwlPadArt.text(sum, "h" + i, 20, 42 + i * 202, W - 40, 15, "left", true, i ? 0x7FDB8A : 0xFFD98A).text = i ? "You receive" : "You give"; var L:SwlPadList = new SwlPadList(sum, "l" + i, b, 14, 63 + i * 202, W - 30, 9, 20, 50, 13); lists.push(L); }
        name = SwlPadArt.text(mc, "name", 20, 430, W - 40, 16, "left", true, 0xFFFFFF); info = new SwlPadHint(mc, "info", 22, 452, W - 44, 14, "left", false, 0xB4C2D6); help = new SwlPadHint(mc, "help", 14, 500, W - 28, 13, "center", false, 0x9FB2CC);
    }
    static function win():MovieClip { var m:MovieClip = _root["tradecontroller"]["m_TradeWindow"]; return m != undefined && m._parent != undefined && m["m_Content"]["m_ClientItemSlots"].length > 0 && m["m_Content"]["m_PartnerInventory"] != undefined ? m : undefined; }
    static function U():Object { return _global.com.GameInterface.Utils; }
    function c():MovieClip { return w["m_Content"]; }
    function find():Boolean {
        if (!linked && U().SignalPartnerCashUpdated != undefined) { linked = true; U().SignalPartnerCashUpdated.Connect(onCash, this); } var m:MovieClip = win(); if (m == w) return w != undefined;
        if (w != undefined) { unmark(); hideTip(); } w = m; left = false; agreed = asked = said = ""; cash = 0; put = {}; wait = undefined; goneAt = 0; if (w != undefined) { was = print(); movedAt = getTimer(); SwlPadBar.say("group: a trade began"); } return w != undefined;
    }
    function onCash(n:Number):Void { cash = n > 0 ? n : 0; }
    function stop():Void { if (linked) U().SignalPartnerCashUpdated.Disconnect(onCash, this); hideTip(); unmark(); }
    function wants():Boolean { return !left && !SwlPadGroupGame.fight(); }
    function waits():Boolean { return w != undefined; }
    function begin():Void { since = getTimer(); still = 0; side = 1; asked = said = ""; at = undefined; left = false; mc._visible = true; place(); draw(); }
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
    static function fewer(now:String, then:String):Boolean { // only things taken away, as happens when a trade goes through
        var a:Array = now.split("#"); var b:Array = then.split("#"); for (var p:Number = 0; p < 2; p++) { var x:Array = a[p] == "" ? [] : a[p].split("|"); var y:String = "|" + b[p] + "|"; for (var i:Number = 0; i < x.length; i++) if (y.indexOf("|" + x[i] + "|") < 0) return false; } return true;
    }
    function watch_():Void { // every frame, also while the pad is elsewhere: a confirmation holds only for exactly what was shown
        var n:Number = getTimer(); var now:String = print(); if (now != was) { was = now; movedAt = n; still = 0; if (asked != "" && now != asked) { asked = ""; said = "Something changed. Look at it again."; } } if (wait != undefined) { if (now != wait.was) wait = undefined; else if (n - wait.at > 1800) { wait = undefined; said = "The game did not take that."; } }
        if (agreed == "") return; if (mineOk()) heard = true; else if (heard) { agreed = ""; return; } if (now == agreed) { goneAt = 0; return; }
        if (heard && theirsOk() && fewer(now, agreed) && (goneAt == 0 || n - goneAt < 1000)) { if (goneAt == 0) goneAt = n; return; } // both agreed: it is most likely going through right now
        agreed = ""; goneAt = 0; U().NoLongerAcceptTrade(); said = "The offer changed, so your confirmation was taken back."; SwlPadBar.say("group: trade changed after confirming, taken back"); SwlPadPopup.message(said);
    }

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
    function most():Number { var n:Number = host.bag.GetMaxItems(); return n > 0 ? n : 0; }
    function press(b:Number):Void {
        if (getTimer() - since < 400 || w == undefined) return; still = 0; hideTip(); var shown:String = asked; asked = said = ""; 
        if (shown != "") { if (b == SwlPadMenu.CROSS) confirm(shown); draw(); return; } // any other button: back to choosing
        if (b == SwlPadMenu.TRIANGLE) { ask(); draw(); return; }
        if (side == 1) { var c_:Number = sel % COLS; if (b == SwlPadMenu.LEFT) { if (c_ > 0) sel--; else side = 0; } else if (b == SwlPadMenu.RIGHT) { if (c_ < COLS - 1 && sel < most() - 1) sel++; } else if (b == SwlPadMenu.UP) { if (sel >= COLS) sel -= COLS; } else if (b == SwlPadMenu.DOWN) { if (sel + COLS < most()) sel += COLS; } else if (b == SwlPadMenu.CROSS) give(); }
        else if (b == SwlPadMenu.CROSS) use(here()); else if (b == SwlPadMenu.UP || b == SwlPadMenu.DOWN || b == SwlPadMenu.LEFT || b == SwlPadMenu.RIGHT) { if (!go(b) && b == SwlPadMenu.RIGHT) side = 1; }
        if (b == SwlPadMenu.L1 || b == SwlPadMenu.R1) side = 1 - side; draw();
    }
    function offered(pos:Number):Boolean { // things stay in the bag until the trade is done; this only knows what was put in with the controller
        var e:Object = put["p" + pos]; if (e == undefined) return false; var it:Object = inv(0).GetItemAt(e.slot); if (it != undefined && it.m_Name == e.name) return true; if (getTimer() - e.at > 1800) delete put["p" + pos]; return false;
    }
    function free():Boolean { if (mineOk()) { said = "You have confirmed. Triangle takes that back."; return false; } if (wait != undefined) return false; return true; }
    function give():Void {
        var it:Object = host.bag.GetItemAt(sel); if (it == undefined || !free()) return; if (offered(sel)) { said = "This is on the table already."; return; } if (it.m_IsBoundToPlayer == true) { said = "This is bound to you and cannot be traded."; return; }
        var v:Inventory = inv(0); var slot:Number = v.GetFirstFreeItemSlot(); if (!(slot >= 0) || slot >= slots(0).length) { said = "There is no room left on the table."; return; } wait = {was:print(), at:getTimer()}; put["p" + sel] = {slot:slot, name:it.m_Name, at:getTimer()}; v.AddItem(host.bag.GetInventoryID(), sel, slot);
    }
    function use(e:Object):Void {
        if (e.k == "yes") { ask(); return; } if (e.k == "no") { SwlPadBar.say("group: trade cancelled here"); U().AbortTrade(); return; } if (e.p == 1 || inv(0).GetItemAt(e.pos) == undefined || !free()) return;
        for (var k:String in put) if (put[k].slot == e.pos) delete put[k]; wait = {was:print(), at:getTimer()}; host.bag.AddItem(inv(0).GetInventoryID(), e.pos, host.bag.GetFirstFreeItemSlot()); // as a right click in the game's window
    }
    function loading():Boolean { for (var p:Number = 0; p < 2; p++) { var g:Array = goods(p); for (var i:Number = 0; i < g.length; i++) if (g[i].it.m_Name == undefined || g[i].it.m_Name == "") return true; } return false; }
    function ask():Void { // both sides at a glance; the second press comes from here
        if (mineOk()) { agreed = ""; U().NoLongerAcceptTrade(); said = "Taken back. You can change your offer."; return; } if (wait != undefined) return; if (loading()) { said = "The game is still fetching what is on the table."; return; }
        if (goods(0).length + goods(1).length == 0 && cash == 0) { said = "There is nothing on the table yet."; return; } asked = print(); askedAt = getTimer(); lists[0].sel = lists[1].sel = 0;
    }
    function confirm(shown:String):Void {
        var n:Number = getTimer(); var now:String = print(); if (now != shown) { said = "Something changed. Look at it again."; return; } if (n - askedAt < 700 || n - movedAt < CALM) { asked = shown; return; } // a double press, or one meant for what was there a moment ago
        agreed = now; heard = false; goneAt = 0; U().AcceptTrade(); SwlPadBar.say("group: trade confirmed");
    }

    // ---- drawing ----
    function place():Void { // beside the game's window, where there is room
        var b:Object = SwlPadGroupGame.bounds(w["m_Background"] != undefined ? w["m_Background"] : w, mc._parent); if (b == undefined) return; var v:Object = Stage["visibleRect"]; var k:Number = SwlPadArt.scale(); mc._xscale = mc._yscale = k * 100; var x:Number = b.xMax + 10; if (x + W * k > v.x + v.width - 4) x = b.xMin - 10 - W * k; mc._x = Math.max(v.x + 4, x); mc._y = Math.max(v.y + 4, Math.min(v.y + v.height * .79 - H * k, b.yMin));
    }
    function unmark():Void { mark.removeMovieClip(); mark = undefined; drawn = ""; }
    function draw():Void {
        if (w == undefined) return; var ok:Boolean = mineOk(); var q:Boolean = asked != ""; grid._visible = room._visible = !q; sum._visible = q; head.text = q ? "Confirm this trade?" : "Your bags"; var it = undefined; var e:Object = side == 0 ? here() : undefined; var key:String = side == 0 && !q ? String(at) : "";
        if (key != drawn || (key != "" && mark._parent == undefined)) { unmark(); if (key != "") mark = SwlPadGroupGame.ring(c(), at, true); drawn = key; } if (q) for (var p:Number = 0; p < 2; p++) table(p); else bag();
        if (side == 1) it = host.bag.GetItemAt(sel); else if (e.k == undefined) it = inv(e.p).GetItemAt(e.pos);
        var calm:Boolean = getTimer() - movedAt >= CALM; name.text = q ? (goods(1).length || cash > 0 ? "" : "You get nothing for this!") : e.k == "yes" ? (ok ? "Take back your confirmation" : "Confirm the trade") : e.k == "no" ? "Cancel the trade" : it == undefined ? "Empty space" : it.m_Name; name.textColor = q ? 0xFF9A90 : it == undefined ? (e.k == undefined ? 0x8FA3BD : 0xFFFFFF) : SwlPadBag.rarity(it);
        info.textColor = said != "" ? 0xFFD98A : 0xB4C2D6; info.text = said != "" ? said : q ? (calm ? "If anything changes, you are asked again." : "Something just moved. One moment...") : wait != undefined ? "..." : ok ? (theirsOk() ? "Both have confirmed." : "You have confirmed. Waiting for the other side.") : theirsOk() ? "The other side has confirmed." : side == 0 && e.p == 1 && it != undefined ? "The other side gives this." + many(it) : it != undefined && it.m_IsBoundToPlayer == true ? "Bound to you, cannot be traded." : it != undefined ? many(it).substr(1) : "";
        help.text = q ? "Cross: yes, trade     Triangle: back\nCircle: cancel the trade" : (side == 1 ? (it != undefined && !ok && it.m_IsBoundToPlayer != true && !offered(sel) ? "Cross: offer it     " : "") : e.k != undefined ? "Cross: " + (e.k == "no" ? "cancel it     " : ok ? "take it back     " : "look and confirm     ") : e.p == 0 && it != undefined && !ok ? "Cross: take it back     " : "") + "L1 / R1: " + (side ? "the table" : "your bags") + "\nTriangle: " + (ok ? "change the offer" : "confirm") + "     Circle: cancel";
    }
    static function many(it:Object):String { return it.m_StackSize > 1 ? " " + it.m_StackSize + " in this stack." : ""; }
    function table(p:Number):Void {
        var g:Array = goods(p); var o:Array = []; for (var i:Number = 0; i < g.length; i++) { var x = g[i].it; o.push({id:g[i].pos, name:x.m_Name, value:x.m_StackSize > 1 ? "x" + x.m_StackSize : "", colour:SwlPadBag.rarity(x), icon:SwlPadBar.path(x.m_Icon)}); } if (p == 1 && cash > 0) o.unshift({id:-2, name:"Money", value:SwlPadQuestData.number(cash)}); if (!o.length) o.push({id:-1, name:"Nothing", dim:true});
        var L:SwlPadList = lists[p]; if (o.length > L.rows) o = o.slice(0, L.rows - 1).concat([{id:-3, name:"and " + (o.length - L.rows + 1) + " more, see the window", colour:0xFFD98A}]); if (p == 0) { sum["h1"]._y = 63 + o.length * 20 + 18; lists[1].mc._y = sum["h1"]._y + 21; } L.sel = 0; L.items = o; L.draw(); for (var r:Number = 0; r < L.lines.length; r++) L.lines[r].hot._visible = false;
    }
    function bag():Void {
        var n:Number = most(); if (sel >= n) sel = Math.max(0, n - 1); var row:Number = Math.floor(sel / COLS); if (row < top) top = row; if (row >= top + ROWS) top = row - ROWS + 1; var used:Number = 0; for (var u:Number = 0; u < n; u++) if (host.bag.GetItemAt(u) != undefined) used++; room.text = used + " of " + n + " used"; grid._alpha = side == 1 ? 100 : 70;
        for (var i:Number = 0; i < cells.length; i++) {
            var k:Object = cells[i]; var pos:Number = top * COLS + i; k.mc._visible = pos < n; if (!k.mc._visible) continue; var it = host.bag.GetItemAt(pos); host.setIcon(k, it == undefined ? "" : SwlPadBar.path(it.m_Icon)); k.count.text = it != undefined && it.m_StackSize > 1 ? String(it.m_StackSize) : "";
            var col:Number = it == undefined ? -2 : SwlPadBag.rarity(it); var S:Number = SwlPadBar.SIZE; if (col != k.colour) { k.colour = col; k.edge.clear(); SwlPadArt.ring(k.edge, 0, 0, S, S, 5, col < 0 ? 1 : 2, col < 0 ? 0xFFFFFF : col, col < 0 ? 14 : 90); } k.pick._visible = side == 1 && pos == sel; k.tick._visible = it != undefined && offered(pos); k.art._alpha = it.m_IsBoundToPlayer == true || k.tick._visible ? 35 : 100;
        }
        var rows:Number = Math.ceil(n / COLS); thumb._visible = rows > ROWS; thumb._yscale = ROWS * CELL * ROWS / rows; thumb._y = ROWS * CELL * top / rows;
    }
    function showTip():Void { // the game's own, for what is marked
        var T:Object = _global.com.GameInterface.Tooltip; if (T.TooltipManager == undefined || T.TooltipDataProvider == undefined) return; var e:Object = side == 0 ? here() : undefined; if (e.k != undefined) return; var v:Inventory = side == 1 ? host.bag : inv(e.p); var pos:Number = side == 1 ? sel : e.pos; if (v.GetItemAt(pos) == undefined) return;
        var d:Object = T.TooltipDataProvider.GetInventoryItemTooltip(v.GetInventoryID(), pos); if (d != undefined) tip = T.TooltipManager.GetInstance().ShowTooltip(mc, T.TooltipInterface.e_OrientationHorizontal, 0, d);
    }
    function hideTip():Void { if (tip != undefined) tip.Close(); tip = undefined; }
    function tick():Void { still++; if (still == 9 && asked == "") showTip(); if (host.tick % 6 == 0) { place(); draw(); } }
}
