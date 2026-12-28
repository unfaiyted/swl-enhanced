// First page of the character screen, as the game lays it out: who you are, your main values, and what you wear in the places where you wear it. SwlPadGear decides, this draws.
// The shapes of the places, the hints for empty ones and the ground come from the game (addicons.py); without them simple ones are drawn.
import com.GameInterface.LoreBase;
import com.GameInterface.Game.Character;
import com.Utils.ID32;
class SwlPadGearFigure {
    static var LEFT:Number = 20; static var LW:Number = 262; static var RIGHT:Number = 298; static var RW:Number = 264; static var MID:Number = 430; static var PIP:Number = 0xF4E84C; static var WORN:Number = 0xF39A2C; static var BROKEN:Number = 0xE6402E; // the game's own yellow dots and its marks for damage
    static var UPGRADE:Number = 10; static var LINKS:Number = 11; static var TITLE:Number = 15; // after the ten places come the other things that can be chosen
    static var CELLS:Array = [["Plain", -62, 543, 56, "W"], ["Plain", 62, 543, 56, "W"], ["Aegis2", 0, 331, 52, ""], ["Chakra7", 0, 190, 64, "7"], ["Chakra4", -78, 284, 52, "4"], ["Chakra5", 0, 262, 52, "5"], ["Chakra6", 78, 284, 52, "6"], ["Chakra1", -78, 363, 52, "1"], ["Chakra2", 0, 400, 52, "2"], ["Chakra3", 78, 363, 52, "3"]]; // same order as SwlPadGear.PLACES: shape, middle, size, hint
    static var NAMES:Array = ["Dressing room", "Mounts and pets", "Emotes", "Abilities"];
    static var NEXT:Array = [[10, 15, 14, 1], [10, 15, 0, 14], [5, 8, 7, 9], [15, 5, 4, 6], [3, 7, 11, 5], [3, 2, 4, 6], [3, 9, 5, 4], [4, 8, 11, 2], [2, 10, 7, 9], [6, 8, 2, 7], [8, 0, 11, 11], [15, 12, 10, 10], [11, 13, 10, 10], [12, 14, 1, 0], [13, 15, 1, 0], [0, 3, 11, 3]]; // up, down, left, right of each
    var mc:MovieClip; var gear:SwlPadGear; var values:MovieClip; var side:MovieClip; var head:TextField; var cells:Array; var links:Array; var rows:Array; var level:TextField; var who:TextField; var title:MovieClip; var badge:Object; var rank:Number; var had:Boolean;
    function SwlPadGearFigure(m:MovieClip, g:SwlPadGear) {
        mc = m; gear = g; cells = []; links = []; rows = []; var i:Number;
        ring(SwlPadArt.clip(mc, "ring"), 54, 82, 32); level = SwlPadArt.text(mc, "level", 24, 66, 60, 21, "center", true, SwlPadArt.TEXT);
        who = SwlPadArt.text(mc, "who", 100, 47, 370, 18, "center", true, SwlPadArt.TEXT); SwlPadArt.rule(mc, 130, 76, 310, 1, 55);
        title = SwlPadArt.button(mc, "title", 120, 84, 330, 25, ""); arrow(SwlPadArt.clip(title, "more"), 312, 12); badge = {mc:SwlPadArt.clip(mc, "badge"), path:"", icon:undefined, fit:false}; badge.art = SwlPadArt.clip(badge.mc, "art"); badge.mc._x = 482; badge.mc._y = 42;
        SwlPadArt.heading(mc, "h0", RIGHT, 121, RW, SwlPadGear.ldb("CharacterSkillsGUI", "EquipmentHeader", "Equipment"));
        back(mc, RIGHT, RW);
        SwlPadArt.heading(mc, "h1", RIGHT, 463, RW, SwlPadGear.ldb("CharacterSkillsGUI", "WeaponsHeader", "Weapons"));
        SwlPadArt.text(mc, "first", MID - 122, 487, 120, 13, "center", false, SwlPadArt.FAINT).text = SwlPadGear.ldb("GenericGUI", "Primary", "Primary"); SwlPadArt.text(mc, "second", MID + 2, 487, 120, 13, "center", false, SwlPadArt.FAINT).text = SwlPadGear.ldb("GenericGUI", "Secondary", "Secondary");
        for (i = 0; i < CELLS.length; i++) cells.push(cell(i)); links.push(SwlPadArt.button(mc, "upgrade", MID - 84, 434, 168, 26, "Upgrade"));
        values = SwlPadArt.clip(mc, "values"); SwlPadArt.heading(values, "h0", LEFT, 121, LW, SwlPadGear.ldb("CharacterSkillsGUI", "StatsHeader", "Stats")); SwlPadArt.group(SwlPadArt.clip(values, "box"), LEFT, 146, LW, 298);
        part("a", 151, SwlPadGear.ldb("CharacterSkillsGUI", "PrimaryHeader", "Main stats")); part("b", 298, SwlPadGear.ldb("CharacterSkillsGUI", "SecondaryHeader", "Supplemental stats"));
        for (i = 0; i < 10; i++) { var y:Number = i < 5 ? 176 + i * 23 : 323 + (i - 5) * 23; rows.push({name:SwlPadArt.text(values, "n" + i, LEFT + 10, y, 160, 14, "left", false, SwlPadArt.SOFT), value:SwlPadArt.text(values, "v" + i, LEFT + 160, y, LW - 170, 14, "right", false, SwlPadArt.TEXT)}); }
        for (i = 0; i < NAMES.length; i++) links.push(SwlPadArt.button(values, "link" + i, LEFT, 456 + i * 30, LW, 27, NAMES[i]));
        side = SwlPadArt.clip(mc, "side"); head = SwlPadArt.heading(side, "h0", LEFT, 121, LW, ""); SwlPadArt.group(SwlPadArt.clip(side, "box"), LEFT, 146, LW, 427); side._visible = false;
    }
    // ---- the game's look: dark, thin light lines, headings on a ground that fades out ----
    static function fade(m:MovieClip, x:Number, y:Number, w:Number, h:Number, col:Number, a:Number, b:Number):Void { m.lineStyle(); m.beginGradientFill("linear", [col, col], [a, b], [0, 255], {matrixType:"box", x:x, y:y, w:w, h:h, r:0}); m.moveTo(x, y); m.lineTo(x + w, y); m.lineTo(x + w, y + h); m.lineTo(x, y + h); m.lineTo(x, y); m.endFill(); }
    static function back(p:MovieClip, x:Number, w:Number):Void { // the box behind the talismans, with the game's lines of a body in it
        var box:MovieClip = SwlPadArt.clip(p, "ground"); SwlPadArt.group(box, x, 146, w, 284); if (!SwlPadIcon.ok("Sheet_Ground")) return; var c:MovieClip = box.attachMovie("Swl_Sheet_Ground", "g", 1); var b:Object = c.getBounds(box); c._xscale = (w - 2) / (b.xMax - b.xMin) * 100; c._yscale = 100 * 424 / (b.yMax - b.yMin); c._x = x + 1 - b.xMin * c._xscale / 100; c._y = 148 - b.yMin * c._yscale / 100; c._alpha = 60;
    }
    static function ring(m:MovieClip, x:Number, y:Number, r:Number):Void {
        if (SwlPadIcon.ok("Sheet_Level")) { SwlPadIcon.put(m, "g", "Sheet_Level", x - r, y - r, 2 * r); return; }
        disc(m, x, y, r, SwlPadArt.CELL, 2, SwlPadArt.LINE); disc(m, x, y, r - 4, SwlPadArt.KEY, 1, SwlPadArt.SOFT); disc(m, x, y, r - 11, SwlPadArt.CELL, 0, 0);
    }
    static function disc(m:MovieClip, x:Number, y:Number, r:Number, col:Number, t:Number, line:Number):Void { if (t) m.lineStyle(t, line, 90); else m.lineStyle(); m.beginFill(col, 100); m.moveTo(x + r, y); for (var i:Number = 1; i <= 48; i++) m.lineTo(x + r * Math.cos(i * Math.PI / 24), y + r * Math.sin(i * Math.PI / 24)); m.endFill(); m.lineStyle(); }
    static function arrow(m:MovieClip, x:Number, y:Number):Void { m.beginFill(SwlPadArt.TEXT, 90); m.moveTo(x - 5, y - 3); m.lineTo(x + 5, y - 3); m.lineTo(x, y + 4); m.lineTo(x - 5, y - 3); m.endFill(); }
    function part(n:String, y:Number, s:String):Void { SwlPadArt.text(values, n, LEFT + 10, y, LW - 20, 14, "left", false, SwlPadArt.TEXT).text = s; SwlPadArt.wash(values, LEFT + 8, y + 22, LW - 16, 1, 55, 0); }

