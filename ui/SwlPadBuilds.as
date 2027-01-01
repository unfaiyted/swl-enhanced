// The game's saved builds (weapons, talismans, gadget, abilities, passive skills, agents, anima), the ones its Build Manager lists: a page of the character screen and one of the abilities window. This is the page for both; there it is wider and lists what will change.
// The window gives it an empty clip and all buttons but the tabs, and asks it for the line of help. What may be believed of the game's list is in SwlPadSets, what is in a build in SwlPadBuildFacts, the preview in SwlPadBuildView.
import com.Utils.ID32;
class SwlPadBuilds {
    static var OVER:Number = 99; static var NEW:String = "\n"; static var BUY:String = "\r"; // the entries of the menu come back through act() as OVER; ids of the rows that are no builds, no real one can have these names
    static var MARKS:Number = 201; static var ANSWER:Number = 4000; static var LATER:Number = 120000; // the currency for places; how long the game may take; and how long its question about the price may stand
    var mc:MovieClip; var host:SwlPadBar; var me:Number; var wide:Boolean; var edge:MovieClip; var w:Number; var h:Number; // me: number of the window; edge, w, h: the window, for the game's tooltips
    var list:SwlPadList; var view:SwlPadBuildView; var changes:SwlPadList; var none:MovieClip; var third:MovieClip; var side_:TextField; var note:TextField; var name:TextField; var more:TextField; var what:TextField; var info:SwlPadHint; var ask:SwlPadAsk; var pick:SwlPadPick;
    var open:Boolean; var on_:Boolean; var side:Number; var spot:Number; var builds:Object; var now:Array; var all:Object; var stale:Boolean; var readAt:Number; var said:String; var bad:Boolean; var calm:Boolean; var over:String; var verb:String; var still:Number; var tip:Object; var tipKey:String; // side: 0 the list, 1 the preview has the cursor, at spot
    var home:Boolean; var homeAt:Number; var again:Boolean; // home: the keyboard or a question of the game gives the window back to this page; again: and the cursor stays
    var young:Number; // the step in which its parts were made: the builds are read in the next one, -1 after that
    var doing:Object; // {what, id, at} that the game was asked for and has not shown yet; what: save, over, rename, delete, wear, buy

