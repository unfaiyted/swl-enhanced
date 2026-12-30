// Bank window: bags on the left, the bank or the cabal's bank on the right. Opens with the game's bank window and closes it the same way the game does.
import com.GameInterface.DistributedValue;
import com.GameInterface.Inventory;
import com.Utils.ID32;
class SwlPadBank {
    static var W:Number = 640; static var H:Number = 540; static var X2:Number = 334; static var VAR:String = "bank_window"; static var LETTER:String = "This is part of a letter you are writing."; static var WAIT:String = "One moment, the game is still moving the last thing.";
    var mc:MovieClip; var host:SwlPadBar; var open:Boolean; var clock:MovieClip; var n:Number; var at:Number; var tries:Number; var parked:Boolean; var given:Boolean; var seen:Boolean; var looks:Number; var lookedAt:Number;
    var panes:Array; var side:Number; var tabs:Array; var alone:MovieClip; var rooms:Array; var cabal:Boolean; var own:Inventory; var shared:Inventory; // alone: the heading in place of the tabs, for somebody without a cabal
    var carry:Object; var about:Object; var wait:Object; var tidy:Object; var said:String; var bad:Boolean; var calm:Boolean; var tip:Object; var still:Number; var shownAt:Number; // carry, about: {p, pos, kind} of what is carried, and of what the menu is about
    var detail:SwlPadDetail; var ask:SwlPadAsk; var help:SwlPadHint; var pick:SwlPadPick; var split:SwlPadSplit; var more:SwlPadMore;

    function SwlPadBank(m:MovieClip, b:SwlPadBar) {
        mc = m; host = b; open = parked = given = seen = cabal = bad = false; n = at = getTimer(); tries = 0; side = 0; said = ""; still = 0; mc._visible = false; looks = lookedAt = 0; look();
        var self:SwlPadBank = this; clock = b.root.createEmptyMovieClip("bankclock", 43); clock.onEnterFrame = function() { if (!b.gone()) self.tick(); }; // runs while we are hidden too
    }
    var made:Boolean; function make():Void { // the parts of the window, when it is opened for the first time: the client goes through all there are, also hidden ones
        made = true; var b:SwlPadBar = host; SwlPadArt.panel(mc, W, H, "Bank");
        SwlPadArt.heading(mc, "left", 24, 47, 282, "Your bags"); alone = SwlPadArt.clip(mc, "alone"); SwlPadArt.heading(alone, "right", X2, 47, 282, "Bank"); tabs = SwlPadArt.strip(mc, "tab", X2, 44, 282, 5, ["Bank", "Cabal bank"]);
        rooms = [SwlPadArt.text(mc, "room0", 160, 48, 144, 13, "right", false, SwlPadArt.FAINT), SwlPadArt.text(mc, "room1", X2, 15, 282, 13, "right", false, SwlPadArt.FAINT)]; panes = [new SwlPadCells(mc, "pane0", b, 24, 78, 6, 7, this), new SwlPadCells(mc, "pane1", b, X2, 78, 6, 7, this)];
        detail = new SwlPadDetail(mc, "detail", b, 14, 410, W - 28); ask = detail.ask; more = new SwlPadMore(b, ask); help = new SwlPadHint(mc, "help", 14, H - 31, W - 28, 13, "center", false, SwlPadArt.SOFT); pick = new SwlPadPick(mc, "pick", b, W - 12, H - 36); split = new SwlPadSplit(mc, "split", b, W - 12, H - 36);
    }
    function look():Boolean { // the bank's contents: true if they have just come
        var I:Object = _global.Enums.InvType; var v:Object = win().m_Content.m_ViewsContainer; var guild:Boolean = _global.com.GameInterface.Guild.GuildBase.HasGuild() == true; var a:Boolean = SwlPadCells.live(own); var b:Boolean = shared.IsInitialized() && SwlPadCells.live(shared); if (a && (b || !guild)) return false;
        looks++; lookedAt = n; own = SwlPadCells.store(own, I.e_Type_GC_BankContainer, host.me, v.m_StoreAndSellView.m_Inventory); if (!b) shared = SwlPadCells.store(undefined, I.e_Type_GC_GuildContainer, host.me, v.m_GuildBankView.m_GuildContainer.m_Inventory);
        if (open && !a && SwlPadCells.live(own)) SwlPadBar.say("bank: contents there, look " + looks); if (open && looks == 20 && !a) SwlPadBar.say("bank: the game shows us no contents"); return (!a && SwlPadCells.live(own)) || (!b && shared.IsInitialized());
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
        if (tries < 3 && (tries == 0 || n - at > 2999)) { tries++; at = n; host.request(16); } // again if the DLL missed it
    }
    function show(v:Boolean):Void {
        if (v == open) return; if (v && !made) make(); open = v; mc._visible = v; settle(); wait = tidy = undefined; split.drop(); say(""); hideTip();
        if (v) { parked = false; SwlPadArt.place(mc, W, H); SwlPadTipAt.room(mc, W, 1); still = 0; shownAt = n; looks = 0; own = shared = undefined; look(); if (!hasCabal()) cabal = false; ask.touch(); redraw(); return; }
        var w:MovieClip = win(); if (host.next == 10 && w != undefined) { parked = true; return; }
        if (w != undefined) w._visible = true; if (!given && w != undefined) DistributedValue.SetDValue(VAR, false);
    }
    function stop():Void { hideTip(); clock.removeMovieClip(); if (win() != undefined) win()._visible = true; }
    function hasCabal():Boolean { return _global.com.GameInterface.Guild.GuildBase.HasGuild() == true && shared.IsInitialized(); } // as the game decides about its own tab

