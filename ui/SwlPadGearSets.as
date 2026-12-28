// Sets page of the character screen: the game's own saved builds (weapons, talismans, gadget, abilities, agents), the ones its ability window lists.
import com.GameInterface.Game.Character;
class SwlPadGearSets {
    static var OVER:Number = 99; static var NEW:String = "\n"; // id of the "save as new" row; no real set can have this name
    var mc:MovieClip; var gear:SwlPadGear; var list:SwlPadList; var parts:SwlPadList; var name:TextField; var more:TextField; var builds:Object; var stale:Boolean; var on_:Boolean; var pick:SwlPadPick; var over:String; var saving:Object; var verb:String; // {id, at} of a set the game is saving
    function SwlPadGearSets(m:MovieClip, g:SwlPadGear) {
        mc = m; gear = g; on_ = false; stale = true; builds = {}; SwlPadArt.group(mc, 12, 46, 246, 524); list = new SwlPadList(mc, "names", g.host, 16, 52, 232, 16, 32, 50, 14); var x:Number = 268; var w:Number = SwlPadGear.W - x - 14;
        name = SwlPadArt.heading(mc, "name", x, 48, w, ""); parts = new SwlPadList(mc, "parts", g.host, x, 78, w - 10, 14, 32, 66, 14); more = SwlPadArt.text(mc, "more", x + 5, 540, w - 10, 14, "left", false, SwlPadArt.FAINT); pick = new SwlPadPick(mc, "pick", g.host, SwlPadGear.W - 20, 540);
    }
    static function G():Object { return _global.com.GameInterface.GearManager; }
    function listen(v:Boolean):Void {
        if (v == on_ || G() == undefined) return; on_ = v; if (v) { G().SignalGearManagerDataUpdated.Connect(onData, this); G().SignalGearManagerError.Connect(onError, this); } else { G().SignalGearManagerDataUpdated.Disconnect(onData, this); G().SignalGearManagerError.Disconnect(onError, this); }
    }
    function onData():Void { stale = true; if (saving != undefined && saving.id == saving.old) { saving = undefined; gear.say("Saved."); SwlPadSound.play("done"); } }
    function onError(code:Number):Void { saving = undefined; gear.say(SwlPadGear.ldb("CharStatSkillGUI", "Error_" + code, "The game reported error " + code + "."), true); stale = true; gear.redraw(); }
    function enter():Void { pick.hide(); stale = true; saving = undefined; list.sel = list.top = 0; list.items = []; }
    static function space():Number { return SwlPadGear.num(com.GameInterface.Utils.GetGameTweak("FreeGearBuildSlots")) + SwlPadGear.num(Character.GetClientCharacter()["GetStat"](_global.Enums.Stat.e_UnlockedGearBuildSlots)); }
    function wearing(b:Object):Boolean { // every item of the set is on you now
        var a:Array = b.m_ItemArray; if (!(a.length > 0)) return false; var has:Object = {}; for (var i:Number = 0; i < gear.slots.length; i++) { var w:Object = gear.worn(i); if (w != undefined) has[w.m_Name] = true; }
        for (var k:Number = 0; k < a.length; k++) if (!has[a[k].m_InventoryItem.m_Name]) return false; return true;
    }
    function load():Void {
        stale = false; builds = {}; builds.now = G().GetCurrentCharacterBuild(); var n:Array = G().GetBuildList(); if (n == undefined) n = []; n = n.slice(); n.sort(); var out:Array = [];
        for (var i:Number = 0; i < n.length; i++) { var b:Object = G().GetBuild(n[i]); builds["_" + n[i]] = b; var w:Boolean = wearing(b); out.push({id:n[i], name:n[i], mark:w, value:w ? "worn" : ""}); }
        if (n.length < space()) out.push({id:NEW, name:"Save as a new set", colour:SwlPadArt.TEXT}); list.set(out);
        if (saving != undefined && saving.id != saving.old && builds["_" + saving.id] != undefined) { for (var j:Number = 0; j < out.length; j++) if (out[j].id == saving.id) list.sel = j; list.draw(); gear.say("Saved as " + saving.id + "."); SwlPadSound.play("done"); saving = undefined; }
        if (saving != undefined && getTimer() - saving.at > 4000) { saving = undefined; gear.say("The game has not answered. Look at your sets before you try again.", true); }
    }
    function freeName():String { var i:Number = 1; while (builds["_Set " + i] != undefined) i++; return "Set " + i; }
    function key():String { var e:Object = list.current(); var a:Array = [e.id]; if (e != undefined) { var A:Array = (e.id == NEW ? builds.now : builds["_" + e.id]).m_ItemArray; for (var i:Number = 0; i < A.length; i++) a.push(SwlPadCells.kind(A[i].m_InventoryItem)); } return a.join("|"); } // the set under the cursor and what is in it
    function wornKey():String { var a:Array = []; for (var i:Number = 0; i < gear.slots.length; i++) a.push(SwlPadCells.kind(gear.worn(i))); return a.join("|"); }
    function save(n:String, old:String):Void { saving = {id:n, old:old, at:getTimer()}; stale = true; gear.remark("Saving..."); G().CreateBuild(n, undefined); } // no sections named: the game saves everything, as its own window does. The text first: an answer may come at once
    function wear(n:String):Void { gear.acted = gear.host.tick; stale = true; gear.remark("Asked the game to equip it."); SwlPadSound.play("done"); G().UseBuild(n); }
    function press(b:Number):Void {
        if (pick.open) { if (pick.press(b) != "over") return; if (list.current().id != over) { gear.say(SwlPadAsk.CHANGED, true); return; } b = OVER; } // the entry of the menu. The question comes after it
        if (list.move(b)) return; var e:Object = list.current(); if (e == undefined || (b != SwlPadMenu.CROSS && b != SwlPadMenu.SQUARE && b != OVER)) return; if (saving != undefined) { gear.remark("Saving..."); return; } if (!gear.ask.steady(gear.key())) { gear.say(SwlPadAsk.CHANGED, true); return; }
        if (e.id == NEW) { if (b == SwlPadMenu.CROSS) save(freeName()); return; } var self:SwlPadGearSets = this; var id:String = e.id; var now:Function = function():String { return self.gear.page + self.key() + "/" + self.wornKey(); };
        if (b == SwlPadMenu.SQUARE) { over = id; pick.show(270, 84 + (list.sel - list.top) * list.rh, id, [{id:"over", name:"Overwrite this set"}]); return; }
        if (b == OVER) { verb = "overwrite"; gear.ask.ask("Cross again: overwrite " + id + " with what you wear and use now", now, function():Void { self.save(id, id); }); return; }
        for (var i:Number = 0; i < list.items.length; i++) if (list.items[i].mark) { wear(id); return; } verb = "equip"; gear.ask.ask("Cross again: equip this. What you wear now is not saved as a set", now, function():Void { self.wear(id); });
    }
    function redraw():Void {
        if (G() == undefined || !G().IsLoaded()) { list.set([]); parts.set([]); SwlPadArt.label(name, "One moment..."); SwlPadArt.label(more, "The game has not loaded your sets yet."); gear.tell(""); pick.hide(); gear.help.text = gear.host.help([]); stale = true; return; }
        if (stale || gear.host.tick % 60 == 0) load(); var e:Object = list.current(); var b:Object = e == undefined || e.id == NEW ? builds.now : builds["_" + e.id];
        var a:Array = b.m_ItemArray; var T:Object = _global.Enums.ItemType; var out:Array = []; for (var i:Number = 0; i < a.length; i++) { var it:Object = a[i].m_InventoryItem; if (it != undefined) out.push({id:i, name:it.m_Name, icon:SwlPadBar.path(it.m_Icon), edge:SwlPadGear.colour(it), line:it.m_ColorLine, colour:SwlPadGear.colour(it), value:it.m_Rank > 1 ? "Level " + it.m_Rank : "", order:(it.m_ItemType == T.e_ItemType_Weapon ? 0 : it.m_ItemType == T.e_ItemType_Gadget ? 100 : 200) + i}); }
        out.sort(function(p:Object, q:Object):Number { return p.order - q.order; }); parts.cold = true; parts.set(out);
        SwlPadArt.short(name, e == undefined ? "No saved sets" : e.id == NEW ? "What you wear now" : e.id); var n:Number = SwlPadGear.num(b.m_AbilityArray.length); SwlPadArt.label(more, n ? "and " + n + (n == 1 ? " ability or passive" : " abilities and passives") : "");
        var used:Number = list.items.length - (list.items[list.items.length - 1].id == NEW ? 1 : 0); gear.tell(used + " of " + space() + " places used");
        gear.help.text = pick.open ? "" : gear.ask.open() ? gear.host.helpAsk(verb) : gear.host.help(e == undefined ? [] : e.id == NEW ? ["Cross: save"] : ["Cross: equip", "Square: more"]);
    }
}