    function SwlPadBuilds(m:MovieClip, b:SwlPadBar, screen:Number, large:Boolean, e:MovieClip, W:Number, H:Number) {
        mc = m; host = b; young = b.tick; me = screen; wide = large; edge = e; w = W; h = H; open = on_ = home = again = bad = calm = false; stale = true; builds = {}; now = []; side = still = 0; spot = 3; said = ""; var foot:Number = wide ? 508 : 531; var lw:Number = wide ? 300 : 232; var x:Number = wide ? 350 : 262;
        SwlPadArt.group(mc, 12, 0, lw + 14, foot - 8); list = new SwlPadList(mc, "names", b, 16, 6, lw, Math.floor((foot - 18) / 32), 32, 70, 14); view = new SwlPadBuildView(mc, "view", b, x, 0);
        none = SwlPadArt.clip(mc, "none"); name = SwlPadArt.heading(none, "head", x, 0, SwlPadBuildView.W, ""); more = SwlPadArt.text(none, "more", x + 4, 32, SwlPadBuildView.W, 14, "left", false, SwlPadArt.SOFT); more.multiline = more.wordWrap = true; more._height = 80;
        if (wide) { third = SwlPadArt.clip(mc, "third"); side_ = SwlPadArt.heading(third, "side", 680, 0, 306, ""); note = SwlPadArt.text(third, "note", 684, 30, 300, 14, "left", false, SwlPadArt.SOFT); note.multiline = note.wordWrap = true; note._height = 200; changes = new SwlPadList(third, "changes", b, 680, 28, 298, 15, 31, 104, 14); changes.cold = true; }
        SwlPadArt.rule(mc, 14, foot, w - 28, 1, 55); what = SwlPadArt.text(mc, "what", 20, foot + 2, w - 40, 17, "left", true, SwlPadArt.TEXT); info = new SwlPadHint(mc, "info", 22, foot + 27, w - 44, 14, "left", false, SwlPadArt.SOFT); ask = new SwlPadAsk(mc, "ask", 14, foot + 26, w - 28); pick = new SwlPadPick(mc, "pick", b, w - 20, foot - 4);
    }
    static function G():Object { return SwlPadSets.G(); }
    function show(v:Boolean):Void {
        if (v == open) return; open = v; mc._visible = v; hideTip(); listen(v); pick.hide(); ask.no(); ask.touch(); say(""); if (!v) return;
        stale = true; builds = {}; still = 0; if (again) { again = false; if (doing.what != "buy") doing = undefined; return; } doing = undefined; side = 0; spot = 3; list.sel = list.top = 0; list.items = [];
    }
    function comes():Boolean { var v:Boolean = home && !(getTimer() - homeAt > LATER); home = false; homeAt = undefined; if (v) again = true; return v; } // asked by the window when it opens: does it have to open here?
    function stop():Void { hideTip(); listen(false); }
    function listen(v:Boolean):Void {
        if (v == on_ || G() == undefined) return; on_ = v; if (v) { G().SignalGearManagerDataUpdated.Connect(onData, this); G().SignalGearManagerError.Connect(onError, this); } else { G().SignalGearManagerDataUpdated.Disconnect(onData, this); G().SignalGearManagerError.Disconnect(onError, this); }
    }
    function onData():Void { stale = true; builds = {}; if (doing.what == "over") { doing = undefined; good("Saved."); } }
    function onError(code:Number):Void { doing = undefined; say(SwlPadSets.refusal(code), true); stale = true; redraw(); }
    function say(s:String, no:Boolean):Void { said = s; bad = no == true; calm = false; if (bad) SwlPadSound.play("refuse"); }
    function remark(s:String):Void { say(s); calm = true; }
    function good(s:String):Void { say(s); SwlPadSound.play("done"); }

    // ---- what the game knows ----
    function load():Void {
        var old:Object = builds; stale = false; readAt = host.tick; builds = {}; now = SwlPadBuildFacts.read(G().GetCurrentCharacterBuild()); all = SwlPadBuildFacts.carried(); var n:Array = SwlPadSets.names(); var out:Array = [];
        for (var i:Number = 0; i < n.length; i++) { var b:Array = old["_" + n[i]].has; if (b == undefined) b = SwlPadBuildFacts.read(G().GetBuild(n[i])); /* what is in a build changes only with the signal */ var c:Object = SwlPadBuildFacts.compare(b, now, all); var full_:Boolean = c.any && !c.other && !c.gone; builds["_" + n[i]] = {has:b, how:c, full:full_}; out.push({id:n[i], name:n[i], mark:full_, value:full_ ? "worn" : c.gone ? c.gone + " missing" : "", vcolour:c.gone ? SwlPadArt.BAD : undefined}); }
        var r:Boolean = SwlPadSets.room(); var s:Number = SwlPadSets.space(); out.push({id:NEW, name:r ? "Save as a new build" : "All places are used", dim:!r, value:r && s ? (s - n.length) + " free" : "", vcolour:SwlPadArt.FAINT}); if (SwlPadSets.forSale()) out.push({id:BUY, name:"Buy another place", dim:r, coins:price()}); list.set(out); if (doing != undefined) came(out);
    }
    static function price():String { var n:String = SwlPadQuestData.number(SwlPadSets.price()); return SwlPadIcon.ok("T" + MARKS) ? SwlPadIcon.coin(MARKS) + " " + n : n; }
    function came(out:Array):Void { // has the game done what it was asked for?
        var d:Object = doing; var e:Object = builds["_" + d.id]; var late:Boolean = getTimer() - d.at > ANSWER; if (d.what == "buy") { if (SwlPadSets.space() > d.id) { doing = undefined; good("You have another place now."); } else if (getTimer() - d.at > LATER) doing = undefined; return; }
        if (d.what == "wear") { if (e.full) { doing = undefined; good("You wear " + d.id + " now."); } else if (late) { doing = undefined; say(e.how.other + e.how.gone < d.n ? "Not all of it was put on. What is marked is still different." : "Nothing has changed. The game refuses this in a fight and while an ability is on cooldown.", true); } return; }
        if (d.what == "delete" ? e == undefined : d.what != "over" && e != undefined) { doing = undefined; if (d.what != "delete") for (var j:Number = 0; j < out.length; j++) if (out[j].id == d.id) list.sel = j; list.draw(); good(d.what == "delete" ? "Deleted." : d.what == "rename" ? "Renamed." : "Saved as " + d.id + "."); }
        else if (late) { doing = undefined; say("The game has not answered. Look at your builds before you try again.", true); }
    }
    function current():Object { return builds["_" + list.current().id]; } // undefined on the rows that are no builds
    function key():String { var e:Object = list.current(); return [e.id, side, side ? spot : 0, SwlPadBuildFacts.print(current() == undefined ? now : current().has)].join("|"); } // what is under the cursor
    function about(also:Function):Function { var self:SwlPadBuilds = this; return function():String { return self.key() + "/" + SwlPadBuildFacts.worn() + (also == undefined ? "" : "/" + also()); }; } // also: what else must stay as it is until the answer

