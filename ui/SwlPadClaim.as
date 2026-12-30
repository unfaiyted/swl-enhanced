// Delivered items (what the letter-like sign "Items to claim" opens) and the rewards from PvP, which are the same window in the game with another list. Opens with the game's window and closes it the same way the game does. See docs/hud.md.
// Taking something asks first wherever the game's window asks. Deleting is left to the game's window (R3).
import com.GameInterface.DistributedValue;
class SwlPadClaim {
    static var ME:Number = 31; static var W:Number = 560; static var H:Number = 456; static var ROWS:Number = 8; static var PATIENCE:Number = 4000; static var VARS:Array = ["claim_window", "pvp_spoils_window"]; static var HEADS:Array = ["Delivered items", "Rewards from PvP"];
    var mc:MovieClip; var host:SwlPadBar; var open:Boolean; var clock:MovieClip; var n:Number; var at:Number; var tries:Number; var given:Boolean; var kind:Number; var now:MovieClip; var foundAt:Number; // kind: which of the two is there, -1 none; now: the game's window
    var list:SwlPadList; var detail:SwlPadDetail; var ask:SwlPadAsk; var help:SwlPadHint; var none:TextField; var count:TextField; var said:String; var bad:Boolean; var calm:Boolean; var wait:Object; var tip:Object; var still:Number; var shownAt:Number;
    function SwlPadClaim(m:MovieClip, b:SwlPadBar) {
        mc = m; host = b; open = given = bad = calm = false; kind = -1; n = at = getTimer(); tries = still = foundAt = shownAt = 0; said = ""; mc._visible = false;
        var self:SwlPadClaim = this; clock = b.root.createEmptyMovieClip("claimclock", 45); clock.onEnterFrame = function() { if (!b.gone()) self.tick(); }; // runs while we are hidden too
    }
    var made:Boolean; function make():Void { // the parts of the window: one window a frame soon after the start, see SwlPadLater, or at once when it is opened before that
        made = true; var b:SwlPadBar = host; SwlPadArt.panel(mc, W, H, HEADS[0]); count = SwlPadArt.text(mc, "count", W - 222, 14, 200, 13, "right", false, SwlPadArt.FAINT);
        list = new SwlPadList(mc, "list", b, 20, 50, W - 48, ROWS, 33, 120, 15); none = SwlPadArt.text(mc, "none", 20, 160, W - 40, 15, "center", false, SwlPadArt.SOFT); none.text = "Nothing is waiting for you."; detail = new SwlPadDetail(mc, "detail", b, 14, 324, W - 28); ask = detail.ask; help = new SwlPadHint(mc, "help", 14, H - 31, W - 28, 13, "center", false, SwlPadArt.SOFT);
    }
    function stop():Void { hideTip(); clock.removeMovieClip(); if (now._parent != undefined) now._visible = true; }

    // ---- following the game's window ----
    static function wanted(k:Number):Boolean { return DistributedValue.GetDValue(VARS[k], false) == true; }
    static function find(k:Number):MovieClip { // the client loads both, so they are known by their parts; only the first has the button for the old game
        for (var i:String in _root) { var w:MovieClip = _root[i]["m_Window"]; var c:MovieClip = w["m_Content"]; if (c["m_ClaimAllButton"] != undefined && c["m_ClaimList"] != undefined && (c["m_ClaimLinkButton"] != undefined) == (k == 0)) return w; } return undefined;
    }
    function tick():Void {
        n = getTimer(); if (kind >= 0 && (!wanted(kind) || now._parent == undefined)) { kind = -1; now = undefined; given = false; if (open) { host.showScreen(0); SwlPadCfg.tap("NONE"); } }
        if (kind < 0) { if (n - foundAt < 150) return; foundAt = n; for (var k:Number = 0; k < 2 && kind < 0; k++) if (wanted(k)) { now = find(k); if (now != undefined) { kind = k; tries = 0; } } if (kind < 0) return; }
        if (given || SwlPadCfg.num("Settings.OurClaims") == 0) return; if (open) { now._visible = false; return; }
        if (tries < 3 && (tries == 0 || n - at > 2999)) { tries++; at = n; host.request(ME); } // again if the DLL missed it; after that the game's window stays
    }
    function show(v:Boolean):Void {
        if (v == open) return; if (v && kind < 0) { host.showScreen(0); SwlPadCfg.tap("NONE"); return; } if (v && !made) make(); open = v; mc._visible = v; ask.no(); wait = undefined; say(""); hideTip();
        if (v) { SwlPadArt.place(mc, W, H); SwlPadTipAt.room(mc, W, 1); SwlPadArt.label(mc["head"], HEADS[kind]); still = 0; shownAt = n; list.items = []; list.sel = list.top = 0; ask.touch(); redraw(); return; }
        if (now._parent == undefined) return; now._visible = true; if (!given) DistributedValue.SetDValue(VARS[kind], false);
    }
    function original():Void { given = true; host.showScreen(0); SwlPadCfg.tap("NONE"); }

