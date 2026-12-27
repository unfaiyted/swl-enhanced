// Sets page of the character screen: the game's own saved builds (weapons, talismans, gadget, abilities, agents), the ones its ability window lists.
import com.GameInterface.Game.Character;
class SwlPadGearSets {
    static var NEW:String = "\n"; // id of the "save as new" row; no real set can have this name
    var mc:MovieClip; var gear:SwlPadGear; var list:SwlPadList; var parts:SwlPadList; var name:TextField; var more:TextField; var builds:Object; var stale:Boolean; var on_:Boolean;
    function SwlPadGearSets(m:MovieClip, g:SwlPadGear) {
        mc = m; gear = g; on_ = false; stale = true; builds = {}; list = new SwlPadList(mc, "names", g.host, 20, 80, 270, 12, 29, 80); var x:Number = 320; var w:Number = SwlPadGear.W - x - 24;
        name = SwlPadArt.text(mc, "name", x, 78, w, 17, "left", true, 0xFFFFFF); parts = new SwlPadList(mc, "parts", g.host, x - 16, 110, w, 11, 27, 60); more = SwlPadArt.text(mc, "more", x, 412, w, 13, "left", false, 0x8FA3BD);
    }
    static function G():Object { return _global.com.GameInterface.GearManager; }
    function listen(v:Boolean):Void {
        if (v == on_ || G() == undefined) return; on_ = v; if (v) { G().SignalGearManagerDataUpdated.Connect(onData, this); G().SignalGearManagerError.Connect(onError, this); } else { G().SignalGearManagerDataUpdated.Disconnect(onData, this); G().SignalGearManagerError.Disconnect(onError, this); }
    }
    function onData():Void { stale = true; }
    function onError(code:Number):Void { gear.said = SwlPadGear.ldb("CharStatSkillGUI", "Error_" + code, "The game reported error " + code + "."); stale = true; gear.redraw(); }
    function enter():Void { stale = true; list.sel = list.top = 0; list.items = []; }
    static function space():Number { return SwlPadGear.num(com.GameInterface.Utils.GetGameTweak("FreeGearBuildSlots")) + SwlPadGear.num(Character.GetClientCharacter()["GetStat"](_global.Enums.Stat.e_UnlockedGearBuildSlots)); }
    function wearing(b:Object):Boolean { // every item of the set is on you now
        var a:Array = b.m_ItemArray; if (!(a.length > 0)) return false; var has:Object = {}; for (var i:Number = 0; i < gear.slots.length; i++) { var w:Object = gear.worn(i); if (w != undefined) has[w.m_Name] = true; }
        for (var k:Number = 0; k < a.length; k++) if (!has[a[k].m_InventoryItem.m_Name]) return false; return true;
    }
    function load():Void {
        stale = false; builds = {}; builds.now = G().GetCurrentCharacterBuild(); var n:Array = G().GetBuildList(); if (n == undefined) n = []; n = n.slice(); n.sort(); var out:Array = [];
        for (var i:Number = 0; i < n.length; i++) { var b:Object = G().GetBuild(n[i]); builds["_" + n[i]] = b; var w:Boolean = wearing(b); out.push({id:n[i], name:gear.short(n[i], 160), mark:w, value:w ? "worn" : ""}); }
        if (n.length < space()) out.push({id:NEW, name:"Save what you wear as new", colour:0x9FC7FF}); list.set(out);
    }
    function freeName():String { var i:Number = 1; while (builds["_Set " + i] != undefined) i++; return "Set " + i; }
    function press(b:Number, asked:String):Void {
        if (list.move(b)) return; var e:Object = list.current(); if (e == undefined || (b != SwlPadMenu.CROSS && b != SwlPadMenu.SQUARE)) return; var key:String = b + e.id;
        if (e.id == NEW) { var n:String = freeName(); gear.said = "Saved as " + n + "."; list.items = [{id:n}]; list.sel = 0; G().CreateBuild(n, undefined); } // no sections named: the game saves everything, as its own window does
        else if (b == SwlPadMenu.SQUARE) { if (asked != key) { gear.sure = key; gear.said = "Square again: overwrite this set with what you wear and use now."; return; } gear.said = "Saved."; G().CreateBuild(e.id, undefined); }
        else {
            var safe:Boolean = false; for (var i:Number = 0; i < list.items.length; i++) if (list.items[i].mark) safe = true;
            if (!safe && asked != key) { gear.sure = key; gear.said = "What you wear now is not saved as a set. Cross again: change anyway."; return; }
            gear.acted = gear.host.tick; gear.said = "Asked the game to equip it."; G().UseBuild(e.id); // the text first: an error may come at once
        }
        stale = true;
    }
    function redraw():Void {
        if (G() == undefined || !G().IsLoaded()) { list.set([]); parts.set([]); name.text = "The game has not loaded your sets yet"; more.text = ""; gear.info.text = ""; gear.help.text = "L1 / R1: page     Circle: close"; stale = true; return; }
        if (stale || gear.host.tick % 60 == 0) load(); var e:Object = list.current(); var b:Object = e == undefined || e.id == NEW ? builds.now : builds["_" + e.id];
        var a:Array = b.m_ItemArray; var T:Object = _global.Enums.ItemType; var out:Array = []; for (var i:Number = 0; i < a.length; i++) { var it:Object = a[i].m_InventoryItem; if (it != undefined) out.push({id:i, name:gear.short(it.m_Name, 220), icon:SwlPadBar.path(it.m_Icon), colour:SwlPadGear.colour(it), value:it.m_Rank > 1 ? "Level " + it.m_Rank : "", order:(it.m_ItemType == T.e_ItemType_Weapon ? 0 : it.m_ItemType == T.e_ItemType_Gadget ? 100 : 200) + i}); }
        out.sort(function(p:Object, q:Object):Number { return p.order - q.order; }); parts.set(out); for (var r:Number = 0; r < parts.lines.length; r++) parts.lines[r].hot._visible = false;
        name.text = e == undefined ? "No saved sets" : e.id == NEW ? "What you wear now" : e.id; var n:Number = SwlPadGear.num(b.m_AbilityArray.length); more.text = n ? "and " + n + (n == 1 ? " ability or passive" : " abilities and passives") : "";
        var used:Number = list.items.length - (list.items[list.items.length - 1].id == NEW ? 1 : 0); gear.info.text = gear.said != "" ? gear.said : used + " of " + space() + " places used"; gear.info.textColor = gear.said != "" ? 0xFFD98A : 0xB4C2D6;
        gear.help.text = (e == undefined ? "" : e.id == NEW ? "Cross: save     " : "Cross: equip     Square: overwrite     ") + "L1 / R1: page     Circle: close";
    }
}