    // ---- what is asked of the game ----
    function begin(what:String, id, words:String):Void { doing = {what:what, id:id, at:getTimer()}; stale = true; remark(words); } // before the call: the answer may come at once
    function save(n:String, old:Boolean):Void { if (SwlPadSets.has(n) != old) { say(old ? SwlPadAsk.CHANGED : "You already have a build called " + n + ".", true); stale = true; return; } /* the list came or changed while it was asked */ begin(old ? "over" : "save", n, "Saving..."); G().CreateBuild(n, undefined); } // no sections named: the game saves everything, as its own window does
    function wear(n:String):Void { var c:Object = builds["_" + n].how; begin("wear", n, "Asked the game to equip it."); doing.n = c.other + c.gone; G().UseBuild(n); }
    function remove(n:String):Void { begin("delete", n, "Deleting..."); G().DeleteBuild(n); }
    function buy():Void { home = true; homeAt = getTimer(); begin("buy", SwlPadSets.space(), "The game asks once more."); G().BuyBuildSlot(); } // its question comes up over this window, which is opened again after it

    // ---- names, from the keyboard on the screen ----
    function write(title:String, start:String, done:Function):Void { homeAt = undefined; host.write.ask(title, "Done", start, SwlPadSets.MOST, me, done, this, true); }
    function named(s:String):Void { s = SwlPadSets.trim(s); var no:String = SwlPadSets.wrong(s); if (no != "") say(no, true); else add(s); redraw(); }
    function renamed(s:String):Void { s = SwlPadSets.trim(s); var no:String = s == over ? "" : SwlPadSets.wrong(s); if (no == "" && !SwlPadSets.has(over)) no = SwlPadAsk.CHANGED; if (no != "") say(no, true); else if (s != over) { begin("rename", s, "Renaming..."); G().RenameBuild(over, s); } redraw(); }
    function add(n:String):Void { // nothing is replaced here, unless the server has builds it did not tell us of
        if (!SwlPadSets.room()) { full(); return; } if (SwlPadSets.state() == SwlPadSets.SURE) { save(n, false); return; }
        var self:SwlPadBuilds = this; verb = "save"; ask.ask("Cross again: save as " + n + ". The game has not said if you have a build called that. If so, it is replaced", about(), function():Void { self.save(n, false); });
    }
    function full():Void { say("All " + SwlPadSets.space() + " places are used." + (SwlPadSets.forSale() ? " Buy another one, or save over a build." : " Delete a build or save over one."), true); }

