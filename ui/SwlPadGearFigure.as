// First page of the character screen, as the game lays it out: who you are, your main values, and what you wear in the places where you wear it. SwlPadGear decides, this draws.
// The shapes of the places, the hints for empty ones and the ground come from the game (addicons.py); without them simple ones are drawn.
import com.GameInterface.LoreBase;
import com.GameInterface.Game.Character;
import com.Utils.ID32;
class SwlPadGearFigure {
    static var LEFT:Number = 20; static var LW:Number = 262; static var RIGHT:Number = 298; static var RW:Number = 264; static var MID:Number = 430; static var LIGHT:Number = 0xDADDE2; static var DIM:Number = 0xA3A8B0;
    static var UPGRADE:Number = 10; static var LINKS:Number = 11; static var TITLE:Number = 15; // after the ten places come the other things that can be chosen
    static var CELLS:Array = [["Plain", -62, 543, 56, "W"], ["Plain", 62, 543, 56, "W"], ["Aegis2", 0, 331, 52, ""], ["Chakra7", 0, 190, 64, "7"], ["Chakra4", -78, 284, 52, "4"], ["Chakra5", 0, 262, 52, "5"], ["Chakra6", 78, 284, 52, "6"], ["Chakra1", -78, 363, 52, "1"], ["Chakra2", 0, 400, 52, "2"], ["Chakra3", 78, 363, 52, "3"]]; // same order as SwlPadGear.PLACES: shape, middle, size, hint
    static var NAMES:Array = ["Dressing room", "Mounts and pets", "Emotes", "Abilities"];
    static var NEXT:Array = [[10, 15, 14, 1], [10, 15, 0, 14], [5, 8, 7, 9], [15, 5, 4, 6], [3, 7, 11, 5], [3, 2, 4, 6], [3, 9, 5, 4], [4, 8, 11, 2], [2, 10, 7, 9], [6, 8, 2, 7], [8, 0, 11, 11], [15, 12, 10, 10], [11, 13, 10, 10], [12, 14, 1, 0], [13, 15, 1, 0], [0, 3, 11, 3]]; // up, down, left, right of each
    var mc:MovieClip; var gear:SwlPadGear; var values:MovieClip; var side:MovieClip; var head:TextField; var cells:Array; var links:Array; var rows:Array; var level:TextField; var who:TextField; var title:MovieClip; var badge:Object; var rank:Number; var had:Boolean;
    function SwlPadGearFigure(m:MovieClip, g:SwlPadGear) {
        mc = m; gear = g; cells = []; links = []; rows = []; var i:Number;
        ring(SwlPadArt.clip(mc, "ring"), 54, 82, 32); level = SwlPadArt.text(mc, "level", 24, 66, 60, 21, "center", true, 0xFFFFFF);
        who = SwlPadArt.text(mc, "who", 100, 50, 370, 18, "center", true, 0xFFFFFF); rule(mc, 130, 77, 310, true);
        title = button(mc, "title", 120, 84, 330, 25, ""); arrow(SwlPadArt.clip(title, "more"), 312, 12); badge = {mc:SwlPadArt.clip(mc, "badge"), path:"", icon:undefined, fit:false}; badge.art = SwlPadArt.clip(badge.mc, "art"); badge.mc._x = 482; badge.mc._y = 40;
        heading(mc, RIGHT, 122, 240, SwlPadGear.ldb("CharacterSkillsGUI", "EquipmentHeader", "Equipment"));
        var box:MovieClip = SwlPadArt.clip(mc, "ground"); frame(box, RIGHT, 146, RW, 284); if (SwlPadIcon.ok("Sheet_Ground")) { var c:MovieClip = box.attachMovie("Swl_Sheet_Ground", "g", 1); var b:Object = c.getBounds(box); c._xscale = (RW - 2) / (b.xMax - b.xMin) * 100; c._yscale = 100 * 424 / (b.yMax - b.yMin); c._x = RIGHT + 1 - b.xMin * c._xscale / 100; c._y = 148 - b.yMin * c._yscale / 100; c._alpha = 60; }
        heading(mc, RIGHT, 464, 240, SwlPadGear.ldb("CharacterSkillsGUI", "WeaponsHeader", "Weapons"));
        SwlPadArt.text(mc, "first", MID - 122, 487, 120, 13, "center", false, DIM).text = SwlPadGear.ldb("GenericGUI", "Primary", "Primary"); SwlPadArt.text(mc, "second", MID + 2, 487, 120, 13, "center", false, DIM).text = SwlPadGear.ldb("GenericGUI", "Secondary", "Secondary");
        for (i = 0; i < CELLS.length; i++) cells.push(cell(i)); links.push(button(mc, "upgrade", MID - 84, 434, 168, 26, "Upgrade"));
        values = SwlPadArt.clip(mc, "values"); heading(values, LEFT, 122, LW - 20, SwlPadGear.ldb("CharacterSkillsGUI", "StatsHeader", "Stats")); frame(SwlPadArt.clip(values, "box"), LEFT, 146, LW, 298);
        part("a", 151, SwlPadGear.ldb("CharacterSkillsGUI", "PrimaryHeader", "Main stats")); part("b", 298, SwlPadGear.ldb("CharacterSkillsGUI", "SecondaryHeader", "Supplemental stats"));
        for (i = 0; i < 10; i++) { var y:Number = i < 5 ? 176 + i * 23 : 323 + (i - 5) * 23; rows.push({name:SwlPadArt.text(values, "n" + i, LEFT + 10, y, 160, 14, "left", false, LIGHT), value:SwlPadArt.text(values, "v" + i, LEFT + 160, y, LW - 170, 14, "right", false, 0xFFFFFF)}); }
        for (i = 0; i < NAMES.length; i++) links.push(button(values, "link" + i, LEFT, 456 + i * 30, LW, 27, NAMES[i]));
        side = SwlPadArt.clip(mc, "side"); heading(side, LEFT, 122, LW - 20, ""); head = side.h0; frame(SwlPadArt.clip(side, "box"), LEFT, 146, LW, 427); side._visible = false;
    }
    // ---- the game's look: dark, thin light lines, headings on a ground that fades out ----
    static function fade(m:MovieClip, x:Number, y:Number, w:Number, h:Number, col:Number, a:Number, b:Number):Void { m.lineStyle(); m.beginGradientFill("linear", [col, col], [a, b], [0, 255], {matrixType:"box", x:x, y:y, w:w, h:h, r:0}); m.moveTo(x, y); m.lineTo(x + w, y); m.lineTo(x + w, y + h); m.lineTo(x, y + h); m.lineTo(x, y); m.endFill(); }
    static function rule(m:MovieClip, x:Number, y:Number, w:Number, both:Boolean):Void { m.beginGradientFill("linear", [0xFFFFFF, 0xFFFFFF, 0xFFFFFF], [both ? 0 : 60, 60, 0], [0, 128, 255], {matrixType:"box", x:x, y:y, w:w, h:1, r:0}); m.moveTo(x, y); m.lineTo(x + w, y); m.lineTo(x + w, y + 1); m.lineTo(x, y + 1); m.lineTo(x, y); m.endFill(); }
    static function heading(m:MovieClip, x:Number, y:Number, w:Number, s:String):Void { fade(m, x, y, w, 21, 0x8A8E96, 62, 0); SwlPadArt.text(m, "h" + (m.h0 == undefined ? 0 : 1), x + 8, y - 1, w - 8, 14, "left", true, 0xFFFFFF).text = s; }
    static function frame(m:MovieClip, x:Number, y:Number, w:Number, h:Number):Void { m.beginGradientFill("linear", [0x6E737C, 0x23262C, 0x0B0C0F], [38, 40, 25], [0, 110, 255], {matrixType:"box", x:x, y:y, w:w, h:h, r:Math.PI / 2}); SwlPadArt.path(m, x, y, w, h, 5); m.endFill(); SwlPadArt.ring(m, x, y, w, h, 5, 1, 0xC9CDD4, 38); }
    static function ring(m:MovieClip, x:Number, y:Number, r:Number):Void {
        if (SwlPadIcon.ok("Sheet_Level")) { SwlPadIcon.put(m, "g", "Sheet_Level", x - r, y - r, 2 * r); return; }
        disc(m, x, y, r, 0x15171B, 2, 0xE6E8EC); disc(m, x, y, r - 4, 0x3A3E45, 1, 0xC9CDD4); disc(m, x, y, r - 11, 0x15171B, 0, 0);
    }
    static function disc(m:MovieClip, x:Number, y:Number, r:Number, col:Number, t:Number, line:Number):Void { if (t) m.lineStyle(t, line, 90); else m.lineStyle(); m.beginFill(col, 100); m.moveTo(x + r, y); for (var i:Number = 1; i <= 48; i++) m.lineTo(x + r * Math.cos(i * Math.PI / 24), y + r * Math.sin(i * Math.PI / 24)); m.endFill(); m.lineStyle(); }
    static function arrow(m:MovieClip, x:Number, y:Number):Void { m.beginFill(0xFFFFFF, 90); m.moveTo(x - 5, y - 3); m.lineTo(x + 5, y - 3); m.lineTo(x, y + 4); m.lineTo(x - 5, y - 3); m.endFill(); }
    static function button(m:MovieClip, n:String, x:Number, y:Number, w:Number, h:Number, s:String):MovieClip {
        var b:MovieClip = SwlPadArt.clip(m, n); b._x = x; b._y = y; b.beginGradientFill("linear", [0x6A6F78, 0x2A2D33], [70, 75], [0, 255], {matrixType:"box", x:0, y:0, w:w, h:h, r:Math.PI / 2}); SwlPadArt.path(b, 0, 0, w, h, 4); b.endFill(); SwlPadArt.ring(b, 0, 0, w, h, 4, 1, 0xC9CDD4, 45);
        var hot:MovieClip = SwlPadArt.clip(b, "hot"); SwlPadArt.box(hot, 0, 0, w, h, 4, 0x2F6FC4, 100); SwlPadArt.ring(hot, -1, -1, w + 2, h + 2, 5, 2, 0xFFFFFF, 95); SwlPadArt.text(b, "t", 0, (h - 23) / 2 + .5, w, 14, "center", false, 0xFFFFFF).text = s; return b;
    }
    function part(n:String, y:Number, s:String):Void { SwlPadArt.text(values, n, LEFT + 10, y, LW - 20, 14, "left", true, 0xFFFFFF).text = s; rule(values, LEFT + 8, y + 23, LW - 16, false); }

