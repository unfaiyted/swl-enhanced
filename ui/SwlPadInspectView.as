// What another player wears, drawn like our character window: clothes at the left, talismans and weapons as they sit on the body, details at the right. SwlPadInspect decides, this draws.
class SwlPadInspectView {
    static var W:Number = 880; static var H:Number = 668; static var L:Number = 16; static var LW:Number = 292; static var M:Number = 320; static var MW:Number = 256; static var R:Number = 588; static var RW:Number = 276; static var TOP:Number = 146; static var END:Number = 616; static var RH:Number = 46; // three columns, and the rows of the clothes
    static var ROW:Number = 10; static var PIC:Number = 34; // the clothes come after the ten places of SwlPadGear
    static var CLOTHES:Array = [["e_Wear_Face", "Face", "Headgear1"], ["e_HeadAccessory", "Headgear", "Headgear2"], ["e_Wear_Hat", "Hat", "Hats"], ["e_Wear_Neck", "Neck", "Neck"], ["e_Wear_Chest", "Chest", "Chest"], ["e_Wear_Back", "Coat or back", "Back"], ["e_Wear_Legs", "Legs", "Leg"], ["e_Wear_Hands", "Hands", "Hands"], ["e_Wear_Feet", "Feet", "Feet"], ["e_Wear_FullOutfit", "Whole outfit", "Multislot"]]; // place, our word, the game's picture; in the game's order
    static var NEXT:Array = [[8, 3, -1, 1], [8, 3, 0, -1], [5, 8, 7, 9], [0, 5, 4, 6], [3, 7, -1, 5], [3, 2, 4, 6], [3, 9, 5, -1], [4, 8, -1, 2], [2, 0, 7, 9], [6, 8, 2, -1]]; // up, down, left, right of each place on the body; -1: over to the clothes
    static var NEAR:Array = [3, 1, 2, 0, 3, 3, 3, 5, 7, 5]; // the row of the clothes beside each place
    static var LEFTS:Array = [3, 3, 4, 4, 7, 7, 7, 0, 0, 0]; static var RIGHTS:Array = [3, 3, 6, 6, 9, 9, 9, 1, 1, 1]; // the place beside each row, going right and going left
    var mc:MovieClip; var own:SwlPadInspect; var cells:Array; var rows:Array; var level:TextField; var who:TextField; var under:TextField; var badge:MovieClip; var flag:String; var ways:Array; var head:TextField; var name:TextField; var kind:TextField; var power:SwlPadHint; var body:TextField; var bar:MovieClip; var rule:MovieClip; var info:SwlPadHint; var help:SwlPadHint; var drawn:String;
    function SwlPadInspectView(m:MovieClip, o:SwlPadInspect) {
        mc = m; own = o; cells = []; rows = []; ways = []; flag = drawn = ""; var i:Number; var ldb:Function = SwlPadGear.ldb;
        SwlPadArt.panel(mc, W, H, ldb("GenericGUI", "InspectionWindow_Title", "Inspection")); SwlPadGearFigure.ring(SwlPadArt.clip(mc, "ring"), 62, 82, 32); level = SwlPadArt.text(mc, "level", 32, 66, 60, 21, "center", true, SwlPadArt.TEXT);
        who = SwlPadArt.text(mc, "who", 110, 52, W - 220, 21, "center", true, SwlPadArt.TEXT); SwlPadArt.rule(mc, 200, 86, W - 400, 1, 55); under = SwlPadArt.text(mc, "under", 110, 90, W - 220, 14, "center", false, SwlPadArt.SOFT); badge = SwlPadArt.clip(mc, "badge");
        SwlPadArt.heading(mc, "h0", L, 121, LW, ldb("GenericGUI", "InspectionWindow_Clothes", "Clothes")); SwlPadArt.group(SwlPadArt.clip(mc, "wear"), L, TOP, LW, END - TOP); for (i = 0; i < CLOTHES.length; i++) rows.push(row(i));
        SwlPadArt.heading(mc, "h1", M, 121, MW, ldb("GenericGUI", "InspectionWindow_Talismans", "Talismans")); SwlPadGearFigure.back(mc, M, MW); SwlPadArt.heading(mc, "h2", M, 436, MW, ldb("GenericGUI", "InspectionWindow_Weapons", "Weapons")); for (i = 0; i < ROW; i++) cells.push(SwlPadGearFigure.make(mc, i, M + MW / 2, i < 2 ? 492 : SwlPadGearFigure.CELLS[i][2]));
        SwlPadArt.heading(mc, "h3", M, 524, MW, ldb("SkillhiveGUI", "CombatTriangle", "Anima allocation")); SwlPadArt.group(SwlPadArt.clip(mc, "split"), M, 549, MW, END - 549); var N:Array = [ldb("SkillhiveGUI", "Damage", "Damage"), ldb("SkillhiveGUI", "Survivability", "Survivability"), ldb("SkillhiveGUI", "Healing", "Healing")];
        for (i = 0; i < 3; i++) { SwlPadArt.label(SwlPadArt.text(mc, "way" + i, M + 12, 550 + i * 21, 170, 14, "left", false, SwlPadArt.SOFT), N[i]); ways.push(SwlPadArt.text(mc, "part" + i, M + 186, 550 + i * 21, MW - 200, 14, "right", false, SwlPadArt.TEXT)); }
        head = SwlPadArt.heading(mc, "h4", R, 121, RW, ""); SwlPadArt.group(SwlPadArt.clip(mc, "pane"), R, TOP, RW, END - TOP); name = SwlPadArt.text(mc, "name", R + 10, TOP + 7, RW - 20, 17, "left", true, SwlPadArt.TEXT); name.multiline = name.wordWrap = true; name._height = 74;
        kind = SwlPadArt.text(mc, "kind", R + 10, 0, RW - 20, 14, "left", false, SwlPadArt.SOFT); kind.multiline = kind.wordWrap = true; kind._height = 48; power = new SwlPadHint(mc, "power", R + 12, 0, RW - 24, 14, "left", false, SwlPadArt.COIN); rule = SwlPadArt.clip(mc, "rule"); SwlPadArt.wash(rule, R + 10, 0, RW - 20, 1, 55, 0);
        body = SwlPadArt.text(mc, "body", R + 10, 0, RW - 30, 14, "left", false, SwlPadArt.SOFT); body.multiline = body.wordWrap = true; bar = SwlPadArt.scroller(mc, "bar", R + RW - 12, 0, 100);
        info = new SwlPadHint(mc, "info", 20, 620, W - 40, 14, "center", false, SwlPadArt.SOFT); help = new SwlPadHint(mc, "help", 10, H - 25, W - 20, 13, "center", false, SwlPadArt.SOFT);
    }
    function row(i:Number):Object { // the game's orange picture, what is worn there, and the place
        var m:MovieClip = SwlPadArt.clip(mc, "row" + i); m._x = L + 5; m._y = TOP + 5 + i * RH; var hot:MovieClip = SwlPadArt.clip(m, "hot"); SwlPadArt.chosen(hot, 0, 0, LW - 10, RH - 2, 100); hot._visible = false; var pic:MovieClip = SwlPadArt.clip(m, "pic"); var at:Number = (RH - 2 - PIC) / 2;
        if (!SwlPadIcon.put(pic, "i", "Cloth_" + CLOTHES[i][2], 9, at, PIC)) { SwlPadArt.box(pic, 9, at, PIC, PIC, 5, SwlPadGearFigure.WORN, 100); var t:TextField = SwlPadArt.text(pic, "t", 9, at + 5, PIC, 15, "center", true, SwlPadArt.GROUND); t.text = CLOTHES[i][1].charAt(0); }
        return {mc:m, hot:hot, pic:pic, name:SwlPadArt.text(m, "n", 54, 1, LW - 70, 14, "left", false, SwlPadArt.TEXT), place:SwlPadArt.text(m, "p", 54, 21, LW - 70, 13, "left", false, SwlPadArt.FAINT)};
    }
    static function step(at:Number, way:Number):Number { if (at < ROW) { var to:Number = NEXT[at][way]; return to < 0 ? ROW + NEAR[at] : to; } var r:Number = at - ROW; return way == 0 ? ROW + (r + 9) % 10 : way == 1 ? ROW + (r + 1) % 10 : way == 2 ? RIGHTS[r] : LEFTS[r]; }

