// Bank window: bags on the left, the bank or the cabal's bank on the right. Opens with the game's bank window and closes it the same way the game does.
import com.GameInterface.DistributedValue;
import com.GameInterface.Inventory;
import com.Utils.ID32;
class SwlPadBank {
    static var COLS:Number = 6; static var ROWS:Number = 7; static var CELL:Number = 47; static var W:Number = 640; static var H:Number = 494; static var VAR:String = "bank_window";
    var mc:MovieClip; var host:SwlPadBar; var open:Boolean; var clock:MovieClip; var n:Number; var at:Number; var tries:Number; var parked:Boolean; var given:Boolean; var seen:Boolean;
    var panes:Array; var side:Number; var tabs:Array; var cabal:Boolean; var own:Inventory; var shared:Inventory;
    var carry:Object; var sure:String; var sureAt:Number; var wait:Object; var tidy:Object; var said:String; var tip:Object; var still:Number; var shownAt:Number;
    var name:TextField; var info:SwlPadHint; var help:SwlPadHint;

    function SwlPadBank(m:MovieClip, b:SwlPadBar) {
        mc = m; host = b; open = parked = given = seen = cabal = false; n = at = getTimer(); tries = 0; side = 0; tabs = []; panes = []; sure = said = ""; still = 0; mc._visible = false;
        SwlPadArt.panel(mc, W, H, "Bags"); own = make(_global.Enums.InvType.e_Type_GC_BankContainer); shared = make(_global.Enums.InvType.e_Type_GC_GuildContainer);
        tabs = SwlPadArt.strip(mc, "tab", 334, 12, W - 358, 5, ["Bank", "Cabal bank"]);
        for (var p:Number = 0; p < 2; p++) panes.push(pane(p, 24 + p * 310));
        name = SwlPadArt.text(mc, "name", 24, 404, W - 48, 16, "left", true, 0xFFFFFF); info = new SwlPadHint(mc, "info", 24, 429, W - 48, 13, "left", false, 0xB4C2D6); help = new SwlPadHint(mc, "help", 14, H - 30, W - 28, 12, "center", false, 0x9FB2CC);
        var self:SwlPadBank = this; clock = b.root.createEmptyMovieClip("bankclock", 43); clock.onEnterFrame = function() { self.tick(); }; // runs while we are hidden too
    }
    function make(type:Number):Inventory { return new Inventory(new ID32(type, host.me.GetInstance())); }
    function pane(p:Number, x:Number):Object {
        var m:MovieClip = SwlPadArt.clip(mc, "pane" + p); m._x = x; m._y = 64; var cells:Array = []; var S:Number = SwlPadBar.SIZE;
        for (var c:Number = 0; c < COLS * ROWS; c++) {
            var k:MovieClip = SwlPadArt.clip(m, "c" + c); k._x = (c % COLS) * CELL; k._y = Math.floor(c / COLS) * CELL; SwlPadArt.box(k, 0, 0, S, S, 5, 0x1A212D, 80);
            var art:MovieClip = SwlPadArt.clip(k, "art"); var edge:MovieClip = SwlPadArt.clip(k, "edge"); var pick:MovieClip = SwlPadArt.clip(k, "pick"); SwlPadArt.ring(pick, -2, -2, S + 4, S + 4, 7, 3, 0xFFD24A, 100);
            cells.push({mc:k, art:art, edge:edge, pick:pick, icon:undefined, path:"", colour:-1, count:SwlPadArt.text(k, "n", 0, S - 18, S - 3, 11, "right", true, 0xFFFFFF)});
        }
        var thumb:MovieClip = SwlPadArt.clip(m, "thumb"); SwlPadArt.box(thumb, COLS * CELL + 2, 0, 4, 100, 2, 0x9FC7FF, 60);
        return {mc:m, cells:cells, thumb:thumb, sel:0, top:0, room:SwlPadArt.text(mc, "room" + p, x + 100, p ? 40 : 16, 178, 12, "right", false, 0x8FA3BD)};
    }

