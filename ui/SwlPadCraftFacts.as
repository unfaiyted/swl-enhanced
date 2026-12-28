// What crafting knows about items, from the game's own rules (its texts in the group Crafting and the descriptions of the items). It sorts, dims, explains and warns with it; what really works is always the game's to say.
class SwlPadCraftFacts {
    // The game's list behind the green plus at the fusion slot, in its order: template, the kind it is for, whether it is an imbuer.
    // Their descriptions: a catalyst "can be used in place of a maximum level Epic quality or lower" item of its kind; an imbuer brings one with one or two dots to three.
    static var OFFERS:Array = [[9302408, 3, true], [9302406, 2, true], [9302407, 1, true], [9280143, 3, false], [9280144, 4, false], [9280145, 2, false], [9280146, 1, false]];
    static var WORDS:Array = ["thing", "weapon", "talisman", "glyph", "signet", "material"];
    static function row(id:Number):Array { for (var i:Number = 0; i < OFFERS.length; i++) if (OFFERS[i][0] == id) return OFFERS[i]; return undefined; }
    static function make(id:Number):Object { var I:Object = _global.com.GameInterface.Inventory; if (I.CreateACGItemFromTemplate == undefined) I = _global.com.GameInterface.InventoryBase; return I.CreateACGItemFromTemplate(id, 0, 0, 1); }
    static function epic(rarity:Number):Boolean { return rarity > 0 && rarity <= _global.Enums.ItemPowerLevel.e_Epic; }
    static function full(type:Number, rarity:Number, rank:Number):Boolean { return rank > 1 && !(SwlPadCraft.need(type, rarity, rank + 1) > 0); } // at the highest level of its quality
    static function top(it:Object):Boolean { return full(it.m_RealType, it.m_Rarity, it.m_Rank); }
    static function offer(id:Number, t:Object):String { // of what use one of the seven is for this item, "" for none
        var r:Array = row(id); var g:Number = SwlPadCraft.kind(t); if (r == undefined || !g) return ""; var T:Object = _global.Enums.ItemType;
        if (r[1] == g) return r[2] ? (t.m_Pips > 0 && t.m_Pips < 3 ? "Improves the " + WORDS[g] + " on your workbench." : "") : epic(t.m_Rarity) && top(t) ? "Takes the place of the second " + WORDS[g] + "." : "";
        if (r[2] || g > 2) return ""; if (r[1] == 3 && SwlPadCraft.hasGlyph(t) && epic(t.m_GlyphRarity) && full(T.e_Type_GC_Item_Generated_Prefix_NonWeapon, t.m_GlyphRarity, t.m_GlyphRank)) return "Takes the place of a second glyph.";
        return r[1] == 4 && g == 2 && SwlPadCraft.hasSignet(t) && epic(t.m_SignetRarity) && full(T.e_Type_GC_Item_Generated_Suffix_NonWeapon, t.m_SignetRarity, t.m_SignetRank) ? "Takes the place of a second signet." : "";
    }
    static function offers(t:Object):Array { // what replaces a second item before what only improves this one
        var g:Number = SwlPadCraft.kind(t); var a:Array = []; var i:Number; for (var k:Number = 0; k < 3; k++) for (i = 0; i < OFFERS.length; i++) { var r:Array = OFFERS[i]; var n:Number = offer(r[0], t) == "" || r[2] ? 2 : r[1] == g ? 0 : 1; if (n == k) a.push(r[0]); } return a;
    }

