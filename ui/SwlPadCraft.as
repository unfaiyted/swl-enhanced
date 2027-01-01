// Crafting: the workbench on the left, what you wear and carry on the right. The game's own window stays open but hidden behind it: it brings everything back when a zone change, a death or a reload of the UI ends it.
// This class talks to the game and decides what the buttons do; SwlPadCraftFacts knows the rules, SwlPadCraftView draws it.
import com.GameInterface.DistributedValue;
import com.GameInterface.Inventory;
import com.Utils.ID32;
class SwlPadCraft {
    static var VAR:String = "ItemUpgradeWindow"; static var TARGET:Number = 0; static var SECOND:Number = 1; static var FEED:Number = 3; static var LAST:Number = 7; static var UPGRADE:Number = 0; static var FUSE:Number = 1; static var APART:Number = 2; static var FUSING:Number = 9452; // places of the game's bench (2 is only its preview); its lore tag that unlocks fusing
    static var inst:SwlPadCraft;
    var host:SwlPadBar; var view:SwlPadCraftView; var mc:MovieClip; var open:Boolean; var n:Number; var at:Number; var tries:Number; var shownAt:Number; var still:Number; var voidAt:Number;
    var parked:Boolean; var given:Boolean; var seen:Boolean; var linked:Boolean; var opening:Number; var emptying:Boolean; var emptyAt:Number; var after:Number; var failed:Object; // the game's window
    var bench:Inventory; var benchAt:Number; var tab:Number; var side:Number; var spot:Number; var sel:Number; var top:Number; var list:Array;
    var want:Object; var wait:Object; var homes:Array; var worn:Object; var work:Object; var ask:Object; var done:Object; var res:Object; var fresh:Boolean; var said:String; var news:String; // said: refused; news: told

    function SwlPadCraft(m:MovieClip, b:SwlPadBar) {
        inst = this; mc = m; host = b; open = parked = given = seen = linked = emptying = fresh = false; n = at = shownAt = emptyAt = after = getTimer(); tries = still = opening = tab = spot = sel = top = 0; side = 1; list = []; homes = []; worn = {}; failed = {}; res = {}; said = news = "";
        table();
        SwlPadRota.add(b, "craftclock", this, false);
    }
    var made:Boolean; // the parts of the window come when it is opened for the first time: the client goes through all there are, also hidden ones
    // From other screens: opens crafting with this item on the bench. inventory: host.bag, or host.gadgets for what is worn. Without arguments it only opens.
    static function start(inventory:Object, slot:Number):Void {
        var me:SwlPadCraft = inst; if (me == undefined) return; me.want = undefined; var it:Object = undefined; if (slot > -1) { it = inventory.GetItemAt(slot); if (it != undefined) me.want = {worn:inventory.GetInventoryID().GetType() == _global.Enums.InvType.e_Type_GC_WeaponContainer, pos:slot, id:it.m_ACGItem.m_TemplateID0, at:getTimer()}; }
        if (ours()) { if (me.want != undefined && kind(it) < 5) me.tab = UPGRADE; me.host.request(26); return; } me.host.showScreen(0); SwlPadCfg.tap("NONE"); DistributedValue.SetDValue(VAR, true);
    }

    // ---- facts about items ----
    static function ours():Boolean { return SwlPadCfg.num("Settings.OurCraft") != 0; }
    static function CI():Object { return _global.com.GameInterface.CraftingInterface; }
    static function kind(it:Object):Number { // 1 weapon, 2 talisman, 3 glyph, 4 signet, 5 material, 0 nothing for the bench: what the game's bags send to its window with a right click
        var T:Object = _global.Enums.ItemType; if (it == undefined) return 0; var r:Number = it.m_RealType; var t:Number = it.m_ItemType; if (r != undefined && r == T.e_Type_GC_Item_Generated_Prefix_NonWeapon) return 3; if (r != undefined && r == T.e_Type_GC_Item_Generated_Suffix_NonWeapon) return 4;
        return t == undefined ? 0 : t == T.e_ItemType_Weapon ? 1 : t == T.e_ItemType_Chakra ? 2 : t == T.e_ItemType_CraftingItem ? 5 : 0;
    }
    static function size(it:Object):Number { return it.m_StackSize > 0 ? it.m_StackSize : 1; }
    static function hasGlyph(it:Object):Boolean { var a:Object = it.m_ACGItem; return it.m_HasRemovablePrefix == true || (a.m_TemplateID1 > 0 && a.m_TemplateID1 != a.m_TemplateID0); }
    static function hasSignet(it:Object):Boolean { return it.m_HasRemovableSuffix == true || (it.m_ACGItem.m_TemplateID2 > 0 && kind(it) != 1); }
    static function need(type:Number, rarity:Number, rank:Number):Number { var I:Object = _global.com.GameInterface.Inventory; if (I.GetItemXPForLevel == undefined) I = _global.com.GameInterface.InventoryBase; var x:Number = I.GetItemXPForLevel(type, rarity, rank); return x > 0 ? x : 0; }
    function why(it:Object):String { return SwlPadCraftFacts.why(it, bench.GetItemAt(TARGET), tab); } // "" if it seems to fit
    static function fusing():Boolean { return _global.com.GameInterface.LoreBase.IsLocked(FUSING) != true; }