    // ---- one place ----
    function cell(i:Number):Object { // drawn at the game's 40 by 40
        var C:Array = CELLS[i]; var m:MovieClip = SwlPadArt.clip(mc, "cell" + i); m._xscale = m._yscale = C[3] / 40 * 100; m._x = MID + C[1] - C[3] / 2; m._y = C[2] - C[3] / 2;
        var pick:MovieClip = SwlPadArt.clip(m, "pick"); SwlPadArt.box(pick, -4, -4, 48, 48, 5, 0x2F6FC4, 75); SwlPadArt.ring(pick, -4, -4, 48, 48, 5, 1.7, 0xFFFFFF, 100);
        var own:Boolean = SwlPadIcon.ok("ItemBackground_" + C[0]) && SwlPadIcon.ok("ItemStroke_" + C[0]); var g:MovieClip; var e:MovieClip; m.createEmptyMovieClip("black", m.getNextHighestDepth());
        if (own) { g = m.attachMovie("Swl_ItemBackground_" + C[0], "back", m.getNextHighestDepth()); }
        else { g = SwlPadArt.clip(m, "back"); SwlPadArt.box(SwlPadArt.clip(g, "background"), 0, 0, 40, 40, 5, 0xFFFFFF, 100); fade(SwlPadArt.clip(g, "highlight"), 2, 20, 36, 18, 0xFFFFFF, 80, 80); }
        var hint:MovieClip = SwlPadArt.clip(m, "hint"); if (C[4] != "" && SwlPadIcon.ok("Sheet_Hint" + C[4])) { SwlPadIcon.put(hint, "i", "Sheet_Hint" + C[4], 0, 7, 26); hint._x = 20 - hint._width / 2; paint(hint, 0xFFFFFF); } hint._alpha = 30;
        var art:MovieClip = SwlPadArt.clip(m, "art"); art._x = art._y = 2; art._xscale = art._yscale = 36 / SwlPadBar.SIZE * 100;
        if (own) e = m.attachMovie("Swl_ItemStroke_" + C[0], "edge", m.getNextHighestDepth()); else { e = SwlPadArt.clip(m, "edge"); SwlPadArt.ring(e, 0, 0, 40, 40, 5, 2, 0xFFFFFF, 100); }
        return {mc:m, pick:pick, back:g, edge:e, hint:hint, art:art, icon:undefined, path:"", look:undefined, pips:SwlPadArt.clip(m, "pips"), tag:SwlPadArt.clip(m, "tag"), warn:SwlPadArt.clip(m, "warn")};
    }
    static function paint(m:MovieClip, c:Number):Void { var k:Color = new Color(m); k.setRGB(c); }
    static function ground(it:Object):Object { var C:Object = _global.com.Utils.Colors; var c:Object = it == undefined || it.m_ColorLine == undefined ? undefined : C.GetColorlineColors(it.m_ColorLine); return c.background == undefined || c.highlight == undefined ? {background:0x000000, highlight:0x414141} : c; }
    static function pips(m:MovieClip, n:Number):Void { m.clear(); if (n > 5) n = 5; for (var i:Number = 0; i < n; i++) { var x:Number = 20 + (i - (n - 1) / 2) * 6.4; SwlPadArt.box(m, x - 2.9, 31.6, 5.8, 5.8, 2.9, 0x14100A, 90); SwlPadArt.box(m, x - 2.1, 32.4, 4.2, 4.2, 2.1, 0xF4E84C, 100); } }
    static function tag(m:MovieClip, n:Number, col:Number, k:Number):Void { // the level, in a small frame at the upper left; k keeps its size the same on large and small places
        if (m.t == undefined) SwlPadArt.text(m, "t", 0, .4, 26, 12.5, "center", true, 0xFFFFFF); m.clear(); m._xscale = m._yscale = k; m._x = m._y = -5; m.t.text = String(n); m.beginGradientFill("linear", [0x70747C, 0x24262B], [100, 100], [0, 255], {matrixType:"box", x:0, y:0, w:26, h:18, r:Math.PI / 2}); SwlPadArt.path(m, 0, 0, 26, 18, 3); m.endFill(); SwlPadArt.ring(m, 0, 0, 26, 18, 3, 1.5, col, 100);
    }
    static function warn(m:MovieClip, w:Number):Void { m.clear(); if (!w) return; SwlPadArt.box(m, 30, 22, 13, 13, 6.5, 0x0A0C10, 100); SwlPadArt.box(m, 31, 23, 11, 11, 5.5, w == 2 ? 0xE6402E : 0xF39A2C, 100); SwlPadArt.box(m, 35.6, 25, 1.8, 4.6, .4, 0xFFFFFF, 100); SwlPadArt.box(m, 35.6, 30.6, 1.8, 1.8, .4, 0xFFFFFF, 100); }
    function drawCell(i:Number):Void {
        var c:Object = cells[i]; var s:Object = gear.slots[i]; c.mc._visible = s != undefined; if (s == undefined) return; var it:Object = gear.worn(i); c.pick._visible = i == gear.sel; gear.host.setIcon(c, it == undefined ? "" : SwlPadBar.path(it.m_Icon));
        var w:Number = it == undefined ? 0 : SwlPadGear.wear(it); var g:Object = ground(it); var col:Number = it == undefined ? 0x7E838C : SwlPadGear.colour(it); var n:Number = it == undefined ? 0 : SwlPadGear.num(it.m_Pips); var r:Number = it == undefined ? 0 : SwlPadGear.num(it.m_Rank); var look:String = [it == undefined, w, g.background, g.highlight, col, n, r].join("/"); if (look == c.look) return; c.look = look;
        paint(c.back.background, g.background); paint(c.back.highlight, g.highlight); paint(c.edge, col); c.hint._visible = it == undefined; pips(c.pips, n); warn(c.warn, w); c.tag._visible = r > 1; if (r > 1) tag(c.tag, r, col, 4000 / CELLS[i][3] * 1.12); // like the game: level 1 is not worth saying
    }

