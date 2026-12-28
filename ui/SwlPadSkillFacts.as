// What the abilities window tells about weapons, points and abilities: names, levels, bonuses, times, texts. All of it only reads. See docs/abilities.md for where each number comes from.
import com.GameInterface.FeatData;
import com.GameInterface.SpellBase;
import com.GameInterface.Game.Character;
import com.GameInterface.Game.CharacterBase;
class SwlPadSkillFacts {
    // The colours in which the game writes the kinds of abilities, a little lighter where the game's own is hard to read
    static var POWER:Number = 0xE88080; static var SPECIAL:Number = 0xA9A9F2; static var ELITE:Number = 0xF7E770; static var PASSIVE:Number = 0xE99DE5;
    // In the order of SwlPadSkills.WEAPONS: name if the game has none, the kind of item, the experience, the game's picture
    static var MORE:Array = [["Blades", "BladeWeapon", "Blades", "Blades"], ["Hammers", "HammerWeapon", "Hammers", "Hammers"], ["Fist weapons", "FistWeapon", "Fists", "Fists"], ["Blood magic", "FocusItem_Death", "BloodMagic", "Blood"], ["Chaos magic", "FocusItem_Jinx", "Chaos", "Chaos"], ["Elementalism", "FocusItem_Fire", "Elementalism", "Elementals"],
        ["Shotguns", "ShotgunWeapon", "Shotguns", "Shotguns"], ["Pistols", "HandgunWeapon", "Pistols", "Pistols"], ["Assault rifles", "AssaultRifleWeapon", "AssaultRifles", "AssaultRifles"]];
    static var missing:Object = {}; // what was already said in the log

    static function once(key:String, words:String):Void { if (missing[key]) return; missing[key] = true; SwlPadBar.say("abilities: " + words); }
    static function word(id:String, ours:String):String { var s:String = SwlPadQuestData.plain(_global.com.Utils.LDBFormat.LDBGetText("SkillhiveGUI", id)); return s == "" || s == id ? ours : s; }
    static function filled(id:String, n:Number, ours:String):String { // a text of the game with a number in it
        var L:Object = _global.com.Utils.LDBFormat; var s:String = L.LDBGetText("SkillhiveGUI", id); if (s != undefined && s != "" && L.Printf != undefined) { s = SwlPadQuestData.plain(L.Printf(s, String(n))); if (s.indexOf(String(n)) >= 0) return s; } return ours;
    }
    static function weapon(w:Number):String { return word("Cluster" + SwlPadSkills.WEAPONS[w][1], MORE[w][0]); }
    static function row(w:Number, i:Number):String { return word("Cluster" + SwlPadSkills.WEAPONS[w][1] + "_Cell" + i, "Row " + (i + 1)); }
    static function ask(what:String, arg:Number):Number { // a number from the character class; NaN if this client has no such function
        var C:Object = Character[what] != undefined ? Character : CharacterBase; if (C[what] == undefined) { once(what, "the client has no " + what); return NaN; } return Number(arg == undefined ? C[what]() : C[what](arg));
    }
    static function stat(host:SwlPadBar, n:String):Number { var id:Number = _global.Enums.Stat[n]; return id == undefined ? NaN : Number(host.character["GetStat"](id, 2)); } // 2: with everything added
    static function level(host:SwlPadBar, w:Number):Object { // {level, have, need, chance, damage}; level NaN: not known. The two bonuses follow from the level: 0.3 % and 1.2 % for every second one
        var t:Number = _global.Enums.ItemType["e_Type_GC_Item_TSW_" + MORE[w][1]]; var l:Number = t == undefined ? NaN : ask("GetLevelForWeapon", t); if (!(l >= 0)) return {level:NaN};
        var from:Number = ask("GetXPForWeaponLevel", l); var to:Number = ask("GetXPForWeaponLevel", l + 1); var xp:Number = stat(host, "e_" + MORE[w][2] + "XP"); var known:Boolean = to > from && xp >= from; // no next level: the last one is reached
        return {level:l, have:known ? Math.min(xp, to) - from : 0, need:known ? to - from : 0, chance:Math.round(Math.ceil(l / 2) * 3) / 10, damage:Math.round(Math.floor(l / 2) * 12) / 10};
    }
    static function most(host:SwlPadBar, p:Number):Number { // how many points can be saved up; 0: not known
        var a:Number = Number(com.GameInterface.Utils.GetGameTweak(p ? "SkillTokensCap" : "LevelTokensCap")); var b:Number = stat(host, p ? "e_PersonalSkillTokenCap" : "e_PersonalAnimaTokenCap"); return a > 0 ? a + (b > 0 ? b : 0) : 0;
    }
    static function next(p:Number):Number { return ask(p ? "GetXPToNextSP" : "GetXPToNextAP"); }

