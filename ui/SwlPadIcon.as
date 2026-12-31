// The game's own currency and mission pictures. addicons.py puts them in our SWF when it is built; where one is missing, put() returns 0 and texts show word() instead.
// In any SwlPadHint text "{T10}" is the picture of currency 10, "{Icon_XP}" another one, "{#FF7A70}" changes the colour from there on and "{#}" ends that.
class SwlPadIcon {
    static var probe:MovieClip; static var known:Object; // where to try pictures out, and which ones are there
    static function put(p:MovieClip, n:String, what:String, x:Number, y:Number, h:Number):Number { // as high as h, or a little less for wide ones; replaces the picture of that name; returns the width
        if (p[n] != undefined) p[n].removeMovieClip(); if (what == undefined || what == "") return 0;
        var c:MovieClip = SwlPadArt.clip(p, n); var m:MovieClip = c.attachMovie("Swl_" + what, "i", 1); var b:Object = m.getBounds(c); var w:Number = b.xMax - b.xMin; var t:Number = b.yMax - b.yMin; if (m == undefined || !(w > 0 && t > 0 && w < 9999)) { c.removeMovieClip(); return 0; }
        if (what.substr(0, 10) == "Icon_Role_" && Math.abs(w - 100) < 2 && Math.abs(t - 100) < 2) { b = {xMin:b.xMin + 15, yMin:b.yMin + 15}; w = t = 70; } // those have an empty edge
        var k:Number = Math.min(h / t, h * 1.25 / w); m._xscale = m._yscale = k * 100; m._x = -b.xMin * k; m._y = -b.yMin * k + (h - t * k) / 2; c._x = x; c._y = y; return w * k;
    }
    static function has(p:MovieClip, what:String):Boolean { var w:Number = put(p, "hasicon", what, 0, 0, 10); p["hasicon"].removeMovieClip(); return w > 0; }
    static function ok(what:String):Boolean { if (probe == undefined) return false; if (known == undefined) known = {}; if (known[what] == undefined) known[what] = has(probe, what); return known[what]; }
    static function named(t:Number, name:String):String { return (ok("T" + t) ? coin(t) + " " : "") + (name == undefined ? coinName(t) : name); } // picture and name, or only the name
    static function coin(t:Number):String { return "{T" + t + "}"; }
    static function coinName(t:Number):String { var s:String = com.Utils.LDBFormat.LDBGetText("Tokens", "Token" + t); return s == undefined || s == "" ? (t == 1 ? "AP" : t == 2 ? "SP" : "tokens") : s; }
    static function word(what:String):String { if (what.substr(0, 10) == "Icon_Role_") return what.substr(10); return what == "Icon_XP" ? "XP" : what == "Icon_Cash" ? "money" : what.charAt(0) == "T" ? coinName(Number(what.substr(1))) : ""; }
    static function starts(s:String, at:Number):Array { // the piece of a text that begins here, as SwlPadHint wants it: name, kind, what
        if (s.charAt(at) != "{") return undefined; var e:Number = s.indexOf("}", at); if (e < 0 || e - at > 40) return undefined; var w:String = s.substring(at + 1, e); var all:String = "{" + w + "}";
        if (w.charAt(0) == "#") return [all, "c", w.length > 1 ? parseInt(w.substr(1), 16) : undefined]; return (w.charAt(0) == "T" && !isNaN(Number(w.substr(1)))) || w.substr(0, 5) == "Icon_" ? [all, "i", w] : undefined;
    }
    static function mission(type:Number):String { // quest type to picture; "" for types the game has none for
        var t:Object = _global.Enums.MainQuestType; if (type == undefined) return ""; if (type == t.e_Lair) return "Icon_Mission_Dungeon"; if (type == t.e_AreaMission) return "Icon_Mission_Item";
        var a:Array = ["Action", "Sabotage", "Story", "StoryRepeat", "Investigation", "InvestigationSide", "Group", "Raid", "Scenario", "PvP", "Massacre", "Item", "DailyMission", "DailyDungeon", "DailyRandomDungeon", "DailyPvP", "DailyMassivePvP", "DailyScenario", "WeeklyMission", "WeeklyDungeon", "WeeklyRaid", "WeeklyPvP", "WeeklyScenario", "MetaChallenge", "EventMetaChallenge"];
        for (var i:Number = 0; i < a.length; i++) if (t["e_" + a[i]] == type) return "Icon_Mission_" + a[i]; return "";
    }
    static function quest(p:MovieClip, n:String, what:String, badge:String, x:Number, y:Number, h:Number):Number { // a mission picture with a small mark in its corner, as the game does it
        var w:Number = put(p, n, what, x, y, h); if (w && badge != undefined && badge != "") put(p[n], "mark", "Icon_Modifier_" + badge, w - h * .42, h * .6, h * .5); return w;
    }
}