    // ---- who you are ----
    static function kids(id:Number):Array { var a:Array = LoreBase.GetTagChildrenIdArray(id, 0); return a == undefined ? [] : a; }
    static function leaves(id:Number, mine:Boolean, out:Array, deep:Number):Array { var a:Array = kids(id); if (!a.length) out.push(id); else if (deep < 8) for (var i:Number = 0; i < a.length; i++) if (!mine || LoreBase.HasPlayerFaction(a[i])) leaves(a[i], mine, out, deep + 1); return out; }
    static function all(mine:Boolean):Array { var L:Object = LoreBase; var E:Object = _global.Enums.LoreNodeType; if (E.e_HeaderTitle == undefined) return []; var r:Number = L.GetHeaderNodeId(E.e_HeaderTitle); return !(r > 0) ? [] : leaves(r, mine, [], 0); }
    static function current():Number { var c:Object = Character.GetClientCharacter(); var t:Number = c.GetStat(_global.Enums.Stat.e_SelectedTag); return t > 0 ? t : 0; }
    static function titles():Array { // those you have, "no title" first
        var E:Object = _global.Enums.LoreNodeType; var a:Array = all(false); var out:Array = []; for (var i:Number = 0; i < a.length; i++) { var y:Number = LoreBase.GetTagType(a[i]); if (!LoreBase.IsLocked(a[i]) && (y == E.e_Title || y == E.e_FactionTitle)) out.push({id:a[i], name:LoreBase.GetTagName(a[i])}); }
        out.sort(function(p:Object, q:Object):Number { return p.name < q.name ? -1 : p.name > q.name ? 1 : p.id - q.id; }); out.unshift({id:0, name:SwlPadGear.ldb("MiscGUI", "NullTitle", "No title")}); return out;
    }
    static function rankNow():Number { // the highest rank in your faction that you have, found the way the game's sheet does; 0 if there is none
        var E:Object = _global.Enums.LoreNodeType; var a:Array = all(true); var r:Number = 0; for (var i:Number = 0; i < a.length; i++) { if (LoreBase.GetTagType(a[i]) != E.e_FactionTitle) continue; if (!LoreBase.IsLocked(a[i])) r = a[i]; else if (r) break; } return r;
    }
    function enter():Void { rank = rankNow(); if (!had) { had = true; SwlPadBar.say("gear: rank " + rank + ", title " + current()); } }
    function drawHead():Void {
        var c:Object = Character.GetClientCharacter(); var S:Object = _global.Enums.Stat; level.text = String(SwlPadGear.num(c.GetStat(S.e_Level, 2))); var nick:String = c.GetName(); var a:String = c.GetFirstName(); var b:String = c.GetLastName();
        who.text = nick == undefined ? "" : gear.short(a == undefined || b == undefined ? nick : a + " \"" + nick + "\" " + b, 245); var t:Number = current(); title.t.text = t ? LoreBase.GetTagName(t) : SwlPadGear.ldb("MiscGUI", "NullTitle", "No title"); title.hot._visible = gear.sel == TITLE;
        var id:Number = rank ? LoreBase.GetIcon(rank) : 0; if (rank && !(id > 0)) id = LoreBase.GetIcon(LoreBase.GetTagParent(rank)); var p:String = id > 0 ? SwlPadBar.path(new ID32(_global.Enums.RDBID.e_RDB_FlashFile, id)) : "";
        if (p != badge.path) { gear.host.setIcon(badge, p); badge.fit = false; badge.mc._visible = false; }
        if (p != "" && !badge.fit) { badge.icon._xscale = badge.icon._yscale = 100; badge.icon._x = badge.icon._y = 0; var o:Object = badge.icon.getBounds(badge.art); var w:Number = o.xMax - o.xMin; var h:Number = o.yMax - o.yMin; if (w > 1 && h > 1 && w < 5000) { var k:Number = Math.min(80 / w, 76 / h); badge.icon._xscale = badge.icon._yscale = k * 100; badge.icon._x = 40 - (o.xMin + w / 2) * k; badge.icon._y = 40 - (o.yMin + h / 2) * k; badge.fit = badge.mc._visible = true; } } // its size is only known once it has loaded
    }
    static function numbers():Array {
        var a:Array = [SwlPadGearStats.stat("e_ZebraFactor", "CharacterSkillsGUI", "GearScoreLabel", "Item power", ""), SwlPadGearStats.stat("e_Life", "CharacterSkillsGUI", "HitPoints", "Hit points", "")]; for (var i:Number = 0; i < SwlPadGearStats.MAIN.length; i++) a.push(SwlPadGearStats.skill(SwlPadGearStats.MAIN[i], "m")); return a;
    }
    function draw():Void {
        var i:Number; drawHead(); for (i = 0; i < cells.length; i++) drawCell(i); for (i = 0; i < links.length; i++) links[i].hot._visible = gear.sel == UPGRADE + i; var plain:Boolean = gear.mode == 0; values._visible = plain; side._visible = !plain; if (!plain) return;
        var a:Array = numbers(); for (i = 0; i < rows.length; i++) { rows[i].name.text = a[i] == undefined ? "" : gear.short(a[i].name, 142); rows[i].value.text = a[i] == undefined ? "" : a[i].value; }
    }
}