    // ---- what is there ----
    function api():Object { return SwlPadCfg.lib(kind == 1 ? "PendingReward" : "Claim", "ClaimAllItems"); }
    static function days(e:Number):String { if (!(e > 0)) return ""; var d:Number = Math.floor(e / 86400); return d < 1 ? "today" : d + (d == 1 ? " day" : " days"); } // the seconds that are left, as the game's window reads it
    function gather():Array {
        var o:Array = []; var a:Array = api().m_Claims; for (var i:Number = 0; i < a.length; i++) { var c:Object = a[i]; var it:Object = c.m_InventoryItem; var d:String = days(c.m_ExpireDate); o.push({id:c.m_ID, item:it, claim:c, left:c.m_NumClaimsLeft, name:(it.m_Name == undefined ? "..." : it.m_Name) + (it.m_StackSize > 1 ? "  x" + it.m_StackSize : ""), icon:SwlPadBar.path(it.m_Icon), edge:SwlPadSlot.frameOf(it), line:it.m_ColorLine, colour:SwlPadBag.rarity(it), value:d, vcolour:SwlPadArt.BAD}); }
        if (kind == 0) { if (api().LinkedItemsAvailable() == true) o.push({id:"old", name:"Vanity items from The Secret World", colour:SwlPadArt.GOLD}); if (api().SteamItemsAvailable() == true) o.push({id:"steam", name:"Items from Steam", colour:SwlPadArt.GOLD}); } return o;
    }
    function real():Number { return api().m_Claims.length > 0 ? api().m_Claims.length : 0; }
    static function plain(s):String { return s == undefined || s == null || s == "undefined" ? "" : SwlPadQuestData.plain(String(s)); }
    function key():String { var e:Object = list.current(); return kind + "|" + e.id + "|" + e.name; }

    // ---- buttons ----
    function say(s:String, no:Boolean):Void { said = s; bad = no == true; calm = false; if (bad) SwlPadSound.play("refuse"); }
    function deep():Boolean { return ask.open(); }
    function back():Void { ask.no(); redraw(); }
    function press(b:Number):Void {
        if (b == SwlPadMenu.CROSS && n - shownAt < 350) return; // not the press that opened it
        ask.touch(); if (ask.look()) { say(SwlPadAsk.CHANGED, true); redraw(); return; } if (ask.press(b)) { still = 0; redraw(); return; } say(""); still = 0; hideTip();
        if (b == 7) { original(); return; } if (!list.move(b) && (b == SwlPadMenu.CROSS || b == SwlPadMenu.TRIANGLE)) act(b); redraw();
    }
    function act(b:Number):Void {
        var e:Object = list.current(); if (e == undefined) return; if (!ask.steady(key())) { say(SwlPadAsk.CHANGED, true); return; } if (wait != undefined) { say("One moment, the last one is still on its way."); calm = true; return; }
        if (!SwlPadDailyData.allowed()) { say("This character cannot receive items yet.", true); return; } var self:SwlPadClaim = this; var all:Number = real();
        if (b == SwlPadMenu.TRIANGLE) { if (!all) return; if (kind == 1) { take("all", undefined); return; } ask.ask("Cross again: take " + (all == 1 ? "it" : "all " + all) + " with this character", function():String { return self.kind + "a" + self.real(); }, function():Void { self.take("all", undefined); }); return; }
        if (kind == 1) { take("one", e); return; } ask.ask(e.id == "old" ? "Cross again: take the vanity items of your account" : e.id == "steam" ? "Cross again: take the items from Steam" : "Cross again: take this with this character", function():String { return self.key(); }, function():Void { self.take(e.id == "old" || e.id == "steam" ? e.id : "one", e); });
    }
    function take(how:String, e:Object):Void {
        var A:Object = api(); wait = {how:how, id:e.id, name:e.name, left:e.left, all:real(), at:n}; SwlPadBar.say("claim: takes " + how); SwlPadSound.play("done");
        if (how == "one") A.ClaimItem(e.id); else if (how == "all") A.ClaimAllItems(); else if (how == "steam") A.ClaimSteamItems(); else { A.ClaimLinkedItems(); host.showScreen(0); SwlPadCfg.tap("NONE"); } // the game closes its window after that one, too
    }
    function arrived():Void { // the server decides: gone from the list, or fewer left of it, is good
        if (wait == undefined) return; var a:Array = api().m_Claims; var late:Boolean = n - wait.at > PATIENCE; var done:Boolean = false; var rest:Number = real();
        if (wait.how == "one") { done = true; for (var i:Number = 0; i < a.length; i++) if (a[i].m_ID == wait.id && a[i].m_NumClaimsLeft === wait.left) done = false; if (done) say("You have " + wait.name + " now."); }
        else if (wait.how == "all") { done = !rest; if (done) say("You have everything now."); else if (late && rest < wait.all) { say(rest + " of " + wait.all + " are still here. Your bags may be full.", true); wait = undefined; redraw(); return; } }
        else { done = api().SteamItemsAvailable() != true; if (done) say("The items from Steam are yours now."); }
        if (!done && !late) return; if (!done) say("The game has not given it to you. Your bags may be full.", true); wait = undefined; ask.touch(); redraw();
    }

