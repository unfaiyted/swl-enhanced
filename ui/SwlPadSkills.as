// Abilities and passives. Same calls and rules as the game's own window (SkillHiveSimple); the drawing is in SwlPadSkillsView.
import com.GameInterface.FeatInterface;
import com.GameInterface.FeatData;
import com.GameInterface.SpellBase;
import com.GameInterface.LoreBase;
import com.GameInterface.DistributedValue;
import com.GameInterface.Game.Shortcut;
import com.GameInterface.Game.ShortcutData;
import com.Utils.LDBFormat;
class SwlPadSkills {
    // label, cluster number, WeaponTypeFlag. In a weapon's hundred: +10 unlocks the weapon, +11 active abilities, +12 capstones, +21 passives.
    static var WEAPONS:Array = [["Blade", 4200, "e_WeaponType_Sword"], ["Hammer", 4700, "e_WeaponType_Club"], ["Fist", 4600, "e_WeaponType_Fist"], ["Blood", 4300, "e_WeaponType_Death"], ["Chaos", 4400, "e_WeaponType_Jinx"], ["Elemental", 4500, "e_WeaponType_Fire"],
        ["Shotgun", 4900, "e_WeaponType_Shotgun"], ["Pistol", 4800, "e_WeaponType_Handgun"], ["Rifle", 4100, "e_WeaponType_AssaultRifle"]];
    static var ACTIVE_SLOTS:Number = 6; static var PASSIVE_SLOTS:Number = 5; static var INTRO:Number = 9448; static var PASSIVE_INTRO:Number = 9570; static var PASSIVES_OPEN:Number = 9569; // the slots and lore tags the game's window uses
    var mc:MovieClip; var host:SwlPadBar; var open:Boolean; var view:SwlPadSkillsView; var index:Object; var page:Number; var weapon:Number; var ids:Array;
    var placing:Boolean; var slot:Number; var asking:Object; var wait:Object; var said:String; var bad:Boolean; var tip:Object; var still:Number;

    function SwlPadSkills(m:MovieClip, b:SwlPadBar) { mc = m; host = b; open = false; page = 0; placing = false; slot = 0; said = ""; still = 0; ids = []; index = {}; mc._visible = false; view = new SwlPadSkillsView(m, this); }
    // TEMPORARY hook for the anima page, until the new window has it as a tab
    var anima:SwlPadAnima; var third:Boolean; var frame3:MovieClip; var help3:SwlPadHint;
    function to3(v:Boolean):Void {
        if (frame3 == undefined) { if (!v) return; frame3 = SwlPadArt.clip(mc, "frame3"); SwlPadArt.box(frame3, 0, 0, 1024, 662, 6, 0, 100); var g:MovieClip = SwlPadArt.clip(frame3, "g"); SwlPadArt.panel(g, 1024, 662, "Abilities"); var t:Array = SwlPadArt.strip(g, "tab", 200, 10, 500, 5, ["Active", "Passive", "Anima"]); for (var i:Number = 0; i < 3; i++) SwlPadArt.lit(t[i], i == 2); help3 = new SwlPadHint(g, "help", 14, 634, 996, 13, "center", false, SwlPadArt.SOFT); var m:MovieClip = SwlPadArt.clip(frame3, "page"); m._x = 12; m._y = 58; anima = new SwlPadAnima(m, this); }
        third = v; frame3._visible = v; if (v) SwlPadArt.fit(mc, 1024, 662); else SwlPadArt.fit(mc, SwlPadSkillsView.W, SwlPadSkillsView.H); anima.show(v); if (v) help3.text = anima.help();
    }
    function analog():Boolean { return third && anima.analog(); }
    function show(v:Boolean):Void {
        if (v == open) return; if (third) to3(false); open = v; mc._visible = v; hideTip(); placing = false; view.ask.no(); asking = undefined; wait = undefined; said = ""; if (!v) return;
        SwlPadArt.place(mc, SwlPadSkillsView.W, SwlPadSkillsView.H); still = 0; readList();
        if (weapon == undefined) { weapon = 0; for (var i:Number = WEAPONS.length - 1; i >= 0; i--) if (worn(i) == 1) weapon = i; } // start at the main weapon
        turn(0, 0);
    }
    function stop():Void { hideTip(); anima.stop(); } // no signals: the game keeps its lists up to date, so they are simply read again while the window is open