    // ---- the game's window ----
    static function win():MovieClip { return _root["itemupgrade"]["m_Window"]; }
    function table():Void { benchAt = getTimer(); bench = SwlPadCells.store(bench, _global.Enums.InvType.e_Type_GC_CraftingInventory, host.me); }
    static function wanted():Boolean { return DistributedValue.GetDValue(VAR, false) == true; }
    function rests():Boolean { return !open && !seen && !opening && !after && !emptying && want == undefined; } // see SwlPadRota
    function tick():Void {
        n = getTimer(); var w:MovieClip = win();
        if (w == undefined || !wanted()) {
            if (seen) { seen = given = parked = emptying = false; homes = []; wait = work = ask = want = undefined; worn = {}; after = n; if (open && !opening) { host.showScreen(0); SwlPadCfg.tap("NONE"); } } // the game closed it
            if (opening && n - opening > 4000) { opening = 0; want = undefined; DistributedValue.SetDValue(VAR, false); said = "The game does not open its workbench here now."; SwlPadBar.say("craft: the game's window did not open"); view.redraw(); }
            if (after && n - after > 3000 && !opening) { after = 0; leftovers(); } return;
        }
        if (!seen) { seen = true; bench = undefined; table(); at = n; tries = opening = after = 0; failed = {}; if (!linked && CI().SignalCraftingResultFeedback != undefined) { linked = true; CI().SignalCraftingResultFeedback.Connect(onResult, this); } if (!linked) SwlPadBar.say("craft: the game's crafting signals are missing"); adopt(w["m_Content"]); }
        if (given || !ours()) { if (want != undefined && n - at > 400) { _global.com.Utils.GlobalSignal.SignalSendItemToUpgrade.Emit(source(want).GetInventoryID(), want.pos); want = undefined; } return; }
        if (n - benchAt > 1000 && !SwlPadCells.live(bench)) table();
        if (n - at < 2000 && DistributedValue.GetDValue("inventory_visible", false) == true) DistributedValue.SetDValue("inventory_visible", false); // it brings the game's bags along
        if (parked && host.shown != 10) { parked = false; tries = 0; } // the game's question has been answered
        if (open || parked || emptying) w._visible = false; arrived(); worked(); if (emptying) { empty(); return; }
        if (!open) { if (!parked && tries < 3 && (tries == 0 || n - at >= 3000)) { tries++; at = n; host.request(26); } return; } // again if the DLL missed it
        if (wait != undefined || work != undefined) return;
        if (homes.length) { var p:Number = homes[0]; if (bench.GetItemAt(p) == undefined || !home(p)) homes.shift(); if (!homes.length) view.redraw(); return; }
        if (want != undefined) { var o:Object = want; if (bench.GetItemAt(TARGET) != undefined && kind(source(o).GetItemAt(o.pos)) < 5) { if (n - o.at > 6000) want = undefined; else clear(TARGET); return; } want = undefined; var it:Object = source(o).GetItemAt(o.pos); if (it.m_ACGItem.m_TemplateID0 == o.id) use(o); view.redraw(); }
    }
    function adopt(c:Object):Void { // things may already lie there; the game's window has heard what they give
        if (c.m_CurrentResult == undefined) return; res = {item:c.m_CurrentResult, cost:c.m_CurrentCost, valid:c.m_ValidFeedback, bonus:c.m_BonusFeedback, fusion:c.m_FusionFeedback, glyph:c.m_GlyphRecoveryCost, signet:c.m_SignetRecoveryCost, states:[]}; fresh = true;
    }
    function show(v:Boolean):Void {
        if (v == open) return; if (v && !made) { made = true; view = new SwlPadCraftView(mc, this); } open = v; mc._visible = v; ask = done = undefined; said = news = ""; view.hideTip(); view.pick.hide(); view.buy.hide();
        if (v) { shownAt = n = getTimer(); wait = undefined; emptying = parked = given = false; at = n; /* opened again after R3: ours once more, and the game's two windows go */ side = 1; spot = sel = top = still = 0; if (win() == undefined || !wanted()) { opening = n; DistributedValue.SetDValue(VAR, true); } view.settle(); SwlPadArt.appear(mc); view.redraw(); return; }
        homes = []; if (given) return; if (win() == undefined || !wanted()) { opening = 0; want = undefined; DistributedValue.SetDValue(VAR, false); return; } if (host.next == 10) { parked = true; return; } want = undefined; emptying = true; emptyAt = n; failed = {};
    }
    function stop():Void { view.hideTip(); view.buy.stop(); SwlPadRota.end(this); if (linked) CI().SignalCraftingResultFeedback.Disconnect(onResult, this); if (!given && ours() && seen) DistributedValue.SetDValue(VAR, false); inst = undefined; } // closing it is what brings the things back
    // After our screen: one thing after the other goes back, then the game's window closes, which tries once more itself.
    function empty():Void {
        if ((wait != undefined || work != undefined) && n - emptyAt < 8000) return; if (n - emptyAt < 8000) for (var i:Number = 0; i <= LAST; i++) if (bench.GetItemAt(i) != undefined && !failed["p" + i]) { if (!home(i)) failed["p" + i] = true; return; }
        emptying = false; wait = undefined; DistributedValue.SetDValue(VAR, false);
    }
    function count():Number { var c:Number = 0; for (var i:Number = 0; i <= LAST; i++) if (bench.GetItemAt(i) != undefined) c++; return c; }
    function leftovers():Void { var c:Number = count(); if (!c) return; SwlPadBar.say("craft: " + c + " left on the bench"); SwlPadPopup.message((c == 1 ? "One thing is" : c + " things are") + " still on the workbench. Make room in your bags, then open and close Crafting to get everything back."); }