    // ---- who it is ----
    static function faction(f:Number):Array { var F:Object = _global.Enums.Factions; if (f == undefined) return undefined; return f == F.e_FactionTemplar ? ["LogoTemplar", SwlPadGear.ldb("FactionNames", "TemplarsCapitalizationCase", "Templars")] : f == F.e_FactionIlluminati ? ["LogoIlluminati", SwlPadGear.ldb("FactionNames", "IlluminatiCapitalizationCase", "Illuminati")] : f == F.e_FactionDragon ? ["LogoDragon", SwlPadGear.ldb("FactionNames", "DragonCapitalizationCase", "Dragon")] : undefined; }
    function drawHead(w:Object):Void {
        SwlPadArt.label(level, w.level > 0 ? String(w.level) : "?"); SwlPadArt.short(who, w.full); var f:Array = faction(w.faction); SwlPadArt.short(under, w.title == "" ? f == undefined ? "" : f[1] : f == undefined ? w.title : w.title + "  -  " + f[1]);
        var s:String = f == undefined ? "" : f[0]; if (s != flag) { flag = s; var wide:Number = SwlPadIcon.put(badge, "i", s, 0, 46, 68); badge._x = W - 22 - wide; }
        ways[0].text = part(100 - w.tank - w.heal); ways[1].text = part(w.tank); ways[2].text = part(w.heal);
    }
    static function part(n:Number):String { return n == undefined || isNaN(n) ? "-" : String(n); }