    // ---- what the game knows ----
    function readList():Void { // sort the whole list by cluster once; it is long
        index = {}; var n:Number = 0; for (var k:String in FeatInterface.m_FeatList) { var f:FeatData = FeatInterface.m_FeatList[k]; if (f == undefined) continue; n++; var c:String = "c" + f.m_ClusterIndex; if (index[c] == undefined) index[c] = []; index[c].push({id:f.m_Id, order:f.m_CellIndex * 100 + f.m_AbilityIndex}); }
        for (var g:String in index) index[g].sortOn("order", Array.NUMERIC); if (n == 0) FeatInterface.BuildFeatList();
    }
    function cluster(add:Number):Array { var a:Array = index["c" + (WEAPONS[weapon][1] + add)]; return a == undefined ? [] : a; }
    static function feat(id:Number):FeatData { return id == undefined ? undefined : FeatInterface.m_FeatList[id]; }
    function current():FeatData { return feat(view.list.current().id); }
    function capstone(f:FeatData):Boolean { return f.m_ClusterIndex == WEAPONS[weapon][1] + 12; }
    function capstones():Object { var a:Array = cluster(12); var n:Number = 0; var next:FeatData; var last:FeatData; for (var i:Number = 0; i < a.length; i++) { var f:FeatData = feat(a[i].id); if (f.m_Trained) { n++; last = f; } else if (next == undefined) next = f; } return {have:n, all:a.length, feat:next == undefined ? last : next}; }
    function unlock():FeatData { var a:Array = cluster(10); for (var i:Number = 0; i < a.length; i++) if (!feat(a[i].id).m_Trained) return feat(a[i].id); return undefined; } // set while the weapon itself is still to be bought
    static function isPassive(f:FeatData):Boolean { var t:Object = _global.Enums.SpellItemType; return f.m_SpellType == t.ePassiveAbility || f.m_SpellType == t.eElitePassiveAbility; }
    static function isActive(f:FeatData):Boolean { var t:Object = _global.Enums.SpellItemType; return f.m_SpellType == t.eMagicSpell || f.m_SpellType == t.eBuilderAbility || f.m_SpellType == t.eConsumerAbility || f.m_SpellType == t.eEliteActiveAbility; }
    function canEquip(f:FeatData):Boolean { return !capstone(f) && (page ? isPassive(f) : isActive(f)); } // the rest are bonuses that simply count once learned
    function points():Number { var n:Number = Number(host.character.GetTokens(token(page))); return isNaN(n) ? 0 : n; }
    static function token(p:Number):Number { var t:Object = _global.Enums.Token; var n:Number = p ? t.e_Skill_Point : t.e_Anima_Point; return n == undefined ? p + 1 : n; }
    static function unit(p:Number):String { var s:String = LDBFormat.LDBGetText("SkillhiveGUI", p ? "SkillPointsAbbreviation" : "AnimaPointsAbbreviation"); return s == undefined || s == "" ? (p ? "SP" : "AP") : s; }
    static function marks():String { var s:String = LDBFormat.LDBGetText("Tokens", "Token201_Plural"); return s == undefined || s == "" ? "Marks of Favour" : s; }
    function worn(w:Number):Number { // 1 main weapon, 2 second weapon, 0 not carried
        var e:Object = _global.Enums.ItemEquipLocation; var flag:Number = _global.Enums.WeaponTypeFlag[WEAPONS[w][2]];
        if ((host.gadgets.GetItemAt(e.e_Wear_First_WeaponSlot).m_Type & flag) != 0) return 1; return (host.gadgets.GetItemAt(e.e_Wear_Second_WeaponSlot).m_Type & flag) != 0 ? 2 : 0;
    }
    function first():Number { var n:Number = _global.Enums.ActiveAbilityShortcutSlots.e_PrimaryShortcutBarFirstSlot; return n == undefined ? host.spellBase : n; }
    function slots():Number { return page ? PASSIVE_SLOTS : ACTIVE_SLOTS; }
    function spellAt(i:Number):Number { var n:Number = page ? SpellBase.GetPassiveAbility(i) : Shortcut.m_ShortcutList[first() + i].m_SpellId; return n > 0 ? n : 0; }
    function slotOf(spell:Number):Number { if (spell > 0) for (var i:Number = 0; i < slots(); i++) if (spellAt(i) == spell) return i; return -1; }
    function slotLook(i:Number):Object { // {icon, name}, or undefined for an empty slot
        var id:Number = spellAt(i); if (!id) return undefined; if (!page) { var s:ShortcutData = Shortcut.m_ShortcutList[first() + i]; return {icon:s.m_Icon, name:s.m_Name, line:s.m_ColorLine}; }
        var p:Object = SpellBase.m_PassivesList[id]; if (p == undefined) p = SpellBase.GetSpellData(id); return p == undefined ? {name:"?"} : {icon:p.m_Icon, name:p.m_Name, line:p.m_ColorLine};
    }
    // While its introductions run, the game covers this window or allows only certain steps; those belong in its own window.
    function closed():String {
        if (DistributedValue.GetDValue("Skillhive_Allowed") === false) return "The game does not allow changing abilities right now.";
        if (LoreBase.IsLocked(INTRO) || (LoreBase.IsLocked(PASSIVE_INTRO) && !LoreBase.IsLocked(PASSIVES_OPEN))) return "Finish the game's introduction to abilities in its own window first (N).";
        return "";
    }
    function combat():Boolean { return host.character.IsInCombat() == true || host.character.IsThreatened() == true; }