    // (">= 0" would be true for a missing number, hence "> -1")
    // ---- moving things: one at a time, the server decides ----
    function source(e:Object):Inventory { return e.worn ? host.gadgets : host.bag; }
    function tell(p:Number, v:Boolean):Void { var f:Object = win()["m_Content"]["m_FromEquipped"]; if (f != undefined) f[p] = v; } // so that the game puts it back on, should its window end first
    function put(e:Object, to:Number, some:Number):Void {
        var a:Inventory = source(e); var it:Object = a.GetItemAt(e.pos); if (it == undefined || wait != undefined || bench.GetItemAt(to) != undefined) return; if (to == TARGET) res = {}; if (to == SECOND) some = 1; // of a stack of catalysts only the one that is needed
        wait = {inv:a, pos:e.pos, id:it.m_ACGItem.m_TemplateID0, size:size(it), at:n, name:it.m_Name, to:to}; worn[to] = e.worn ? {pos:e.pos, weapon:kind(it) == 1} : undefined; tell(to, e.worn == true); fresh = false; done = undefined;
        if (some > 0 && some < size(it)) bench.SplitItem(a.GetInventoryID(), e.pos, to, some); else bench.AddItem(a.GetInventoryID(), e.pos, to);
    }
    function home(p:Number):Boolean { // false: there is no room, nothing was sent
        var it:Object = bench.GetItemAt(p); var o:Object = worn[p]; if (it == undefined || wait != undefined) return it == undefined; var free:Number = host.bag.GetFirstFreeItemSlot(); if (o == undefined && !(free > -1)) { said = "Your bags are full, so this stays on the workbench."; return false; }
        wait = {inv:bench, pos:p, id:it.m_ACGItem.m_TemplateID0, size:size(it), at:n, name:it.m_Name, back:true, worn:o != undefined}; fresh = false; done = undefined;
        if (o == undefined) host.bag.AddItem(bench.GetInventoryID(), p, free); else if (o.weapon) host.gadgets.AddItem(bench.GetInventoryID(), p, o.pos); else bench.UseItem(p); return true;
    }
    function clear(from:Number):Void { homes = []; for (var i:Number = LAST; i >= from; i--) if (bench.GetItemAt(i) != undefined) homes.push(i); }
    function arrived():Void {
        if (wait == undefined) return; var it:Object = wait.inv.GetItemAt(wait.pos); if (it == undefined || it.m_ACGItem.m_TemplateID0 != wait.id || size(it) != wait.size) { if (wait.back) { worn[wait.pos] = undefined; tell(wait.pos, false); } wait = undefined; still = 0; view.redraw(); return; }
        if (n - wait.at < 2500) return; var o:Object = wait; wait = undefined; SwlPadBar.say("craft: the game did not move something " + (o.back ? "off" : "onto") + " the bench");
        if (!o.back) { said = "The game did not take " + o.name + "."; worn[o.to] = undefined; tell(o.to, false); } else if (o.worn) { said = "The game did not let you put it on again. It goes to your bags."; worn[o.pos] = undefined; tell(o.pos, false); if (!emptying) homes.unshift(o.pos); } else { said = "The game did not give " + o.name + " back."; failed["p" + o.pos] = true; homes = []; } view.redraw();
    }

