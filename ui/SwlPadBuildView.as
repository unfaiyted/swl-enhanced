// The preview of a build: talismans and gadget in the game's arrangement, weapons, abilities, passive skills, agents and anima, each with a mark if it is not as it is now. SwlPadBuilds has the rules; the same one is in the character screen and in the abilities window.
class SwlPadBuildView {
    static var W:Number = 306; static var H:Number = 504; static var K:Number = .8; static var MID:Number = 94; static var TOP:Number = 28; static var ARMS:Number = 240; // the figure is smaller than on the first page of the character screen: how much, its middle, where it begins; and the middle of the weapons
    static var MARK:Number = 0x9ADCF0; // of what will change. Red is for what is missing
    var mc:MovieClip; var host:SwlPadBar; var name:TextField; var cells:Array; var slots:Array; var faces:Array; var names:Array; var marks:Array; var spots:Array; var anima:TextField; var legend:Array; var loader:MovieClipLoader; // spots: the middle and half the size of each place
    function SwlPadBuildView(p:MovieClip, n:String, b:SwlPadBar, x:Number, y:Number) {
        mc = SwlPadArt.clip(p, n); mc._x = x; mc._y = y; host = b; cells = []; slots = []; faces = []; names = []; marks = []; spots = []; var i:Number; loader = new MovieClipLoader(); loader.addListener({onLoadInit:function(t:MovieClip) { t._width = t._height = 100; }}); // portraits come in any size
        name = SwlPadArt.heading(mc, "name", 0, 0, W, ""); var C:Array = SwlPadGearFigure.CELLS; for (i = 0; i < C.length; i++) {
            var arm:Boolean = i < 2; var s:Number = arm ? 52 : C[i][3] * K; var px:Number = arm ? ARMS : MID + C[i][1] * K; var py:Number = arm ? 92 + i * 92 : TOP + (C[i][2] - 158) * K; var c:Object = SwlPadGearFigure.make(mc, i, 0, 0); c.mc._xscale = c.mc._yscale = s / 40 * 100; c.mc._x = px - s / 2; c.mc._y = py - s / 2; c.k = 4000 / s; cells.push(c); spots.push({x:px, y:py, r:s / 2, box:c.back});
        }
        caption("first", ARMS - 62, 38, 124, "center", SwlPadGear.ldb("GenericGUI", "Primary", "Primary")); caption("second", ARMS - 62, 130, 124, "center", SwlPadGear.ldb("GenericGUI", "Secondary", "Secondary"));
        caption("acts", 0, 246, W, "left", SwlPadGear.ldb("SkillhiveGUI", "DeckManager_Actives", "Active abilities")); caption("passes", 0, 318, W, "left", SwlPadGear.ldb("SkillhiveGUI", "DeckManager_Passives", "Passive skills")); caption("agents", 0, 390, W, "left", SwlPadGear.ldb("MiscGUI", "AgentAbilitiesHeader", "Agents"));
        for (i = 0; i < 11; i++) { var up:Boolean = i < 6; var o:SwlPadSlot = new SwlPadSlot(mc, "s" + i, (up ? i : i - 6) * 50, up ? 269 : 341, 100); slots.push(o); spots.push({x:o.mc._x + 21, y:o.mc._y + 21, r:21, box:o.ground}); }
        for (i = 0; i < 3; i++) { var f:Object = face(i); f.mc._x = i * 102; f.mc._y = 413; faces.push(f); names.push(SwlPadArt.text(mc, "who" + i, i * 102 + 38, 419, 64, 13, "left", false, SwlPadArt.TEXT)); spots.push({x:i * 102 + 17, y:430, r:17, box:f.box}); }
        anima = SwlPadArt.text(mc, "anima", 0, 454, W, 13, "left", false, SwlPadArt.TEXT); legend = [SwlPadArt.clip(mc, "l1"), SwlPadArt.clip(mc, "l2")]; for (i = 0; i < 2; i++) { legend[i]._x = i * 150; legend[i]._y = 479; sign(SwlPadArt.clip(legend[i], "m"), 8, 9, i + 1); SwlPadArt.text(legend[i], "t", 20, 0, 126, 13, "left", false, SwlPadArt.SOFT).text = i ? "Not with you" : "Will change"; }
        for (i = 0; i < SwlPadBuildFacts.ANIMA; i++) { var p2:Object = spots[i]; var m:MovieClip = SwlPadArt.clip(mc, "mark" + i); m._x = p2.x + p2.r - 3; m._y = p2.y - p2.r + 3; m.what = 0; marks.push(m); }
    }
    function caption(n:String, x:Number, y:Number, w:Number, how:String, s:String):Void { SwlPadArt.label(SwlPadArt.text(mc, n, x, y, w, 13, how, false, SwlPadArt.SOFT), s); }
    function face(i:Number):Object {
        var m:MovieClip = SwlPadArt.clip(mc, "face" + i); var box:MovieClip = SwlPadArt.clip(m, "box"); SwlPadArt.box(box, 0, 0, 34, 34, 4, SwlPadArt.CELL, 60); var art:MovieClip = SwlPadArt.clip(m, "art"); art._xscale = art._yscale = 34; SwlPadArt.ring(SwlPadArt.clip(m, "edge"), 0, 0, 34, 34, 4, 1, SwlPadArt.LINE, 40);
        var pick:MovieClip = SwlPadArt.clip(m, "pick"); SwlPadArt.ring(pick, -3, -3, 40, 40, 7, 3, SwlPadArt.GOLD, 100); pick._visible = false; return {mc:m, box:box, art:art, pick:pick, path:""};
    }
    static function sign(m:MovieClip, x:Number, y:Number, what:Number):Void { // 1: an arrow, 2: red with a stroke and a dot
        SwlPadArt.wipe(m); if (!what) return; SwlPadArt.box(m, x - 8, y - 8, 16, 16, 8, SwlPadArt.GROUND, 100); SwlPadArt.box(m, x - 7, y - 7, 14, 14, 7, what == 2 ? SwlPadGearFigure.BROKEN : MARK, 100);
        if (what == 2) { SwlPadArt.box(m, x - 1, y - 4.5, 2, 5.5, .4, SwlPadArt.TEXT, 100); SwlPadArt.box(m, x - 1, y + 2.2, 2, 2, .4, SwlPadArt.TEXT, 100); return; }
        SwlPadArt.box(m, x - 5, y - 1.2, 6, 2.4, 0, SwlPadArt.GROUND, 100); m.lineStyle(); m.beginFill(SwlPadArt.GROUND, 100); m.moveTo(x, y - 4.5); m.lineTo(x + 5, y); m.lineTo(x, y + 4.5); m.lineTo(x, y - 4.5); m.endFill();
    }