    // ---- following the game's window ----
    static function win():MovieClip { return _root["bank"]["m_Window"]; }
    static function wanted():Boolean { return Boolean(DistributedValue.GetDValue(VAR, false)); }
    function tick():Void {
        n = getTimer(); var w:MovieClip = win();
        if (w == undefined || !wanted()) { seen = given = parked = false; if (open) { host.showScreen(0); SwlPadCfg.tap("NONE"); } return; }
        if (!seen) { seen = true; at = n; tries = 0; } if (given || SwlPadCfg.num("Settings.OurBank") == 0) return;
        if (parked && host.shown != 10) { parked = false; tries = 0; } // the game's question has been answered
        if (open || parked) { w._visible = false; return; }
        if (tries < 3 && (tries == 0 || n - at >= 3000)) { tries++; at = n; host.request(16); } // again if the DLL missed it
    }
    function show(v:Boolean):Void {
        if (v == open) return; open = v; mc._visible = v; carry = wait = tidy = undefined; sure = said = ""; hideTip();
        if (v) { parked = false; SwlPadArt.place(mc, W, H); still = 0; shownAt = n; if (!hasCabal()) cabal = false; redraw(); return; }
        var w:MovieClip = win(); if (host.next == 10 && w != undefined) { parked = true; return; }
        if (w != undefined) w._visible = true; if (!given && w != undefined) DistributedValue.SetDValue(VAR, false);
    }
    function stop():Void { hideTip(); clock.removeMovieClip(); if (win() != undefined) win()._visible = true; }
    function hasCabal():Boolean { return _global.com.GameInterface.Guild.GuildBase.HasGuild() == true && shared.IsInitialized(); } // as the game decides about its own tab

    // ---- items ----
    function inv(p:Number):Inventory { return p == 0 ? host.bag : cabal ? shared : own; }
    static function size(it:Object):Number { return it.m_StackSize > 0 ? it.m_StackSize : 1; }
    static function same(a:Object, b:Object):Boolean { return a.m_Name == b.m_Name && a.m_Rarity == b.m_Rarity && a.m_IsBoundToPlayer == b.m_IsBoundToPlayer && a.m_ACGItem.m_TemplateID0 == b.m_ACGItem.m_TemplateID0; } // never mixes bound and unbound
    static function fits(it:Object, pile:Object):Boolean { return pile != undefined && pile.m_MaxStackSize > 1 && size(pile) + size(it) <= pile.m_MaxStackSize && same(it, pile); }
    function mailed(p:Number, pos:Number):Boolean { var T:Object = _global.com.GameInterface.Tradepost; return p == 1 && !cabal && T.IsItemInComposeMail != undefined && T.IsItemInComposeMail(pos) == true; }
    function send(from:Number, pos:Number, to:Number, slot:Number, asked:String, when:Number):Boolean { // false: nothing was sent
        var a:Inventory = inv(from); var b:Inventory = inv(to); var it:Object = a.GetItemAt(pos); if (it == undefined || wait != undefined) return false;
        if (mailed(from, pos) || mailed(to, slot)) { said = "This is part of a letter you are writing."; return false; }
        if (from == 0 && to == 1 && cabal && _global.com.GameInterface.Friends.CanWithdrawFromBank(host.me) == false) { // the game asks here too
            var key:String = pos + it.m_Name; if (asked != key || n - when < 250) { sure = key; sureAt = asked == key ? when : n; said = "You may not take things out of the cabal's bank. Cross again: put it in anyway."; return false; }
        }
        wait = {p:from, pos:pos, id:it.m_ACGItem.m_TemplateID0, size:size(it), at:n, name:it.m_Name}; b.AddItem(a.GetInventoryID(), pos, slot); return true;
    }
    function across(asked:String, when:Number):Void {
        var pos:Number = panes[side].sel; var it:Object = inv(side).GetItemAt(pos); if (it == undefined) return; var b:Inventory = inv(1 - side); var slot:Number = -1;
        for (var i:Number = 0; i < b.GetMaxItems() && slot < 0; i++) if (fits(it, b.GetItemAt(i))) slot = i;
        if (slot < 0) slot = b.GetFirstFreeItemSlot(); if (!(slot >= 0)) { said = side == 0 ? "The bank is full." : "Your bags are full."; return; } send(side, pos, 1 - side, slot, asked, when);
    }
    function arrived():Void { // did the last move happen? The server decides
        if (wait == undefined) return; var it:Object = inv(wait.p).GetItemAt(wait.pos); if (it == undefined || it.m_ACGItem.m_TemplateID0 != wait.id || size(it) != wait.size) { wait = undefined; still = 0; return; }
        if (n - wait.at > 1500) { said = "The game did not move " + wait.name + "."; tidy = wait = undefined; }
    }
    function merge():Void { // one pair at a time, waiting for the server in between
        if (tidy == undefined || wait != undefined) return; var v:Inventory = inv(tidy.p); var most:Number = v.GetMaxItems();
        for (var i:Number = 0; i < most; i++) { var a:Object = v.GetItemAt(i); if (a == undefined || !(a.m_MaxStackSize > size(a))) continue;
            for (var j:Number = i + 1; j < most; j++) { var b:Object = v.GetItemAt(j); if (b == undefined || !fits(b, a) || mailed(tidy.p, i)) continue; if (send(tidy.p, j, tidy.p, i)) { tidy.count++; return; } } }
        said = tidy.count ? tidy.count + (tidy.count == 1 ? " stack" : " stacks") + " merged." : "No stacks to merge here."; tidy = undefined;
    }

