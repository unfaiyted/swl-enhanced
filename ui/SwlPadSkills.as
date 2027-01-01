// The abilities window: rules and buttons. Same calls and rules as the game's own window (SkillHiveSimple); the drawing is in SwlPadSkillsView, the trees in SwlPadSkillTree. Pages: 0 active, 1 passive, 2 anima allocation (SwlPadAnima), 3 saved builds (SwlPadBuilds, also a page of the character screen); these two have the pad to themselves but for the tabs. See docs/abilities.md.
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
    static var L2:Number = 16; static var R2:Number = 17; static var R3:Number = 7; static var PLACES:Array = [15, 51]; // how many the game's window shows
    var mc:MovieClip; var host:SwlPadBar; var open:Boolean; var view:SwlPadSkillsView; var anima:SwlPadAnima; var sets:SwlPadBuilds; var index:Object; var page:Number; var weapon:Number; var spots:Object; var late:Number; var seen:String; // spots: where the cursor was, by page and weapon; late: how often the list was read again
    var placing:Boolean; var slot:Number; var asking:Object; var wait:Object; var said:String; var bad:Boolean; var calm:Boolean; var tip:Object; var still:Number; // calm: a remark, neither done nor refused

    function SwlPadSkills(m:MovieClip, b:SwlPadBar) { mc = m; host = b; open = false; page = 0; placing = calm = false; slot = late = 0; said = seen = ""; still = 0; spots = {}; index = {}; mc._visible = false;
    }
    var made:Boolean; function make():Void { // the parts of the window, when it is opened for the first time: the client goes through all there are, also hidden ones
        made = true; view = new SwlPadSkillsView(mc, this); anima = new SwlPadAnima(view.anima, this);
    }
    function show(v:Boolean):Void {
        if (v == open) return; if (v && !made) make(); open = v; mc._visible = v; hideTip(); placing = false; forget(); wait = undefined; said = ""; if (!v) { if (page == 2) anima.show(false); if (page == 3) sets.show(false); return; }
        SwlPadArt.place(mc, SwlPadSkillsView.W, SwlPadSkillsView.H); SwlPadTipAt.room(mc, SwlPadSkillsView.W, 1); still = late = 0; readList();
        if (weapon == undefined) { weapon = 0; for (var i:Number = WEAPONS.length - 1; i >= 0; i--) if (worn(i) == 1) weapon = i; } // start at the main weapon
        if (sets.comes()) page = 3; if (page == 2) anima.show(true); if (page == 3) sets.show(true); turn(0, 0);
    }
    function stop():Void { hideTip(); anima.stop(); sets.stop(); } // no signals: the game keeps its lists up to date, so they are simply read again while the window is open

    // ---- what the game knows ----
    function readList():Void { // sort the whole list by cluster once; it is long
        index = {}; var n:Number = 0; for (var k:String in FeatInterface.m_FeatList) { var f:FeatData = FeatInterface.m_FeatList[k]; if (f == undefined) continue; n++; var c:String = "c" + f.m_ClusterIndex; if (index[c] == undefined) index[c] = []; index[c].push({id:f.m_Id, cell:f.m_CellIndex, at:f.m_AbilityIndex, order:f.m_CellIndex >= 0 && f.m_AbilityIndex >= 0 ? f.m_CellIndex * 100 + f.m_AbilityIndex : 1e6 + f.m_Id}); }
        for (var g:String in index) index[g].sortOn("order", Array.NUMERIC); if (n == 0) FeatInterface.BuildFeatList();
    }
    function cluster(add:Number):Array { var a:Array = index["c" + (WEAPONS[weapon][1] + add)]; return a == undefined ? [] : a; }
    static function feat(id:Number):FeatData { return id == undefined ? undefined : FeatInterface.m_FeatList[id]; }
    function tree():SwlPadSkillTree { return view.trees[page]; }
    function sel():Number { var n:Number = spots[page + "/" + weapon]; return n > 0 && n < tree().nodes.length ? n : 0; } // place in the tree's list
    function current():FeatData { return tree().feat(sel()); }
    function capstone(f:FeatData):Boolean { return f.m_ClusterIndex == WEAPONS[weapon][1] + 12; }
    function capstones():Object { var a:Array = cluster(12); var n:Number = 0; var next:FeatData; var last:FeatData; for (var i:Number = 0; i < a.length; i++) { var f:FeatData = feat(a[i].id); if (f.m_Trained) { n++; last = f; } else if (next == undefined) next = f; } return {have:n, all:a.length, feat:next == undefined ? last : next}; }
    function unlock():FeatData { return unlockOf(weapon); }
    function unlockOf(w:Number):FeatData { var a:Array = index["c" + (WEAPONS[w][1] + 10)]; for (var i:Number = 0; i < a.length; i++) if (!feat(a[i].id).m_Trained) return feat(a[i].id); return undefined; } // set while the weapon itself is still to be bought
    function state(f:FeatData, slot:Number):Number { // see SwlPadSkillNode; slot: from 1, 0 if it is not equipped
        var N:Object = SwlPadSkillNode; if (f.m_Trained) return slot > 0 ? N.ON : N.HAVE; if (f == undefined || unlock() != undefined) return N.LOCK; if (f.m_CanTrain) return points() < f.m_Cost ? N.DEAR : N.CAN;
        return feat(f.m_DependencyId1).m_Trained && points() < f.m_Cost ? N.DEAR : N.LOCK; // m_CanTrain may already take the points into account
    }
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
        var was:Number = page; page = (page + p + 4) % 4; weapon = (weapon + w + WEAPONS.length) % WEAPONS.length; hideTip(); still = 0; if (was != page && (was == 2 || page == 2)) anima.show(page == 2); if (was != page && page == 3 && sets == undefined) sets = new SwlPadBuilds(view.builds, host, 8, true, mc, SwlPadSkillsView.W, SwlPadSkillsView.H); if (was != page) sets.show(page == 3);
        if (page < 2) tree().build(cluster(page ? 21 : 11), page == 0 && cluster(12).length > 0); redraw();
    }
    function analog():Boolean { return page == 2 && anima.analog(); } // the anima page asks for the left stick itself
    function deep():Boolean { return page == 3 ? sets.deep() : page == 2 ? anima.deep() : placing || asking != undefined; }
    function back():Void { if (page > 1) { if (page == 2) anima.back(); else sets.back(); redraw(); return; } forget(); placing = false; hideTip(); still = 0; redraw(); }
    function forget():Void { asking = undefined; view.panel.ask.no(); }
    function press(b:Number):Void {
        if (page == 2) { if (!anima.deep()) { if (b == SwlPadMenu.L1 || b == SwlPadMenu.R1) { turn(b == SwlPadMenu.L1 ? -1 : 1, 0); return; } if (b == R3) { theirs(); return; } } anima.press(b); redraw(); return; }
        if (page == 3) { if (b == SwlPadMenu.L1 || b == SwlPadMenu.R1) turn(b == SwlPadMenu.L1 ? -1 : 1, 0); else if (b == R3) theirs(); else { sets.press(b); redraw(); } return; }
        if (asking != undefined && b == SwlPadMenu.CROSS && !view.panel.ask.yes("f" + asking.id)) return; // a bouncing or doubled press must not spend points
        said = ""; calm = false; hideTip(); still = 0;
        if (asking != undefined) { var a:Object = asking; forget(); if (b == SwlPadMenu.CROSS) learn(a); }
        else if (placing) place(b);
        else if (b == SwlPadMenu.L1 || b == SwlPadMenu.R1) { turn(b == SwlPadMenu.L1 ? -1 : 1, 0); return; }
        else if (b == L2 || b == R2) { turn(0, b == L2 ? -1 : 1); return; }
        else if (b == R3) { theirs(); return; }
        else if (b == SwlPadMenu.SQUARE) { turn(3 - page, 0); return; }
        else if (b >= SwlPadMenu.UP && b <= SwlPadMenu.RIGHT) { var n:Number = tree().next(sel(), b); if (n >= 0) spots[page + "/" + weapon] = n; }
        else act(b);
        if (said != "" && !calm) { bad = true; SwlPadSound.play("refuse"); } redraw();
    }
    function theirs():Void { host.showScreen(0); SwlPadCfg.tap("N"); } // the game's own window
    function act(b:Number):Void {
        var f:FeatData = current(); if (f == undefined || (b != SwlPadMenu.CROSS && b != SwlPadMenu.TRIANGLE)) return;
        var no:String = closed(); if (no != "") { said = no; return; } if (busy()) return;
        if (b == SwlPadMenu.TRIANGLE) { var at:Number = canEquip(f) ? slotOf(f.m_Spell) : -1; if (at >= 0) clear(at); return; }
        if (f.m_Trained) { if (!canEquip(f)) { calm = true; said = "This is always active. There is nothing to equip."; return; } placing = true; slot = slotOf(f.m_Spell); for (var i:Number = 0; i < slots() && slot < 0; i++) if (!spellAt(i)) slot = i; if (slot < 0) slot = 0; return; }
        if (unlock() != undefined) { said = "Weapons are unlocked in the game's own window."; return; } // with another currency
        var st:Number = state(f, 0); if (st == SwlPadSkillNode.LOCK) { var need:FeatData = feat(f.m_DependencyId1); said = need != undefined && !need.m_Trained ? "Learn " + need.m_Name + " first." : "The game does not let you learn this yet."; return; }
        if (st == SwlPadSkillNode.DEAR) { said = "This costs " + SwlPadQuestData.number(f.m_Cost) + " " + unit(page) + " and you have " + SwlPadQuestData.number(points()) + "."; return; }
        asking = {id:f.m_Id, cost:f.m_Cost}; view.panel.ask.yes("f" + f.m_Id);
    }
    function verb(node:Object, f:FeatData):String { // what Cross does now; "" for nothing
        if (placing) return "put it in slot " + (slot + 1); if (wait != undefined || node == undefined || closed() != "") return ""; var N:Object = SwlPadSkillNode; return node.state == N.ON ? "move to another slot" : node.state == N.HAVE ? (canEquip(f) ? "equip" : "") : node.state == N.CAN ? "learn" : "";
    }
    function helps(node:Object, f:FeatData):Array { // the line of help
        if (placing) return ["Cross: put here", spellAt(slot) ? "Triangle: empty this slot" : "", "Left / Right: slot"]; var v:String = verb(node, f); return [v == "" ? "" : "Cross: " + v, node.state == SwlPadSkillNode.ON ? "Triangle: unequip" : "", view.panel.cut ? "Right stick: scroll" : "", "Square: saved builds", "L2 / R2: weapon", "R3: the game's window"];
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
    function redraw():Void { if (open) { seen = signs(); view.draw(); } }
    function signs():String { // everything the window shows that can change by itself
        var o:Array = [points(), SwlPadSkillFacts.next(page), unlock() == undefined, closed(), wait == undefined, said, late, combat()]; var i:Number; for (i = 0; i < slots(); i++) o.push(spellAt(i)); for (i = 0; i < WEAPONS.length; i++) o.push(worn(i)); var t:SwlPadSkillTree = tree(); var s:String = ""; for (i = 0; i < t.nodes.length; i++) { var f:FeatData = t.feat(i); s += f.m_Trained ? 2 : f.m_CanTrain ? 1 : 0; } o.push(s); return o.join("/");
    }

    // The game's own tooltip, once the selection rests: of what is in the slot while choosing one, and of an ability whose text is too long for our side panel.
    function showTip():Void {
        var T:Object = _global.com.GameInterface.Tooltip; if (T.TooltipManager == undefined || T.TooltipDataProvider == undefined) return; var f:FeatData = current(); var d:Object; var id:Number;
        if (placing) { id = spellAt(slot); if (id) d = T.TooltipDataProvider.GetSpellTooltip(id, 0); }
        else if (f != undefined && view.panel.cut) d = canEquip(f) ? T.TooltipDataProvider.GetSpellTooltip(f.m_Spell, 0) : T.TooltipDataProvider.GetFeatTooltip(f.m_Id, false);
        if (d != undefined) tip = SwlPadTipAt.beside(SwlPadLinks.stay(T.TooltipManager.GetInstance().ShowTooltip(mc, T.TooltipInterface.e_OrientationHorizontal, 0, SwlPadGuide.item(d))), mc, SwlPadSkillsView.W, SwlPadSkillsView.H);
    }
    function roll(d:Number):Boolean { if (page > 1 || placing || !view.panel.roll(d)) return false; hideTip(); return true; }
    function hideTip():Void { if (tip != undefined) tip.Close(); tip = undefined; }
    function frame():Void {
        if (page == 2) { anima.frame(); if (host.tick % 5 == 0) view.help.text = anima.help(); return; } if (page == 3) { if (sets.frame() || host.tick % 6 == 0) view.help.text = sets.help(); return; }
        still++; if (still == 9 && asking == undefined) showTip(); if (host.tick % 10 != 0) return;
        if (tree().nodes.length < PLACES[page] && late < 20 && host.tick % 30 == 0) { late++; var n:Number = tree().nodes.length; readList(); if (cluster(page ? 21 : 11).length > n) turn(0, 0); } // the game was still building its list
        check(); if (asking != undefined) { var f:FeatData = feat(asking.id); if (f == undefined || f.m_Trained || f.m_Cost != asking.cost || points() < asking.cost) { forget(); bad = true; said = "This has just changed. Nothing was spent."; } } if (signs() != seen) redraw();
    }
}