    // ---- the cursor ----
    function next(from:Number, b:Number):Number { // the nearest place that way, -1: none
        var o:Object = spots[from]; var side:Boolean = b == SwlPadMenu.LEFT || b == SwlPadMenu.RIGHT; var sign_:Number = b == SwlPadMenu.LEFT || b == SwlPadMenu.UP ? -1 : 1; var best:Number = -1; var least:Number = 1e9;
        for (var i:Number = 0; i < spots.length; i++) { var n:Object = spots[i]; var ahead:Number = (side ? n.x - o.x : n.y - o.y) * sign_; var aside:Number = Math.abs(side ? n.y - o.y : n.x - o.x); if (ahead < 6 || side && aside > 60) continue; var cost:Number = ahead + aside * 2.2; if (cost < least) { least = cost; best = i; } } return best;
    }

    // ---- drawing ----
    function draw(title:String, b:Array, how:Object, sel:Number):Void { // b: what stands in each place, how: SwlPadBuildFacts.compare() or undefined, sel: the place under the cursor or -1
        var F:Object = SwlPadBuildFacts; var i:Number; SwlPadArt.short(name, title);
        for (i = 0; i < 10; i++) { SwlPadGearFigure.fill(host, cells[i], i, b[i], i == sel); cells[i].tag._xscale = cells[i].tag._yscale = cells[i].k * 1.05; cells[i].art._alpha = how.each[i] == F.GONE ? 45 : 100; }
        for (i = 0; i < 11; i++) { var s:Object = b[F.ACTS + i]; var o:SwlPadSlot = slots[i]; host.setIcon(o, s == undefined ? "" : SwlPadBar.path(s.m_Icon)); o.dress(s == undefined ? -1 : 0xE1E1E1, s.m_ColorLine, 0); o.pick._visible = F.ACTS + i == sel; }
        for (i = 0; i < 3; i++) { var n:Number = Number(b[F.AGENTS + i]); var f:Object = faces[i]; f.pick._visible = F.AGENTS + i == sel; picture(f, F.agent(n) == undefined ? 0 : n); f.box._alpha = n > 0 ? 100 : 50; SwlPadArt.short(names[i], n > 0 ? F.agent(n) == undefined ? "Gone" : F.name(F.AGENTS + i, n) : ""); }
        var a:Array = b[F.ANIMA]; SwlPadArt.label(anima, a == undefined ? "" : word("Damage", "Damage") + " " + a[0] + " %     " + word("Survivability", "Survivability") + " " + a[1] + " %     " + word("Healing", "Healing") + " " + a[2] + " %"); anima.textColor = how.each[F.ANIMA] == F.OTHER ? MARK : SwlPadArt.TEXT;
        for (i = 0; i < marks.length; i++) { var w:Number = how == undefined ? 0 : how.each[i]; if (marks[i].what != w) { marks[i].what = w; sign(marks[i], 0, 0, w); } } legend[0]._visible = how.other > 0 ? true : false; /* undefined would leave it as it was */ legend[1]._visible = how.gone > 0 ? true : false; legend[1]._x = how.other > 0 ? 150 : 0;
    }
    static function word(k:String, ours:String):String { return SwlPadGear.ldb("SkillhiveGUI", k, ours); }
    function picture(f:Object, id:Number):Void { var p:String = id > 0 ? SwlPadBar.path(SwlPadAgentsData.portrait(id)) : ""; if (p == f.path) return; f.path = p; f.pic.removeMovieClip(); if (p != "") { f.pic = f.art.createEmptyMovieClip("pic", 1); loader.loadClip(p, f.pic); } }
}