    // Why something does not seem to fit, "" if it does.
    static function why(it:Object, t:Object, tab:Number):String {
        var k:Number = SwlPadCraft.kind(it); if (!k) return "Nothing for the workbench."; if (t == undefined) return k == 5 ? "First choose the item to work on." : tab == SwlPadCraft.APART && it.m_HasRemovablePrefix != true && it.m_HasRemovableSuffix != true ? "It holds no glyph or signet." : "";
        if (tab == SwlPadCraft.APART) return "Take the other item out first."; var g:Number = SwlPadCraft.kind(t); var r:Array = row(it.m_ACGItem.m_TemplateID0);
        if (r != undefined) return tab != SwlPadCraft.FUSE ? "Only for fusing." : offer(r[0], t) == "" ? "Of no use for what lies there now." : ""; if (k == 5) return tab == SwlPadCraft.FUSE ? "Does not seem to be for fusing." : "";
        if (tab == SwlPadCraft.UPGRADE) return k == g || (k == 3 && g < 3 && SwlPadCraft.hasGlyph(t)) || (k == 4 && g == 2 && SwlPadCraft.hasSignet(t)) ? "" : "It improves only a " + WORDS[k] + "."; if (k != g) return k == 3 ? (g < 3 ? "" : "A glyph goes into weapons and talismans.") : k == 4 ? (g == 2 ? "" : "A signet goes into talismans.") : "It takes another " + WORDS[g] + ".";
        if (it.m_Rarity != t.m_Rarity) return "Both must be of the same quality."; if (k < 3 && it.m_ItemTypeGUI != undefined && t.m_ItemTypeGUI != undefined && it.m_ItemTypeGUI != t.m_ItemTypeGUI) return "Both must be of the same type."; if (k > 2 && it.m_Name != t.m_Name) return "Both must have the same name."; return top(it) ? "" : "It must be at its highest level first.";
    }
    static function inSet(it:Object):Boolean { // part of a build the player saved in the game
        var G:Object = _global.com.GameInterface.GearManager; if (G.IsLoaded == undefined || !G.IsLoaded()) return false; var L:Array = G.GetBuildList();
        for (var i:Number = 0; i < L.length; i++) { var a:Array = G.GetBuild(L[i]).m_ItemArray; for (var j:Number = 0; j < a.length; j++) { var o:Object = a[j].m_InventoryItem; if (o != undefined && o.m_Name == it.m_Name && o.m_ACGItem.m_TemplateID0 == it.m_ACGItem.m_TemplateID0 && o.m_Rarity == it.m_Rarity) return true; } } return false;
    }
    static function rival(it:Object, t:Object):Number { // the pips to compare with, as in the game's ConfirmFusion: a glyph with the glyph in the item, signets not at all
        var k:Number = SwlPadCraft.kind(it); if (k > 3) return 99; if (k != 3) return t.m_Pips; if (t.m_HasRemovablePrefix) { var g:Object = make(t.m_ACGItem.m_TemplateID1); return g == undefined ? 0 : g.m_Pips; } return SwlPadCraft.kind(t) == 3 ? t.m_Pips : 99;
    }
    static function warnings(it:Object, t:Object, tab:Number, worn:Boolean, state:Number):Array { // before something is used up
        var a:Array = []; var k:Number = SwlPadCraft.kind(it); if (k < 5 && it.m_Rarity > _global.Enums.ItemPowerLevel.e_Enchanted) a.push("high quality"); if (k < 5 && (it.m_XP > 1 || it.m_Rank > 1)) a.push("upgraded before"); if (it.m_HasRemovablePrefix) a.push("has a glyph"); if (it.m_HasRemovableSuffix) a.push("has a signet"); if (worn) a.push("you were wearing it"); if (k < 5 && inSet(it)) a.push("in a saved set");
        if (tab == SwlPadCraft.UPGRADE && state < 0) a.push("wrong kind"); if (tab == SwlPadCraft.FUSE && it.m_Pips > rival(it, t)) a.push("better than the kept one"); return a;
    }
    static function snap(it:Object):Object { return {name:it.m_Name, rank:it.m_Rank, xp:it.m_XP, rarity:it.m_Rarity, glyph:it.m_GlyphRank, signet:it.m_SignetRank, pre:it.m_HasRemovablePrefix == true, suf:it.m_HasRemovableSuffix == true}; }
    static function outcome(d:Object, t:Object):String { // told from the item itself, once the server has changed it
        if (d.what == "glyph" || d.what == "signet") return "Done. The " + d.what + " is out."; var a:Array = [d.crit ? "Done, with a critical success!" : "Done."]; if (t.m_Rarity > d.was.rarity) a.push("It is now of a higher quality."); if (t.m_Rank > d.was.rank && t.m_Rarity == d.was.rarity) a.push("Level " + d.was.rank + " to " + t.m_Rank + "."); if (t.m_XP > d.was.xp) a.push("+" + SwlPadQuestData.number(t.m_XP - d.was.xp) + " XP."); if (t.m_GlyphRank > d.was.glyph) a.push("Glyph level " + t.m_GlyphRank + "."); if (t.m_SignetRank > d.was.signet) a.push("Signet level " + t.m_SignetRank + "."); return a.join("  ");
    }
    static function type(it:Object):String { var k:Number = SwlPadCraft.kind(it); var t:String = it.m_ItemTypeGUI == undefined ? undefined : _global.com.Utils.LDBFormat.LDBGetText("ItemTypeGUI", it.m_ItemTypeGUI); return t != undefined && t != "" && t != "undefined" ? t : !k ? "" : ["", "Weapon", "Talisman", "Glyph", "Signet", "Crafting material"][k]; }
    static function about(it:Object):String { // the line below a name
        var a:Array = []; var x = it; var k:Number = SwlPadCraft.kind(it); var t:String = type(it); if (t != "") a.push(t); if (k > 0 && k < 5) { var q:String = SwlPadShop.rarityName(x); if (q != "") a.push(q); if (it.m_Rank > 0) a.push("Level " + it.m_Rank + (top(it) ? ", the highest" : "")); }
        if (it.m_HasRemovablePrefix) a.push("with a glyph"); if (it.m_HasRemovableSuffix) a.push("with a signet"); if (it.m_StackSize > 1) a.push(it.m_StackSize + " in this stack"); return a.join(",  ");
    }