    // ---- the work ----
    function onResult(phase:Number, num:Number, words:String, items:Array, chance:Number, cost:Number, crit:Boolean, leveled:Boolean, states:Array, valid:Number, bonus:Number, fusion:Number, glyph:Number, signet:Number):Void {
        var P:Object = _global.Enums.CraftingPhase; var good:Boolean = phase == P.e_LuaSuccess; res = {item:good ? items[0] : undefined, cost:good ? cost : undefined, chance:chance, states:states, valid:valid, bonus:bonus, fusion:fusion, glyph:glyph == undefined ? res.glyph : glyph, signet:signet == undefined ? res.signet : signet}; fresh = true;
        if (work != undefined && phase == P.e_Crafted) finish(crit, leveled); else if (work != undefined && P.e_LuaFailed != undefined && phase == P.e_LuaFailed) { work = undefined; said = "The game refused. Look at your things before you try again."; }
    }
    function finish(crit:Boolean, leveled:Boolean):Void { SwlPadSound.play("done"); done = {was:work.was, what:work.what, crit:crit, leveled:leveled, at:n}; work = undefined; still = 0; side = 1; view.redraw(); }
    function worked():Void {
        if (work == undefined) return; var t:Object = bench.GetItemAt(TARGET); if (work.what == "glyph" && t != undefined && t.m_HasRemovablePrefix != true || work.what == "signet" && t != undefined && t.m_HasRemovableSuffix != true) { finish(); return; }
        if (n - work.at > 6000) { work = undefined; said = "The game has not answered. Look at your things before you try again."; SwlPadBar.say("craft: no answer to the work"); view.redraw(); }
    }
    function sig():String { var s:String = tab + ":"; for (var i:Number = 0; i <= LAST; i++) { var it:Object = bench.GetItemAt(i); s += it == undefined ? "|" : [it.m_ACGItem.m_TemplateID0, it.m_ACGItem.m_TemplateID1, it.m_ACGItem.m_TemplateID2, size(it), it.m_XP, it.m_Rank].join(",") + "|"; } return s + res.cost; }
    function coin():Number { var T:Object = _global.Enums.Token; return tab == UPGRADE ? T.e_Cash : T.e_Gold_Bullion_Token; } // upgrading costs the common money, the rest Marks of Favour
    function has():Number { var v:Number = Number(host.character.GetTokens(coin())); return v > 0 ? v : 0; }
    function used():Array { var a:Array = []; for (var i:Number = tab == FUSE ? SECOND : FEED; i <= (tab == FUSE ? SECOND : LAST); i++) if (bench.GetItemAt(i) != undefined) a.push(i); return a; }
    function free():Boolean { return tab == APART ? false : used().length < (tab == FUSE ? 1 : 5); }
    function price(cost:Number):String { return SwlPadQuestData.number(cost) + " " + SwlPadIcon.coin(coin()); }
    function state():Object { // what is missing, or that it can start: {ok, bad, s}
        var t:Object = bench.GetItemAt(TARGET); var f:Boolean = tab == FUSE; if (t == undefined) return {s:tab == APART ? "" : "First choose the item to work on."}; if (tab == APART) return {s:actions().length ? "Choose what to do with it. You are asked before anything is done." : "This item holds nothing that can be taken out."};
        if (!used().length) return {s:!f ? "Put in what may be used up. What matches gives more." : SwlPadCraftFacts.top(t) ? "Put in a second one, or a catalyst." : "Not at its highest level yet."}; if (!fresh) return {s:"Waiting for the game..."}; if (res.item == undefined) return {bad:true, s:f ? "These do not go together." : "The game does not accept this combination."}; if (!(res.cost > -1)) return {bad:true, s:"The game has not said the price yet."};
        if (res.cost > has()) return {bad:true, s:"You need " + price(res.cost - has()) + " more."}; for (var i:Number = 0; i < 5; i++) if (!f && res.states[i] < 0 && bench.GetItemAt(FEED + i) != undefined) return {ok:true, bad:true, s:"Ready, but what has a red mark is the wrong kind."}; return {ok:true, s:"Ready." + (res.chance < 100 ? " Chance " + res.chance + " %." : "")};
    }
    function begin():Void {
        var t:Object = bench.GetItemAt(TARGET); var u:Array = used(); var now:Object = state(); if (tab == APART && actions().length) { side = 0; spot = 1; return; } if (!now.ok) { said = now.s; return; }
        var rows:Array = []; for (var i:Number = 0; i < u.length; i++) { var it:Object = bench.GetItemAt(u[i]); rows.push({it:it, warn:SwlPadCraftFacts.warnings(it, t, tab, worn[u[i]] != undefined, res.states[u[i] - FEED])}); }
        question({cost:res.cost, what:tab == FUSE ? "fuse" : "feed", rows:rows, title:u.length == 1 ? "This is used up for good" : "These are used up for good", more:"Cross again: " + (tab == FUSE ? "fuse into " : "upgrade ") + t.m_Name + (res.cost > 0 ? " for " + price(res.cost) : "")});
    }
    function actions():Array { // what can be done with what sits in the item; names and prices as in the game's window
        var t:Object = bench.GetItemAt(TARGET); var a:Array = []; if (t == undefined) return a; var K:Array = [["glyph", t.m_HasRemovablePrefix, res.glyph], ["signet", t.m_HasRemovableSuffix, res.signet]];
        for (var i:Number = 0; i < 2; i++) if (K[i][1] == true) { a.push({what:K[i][0], cost:K[i][2], keep:true, name:"Take the " + K[i][0] + " out"}); a.push({what:K[i][0], keep:false, name:"Destroy the " + K[i][0]}); } return a;
    }
    function apart(e:Object):Void {
        if (e.keep && !(fresh && e.cost > -1)) { said = "The game has not said the price yet."; return; } if (e.keep && e.cost > has()) { said = "This costs " + price(e.cost) + " and you have " + price(has()); return; } if (e.keep && !(host.bag.GetFirstFreeItemSlot() > -1)) { said = "Your bags are full, there is no room for the " + e.what + "."; return; }
        var s:String = bench.GetItemAt(TARGET).m_Name; question({cost:e.keep ? e.cost : 0, what:e.what, act:e, rows:[], title:e.keep ? "You keep the " + e.what + " and the item" : "The " + e.what + " is lost, the item stays", more:"Cross again: " + (e.keep ? "take the " : "destroy the ") + e.what + (e.keep ? " out of " : " in ") + s + (e.keep ? " for " + price(e.cost) : "")});
    }
    function question(a:Object):Void { ask = a; view.sure.no(); view.sure.yes(about(a)); }
    function about(a:Object):String { return a.what + a.act.keep + "|" + sig() + "|" + (a.act.keep ? res.glyph + "," + res.signet : "") + "|" + (a.cost > has()); } // what is asked: the question is void as soon as the bench, the price or your money no longer fit it
    function changed():Boolean { if (ask == undefined || (!busy() && view.sure.asks(about(ask)))) return false; answer(); voidAt = getTimer(); said = "Something on the bench has changed, so nothing was done."; SwlPadSound.play("refuse"); return true; }
    function answer():Void { ask = undefined; view.sure.no(); }
    function go(a:Object):Void {
        var C:Object = CI(); var type:Number = bench.GetInventoryID().GetType(); work = {what:a.what, at:n, was:SwlPadCraftFacts.snap(bench.GetItemAt(TARGET))}; done = undefined; // first this: the answer may come at once
        if (a.what == "feed") C.StartEmpowerment(type); else if (a.what == "fuse") C.StartFusion(type); else if (a.what == "glyph") { if (a.act.keep) C.RecoverGlyph(type, a.act.cost); else C.DestroyGlyph(type); } else if (a.act.keep) C.RecoverSignet(type, a.act.cost); else C.DestroySignet(type);
    }