    static function kind(f:FeatData, top:Boolean):Object { // {n name, c colour, about}
        var t:Object = _global.Enums.SpellItemType; if (top) return {n:"Capstone bonus", c:SwlPadArt.TEXT, about:"Always active once learned. It needs no slot."};
        switch (f.m_SpellType) {
            case t.eBuilderAbility: return {n:"Basic ability", c:SwlPadArt.TEXT}; case t.eConsumerAbility: return {n:"Power ability", c:POWER}; case t.eMagicSpell: return {n:"Special ability", c:SPECIAL}; case t.eEliteActiveAbility: return {n:"Elite ability", c:ELITE};
            case t.ePassiveAbility: return {n:"Passive skill", c:PASSIVE, about:"Works only while it is equipped in one of your 5 passive slots."}; case t.eElitePassiveAbility: return {n:"Elite passive skill", c:ELITE, about:"Works only while it is equipped in one of your 5 passive slots."}; }
        return {n:"Stat bonus", c:PASSIVE, about:"Always active once learned. It needs no slot."};
    }
    static function elite(f:FeatData):Boolean { var t:Object = _global.Enums.SpellItemType; return f.m_SpellType == t.eEliteActiveAbility || f.m_SpellType == t.eElitePassiveAbility; }

    // ---- the texts of the game's tooltips. Its tooltip classes exist only once the game has loaded them ----
    static function tooltip(f:FeatData, spell:Boolean):Object { var P:Object = _global.com.GameInterface.Tooltip.TooltipDataProvider; if (P == undefined) return undefined; var d:Object = spell ? P.GetSpellTooltip(f.m_Spell, 0) : P.GetFeatTooltip(f.m_Id, false); return d instanceof Object ? d : undefined; }
    static function seconds(n:Number, no:String):String { return isNaN(n) ? "" : n > 0 ? Math.round(n * 10) / 10 + " s" : no; }
    static function about(f:FeatData, spell:Boolean):Object { // {text, marks, cast, again}; marks: [from, to, colour]
        var d:Object = tooltip(f, spell); var i:Number; var o:Object = {text:"", marks:[], cast:"", again:""};
        if (spell) {
            var s:String = ""; for (i = 0; i < d.m_Descriptions.length; i++) s += d.m_Descriptions[i] == "<hr>" ? "\n" : d.m_Descriptions[i]; if (s == "" && f.m_Spell > 0) { s = SpellBase.GetSpellDescription(f.m_Spell); once("tip", "no tooltip data, so no cast times and only the plain description"); }
            coloured(s, o); if (SwlPadSkills.isActive(f)) { o.cast = seconds(Number(d.m_CastTime), "Instant"); o.again = seconds(Number(d.m_RecastTime), "None"); } return o;
        }
        var a:Array = []; for (i = 0; i < d.m_Attributes.length; i++) { var r:String = SwlPadQuestData.plain(d.m_Attributes[i].m_Right); if (r != "") a.push(r); }
        if (!a.length && f.m_Name != "") a.push(f.m_Name); o.text = word("StatBoostDescription", "Raises your values for good:") + "\n" + a.join("\n"); return o;
    }
    static function coloured(s:String, o:Object):Void { // simple markup to plain text, and where it had colours
        var L:Object = _global.com.Utils.LDBFormat; if (s == undefined) s = ""; if (L.Translate != undefined && s.indexOf("<") >= 0) s = L.Translate(s); s = s.split("<br/>").join("\n").split("<br>").join("\n").split("<BR>").join("\n").split("\r\n").join("\n").split("\r").join("\n");
        var out:String = ""; var marks:Array = []; var fonts:Array = []; var a:Number; while ((a = s.indexOf("<")) >= 0) {
            var b:Number = s.indexOf(">", a); if (b < 0) break; out += s.substring(0, a); var t:String = s.substring(a + 1, b).toLowerCase(); s = s.substring(b + 1);
            if (t.substr(0, 4) == "font") { var h:Number = t.indexOf("#"); fonts.push([out.length, h < 0 ? NaN : parseInt(t.substr(h + 1, 6), 16)]); }
            else if (t == "/font" && fonts.length) { var e = fonts.pop(); if (!isNaN(e[1]) && out.length > e[0]) marks.push([e[0], out.length, light(e[1])]); }
        }
        out += s; while (out.charAt(out.length - 1) == "\n" || out.charAt(out.length - 1) == " ") out = out.substr(0, out.length - 1); o.text = out; o.marks = marks;
    }
    static function light(c:Number):Number { // the game's full red and blue are too dark to read on our ground: nearer to white, as much as is needed
        var r:Number = c >> 16 & 255; var g:Number = c >> 8 & 255; var b:Number = c & 255; for (var i:Number = 0; i < 6 && .3 * r + .59 * g + .11 * b < 150; i++) { r += (255 - r) * .22; g += (255 - g) * .22; b += (255 - b) * .22; } return Math.round(r) << 16 | Math.round(g) << 8 | Math.round(b);
    }
}
