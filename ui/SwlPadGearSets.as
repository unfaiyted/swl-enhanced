// Sets page of the character screen: the game's own saved builds (weapons, talismans, gadget, abilities, agents), the ones its ability window lists. What may be believed of the list is in SwlPadSets.
class SwlPadGearSets {
    static var OVER:Number = 99; static var NEW:String = "\n"; // the entries of the menu come back through press() as OVER; id of the "save as new" row, no real set can have this name
    var mc:MovieClip; var gear:SwlPadGear; var list:SwlPadList; var parts:SwlPadList; var name:TextField; var more:TextField; var builds:Object; var stale:Boolean; var on_:Boolean; var pick:SwlPadPick; var over:String; var verb:String; var home:Boolean; var again:Boolean; // home: the keyboard gives the screen back to this page; again: and the cursor stays
    var doing:Object; // {what, id, at} that the game was asked for and has not shown yet; what: save, over, rename, delete
    function SwlPadGearSets(m:MovieClip, g:SwlPadGear) {
        mc = m; gear = g; on_ = home = again = false; stale = true; builds = {}; SwlPadArt.group(mc, 12, 46, 246, 524); list = new SwlPadList(mc, "names", g.host, 16, 52, 232, 16, 32, 50, 14); var x:Number = 268; var w:Number = SwlPadGear.W - x - 14;
        name = SwlPadArt.heading(mc, "name", x, 48, w, ""); parts = new SwlPadList(mc, "parts", g.host, x, 78, w - 10, 14, 32, 66, 14); more = SwlPadArt.text(mc, "more", x + 5, 530, w - 10, 14, "left", false, SwlPadArt.FAINT); pick = new SwlPadPick(mc, "pick", g.host, SwlPadGear.W - 20, 540);
    }
    static function G():Object { return SwlPadSets.G(); }
    function listen(v:Boolean):Void {
        if (v == on_ || G() == undefined) return; on_ = v; if (v) { G().SignalGearManagerDataUpdated.Connect(onData, this); G().SignalGearManagerError.Connect(onError, this); } else { G().SignalGearManagerDataUpdated.Disconnect(onData, this); G().SignalGearManagerError.Disconnect(onError, this); }
    }
    function onData():Void { stale = true; if (doing.what == "over") { doing = undefined; good("Saved."); } }
    function onError(code:Number):Void { doing = undefined; gear.say(SwlPadSets.refusal(code), true); stale = true; gear.redraw(); }
    function good(s:String):Void { gear.say(s); SwlPadSound.play("done"); }
    function enter():Void { pick.hide(); stale = true; doing = undefined; if (again) { again = false; return; } list.sel = list.top = 0; list.items = []; }
    function wearing(b:Object):Boolean { // every item of the set is on you now
        var a:Array = b.m_ItemArray; if (!(a.length > 0)) return false; var has:Object = {}; for (var i:Number = 0; i < gear.slots.length; i++) { var w:Object = gear.worn(i); if (w != undefined) has[w.m_Name] = true; }
        for (var k:Number = 0; k < a.length; k++) if (!has[a[k].m_InventoryItem.m_Name]) return false; return true;
    }
    function load():Void {
        stale = false; builds = {}; builds.now = G().GetCurrentCharacterBuild(); var n:Array = SwlPadSets.names(); var out:Array = [];
        for (var i:Number = 0; i < n.length; i++) { var b:Object = G().GetBuild(n[i]); builds["_" + n[i]] = b; var w:Boolean = wearing(b); out.push({id:n[i], name:n[i], mark:w, value:w ? "worn" : ""}); }
        var r:Boolean = SwlPadSets.room(); out.push({id:NEW, name:r ? "Save as a new set" : "All places are used", dim:!r}); list.set(out); if (doing == undefined) return;
        var there:Boolean = builds["_" + doing.id] != undefined; if (doing.what == "delete" ? !there : doing.what != "over" && there) {
            var d:Object = doing; doing = undefined; if (d.what != "delete") for (var j:Number = 0; j < out.length; j++) if (out[j].id == d.id) list.sel = j; list.draw(); good(d.what == "delete" ? "Deleted." : d.what == "rename" ? "Renamed." : "Saved as " + d.id + "."); }
        else if (getTimer() - doing.at > 4000) { doing = undefined; gear.say("The game has not answered. Look at your sets before you try again.", true); }
    }
    function key():String { var e:Object = list.current(); var a:Array = [e.id]; if (e != undefined) { var A:Array = (e.id == NEW ? builds.now : builds["_" + e.id]).m_ItemArray; for (var i:Number = 0; i < A.length; i++) a.push(SwlPadCells.kind(A[i].m_InventoryItem)); } return a.join("|"); } // the set under the cursor and what is in it
    function wornKey():String { var a:Array = []; for (var i:Number = 0; i < gear.slots.length; i++) a.push(SwlPadCells.kind(gear.worn(i))); return a.join("|"); }
    function begin(what:String, id:String, words:String):Void { doing = {what:what, id:id, at:getTimer()}; stale = true; gear.remark(words); } // before the call: the answer may come at once
    function save(n:String, old:Boolean):Void { begin(old ? "over" : "save", n, "Saving..."); G().CreateBuild(n, undefined); } // no sections named: the game saves everything, as its own window does
    function wear(n:String):Void { gear.acted = gear.host.tick; stale = true; gear.remark("Asked the game to equip it."); SwlPadSound.play("done"); G().UseBuild(n); }
    function remove(n:String):Void { begin("delete", n, "Deleting..."); G().DeleteBuild(n); }