    // ---- items ----
    function inv(p:Number):Inventory { return p == 0 ? host.bag : cabal ? shared : own; }
    function say(s:String, no:Boolean):Void { said = s; bad = no == true; calm = false; if (bad) SwlPadSound.play("refuse"); }
    function remark(s:String):Void { say(s); calm = true; } // nothing was done and nothing refused
    static function fits(it:Object, pile:Object):Boolean { return pile != undefined && pile.m_MaxStackSize > 1 && SwlPadCells.size(pile) + SwlPadCells.size(it) <= pile.m_MaxStackSize && SwlPadCells.kind(it) == SwlPadCells.kind(pile); } // never mixes bound and unbound
    function mailed(p:Number, pos:Number):Boolean { var T:Object = _global.com.GameInterface.Tradepost; return p == 1 && !cabal && T.IsItemInComposeMail != undefined && T.IsItemInComposeMail(pos) == true; }
    function still_(o:Object):Boolean { return o != undefined && SwlPadCells.kind(inv(o.p).GetItemAt(o.pos)) == o.kind; }
    function send(from:Number, pos:Number, to:Number, slot:Number, sure:Boolean):Boolean { // false: nothing was sent
        var a:Inventory = inv(from); var b:Inventory = inv(to); var it:Object = a.GetItemAt(pos); if (it == undefined || wait != undefined || split.busy()) return false; if (from == to && pos == slot) return false;
        if (mailed(from, pos) || mailed(to, slot)) { say(LETTER, true); return false; }
        if (from == 0 && to == 1 && cabal && !sure && _global.com.GameInterface.Friends.CanWithdrawFromBank(host.me) == false) { // the game asks here too
            var self:SwlPadBank = this; ask.ask("Cross again: put this in, though you may not take things out of the cabal's bank", function():String { return self.cabal + SwlPadCells.sig(a.GetItemAt(pos)) + ">" + SwlPadCells.sig(b.GetItemAt(slot)); }, function():Void { self.carry = undefined; self.send(from, pos, to, slot, true); }); return false;
        }
        wait = {p:from, pos:pos, was:SwlPadCells.sig(it), at:n, name:it.m_Name}; SwlPadSound.play("done"); b.AddItem(a.GetInventoryID(), pos, slot); return true;
    }
    function across():Void {
        var pos:Number = panes[side].pos(); var it:Object = inv(side).GetItemAt(pos); if (it == undefined) return; if (wait != undefined || split.busy()) { remark(WAIT); return; } var b:Inventory = inv(1 - side); var most:Number = b.GetMaxItems(); var slot:Number = -1;
        for (var i:Number = 0; i < most && slot < 0; i++) if (fits(it, b.GetItemAt(i)) && !mailed(1 - side, i)) slot = i;
        if (slot < 0) slot = SwlPadCells.free(b); if (slot < 0) { say(side == 1 ? "Your bags are full." : cabal ? "The cabal's bank is full." : "The bank is full.", true); return; } send(side, pos, 1 - side, slot);
    }
    function arrived():Void { // did the last move happen? The server decides
        if (wait == undefined) return; if (SwlPadCells.sig(inv(wait.p).GetItemAt(wait.pos)) != wait.was) { wait = undefined; still = 0; return; }
        if (n - wait.at > 1500) { say("The game did not move " + wait.name + ".", true); tidy = wait = undefined; }
    }
    function merge():Void { // one pair at a time, waiting for the server in between
        if (tidy == undefined || wait != undefined) return; var v:Inventory = inv(tidy.p); var most:Number = v.GetMaxItems();
        for (var i:Number = 0; i < most; i++) { var a:Object = v.GetItemAt(i); if (a == undefined || !(a.m_MaxStackSize > SwlPadCells.size(a)) || mailed(tidy.p, i)) continue;
            for (var j:Number = i + 1; j < most; j++) { var b:Object = v.GetItemAt(j); if (b == undefined || !fits(b, a) || mailed(tidy.p, j)) continue; if (send(tidy.p, j, tidy.p, i)) { tidy.count++; return; } } }
        if (tidy.count) say(tidy.count + (tidy.count == 1 ? " stack" : " stacks") + " merged."); else remark("No stacks to merge here."); tidy = undefined;
    }