    // ---- buttons ----
    function turn(p:Number, w:Number):Void { // another page or weapon
        page = (page + p) % 2; weapon = (weapon + w + WEAPONS.length) % WEAPONS.length; view.list.sel = 0; view.list.top = 0; view.list.items = []; hideTip(); still = 0;
        ids = []; var a:Array = cluster(page ? 21 : 11); for (var i:Number = 0; i < a.length; i++) ids.push(a[i].id); redraw();
    }
    function deep():Boolean { if (third) return anima.deep(); return placing || asking != undefined; }
    function back():Void { if (third) { anima.back(); help3.text = anima.help(); return; } forget(); placing = false; hideTip(); still = 0; redraw(); }
    function forget():Void { asking = undefined; view.ask.no(); }
    function press(b:Number):Void {
        if (third) { if (b == SwlPadMenu.L1 || b == SwlPadMenu.R1) { to3(false); turn(b == SwlPadMenu.L1 ? 0 : 1, 0); } else { anima.press(b); help3.text = anima.help(); } return; } if ((b == SwlPadMenu.R1 && page == 1 || b == SwlPadMenu.L1 && page == 0) && !placing && asking == undefined) { if (page == 0) turn(1, 0); hideTip(); to3(true); return; }
        if (asking != undefined && b == SwlPadMenu.CROSS && !view.ask.yes("f" + asking.id)) return; // a bouncing or doubled press must not spend points
        said = ""; hideTip(); still = 0;
        if (asking != undefined) { var a:Object = asking; forget(); if (b == SwlPadMenu.CROSS) learn(a); }
        else if (placing) place(b);
        else if (b == SwlPadMenu.L1 || b == SwlPadMenu.R1) { turn(1, 0); return; }
        else if (b == SwlPadMenu.LEFT || b == SwlPadMenu.RIGHT) { turn(0, b == SwlPadMenu.LEFT ? -1 : 1); return; }
        else if (b == 7) { host.showScreen(0); SwlPadCfg.tap("N"); return; } // the game's own window
        else if (!view.list.move(b)) act(b);
        if (said != "") { bad = true; SwlPadSound.play("refuse"); } redraw();
    }
    function act(b:Number):Void {
        var f:FeatData = current(); if (f == undefined || (b != SwlPadMenu.CROSS && b != SwlPadMenu.TRIANGLE)) return;
        var no:String = closed(); if (no != "") { said = no; return; } if (busy()) return;
        if (b == SwlPadMenu.TRIANGLE) { var at:Number = canEquip(f) ? slotOf(f.m_Spell) : -1; if (at >= 0) clear(at); return; }
        if (f.m_Trained) { if (!canEquip(f)) return; placing = true; slot = slotOf(f.m_Spell); for (var i:Number = 0; i < slots() && slot < 0; i++) if (!spellAt(i)) slot = i; if (slot < 0) slot = 0; return; }
        if (unlock() != undefined) { said = "Weapons are unlocked in the game's own window."; return; } // with another currency
        if (!f.m_CanTrain) { said = "The game does not let you learn this yet."; return; }
        if (points() < f.m_Cost) { said = "This costs " + SwlPadQuestData.number(f.m_Cost) + " " + unit(page) + " and you have " + SwlPadQuestData.number(points()) + "."; return; }
        asking = {id:f.m_Id, cost:f.m_Cost}; view.ask.yes("f" + f.m_Id);
    }
    function busy():Boolean { if (wait != undefined) said = "Still waiting for the game to answer the last one."; return wait != undefined; } // until then the slots and points we read are old
    function learn(a:Object):Void {
        var f:FeatData = feat(a.id); if (f == undefined || f.m_Trained || f.m_Cost != a.cost) { said = "This has just changed. Nothing was spent."; return; }
        if (FeatInterface.TrainFeat(a.id)) wait = {kind:"learn", id:a.id, name:f.m_Name, t:getTimer()}; else said = "The game refused. Nothing was spent.";
    }
    function place(b:Number):Void {
        var f:FeatData = current(); var n:Number = slots();
        if (b == SwlPadMenu.LEFT) slot = (slot + n - 1) % n; else if (b == SwlPadMenu.RIGHT) slot = (slot + 1) % n; else if (b == SwlPadMenu.SQUARE) placing = false;
        else if (busy()) return;
        else if (b == SwlPadMenu.TRIANGLE) { if (spellAt(slot)) clear(slot); }
        else if (b == SwlPadMenu.CROSS) {
            placing = false; var from:Number = slotOf(f.m_Spell); if (f == undefined || from == slot) return;
            if (page) { if (from >= 0) SpellBase.MovePassiveAbility(from, slot); else SpellBase.EquipPassiveAbility(slot, f.m_Spell); }
            else if (from >= 0) Shortcut.MoveShortcut(first() + from, first() + slot); else Shortcut.AddSpell(first() + slot, f.m_Spell);
            wait = {kind:"put", slot:slot, page:page, spell:f.m_Spell, name:f.m_Name, t:getTimer()};
        }
    }
    function clear(i:Number):Void {
        wait = {kind:"clear", slot:i, page:page, spell:spellAt(i), name:slotLook(i).name, t:getTimer()};
        if (page) SpellBase.UnequipPassiveAbility(i); else Shortcut.RemoveFromShortcutBar(first() + i);
    }
    function check():Void { // the server decides, and a refusal is silent here, so compare what we asked for with what the game shows
        if (wait == undefined) return; if (wait.kind != "learn" && wait.page != page) { wait = undefined; return; }
        var done:Boolean = wait.kind == "learn" ? Boolean(feat(wait.id).m_Trained) : wait.kind == "put" ? spellAt(wait.slot) == wait.spell : spellAt(wait.slot) != wait.spell;
        if (done) said = wait.name + (wait.kind == "learn" ? " learned." : wait.kind == "put" ? " is now in slot " + (wait.slot + 1) + "." : " taken off the bar.");
        else if (getTimer() - wait.t > 3000) said = "The game did not accept that" + (combat() ? ", probably because you are in combat." : ".");
        else return;
        bad = !done; SwlPadSound.play(!done ? "refuse" : wait.kind == "learn" ? "learn" : "done"); wait = undefined; if (done) { hideTip(); still = 0; }
    }
    function redraw():Void { if (open) view.draw(); }