    // ---- one place ----
    function cell(i:Number):Object { return make(mc, i, MID, CELLS[i][2]); }
    static function make(p:MovieClip, i:Number, mid:Number, y:Number):Object { // drawn at the game's 40 by 40. mid: the middle of the figure, y: of this place; SwlPadInspectView has the same figure
        var C:Array = CELLS[i]; var m:MovieClip = SwlPadArt.clip(p, "cell" + i); m._xscale = m._yscale = C[3] / 40 * 100; m._x = mid + C[1] - C[3] / 2; m._y = y - C[3] / 2;
        var pick:MovieClip = SwlPadArt.clip(m, "pick"); SwlPadArt.ring(pick, -3, -3, 46, 46, 7, 3, SwlPadArt.GOLD, 100); // the same cursor as in the bags
        var own:Boolean = SwlPadIcon.ok("ItemBackground_" + C[0]) && SwlPadIcon.ok("ItemStroke_" + C[0]); var g:MovieClip; var e:MovieClip; m.createEmptyMovieClip("black", m.getNextHighestDepth());
        if (own) { g = m.attachMovie("Swl_ItemBackground_" + C[0], "back", m.getNextHighestDepth()); }
        else { g = SwlPadArt.clip(m, "back"); SwlPadArt.box(SwlPadArt.clip(g, "background"), 0, 0, 40, 40, 5, SwlPadArt.LINE, 100); fade(SwlPadArt.clip(g, "highlight"), 2, 20, 36, 18, SwlPadArt.LINE, 80, 80); }
        var hint:MovieClip = SwlPadArt.clip(m, "hint"); if (C[4] != "" && SwlPadIcon.ok("Sheet_Hint" + C[4])) { SwlPadIcon.put(hint, "i", "Sheet_Hint" + C[4], 0, 7, 26); hint._x = 20 - hint._width / 2; paint(hint, SwlPadArt.LINE); } hint._alpha = 30;
        var art:MovieClip = SwlPadArt.clip(m, "art"); art._x = art._y = 2; art._xscale = art._yscale = 36 / SwlPadBar.SIZE * 100;
        if (own) e = m.attachMovie("Swl_ItemStroke_" + C[0], "edge", m.getNextHighestDepth()); else { e = SwlPadArt.clip(m, "edge"); SwlPadArt.ring(e, 0, 0, 40, 40, 5, 2, SwlPadArt.LINE, 100); }
        return {mc:m, pick:pick, back:g, edge:e, hint:hint, art:art, icon:undefined, path:"", look:undefined, pips:SwlPadArt.clip(m, "pips"), tag:SwlPadArt.clip(m, "tag"), warn:SwlPadArt.clip(m, "warn")};
    }
    static function paint(m:MovieClip, c:Number):Void { var k:Color = new Color(m); k.setRGB(c); }
    static function ground(it:Object):Object { var C:Object = _global.com.Utils.Colors; var c:Object = it == undefined || it.m_ColorLine == undefined ? undefined : C.GetColorlineColors(it.m_ColorLine); return c.background == undefined || c.highlight == undefined ? {background:0x000000, highlight:0x414141} : c; }
    static function pips(m:MovieClip, n:Number):Void { SwlPadArt.wipe(m); if (n > 5) n = 5; for (var i:Number = 0; i < n; i++) { var x:Number = 20 + (i - (n - 1) / 2) * 6.4; SwlPadArt.box(m, x - 2.9, 31.6, 5.8, 5.8, 2.9, SwlPadArt.GROUND, 90); SwlPadArt.box(m, x - 2.1, 32.4, 4.2, 4.2, 2.1, PIP, 100); } }
    static function tag(m:MovieClip, n:Number, col:Number, k:Number):Void { // the level, in a small frame at the upper left; k keeps its size the same on large and small places
        if (m.t == undefined) SwlPadArt.text(m, "t", 0, .4, 26, 12.5, "center", true, SwlPadArt.TEXT); SwlPadArt.wipe(m); m._xscale = m._yscale = k; m._x = m._y = -5; m.t.text = String(n); m.beginGradientFill("linear", SwlPadArt.TAB, [100, 100], [0, 255], {matrixType:"box", x:0, y:0, w:26, h:18, r:Math.PI / 2}); SwlPadArt.path(m, 0, 0, 26, 18, 3); m.endFill(); SwlPadArt.ring(m, 0, 0, 26, 18, 3, 1.5, col, 100);
    }
    static function warn(m:MovieClip, w:Number):Void { SwlPadArt.wipe(m); if (!w) return; SwlPadArt.box(m, 30, 22, 13, 13, 6.5, SwlPadArt.GROUND, 100); SwlPadArt.box(m, 31, 23, 11, 11, 5.5, w == 2 ? BROKEN : WORN, 100); SwlPadArt.box(m, 35.6, 25, 1.8, 4.6, .4, SwlPadArt.TEXT, 100); SwlPadArt.box(m, 35.6, 30.6, 1.8, 1.8, .4, SwlPadArt.TEXT, 100); }
    function drawCell(i:Number):Void {
        var c:Object = cells[i]; var s:Object = gear.slots[i]; c.mc._visible = s != undefined; if (s != undefined) fill(gear.host, c, i, gear.worn(i), i == gear.sel);
    }
    static function fill(host:SwlPadBar, c:Object, i:Number, it:Object, on_:Boolean):Void { // puts an item, or nothing, into a place
        c.pick._visible = on_; host.setIcon(c, it == undefined ? "" : SwlPadBar.path(it.m_Icon));
        var w:Number = it == undefined ? 0 : SwlPadGear.wear(it); var g:Object = ground(it); var col:Number = it == undefined ? SwlPadArt.OFF : SwlPadGear.colour(it); var n:Number = it == undefined ? 0 : SwlPadGear.num(it.m_Pips); var r:Number = it == undefined ? 0 : SwlPadGear.num(it.m_Rank); var look:String = [it == undefined, w, g.background, g.highlight, col, n, r].join("/"); if (look == c.look) return; c.look = look;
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
        var c:Object = Character.GetClientCharacter(); var S:Object = _global.Enums.Stat; SwlPadArt.label(level, String(SwlPadGear.num(c.GetStat(S.e_Level, 2)))); var nick:String = c.GetName(); var a:String = c.GetFirstName(); var b:String = c.GetLastName();
        SwlPadArt.short(who, nick == undefined ? "" : a == undefined || b == undefined ? nick : a + " \"" + nick + "\" " + b); var t:Number = current(); SwlPadArt.short(title.t, t ? LoreBase.GetTagName(t) : SwlPadGear.ldb("MiscGUI", "NullTitle", "No title"), 270); title.hot._visible = gear.sel == TITLE;
        var id:Number = rank ? LoreBase.GetIcon(rank) : 0; if (rank && !(id > 0)) id = LoreBase.GetIcon(LoreBase.GetTagParent(rank)); var p:String = id > 0 ? SwlPadBar.path(new ID32(_global.Enums.RDBID.e_RDB_FlashFile, id)) : "";
        if (p != badge.path) { gear.host.setIcon(badge, p); badge.fit = false; badge.mc._visible = false; }
        if (p != "" && !badge.fit) { badge.icon._xscale = badge.icon._yscale = 100; badge.icon._x = badge.icon._y = 0; var o:Object = badge.icon.getBounds(badge.art); var w:Number = o.xMax - o.xMin; var h:Number = o.yMax - o.yMin; if (w > 1 && h > 1 && w < 5000) { var k:Number = Math.min(80 / w, 76 / h); badge.icon._xscale = badge.icon._yscale = k * 100; badge.icon._x = 40 - (o.xMin + w / 2) * k; badge.icon._y = 40 - (o.yMin + h / 2) * k; badge.fit = badge.mc._visible = true; } } // its size is only known once it has loaded
    }
    static function numbers():Array {
        var a:Array = [SwlPadGearStats.stat("e_ZebraFactor", "CharacterSkillsGUI", "GearScoreLabel", "Item power", ""), SwlPadGearStats.stat("e_Life", "CharacterSkillsGUI", "HitPoints", "Hit points", "")]; for (var i:Number = 0; i < SwlPadGearStats.MAIN.length; i++) a.push(SwlPadGearStats.skill(SwlPadGearStats.MAIN[i], "m")); return a;
    }
    function draw():Void {
        var i:Number; drawHead(); for (i = 0; i < cells.length; i++) drawCell(i); for (i = 0; i < links.length; i++) links[i].hot._visible = gear.sel == UPGRADE + i; var plain:Boolean = gear.mode == 0; values._visible = plain; side._visible = !plain; if (!plain) return;
        var a:Array = numbers(); for (i = 0; i < rows.length; i++) { SwlPadArt.short(rows[i].name, a[i] == undefined ? "" : a[i].name); rows[i].value.text = a[i] == undefined ? "" : a[i].value; }
    }
}