    // ---- one step back ----
    function settle():Void { carry = undefined; pick.hide(); ask.no(); }
    function deep():Boolean { return open && (carry != undefined || split.open || pick.open || ask.open()); }
    function back():Void { say(""); if (ask.open()) ask.no(); else if (split.open) split.hide(); else if (pick.open) pick.hide(); else carry = undefined; still = 0; redraw(); }

    // ---- controller ----
    function press(b:Number):Void {
        if (b == SwlPadMenu.CROSS && n - shownAt < 350) return; // not the press that opened the bank
        ask.touch(); tidy = undefined; if (ask.look()) { say(SwlPadAsk.CHANGED, true); redraw(); return; } if (ask.press(b)) { still = 0; redraw(); return; } say("");
        if (split.open) { split.press(b); heard(); still = 0; redraw(); return; } if (pick.open && (b == SwlPadMenu.L1 || b == SwlPadMenu.R1)) pick.hide(); if (pick.open) { chosen(pick.press(b)); still = 0; redraw(); return; }
        if (b == SwlPadMenu.L1 || b == SwlPadMenu.R1) { if (!hasCabal()) say("There is no cabal bank to show.", true); else if (wait != undefined || split.busy()) remark(WAIT); else { cabal = !cabal; if (carry.p == 1) carry = undefined; panes[1].sel = panes[1].top = 0; } }
        else if (b == 7) { hand(); return; }
        else if (b == SwlPadMenu.L2) { if (carry != undefined) {} else if (wait != undefined || split.busy()) remark(WAIT); else if (side == 1 && cabal) remark("Slots for the cabal's bank cannot be bought here."); else { more.offer(inv(side), side ? "bank" : "bag"); extra(); } }
        else if (panes[side].move(b, true)) {} else if (b == SwlPadMenu.LEFT) { if (side == 1) step(0); } else if (b == SwlPadMenu.RIGHT) { if (side == 0) step(1); } else act(b);
        still = 0; hideTip(); redraw();
    }
    function act(b:Number):Void {
        var g:SwlPadCells = panes[side]; var pos:Number = g.pos(); if (b == SwlPadMenu.TRIANGLE && carry != undefined) { carry = undefined; return; } if (!ask.steady(key())) { if (g.item() != undefined || carry != undefined) say(SwlPadAsk.CHANGED, true); return; }
        if (carry != undefined) {
            if (carry.p == side && carry.pos == pos) { carry = undefined; return; } if (!still_(carry)) { carry = undefined; say("What you were moving is not there any more.", true); return; } if (wait != undefined || split.busy()) { remark(WAIT); return; }
            send(carry.p, carry.pos, side, pos); if (!ask.open()) carry = undefined; return;
        }
        if (b == SwlPadMenu.TRIANGLE) { if (side == 1 && cabal) say("The cabal's bank belongs to everybody, so it is not tidied.", true); else if (split.busy()) remark(WAIT); else tidy = {p:side, count:0}; }
        else if (b == SwlPadMenu.CROSS) across(); else if (b == SwlPadMenu.SQUARE && g.item() != undefined) menu(g.item(), pos);
    }
    function menu(it:Object, pos:Number):Void {
        var a:Array = [{id:"move", name:"Move to a space"}]; if (it.m_StackSize > 1 && !(side == 1 && cabal)) a.push({id:"split", name:"Split"}); about = {p:side, pos:pos, kind:SwlPadCells.kind(it)}; var c:MovieClip = panes[side].clip(); pick.show(panes[side].mc._x + c._x + SwlPadBar.SIZE + 8, panes[side].mc._y + c._y, it.m_Name, a); // the game does not split in the cabal's bank either
    }
    function chosen(k:String):Void {
        if (k == "" || k == undefined) return; if (!still_(about)) { say(SwlPadAsk.CHANGED, true); return; } if (k == "move") { carry = about; return; } if (wait != undefined) { remark(WAIT); return; } if (mailed(about.p, about.pos)) { say(LETTER, true); return; }
        var c:MovieClip = panes[side].clip(); split.start(inv(about.p), about.pos, panes[side].mc._x + c._x + SwlPadBar.SIZE + 8, panes[side].mc._y + c._y); heard();
    }
    function extra():Void { if (more.told != "") { say(more.told, more.bad); calm = more.calm; more.told = ""; } }
    function heard():Void { var s:String = split.told(); if (s != "") { said = s; bad = split.bad; calm = false; } }
    function hand():Void { given = true; host.showScreen(0); SwlPadCfg.tap("NONE"); } // selling is only in the game's window
    function step(to:Number):Void { var a:SwlPadCells = panes[side]; var b:SwlPadCells = panes[to]; var row:Number = Math.floor(a.sel / a.cols) - a.top + b.top; side = to; b.sel = Math.max(0, Math.min(inv(to).GetMaxItems() - 1, row * b.cols + (to ? 0 : b.cols - 1))); }
    function key():String { return side + panes[side].key(); }