    // ---- controller ----
    function press(b:Number):Void {
        if (b == SwlPadMenu.CROSS && n - shownAt < 350) return; // not the press that opened the bank
        var asked:String = sure; var when:Number = sureAt; sure = said = ""; tidy = undefined; var p:Object = panes[side]; var most:Number = inv(side).GetMaxItems(); var col:Number = p.sel % COLS;
        if (b == SwlPadMenu.L1 || b == SwlPadMenu.R1) { if (!hasCabal()) said = "There is no cabal bank to show."; else if (wait == undefined) { cabal = !cabal; if (carry.p == 1) carry = undefined; panes[1].sel = panes[1].top = 0; } }
        else if (b == SwlPadMenu.UP) { if (p.sel >= COLS) p.sel -= COLS; } else if (b == SwlPadMenu.DOWN) { if (p.sel + COLS < most) p.sel += COLS; else if (Math.floor(p.sel / COLS) < Math.floor((most - 1) / COLS)) p.sel = most - 1; }
        else if (b == SwlPadMenu.LEFT) { if (col > 0) p.sel--; else if (side == 1) step(0); } else if (b == SwlPadMenu.RIGHT) { if (col < COLS - 1 && p.sel < most - 1) p.sel++; else if (side == 0) step(1); }
        else if (b == 7) { given = true; host.showScreen(0); SwlPadCfg.tap("NONE"); return; } // selling and buying more room are only in the game's window
        else if (carry != undefined && (b == SwlPadMenu.CROSS || b == SwlPadMenu.SQUARE)) { if (carry.p != side || carry.pos != p.sel) { if (!send(carry.p, carry.pos, side, p.sel, asked, when) && sure != "") { redraw(); return; } } carry = undefined; }
        else if (b == SwlPadMenu.TRIANGLE) { if (carry != undefined) carry = undefined; else if (side == 1 && cabal) said = "The cabal's bank belongs to everybody, so it is not tidied."; else tidy = {p:side, count:0}; }
        else if (b == SwlPadMenu.CROSS) across(asked, when); else if (b == SwlPadMenu.SQUARE && inv(side).GetItemAt(p.sel) != undefined) carry = {p:side, pos:p.sel};
        still = 0; hideTip(); redraw();
    }
    function step(to:Number):Void { var a:Object = panes[side]; var b:Object = panes[to]; var row:Number = Math.floor(a.sel / COLS) - a.top + b.top; side = to; b.sel = Math.max(0, Math.min(inv(to).GetMaxItems() - 1, row * COLS + (to ? 0 : COLS - 1))); }