    // ---- drawing ----
    function redraw():Void {
        if (!open) return; list.set(gather()); var e:Object = list.current(); var c:Object = e.claim; ask.saw(key()); var all:Number = real(); count.text = all ? all + (all == 1 ? " item" : " items") : ""; none._visible = e == undefined; detail.mc._visible = e != undefined;
        var d:String = days(c.m_ExpireDate); var from:String = plain(c.m_OriginDescription); var many:Boolean = kind == 0 && c != undefined && (c.m_MaxClaims == -1 || c.m_NumClaimsLeft <= 0); // as the game's window decides about its column "Recurrent"
        var time:String = d == "today" ? "Only here until today" : d != "" ? "Here for " + d + " more" : "Waits here until you take it"; if (from.length > 58) from = from.substr(0, 55) + "..."; // one line; a long one also gets the room of the quality
        detail.show(e.item, e.name, from.length > 30 ? "" : SwlPadDetail.quality(e.item), c == undefined ? "Belongs to your account" : from != "" ? "From: " + from : time, wait != undefined ? "One moment..." : c == undefined ? "" : (from != "" ? time + ". " : "") + (many ? "Can be taken more than once." : ""), said, bad, e.item == undefined ? SwlPadArt.TEXT : undefined, calm);
        help.text = ask.open() ? host.helpAsk("take") : host.help([e == undefined ? "" : "Cross: take", all > 1 ? "Triangle: take all" : "", "R3: the game's window"]);
    }
    function showTip():Void {
        var T:Object = _global.com.GameInterface.Tooltip; var it:Object = list.current().item; if (T.TooltipManager == undefined || T.TooltipDataProvider == undefined || it.m_ACGItem == undefined) return; hideTip();
        var d:Object = T.TooltipDataProvider.GetACGItemTooltip(it.m_ACGItem, it.m_Rank > 0 ? it.m_Rank : 1); if (d != undefined) tip = SwlPadTipAt.beside(SwlPadLinks.stay(T.TooltipManager.GetInstance().ShowTooltip(mc, T.TooltipInterface.e_OrientationHorizontal, 0, d)), mc, W, H);
    }
    function hideTip():Void { if (tip != undefined) tip.Close(); tip = undefined; }
    function frame():Void { arrived(); if (ask.look()) { say(SwlPadAsk.CHANGED, true); redraw(); } still++; if (still == 12 && !deep() && wait == undefined) showTip(); if (host.tick % 20 == 0) { var was:String = key(); redraw(); if (was != key()) { hideTip(); still = 0; } } }
}