    // The game's own tooltip, once the selection rests: of the ability, or of what is in the slot while choosing one.
    function showTip():Void {
        var T:Object = _global.com.GameInterface.Tooltip; if (T.TooltipManager == undefined || T.TooltipDataProvider == undefined) return; var f:FeatData = current(); var d:Object; var id:Number;
        if (placing) { id = spellAt(slot); if (id) d = T.TooltipDataProvider.GetSpellTooltip(id, 0); }
        else if (f != undefined) d = canEquip(f) ? T.TooltipDataProvider.GetSpellTooltip(f.m_Spell, 0) : T.TooltipDataProvider.GetFeatTooltip(f.m_Id, false);
        if (d != undefined) tip = T.TooltipManager.GetInstance().ShowTooltip(mc, T.TooltipInterface.e_OrientationHorizontal, 0, d);
    }
    function hideTip():Void { if (tip != undefined) tip.Close(); tip = undefined; }
    function frame():Void {
        if (third) { anima.frame(); help3.text = anima.help(); return; }
        still++; if (still == 9 && asking == undefined) showTip(); if (host.tick % 10 != 0) return;
        if (!ids.length && host.tick % 30 == 0) { readList(); turn(0, 0); } // the game was still building its list
        check(); if (asking != undefined) { var f:FeatData = feat(asking.id); if (f == undefined || f.m_Trained || f.m_Cost != asking.cost || points() < asking.cost) { forget(); said = "This has just changed. Nothing was spent."; } } redraw();
    }
}