    // ---- all of it ----
    function draw():Void {
        var w:Object = own.who; if (w == undefined) return; drawHead(w); var i:Number; var it:Object; for (i = 0; i < ROW; i++) { cells[i].mc._visible = own.places[i] != undefined; if (own.places[i] != undefined) SwlPadGearFigure.fill(own.host, cells[i], i, own.items[i], i == own.sel); }
        for (i = 0; i < rows.length; i++) { it = own.items[ROW + i]; var r:Object = rows[i]; var on_:Boolean = own.sel == ROW + i; r.hot._visible = on_; r.pic._alpha = it == undefined ? 30 : 100; SwlPadArt.short(r.name, it == undefined ? "" : named(it)); r.name.textColor = SwlPadArt.TEXT; SwlPadArt.label(r.place, CLOTHES[i][1]); r.place._y = it == undefined ? 11 : 21; r.place.textColor = on_ ? SwlPadArt.SOFT : it == undefined ? SwlPadArt.OFF : SwlPadArt.FAINT; }
        SwlPadArt.label(head, own.label(own.sel)); details();
    }
    static function named(it:Object):String { return it.m_Name == undefined || it.m_Name == "" ? "..." : it.m_Name; } // the client is still loading it
    function details():Void { // only when something in it is new, as a text that was scrolled has to stay where it is
        var it:Object = own.items[own.sel]; var f:Object = own.known(); var k:String = [own.key(), f == undefined, own.waiting(), SwlPadArt.grown].join("/"); if (k == drawn) return; drawn = k; var cloth:Boolean = own.sel >= ROW;
        SwlPadArt.words(name, it == undefined ? own.waiting() ? "Looking..." : "Nothing" : named(it)); name.textColor = it == undefined ? SwlPadArt.FAINT : cloth ? SwlPadArt.TEXT : SwlPadGear.colour(it); var y:Number = TOP + 7 + name.textHeight + 6; var s:String = it == undefined ? "" : cloth ? "" : SwlPadShop.rarityName(SwlPadInspect.item(it)); var a:String = it == undefined || cloth ? "" : SwlPadGear.about(it); s += (s == "" || a == "" ? "" : "     ") + a;
        SwlPadArt.words(kind, s); kind._y = y; if (s != "") y += kind.textHeight + 5; power.text = f == undefined ? "" : f.power; power.mc._y = y; if (power.text != "") y += power.high + 3; var lines:Array = f == undefined ? [] : f.lines; rule._visible = lines.length > 0; rule._y = y + 2; y += 8;
        var t:String = ""; var marks:Array = []; for (var i:Number = 0; i < lines.length; i++) { if (i) t += "\n"; if (lines[i].c != undefined) marks.push([t.length, t.length + lines[i].s.length, lines[i].c]); t += lines[i].s; }
        body._y = y; body._height = END - 8 - y; SwlPadArt.words(body, t); body.textColor = SwlPadArt.SOFT; for (var m:Number = 0; m < marks.length; m++) { var c:TextFormat = new TextFormat(); c.color = marks[m][2]; body.setTextFormat(marks[m][0], marks[m][1], c); } body.scroll = 1; slide();
    }
    function slide():Void { var see:Number = body.bottomScroll - body.scroll + 1; bar._y = body._y + 2; SwlPadArt.slide(bar, body.scroll - 1, see, body.maxscroll > 1 ? body.maxscroll + see - 1 : see, body._height - 4); }
    function long():Boolean { return body.text != "" && body.maxscroll > 1; }
    function roll(d:Number):Boolean { if (!SwlPadScroll.field(body, d)) return false; slide(); return true; }
}