    // ---- buttons ----
    function deep():Boolean { return ask.open() || pick.open || side == 1; }
    function back():Void { ask.touch(); say(""); if (ask.open()) ask.no(); else if (pick.open) pick.hide(); else side = 0; still = 0; redraw(); }
    function press(b:Number):Void {
        ask.touch(); hideTip(); still = 0; if (ask.look()) say(SwlPadAsk.CHANGED, true); else if (!ask.press(b)) { say(""); act(b); } redraw();
    }
    function act(b:Number):Void {
        var chosen:String = ""; if (pick.open) { chosen = pick.press(b); if (chosen == "") return; if (list.current().id != over) { say(SwlPadAsk.CHANGED, true); return; } b = OVER; } // the entry of the menu. The question comes after it
        if (b >= SwlPadMenu.UP && b <= SwlPadMenu.RIGHT) { if (side) { var n:Number = view.next(spot, b); if (n >= 0) spot = n; else if (b == SwlPadMenu.LEFT) side = 0; } else if (b == SwlPadMenu.RIGHT) side = list.items.length ? 1 : 0; else list.move(b); return; }
        var e:Object = list.current(); if (e == undefined || (b != SwlPadMenu.CROSS && b != SwlPadMenu.SQUARE && b != OVER)) return; if (doing != undefined && doing.what != "buy") { remark("One moment..."); return; } if (!ask.steady(key())) { say(SwlPadAsk.CHANGED, true); return; }
        var self:SwlPadBuilds = this; var id:String = e.id; if (id == NEW) { if (!SwlPadSets.room()) full(); else if (b == SwlPadMenu.CROSS) add(SwlPadSets.free()); else write("Name of the new build", SwlPadSets.free(), named); return; } if (id == BUY) { if (b == SwlPadMenu.CROSS) offer(); return; }
        if (b == SwlPadMenu.SQUARE) { over = id; pick.show(list.mc._x + 254, 38 + (list.sel - list.top) * list.rh, id, [{id:"over", name:"Save over this build"}, {id:"rename", name:"Rename"}, {id:"delete", name:"Delete"}]); return; }
        if (chosen == "rename") { write("New name of " + id, id, renamed); return; }
        if (chosen == "delete") { verb = "delete"; ask.ask("Cross again: delete " + id + ". Your items stay, only the build is gone", about(), function():Void { self.remove(id); }); return; }
        if (b == OVER) { verb = "save"; ask.ask("Cross again: save over " + id + ", with what you wear and use now", about(function():String { return SwlPadBuildFacts.print(self.now); }), function():Void { self.save(id, true); }); return; }
        var c:Object = current(); if (c.full) { remark("You wear and use all of this now."); return; } if (SwlPadSets.fight()) { say("The game does not change builds in a fight.", true); return; } var gone:String = missing(c); var kept:Boolean = false; for (var i:Number = 0; i < list.items.length; i++) if (list.items[i].mark) kept = true;
        if (kept && gone == "") { wear(id); return; } verb = "equip"; ask.ask("Cross again: equip this" + (gone != "" ? " without " + gone : "") + (kept ? "" : ". What you have now is not saved as a build"), about(), function():Void { self.wear(id); });
    }
    static function missing(c:Object):String { // in words, "" if nothing is
        if (!c.how.gone) return ""; for (var i:Number = 0; i < SwlPadBuildFacts.SPOTS; i++) if (c.how.each[i] == SwlPadBuildFacts.GONE) return (i < SwlPadBuildFacts.ACTS ? c.has[i].m_Name : "an agent") + (c.how.gone > 1 ? " and " + (c.how.gone - 1) + " more" : "") + ", which " + (c.how.gone > 1 ? "are" : "is") + " not with you"; return "";
    }
    function offer():Void {
        if (SwlPadSets.room()) { say("You still have a free place. The game sells another one when all are used.", true); return; } var p:Number = SwlPadSets.price(); var have:Number = SwlPadGear.num(Number(host.character.GetTokens(MARKS))); var unit:String = SwlPadSkills.marks();
        if (have < p) { say("This costs " + SwlPadQuestData.number(p) + " " + unit + ", and you have " + SwlPadQuestData.number(have) + ".", true); return; } var self:SwlPadBuilds = this; verb = "buy"; ask.ask("Cross again: buy another place for " + SwlPadQuestData.number(p) + " " + unit + ". You have " + SwlPadQuestData.number(have), about(function():String { return SwlPadSets.price() + "/" + SwlPadSets.space(); }), function():Void { self.buy(); });
    }