    // ---- names, from the keyboard on the screen ----
    function write(title:String, start:String, done:Function):Void { gear.host.write.ask(title, "Done", start, SwlPadSets.MOST, 7, done, this, true); }
    function named(s:String):Void { s = SwlPadSets.trim(s); var no:String = SwlPadSets.wrong(s); if (no != "") gear.say(no, true); else add(s); gear.redraw(); }
    function renamed(s:String):Void { s = SwlPadSets.trim(s); var no:String = s == over ? "" : SwlPadSets.wrong(s); if (no == "" && !SwlPadSets.has(over)) no = SwlPadAsk.CHANGED; if (no != "") gear.say(no, true); else if (s != over) { begin("rename", s, "Renaming..."); G().RenameBuild(over, s); } gear.redraw(); }

    function about():Function { var self:SwlPadGearSets = this; return function():String { return self.gear.page + self.key() + "/" + self.wornKey(); }; }
    function add(n:String):Void { // nothing is replaced here, unless the server has sets it did not tell us of
        if (!SwlPadSets.room()) { full(); return; } if (SwlPadSets.state() == SwlPadSets.SURE) { save(n, false); return; }
        var self:SwlPadGearSets = this; verb = "save"; gear.ask.ask("Cross again: save as " + n + ". The game has not said if you have a set called that. If so, it is replaced", about(), function():Void { self.save(n, false); });
    }
    function full():Void { gear.say("All " + SwlPadSets.space() + " places are used." + (SwlPadSets.space() < SwlPadSets.tweak("MaxGearBuildSlots") ? " More can be bought in the game's abilities window." : " Delete or overwrite a set."), true); }
    function press(b:Number):Void {
        var what:String = ""; if (pick.open) { what = pick.press(b); if (what == "") return; if (list.current().id != over) { gear.say(SwlPadAsk.CHANGED, true); return; } b = OVER; } // the entry of the menu. The question comes after it
        if (list.move(b)) return; var e:Object = list.current(); if (e == undefined || (b != SwlPadMenu.CROSS && b != SwlPadMenu.SQUARE && b != OVER)) return; if (doing != undefined) { gear.remark("One moment..."); return; } if (!gear.ask.steady(gear.key())) { gear.say(SwlPadAsk.CHANGED, true); return; }
        if (e.id == NEW) { if (!SwlPadSets.room()) full(); else if (b == SwlPadMenu.CROSS) add(SwlPadSets.free()); else write("Name of the new set", SwlPadSets.free(), named); return; }
        var self:SwlPadGearSets = this; var id:String = e.id; if (b == SwlPadMenu.SQUARE) { over = id; pick.show(270, 84 + (list.sel - list.top) * list.rh, id, [{id:"over", name:"Overwrite this set"}, {id:"rename", name:"Rename"}, {id:"delete", name:"Delete"}]); return; }
        if (what == "rename") { write("New name of " + id, id, renamed); return; }
        if (what == "delete") { verb = "delete"; gear.ask.ask("Cross again: delete " + id + ". Your items stay, only the set is gone", about(), function():Void { self.remove(id); }); return; }
        if (b == OVER) { verb = "overwrite"; gear.ask.ask("Cross again: overwrite " + id + " with what you wear and use now", about(), function():Void { self.save(id, true); }); return; }
        for (var i:Number = 0; i < list.items.length; i++) if (list.items[i].mark) { wear(id); return; } verb = "equip"; gear.ask.ask("Cross again: equip this. What you wear now is not saved as a set", about(), function():Void { self.wear(id); });
    }
    function wait(head:String, words:String):Void { list.set([]); parts.set([]); SwlPadArt.label(name, head); SwlPadArt.label(more, words); more._y = 84; gear.tell(""); pick.hide(); gear.help.text = gear.host.help([]); stale = true; }
    function redraw():Void {
        var s:Number = SwlPadSets.state(); if (s == SwlPadSets.NONE) { wait("Not there", "The game does not show us its sets."); return; } if (SwlPadSets.closed()) { wait("Not open yet", "They come with the abilities window."); return; } if (s == SwlPadSets.ASKING) { wait("One moment...", "Asking the game for your sets."); return; } more._y = 530;
        if (stale || gear.host.tick % 60 == 0) load(); var e:Object = list.current(); var b:Object = e == undefined || e.id == NEW ? builds.now : builds["_" + e.id];
        var a:Array = b.m_ItemArray; var T:Object = _global.Enums.ItemType; var out:Array = []; for (var i:Number = 0; i < a.length; i++) { var it:Object = a[i].m_InventoryItem; if (it != undefined) out.push({id:i, name:it.m_Name, icon:SwlPadBar.path(it.m_Icon), edge:SwlPadGear.colour(it), line:it.m_ColorLine, colour:SwlPadGear.colour(it), value:it.m_Rank > 1 ? "Level " + it.m_Rank : "", order:(it.m_ItemType == T.e_ItemType_Weapon ? 0 : it.m_ItemType == T.e_ItemType_Gadget ? 100 : 200) + i}); }
        out.sort(function(p:Object, q:Object):Number { return p.order - q.order; }); parts.cold = true; parts.set(out);
        SwlPadArt.short(name, e.id == NEW ? "What you wear now" : e.id); var n:Number = SwlPadGear.num(b.m_AbilityArray.length); SwlPadArt.label(more, n ? "and " + n + (n == 1 ? " ability or passive" : " abilities and passives") : "");
        var used:Number = list.items.length - 1; var all:Number = SwlPadSets.space(); gear.tell(!used ? "You have no sets yet. A set holds what you wear, your abilities and your agents." : all ? used + " of " + all + " places used" : "");
        gear.help.text = pick.open ? "" : gear.ask.open() ? gear.host.helpAsk(verb) : gear.host.help(e.id == NEW ? (SwlPadSets.room() ? ["Cross: save", "Square: save with a name"] : []) : ["Cross: equip", "Square: more"]);
    }
}