    // ---- drawing ----
    function shade(pos:Number, it:Object, g:Object):Number { var p:Number = g == panes[0] ? 0 : 1; return (carry.p == p && carry.pos == pos) || (wait.p == p && wait.pos == pos) ? 45 : 100; }
    function redraw():Void {
        if (!open) return; var guild:Boolean = hasCabal(); if (cabal && !guild) { cabal = false; settle(); ask.lost(); wait = tidy = undefined; panes[1].sel = panes[1].top = 0; } // you have left the cabal
        for (var p:Number = 0; p < 2; p++) { panes[p].draw(inv(p), p == side); panes[p].mc._alpha = p == side ? 100 : 72; } ask.saw(key());
        rooms[0].text = SwlPadCells.room(host.bag); rooms[1].text = (cabal ? "Cabal bank:  " : "Bank:  ") + SwlPadCells.room(inv(1)); alone._visible = !guild; tabs["base"]._visible = guild; for (var t:Number = 0; t < 2; t++) { SwlPadArt.lit(tabs[t], (t == 1) == cabal); tabs[t]._visible = tabs["ends"][t]._visible = guild; }
        var s:Object = carry != undefined ? inv(carry.p).GetItemAt(carry.pos) : panes[side].item(); var most:Number = panes[side].most;
        detail.show(s, s == undefined ? (most ? "Empty space" : "The game has not loaded this yet") : s.m_Name, SwlPadDetail.quality(s), s.m_StackSize > 1 ? s.m_StackSize + " in this stack." : "", wait != undefined || split.busy() || tidy != undefined ? "One moment..." : carry != undefined ? "Go to the space where it should go, on either side." : "", said, bad, undefined, calm);
        help.text = split.open || pick.open ? "" : ask.open() ? host.helpAsk(ask.now.words.text.indexOf("slots for") > 0 ? "buy" : "put it in") : host.help(carry != undefined ? ["Cross: put down"] : [s == undefined ? "" : "Cross: " + (side ? "take out" : "put in"), s == undefined ? "" : "Square: more", side == 1 && cabal ? "" : "Triangle: merge stacks", side == 1 && cabal ? "" : "L2: more slots", "R3: the game's window"]);
    }
    function showTip():Void {
        var T:Object = _global.com.GameInterface.Tooltip; var pos:Number = panes[side].pos(); if (T.TooltipManager == undefined || T.TooltipDataProvider == undefined || panes[side].item() == undefined) return;
        var d:Object = T.TooltipDataProvider.GetInventoryItemTooltip(inv(side).GetInventoryID(), pos); if (d != undefined) tip = SwlPadTipAt.beside(SwlPadLinks.stay(T.TooltipManager.GetInstance().ShowTooltip(mc, T.TooltipInterface.e_OrientationHorizontal, 0, d)), mc, W, H);
    }
    function hideTip():Void { if (tip != undefined) tip.Close(); tip = undefined; }
    function frame():Void {
        var busy:Boolean = wait != undefined || tidy != undefined || split.busy(); var was:String = ask.seen; if (looks < 60 && n - lookedAt > 500 && look()) redraw(); arrived(); merge(); if (more.frame()) { extra(); redraw(); } split.frame(); if (split.news != "") { if (split.lost) { split.lost = false; ask.lost(); } heard(); redraw(); } if (ask.look()) { say(SwlPadAsk.CHANGED, true); redraw(); } still++; if (still == 9 && !deep() && !busy) showTip(); if (busy || host.tick % 12 == 0) redraw(); if (was != ask.seen) { hideTip(); still = 0; }
    }
}