    // ---- controller ----
    function busy():Boolean { return wait != undefined || work != undefined || homes.length > 0 || want != undefined || opening > 0 || !seen; }
    function use(e:Object, some:Number):Void { // from the right side onto the bench
        var it:Object = source(e).GetItemAt(e.pos); var k:Number = kind(it); if (it == undefined) return; if (!k) { said = "This is nothing for the workbench."; return; }
        if (bench.GetItemAt(TARGET) == undefined) { if (k == 5) said = "First choose the item to work on."; else { put(e, TARGET); sel = top = 0; } return; } if (tab == APART) { said = "Take the other item out first."; return; }
        if (e.worn) { said = "What you wear is not used up here. Take it off first."; return; } if (tab == FUSE) { if (bench.GetItemAt(SECOND) == undefined) put(e, SECOND, some); else said = "There is already a second item."; return; }
        for (var i:Number = FEED; i <= LAST; i++) { var o:Object = bench.GetItemAt(i); if (o == undefined) { put(e, i, some); return; } } said = "All five places are taken.";
    }
    function turn(to:Number):Void { if (to == FUSE && !fusing()) { said = "Fusing is not unlocked yet."; to = tab == UPGRADE ? APART : UPGRADE; } tab = to; clear(SECOND); sel = top = spot = 0; done = undefined; } // as in the game's window, only the item itself stays
    function spots():Number { return tab == UPGRADE ? 7 : tab == FUSE ? 3 : 1 + actions().length; }
    function place(s:Number):Number { return s == 0 ? TARGET : tab == APART ? -1 : s == spots() - 1 ? -2 : tab == UPGRADE ? FEED + s - 1 : SECOND; } // the bench's number for a place on the screen; -1 a row of what can be taken out, -2 the button that starts
    function current():Object { return side == 0 ? (place(spot) >= 0 ? bench.GetItemAt(place(spot)) : undefined) : list[sel] == undefined ? undefined : source(list[sel]).GetItemAt(list[sel].pos); }
    function deep():Boolean { return ask != undefined || view.pick.open || view.buy.open; } // the question, the small menu or the list of what can be bought
    function back():Void { still = 0; view.hideTip(); if (view.buy.open) { if (!view.buy.back()) shut(); } else if (view.pick.open) view.pick.hide(); else answer(); view.redraw(); }
    function press(b:Number):Void {
        if (b == SwlPadMenu.CROSS && getTimer() - voidAt < SwlPadAsk.AFTER) return; // it was meant for the question that is gone
        var M:Object = SwlPadMenu; view.touchedAt = getTimer(); still = 0; view.hideTip(); if (view.buy.open) { news = ""; view.buy.press(b); view.redraw(); return; } if (view.pick.open) { chosen(view.pick.press(b)); view.redraw(); return; }
        if (ask != undefined) { var a:Object = ask; if (b != SwlPadMenu.CROSS) answer(); else if (!changed()) { if (!view.sure.yes(about(a))) return; answer(); go(a); } view.redraw(); return; }
        said = news = ""; var C:Number = SwlPadCraftView.COLS; var most:Number = list.length;
        if (b == 7) { hand(); return; }
        if (b == SwlPadMenu.UP) { if (side == 0) spot = tab == UPGRADE ? (spot == 6 ? 1 : 0) : Math.max(0, spot - 1); else if (sel >= C) sel -= C; }
        else if (b == SwlPadMenu.DOWN) { if (side == 0) spot = tab == UPGRADE && spot > 0 ? 6 : Math.min(spots() - 1, spot + 1); else if (sel + C < most) sel += C; else if (Math.floor(sel / C) < Math.floor((most - 1) / C)) sel = most - 1; }
        else if (b == SwlPadMenu.LEFT) { if (side == 1) { if (sel % C > 0) sel--; else { side = 0; var line:Number = Math.floor(sel / C) - top; spot = line < 4 ? 0 : tab == UPGRADE ? (line == 7 ? 6 : 5) : Math.min(1, spots() - 1); } } else if (tab == UPGRADE && spot > 1 && spot < 6) spot--; }
        else if (b == SwlPadMenu.RIGHT) { if (side == 1) { if (sel % C < C - 1 && sel < most - 1) sel++; } else if (tab == UPGRADE && spot > 0 && spot < 5) spot++; else { side = 1; sel = Math.min(Math.max(0, most - 1), (top + (spot == 0 ? 0 : 5)) * C); } }
        else if (n - shownAt < 350) return; // not the press that opened this
        else if (busy()) said = opening || !seen ? "" : "One moment, the game is still busy.";
        else if (b == SwlPadMenu.L1 || b == SwlPadMenu.R1) turn((tab + (b == SwlPadMenu.L1 ? 2 : 1)) % 3);
        else if (b == SwlPadMenu.TRIANGLE) begin();
        else if (b == SwlPadMenu.SQUARE) menu();
        else if (b == SwlPadMenu.CROSS) { if (side == 1) { if (getTimer() - view.slipAt < 350) said = SwlPadAsk.CHANGED; else if (list[sel] != undefined) use(list[sel]); } else if (place(spot) == -2) begin(); else if (place(spot) < 0) apart(actions()[spot - 1]); else if (current() == undefined) { if (tab == FUSE && spot == 1) offer(); else { side = 1; sel = top = 0; } } else if (spot == 0) clear(TARGET); else home(place(spot)); }
        if (said != "") SwlPadSound.play("refuse"); view.redraw();
    }
    // ---- buying what can take the second item's place ----
    function offer():Void {
        if (!SwlPadBuy.allowed()) { said = SwlPadBuy.locked(); return; } var self:SwlPadCraft = this; view.hideTip(); view.buy.show(SwlPadCraftFacts.offers(bench.GetItemAt(TARGET)), {fit:function(id:Number):String { return SwlPadCraftFacts.offer(id, self.bench.GetItemAt(0)); }, done:function(id:Number):Void { self.bought(id); }, hand:function():Boolean { return self.hand(); }}); view.settle();
    }
    function shut():Void { view.buy.hide(); view.settle(); }
    function bought(id:Number):Void { // the cursor goes to it, so that Cross puts it in
        news = view.buy.said + " {Cross} puts it in."; shut(); voidAt = getTimer(); side = 1; view.redraw(); for (var i:Number = 0; i < list.length; i++) if (!list[i].worn && host.bag.GetItemAt(list[i].pos).m_ACGItem.m_TemplateID0 == id) { sel = i; break; } view.redraw();
    }
    function menu():Void {
        var a:Array = []; var it:Object = current(); var s:Number = size(it); if (side == 1 && it != undefined && kind(it)) { a.push({id:"all", name:s > 1 ? "Put in all " + s : "Put in"}); if (s > 1 && bench.GetItemAt(TARGET) != undefined) { a.push({id:"1", name:"Put in one"}); if (s > 10) a.push({id:"10", name:"Put in ten"}); } }
        if (side == 0 && place(spot) >= 0 && it != undefined) a.push({id:"out", name:"Take out"}); if (tab == FUSE) a.push({id:"buy", name:"Buy a catalyst"}); if (count() > 0) a.push({id:"clear", name:"Take everything out"}); a.push({id:"game", name:"The game's window"}); view.menu(it == undefined ? "Workbench" : it.m_Name, a);
    }
    function chosen(k:String):Void {
        if (k == "") return; if (k == "game") { hand(); return; } if (busy()) { said = "One moment, the game is still busy."; return; } if (k == "buy") offer(); else if (k == "clear") clear(TARGET); else if (k == "out") { if (spot == 0) clear(TARGET); else home(place(spot)); } else if (list[sel] != undefined) use(list[sel], k == "all" ? undefined : Number(k));
    }
    function hand():Boolean { // the game's own window, with everything as it lies there
        var w:MovieClip = win(); if (!seen || w == undefined || wait != undefined || work != undefined) { said = "One moment, the game is still busy."; view.redraw(); return false; } given = true; if (tab == FUSE && w["m_Content"]["SwitchToFusion"] != undefined) w["m_Content"]["SwitchToFusion"](); w._visible = true; DistributedValue.SetDValue("inventory_visible", true); host.showScreen(0); SwlPadCfg.tap("NONE"); return true;
    }
    function frame():Void { if (view.buy.open) { view.buy.frame(); if (host.tick % 12 == 0) view.redraw(); return; } still++; if (still == 9 && ask == undefined && !view.pick.open && !busy()) view.showTip(); if (changed() || busy() || host.tick % 12 == 0) view.redraw(); }
}