    // ---- the game's texts ----
    static function ldb(token, other:String):String { return SwlPadBuy.calm(SwlPadGear.ldb("Crafting", token, other)); }
    static function rule(token:Number):Array { // the lines of one of its rules, its bright green in ours. {s, dot: it had a bullet}
        var o:Array = []; if (!(token > 0)) return o; var s:String = _global.com.Utils.LDBFormat.LDBGetText("Crafting", token); if (s == undefined) return o; var a:Array = s.split("&nbsp;").join(" ").split("<font color='#00FF33'>").join("{#" + SwlPadArt.GOOD.toString(16) + "}").split("</font>").join("{#}").split("<br/>").join("<br>").split("<br>");
        for (var i:Number = 0; i < a.length; i++) { var t:String = SwlPadQuestData.plain(a[i]); while (t.charAt(0) == " ") t = t.substr(1); var d:Boolean = t.charCodeAt(0) == 8226; if (d) t = t.substr(1); while (t.charAt(0) == " ") t = t.substr(1); if (t != "" && t != "{#}") o.push({s:t, dot:d}); } return o;
    }

    // ---- the changes of the values ----
    // The game gives a line with a sign for every value that changes, such as "Weapon Power +14". What it was before stands in the item's own tooltip; found there under the same name, the two make "120 > 134". Whatever does not read like that is shown as the game wrote it.
    static function figure(s:String):Object { // {name, n, sign, unit, digits}, or undefined if there is not exactly one number in it
        s = SwlPadQuestData.plain(s).split("&nbsp;").join(" "); var i:Number = 0; var n:Number = s.length; while (i < n && !digit(s, i)) i++; if (i == n) return undefined; var e:Number = i; while (e < n && (digit(s, e) || ((s.charAt(e) == "." || s.charAt(e) == ",") && digit(s, e + 1)))) e++;
        for (var j:Number = e; j < n; j++) if (digit(s, j)) return undefined; var w:String = s.substring(i, e); var c:Array = w.split(","); for (var k:Number = 1; k < c.length; k++) if (c[k].substr(0, 3).length != 3 || (c[k].length > 3 && c[k].charAt(3) != ".")) return undefined; w = c.join(""); var v:Number = Number(w); if (isNaN(v)) return undefined; // "1.234" and "1,5" of other languages are not guessed at
        var sign:String = i > 0 ? s.charAt(i - 1) : ""; if (sign != "+" && sign != "-") sign = ""; var unit:String = s.charAt(e) == "%" ? "%" : s.substr(e, 2) == " %" ? " %" : ""; var dot:Number = w.indexOf("."); return {name:trim(s.substring(0, i) + " " + s.substr(e + unit.length)), n:sign == "-" ? -v : v, sign:sign, unit:unit, digits:dot < 0 ? 0 : w.length - dot - 1};
    }
    static function digit(s:String, i:Number):Boolean { var c:Number = s.charCodeAt(i); return c > 47 && c < 58; }
    static function trim(s:String):String { while (s.length && " :+-()\n".indexOf(s.charAt(0)) > -1) s = s.substr(1); while (s.length && " :+-()\n".indexOf(s.charAt(s.length - 1)) > -1) s = s.substr(0, s.length - 1); return s.split("  ").join(" "); }
    static function fixed(v:Number, d:Number):String { if (!d) return Math.abs(v) > 999 ? (v < 0 ? "-" : "") + SwlPadQuestData.number(Math.abs(v)) : String(Math.round(v)); var p:Number = Math.pow(10, d); var s:String = String(Math.round(v * p) / p); if (s.indexOf(".") < 0) s += "."; while (s.length - s.indexOf(".") - 1 < d) s += "0"; return s; }
    static function changes(inv:Object, t:Object, r:Object):Array { // [{name, was, now, up}] or {text}. It must never be asked without an item to compare with, that ends the client
        if (t == undefined || r == undefined || r.m_ACGItem == undefined) return []; var P:Object = _global.com.GameInterface.Tooltip.TooltipDataProvider; if (P.GetInventoryItemTooltipCompareACGItem == undefined) return []; var d:Object = P.GetInventoryItemTooltipCompareACGItem(inv.GetInventoryID(), 0, r.m_ACGItem);
        if (r.m_SignetRank != t.m_SignetRank && d.m_SuffixData.m_Descriptions[0] != undefined) return [{text:SwlPadQuestData.plain(d.m_SuffixData.m_Descriptions[0]).split("&nbsp;").join(" ")}]; var a:Array = d.m_CompareAttributes; if (!(a.length > 0)) return [];
        var w:Object = P.GetInventoryItemTooltip(inv.GetInventoryID(), 0); var old:Array = []; read(old, w.m_Attributes); read(old, w.m_PrefixData.m_Attributes); var out:Array = [];
        for (var i:Number = 0; i < a.length; i++) { if (a[i] == "<hr>") continue; var f:Object = figure(String(a[i])); var s:String = SwlPadQuestData.plain(String(a[i])).split("&nbsp;").join(" "); if (f == undefined || f.name == "" || f.sign == "") { if (trim(s) != "") out.push({text:s}); continue; } var was:Object = undefined; var same:Number = 0; for (var k:Number = 0; k < old.length; k++) if (old[k].name == f.name && old[k].unit == f.unit) { was = old[k]; same++; }
            var z:Number = Math.max(f.digits, was.digits > 0 ? was.digits : 0); out.push(same != 1 ? {name:f.name, now:(f.n < 0 ? "" : "+") + fixed(f.n, z) + f.unit, up:f.n >= 0} : {name:f.name, was:fixed(was.n, z) + f.unit, now:fixed(was.n + f.n, z) + f.unit, up:f.n >= 0}); } return out;
    }
    static function read(o:Array, a:Array):Void { for (var i:Number = 0; i < a.length; i++) { var f:Object = figure(a[i].m_Right == undefined ? "" : String(a[i].m_Right)); if (f == undefined) f = figure((a[i].m_Left == undefined ? "" : a[i].m_Left + " ") + (a[i].m_Right == undefined ? "" : a[i].m_Right)); else if (f.name == "" && a[i].m_Left != undefined) f.name = trim(SwlPadQuestData.plain(String(a[i].m_Left))); if (f != undefined && f.name != "") o.push(f); } }
}