    // ---- drawing ----
    function wait(head:String, words:String):Void { list.set([]); view.mc._visible = third._visible = false; none._visible = true; SwlPadArt.label(name, head); SwlPadArt.words(more, words); what.text = info.text = ""; side = 0; pick.hide(); stale = true; }
    function redraw():Void {
        if (!open) return; if (young >= 0) { wait("One moment...", ""); return; } var s:Number = SwlPadSets.state(); if (s == SwlPadSets.NONE) wait("Not there", "The game does not show us its builds."); else if (SwlPadSets.closed()) wait("Not open yet", "They come with the abilities window."); else if (s == SwlPadSets.ASKING) wait("One moment...", "Asking the game for your builds."); else page(); ask.saw(key());
    }
    function page():Void {
        if (stale || host.tick % 60 == 0 && readAt != host.tick) load(); view.mc._visible = third._visible = true; none._visible = false; var F:Object = SwlPadBuildFacts; var e:Object = list.current(); var c:Object = current(); var b:Array = c == undefined ? now : c.has; list.cold = side == 1; list.draw(); view.draw(c == undefined ? "What you wear and use now" : e.id, b, c.how, side ? spot : -1);
        if (wide) lines(c); var used:Number = SwlPadSets.names().length; var space:Number = SwlPadSets.space(); var s:String; what.textColor = SwlPadArt.TEXT;
        if (side) { var it:Object = b[spot]; var st:Number = c == undefined ? F.SAME : c.how.each[spot]; if (it != undefined && spot < F.ACTS) what.textColor = SwlPadGear.colour(it); else if (it == undefined) what.textColor = SwlPadArt.FAINT; SwlPadArt.short(what, F.place_(spot) + ": " + F.name(spot, it) + (spot < F.ACTS && it != undefined ? F.level(it) : "")); s = c == undefined ? "" : F.about(spot, it, now[spot], st, all); }
        else if (c != undefined) { SwlPadArt.short(what, e.id); s = c.full ? "You wear and use all of this now." : (c.how.other ? c.how.other + (c.how.other == 1 ? " thing changes" : " things change") + " when you equip it." : "") + (c.how.gone ? (c.how.other ? " " : "") + c.how.gone + (c.how.gone == 1 ? " is" : " are") + " not with you." : ""); }
        else if (e.id == BUY) { SwlPadArt.short(what, "Another place for a build"); s = "You have " + space + " places. The game allows " + SwlPadSets.most() + "."; } else { SwlPadArt.short(what, SwlPadSets.room() ? "Save as " + SwlPadSets.free() : "All places are used"); s = !used ? "You have no builds yet. A build holds what you wear, your abilities and your agents." : space ? used + " of " + space + " places used" : ""; }
        info.text = ask.open() ? "" : said != "" ? said : s; info.textColor = said == "" ? SwlPadArt.SOFT : SwlPadDetail.tone(bad, calm);
    }
    function lines(c:Object):Void { // the third column
        var F:Object = SwlPadBuildFacts; var o:Array = []; for (var i:Number = 0; i < F.SPOTS; i++) { var st:Number = c.how.each[i]; if (!(st > 0)) continue; var x:Object = c.has[i]; var item:Boolean = i < F.ACTS; var spell:Boolean = !item && i < F.AGENTS; o.push({id:i, name:F.name(i, x), value:F.place_(i), vcolour:SwlPadArt.FAINT, colour:st == F.GONE ? SwlPadArt.BAD : item ? SwlPadGear.colour(x) : undefined, icon:item || spell ? SwlPadBar.path(x.m_Icon) : undefined, edge:item ? SwlPadGear.colour(x) : spell ? 0xE1E1E1 : undefined, line:x.m_ColorLine}); }
        changes.set(o); SwlPadArt.label(side_, c == undefined ? "What a build is" : "What changes"); SwlPadArt.words(note, c == undefined ? "It holds your weapons, talismans and gadget, your abilities and passive skills, your agents and your anima allocation. The items themselves stay where they are.\n\nSave one here, and later one press brings all of it back." : o.length ? "" : "Nothing. You wear and use all of this now.");
    }
    function help():String {
        if (pick.open || !list.items.length) return pick.open ? "" : host.help([]); if (ask.open()) return host.helpAsk(verb); var id:String = list.current().id; var look:String = side ? "D-pad: look at the parts" : "D-pad right: look at the parts"; var last:String = side ? "Circle: the list" : "";
        return host.help(id == NEW ? (SwlPadSets.room() ? ["Cross: save", "Square: save with a name", look, last] : [look, last]) : id == BUY ? [SwlPadSets.room() ? "" : "Cross: buy", last] : ["Cross: equip", "Square: more", look, last]);
    }

