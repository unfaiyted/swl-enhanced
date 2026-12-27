// Stats page of the character screen: the values of the game's sheet, under the game's names, with its explanation of the selected one.
import com.GameInterface.Game.Character;
class SwlPadGearStats {
    static var MAIN:Array = ["CombatPower", "HealingPower", "PhysicalMitigation", "GlanceReduction", "CriticalChance", "CritPower", "GlanceChance", "EvadeChance"];
    static var GROUPS:Array = [["OffensiveStats", "Offensive stats", ["CombatPower", "AttackRating", "WeaponPower", "ColorCodedDamagePercent", "SecondaryColorCodedDamagePercent", "CriticalRating", "CriticalChance", "CritPowerRating", "CritPower", "HitRating", "EnemyEvadeChance"]],
        ["DefensiveStats", "Defensive stats", ["EvadeRating", "EvadeChance", "PhysicalMitigation", "MagicalMitigation", "DefenseRating", "EnemyCritChance", "PlayerAegisShieldStrengthMax"]],
        ["HealingStats", "Healing stats", ["HealingPower", "HealingRating", "HealingWeaponPower", "HealingCriticalRating", "HealingCriticalChance", "HealingCritPowerRating", "HealingCritPower", "PlayerAegisShieldHeal"]]];
    var mc:MovieClip; var gear:SwlPadGear; var list:SwlPadList; var name:TextField; var value:TextField; var body:TextField;
    function SwlPadGearStats(m:MovieClip, g:SwlPadGear) {
        mc = m; gear = g; list = new SwlPadList(mc, "all", g.host, 20, 80, 340, 14, 25, 110); var x:Number = 392; var w:Number = SwlPadGear.W - x - 24;
        name = SwlPadArt.text(mc, "name", x, 80, w, 17, "left", true, 0xFFFFFF); name.multiline = name.wordWrap = true; name._height = 48; value = SwlPadArt.text(mc, "value", x, 128, w, 26, "left", true, 0xFFD98A); body = SwlPadArt.text(mc, "body", x, 172, w, 14, "left", false, 0xD3DCE8); body.multiline = body.wordWrap = true; body._height = 260;
    }
    function enter():Void { _global.com.GameInterface.SkillsBase.UpdateAllSkills(); list.sel = 1; list.top = 0; list.items = []; } // the game's sheet asks for fresh values too
    static function skill(key:String, group:String):Object {
        var id:Number = _global.Enums.SkillType["e_Skill_" + key]; if (id == undefined) return undefined; var v:String = SwlPadQuestData.plain(String(_global.com.GameInterface.SkillsBase.GetSkill(id, 0))); var n:String = SwlPadGear.ldb("SkillTypeNames", id, "");
        return n == "" || v == "" || v == "undefined" ? undefined : {id:group + id, name:n, value:v, skill:id, key:key};
    }
    static function stat(key:String, cat:String, token, other:String, about:String):Object { var v:Number = Character.GetClientCharacter()["GetStat"](_global.Enums.Stat[key], 2); return _global.Enums.Stat[key] == undefined || v == undefined ? undefined : {id:key, name:SwlPadGear.ldb(cat, token, other), value:String(v), about:about}; }
    static function all():Array {
        var a:Array = [{id:"h", name:SwlPadGear.ldb("CharacterSkillsGUI", "OverviewHeader", "Overview"), head:true}, stat("e_Level", "CharacterSkillsGUI", 54, "Level", ""), stat("e_ZebraFactor", "CharacterSkillsGUI", "GearScoreLabel", "Item power", "GearScoreTooltip"), stat("e_PowerRank", "SkillhiveGUI", "SkillRankLabel", "Skill rank", "SkillRankTooltip"), stat("e_Life", "CharacterSkillsGUI", "HitPoints", "Hit points", "")];
        for (var m:Number = 0; m < MAIN.length; m++) a.push(skill(MAIN[m], "m"));
        for (var g:Number = 0; g < GROUPS.length; g++) { a.push({id:"h" + g, name:SwlPadGear.ldb("GenericGUI", GROUPS[g][0], GROUPS[g][1]), head:true}); for (var i:Number = 0; i < GROUPS[g][2].length; i++) a.push(skill(GROUPS[g][2][i], g + ":")); }
        var out:Array = []; for (var r:Number = 0; r < a.length; r++) if (a[r] != undefined) { if (a[r].head) { a[r].colour = 0x9FC7FF; if (out[out.length - 1].head) out.pop(); } out.push(a[r]); } // no heading over nothing
        if (out[out.length - 1].head) out.pop(); return out;
    }
    function press(b:Number):Void { if (!list.items.length) return; list.move(b); if (list.current().head) list.move(b); }
    function redraw():Void {
        var a:Array = all(); for (var i:Number = 0; i < a.length; i++) { a[i].full = a[i].name; a[i].name = gear.short(a[i].name, 200); } list.set(a); if (list.current().head && list.items.length > 1) list.move(SwlPadMenu.DOWN); var e:Object = list.current(); name.text = e == undefined ? "" : e.full; value.text = e == undefined ? "" : e.value; var t:String = about(e); if (t != body.text) body.text = t;
        gear.info.text = ""; gear.help.text = "Up / Down: explain     L1 / R1: page     Circle: close";
    }
    static function about(e:Object):String {
        if (e.skill == undefined) return e.about == undefined || e.about == "" ? "" : SwlPadGear.ldb("CharacterSkillsGUI", e.about, ""); var L:Object = _global.com.Utils.LDBFormat; var t:String = L.LDBGetText("SkillTypeDescriptions", e.skill);
        var other:String = e.key == "PhysicalMitigation" ? "PhysicalNormalMitigation" : e.key == "MagicalMitigation" ? "MagicalNormalMitigation" : ""; if (other != "") t = L.Printf(t, _global.com.GameInterface.SkillsBase.GetSkill(_global.Enums.SkillType["e_Skill_" + other], 0)); // these two have a number inside the text
        return SwlPadQuestData.plain(t);
    }
}