    // ---- drawing ----
    function redraw():Void { if (!open) return; draw(0); draw(1);
        for (var t:Number = 0; t < 2; t++) SwlPadArt.lit(tabs[t], (t == 1) == cabal); tabs[1]._visible = tabs["ends"][0]._visible = tabs["ends"][1]._visible = hasCabal();
        var s = carry != undefined ? inv(carry.p).GetItemAt(carry.pos) : inv(side).GetItemAt(panes[side].sel); name.text = s == undefined ? "Empty space" : s.m_Name; name.textColor = s == undefined ? 0x8FA3BD : SwlPadBag.rarity(s);
        info.text = said != "" ? said : wait != undefined ? "..." : carry != undefined ? "Go to the space where it should go, on either side." : s != undefined && s.m_StackSize > 1 ? s.m_StackSize + " in this stack." : "";
        help.text = carry != undefined ? "Cross: put down     Triangle: cancel" : "Cross: " + (side ? "take out" : "put in") + "     Square: place     Triangle: merge stacks     " + "R3: the game's window     Circle: close";
    }
    function draw(p:Number):Void {
        var o:Object = panes[p]; var v:Inventory = inv(p); var most:Number = v.GetMaxItems(); if (!(most > 0)) most = 0; if (o.sel >= most) o.sel = Math.max(0, most - 1); var row:Number = Math.floor(o.sel / COLS); if (row < o.top) o.top = row; if (row >= o.top + ROWS) o.top = row - ROWS + 1;
        var used:Number = 0; for (var u:Number = 0; u < most; u++) if (v.GetItemAt(u) != undefined) used++; o.room.text = used + " of " + most + " used"; o.mc._alpha = p == side ? 100 : 72;
        for (var c:Number = 0; c < o.cells.length; c++) {
            var k:Object = o.cells[c]; var i:Number = o.top * COLS + c; k.mc._visible = i < most; if (!k.mc._visible) continue;
            var it = v.GetItemAt(i); host.setIcon(k, it == undefined ? "" : SwlPadBar.path(it.m_Icon)); k.count.text = it != undefined && it.m_StackSize > 1 ? String(it.m_StackSize) : "";
            var col:Number = it == undefined ? -2 : SwlPadBag.rarity(it); var S:Number = SwlPadBar.SIZE; if (col != k.colour) { k.colour = col; k.edge.clear(); SwlPadArt.ring(k.edge, 0, 0, S, S, 5, col < 0 ? 1 : 2, col < 0 ? 0xFFFFFF : col, col < 0 ? 14 : 90); }
            k.pick._visible = p == side && i == o.sel; k.mc._alpha = (carry.p == p && carry.pos == i) || (wait.p == p && wait.pos == i) ? 45 : 100;
        }
        var rows:Number = Math.ceil(most / COLS); o.thumb._visible = rows > ROWS; o.thumb._yscale = ROWS * CELL * ROWS / rows; o.thumb._y = ROWS * CELL * o.top / rows;
    }
    function showTip():Void {
        var T:Object = _global.com.GameInterface.Tooltip; var pos:Number = panes[side].sel; if (T.TooltipManager == undefined || T.TooltipDataProvider == undefined || inv(side).GetItemAt(pos) == undefined) return;
        var d:Object = T.TooltipDataProvider.GetInventoryItemTooltip(inv(side).GetInventoryID(), pos); if (d != undefined) tip = T.TooltipManager.GetInstance().ShowTooltip(mc, T.TooltipInterface.e_OrientationHorizontal, 0, d);
    }
    function hideTip():Void { if (tip != undefined) tip.Close(); tip = undefined; }
    function frame():Void { var busy:Boolean = wait != undefined || tidy != undefined; arrived(); merge(); still++; if (still == 9 && carry == undefined && !busy) showTip(); if (busy || host.tick % 12 == 0) redraw(); }
}