    // ---- the game's tooltips, of what is chosen in the preview ----
    function showTip():Void {
        var T:Object = _global.com.GameInterface.Tooltip; var P:Object = T.TooltipDataProvider; if (T.TooltipManager == undefined || P == undefined) return; var F:Object = SwlPadBuildFacts; var c:Object = current(); var x:Object = c == undefined ? now[spot] : c.has[spot]; if (x == undefined) return; var d:Object; var other:Array = [];
        if (spot < F.ACTS) {
            var f:Object = F.find(x, all); d = f != undefined && F.same(x, f.it) ? P.GetInventoryItemTooltip(f.inv.GetInventoryID(), f.at) : P.GetACGItemTooltip(x.m_ACGItem, x.m_Rank); var at:Number = _global.Enums.ItemEquipLocation[SwlPadGear.PLACES[spot][0]];
            if (c.how.each[spot] > 0 && now[spot] != undefined && P.GetInventoryItemTooltipCompareACGItem != undefined) { var y:Object = P.GetInventoryItemTooltipCompareACGItem(new ID32(_global.Enums.InvType.e_Type_GC_WeaponContainer, 0), at, x.m_ACGItem); if (y != undefined) { y.m_IsEquipped = true; other.push(y); } }
        }
        else if (spot < F.AGENTS) d = P.GetSpellTooltip(x.m_Id, 0); else if (spot < F.ANIMA) { var g:Object = F.agent(Number(x)); if (g.m_BonusBuffID > 0) d = P.GetBuffTooltip(g.m_BonusBuffID, host.me); } if (d == undefined) return;
        tip = SwlPadTipAt.beside(SwlPadLinks.stay(T.TooltipManager.GetInstance().ShowTooltip(edge, T.TooltipInterface.e_OrientationHorizontal, 0, SwlPadGuide.item(d), other)), edge, w, h);
    }
    function hideTip():Void { if (tip != undefined) tip.Close(); tip = undefined; }
    function frame():Boolean { // true: what it says of the buttons is another thing now
        if (!open) return false; var first:Boolean = young >= 0 && host.tick > young; if (first) { young = -1; redraw(); } if (home && getTimer() - homeAt > 5000) home = false; /* the game has asked nothing */ still++; if (ask.look()) { say(SwlPadAsk.CHANGED, true); redraw(); } if (still == 9 && side && !ask.open() && !pick.open) showTip(); if (host.tick % 12 == 0) redraw(); if (tipKey != ask.seen) { tipKey = ask.seen; hideTip(); still = 0; } return first; // another thing is chosen, or has come to this place
    }
}
