// Draws the anima allocation: the triangle with its three corners, the marker, and beside each corner what it gives. The rules are in SwlPadAnima.
// Everything is drawn once; a change moves the marker, the levels and the bars, and writes texts that differ.
class SwlPadAnimaView {
    static var CX:Number = 500; static var TOP:Number = 112; static var SIDE:Number = 300; static var R:Number = 42; static var OUT:Number = 56; // middle and upper corner of the triangle; size of the emblems, and how far they stand off
    static var PW:Number = 238; static var RED:Array = [0xE5484F, 0x4A1A1D, 0x96292F, 0x2A0E10]; static var BLUE:Array = [0x5B9BEA, 0x17324F, 0x24609A, 0x0D1D30]; static var GREEN:Array = [0x46C868, 0x1B4426, 0x2A8043, 0x0D2614]; // of each corner: its colour, its field in the triangle, that field when it is the largest, the ground of its box
    static var FIELD:Array = [["SkillhiveGUI", "Damage", "Damage"], ["SkillhiveGUI", "Survivability", "Survivability"], ["SkillhiveGUI", "Healing", "Healing"]]; static var LINES:Array = [["SkillTypeNames", 2, "Combat Power", 0], ["CharacterSkillsGUI", "HitPoints", "Hit Points", 1], ["SkillTypeNames", 14, "Protection", 1], ["SkillhiveGUI", "HateGain", "Threat", 1], ["SkillTypeNames", 19, "Healing Power", 2]]; static var ORDER:Array = [0, 1, 3, 4, 2]; // text, and the corner it belongs to; where each stands in the game's preview
    var mc:MovieClip; var a:SwlPadAnima; var tri:MovieClip; var hot:Array; var mark:MovieClip; var ghost:MovieClip; var ring:MovieClip; var emblems:Array; var boxes:Array; var rows:Array; var state:SwlPadHint; var go:MovieClip; var goes:SwlPadHint; var ask:SwlPadSure; var pick:SwlPadPick; var lead:Number;
    function SwlPadAnimaView(m:MovieClip, owner:SwlPadAnima) {
        mc = m; a = owner; hot = []; emblems = []; boxes = []; rows = []; var C:Array = [RED, BLUE, GREEN]; var i:Number; var V:Array = corners(); var mid:Object = {x:CX, y:(V[0].y + 2 * V[1].y) / 3}; var E:Array = []; for (i = 0; i < 3; i++) { var l:Number = Math.sqrt((V[i].x - mid.x) * (V[i].x - mid.x) + (V[i].y - mid.y) * (V[i].y - mid.y)); E.push({x:V[i].x + (V[i].x - mid.x) / l * OUT, y:V[i].y + (V[i].y - mid.y) / l * OUT}); }
        ring = SwlPadArt.clip(mc, "ring"); circles(ring, mid, dist(E[0], mid)); links(SwlPadArt.clip(mc, "links"), E);
        tri = SwlPadArt.clip(mc, "tri"); for (i = 0; i < 3; i++) field(SwlPadArt.clip(tri, "f" + i), V, mid, i, C[i][1]); for (i = 0; i < 3; i++) { var h:MovieClip = SwlPadArt.clip(tri, "h" + i); field(h, V, mid, i, C[i][2]); h._visible = false; hot.push(h); } grid(SwlPadArt.clip(tri, "grid"), V, mid);
        ghost = SwlPadArt.clip(tri, "ghost"); ghost.lineStyle(2, SwlPadArt.TEXT, 80); arrow(ghost, 9); mark = SwlPadArt.clip(tri, "mark"); mark.beginFill(SwlPadArt.GROUND, 100); arrow(mark, 16); mark.endFill(); var gold:MovieClip = SwlPadArt.clip(mark, "gold"); gold.lineStyle(1.5, SwlPadArt.TEXT, 100); gold.beginFill(SwlPadArt.GOLD, 100); arrow(gold, 11); gold.endFill();
        for (i = 0; i < 3; i++) emblems.push(emblem(i, E[i], C[i]));
        boxes.push(box(0, SwlPadAnima.W - 14 - PW, 16, 1, C[0]), box(1, 14, 296, 3, C[1]), box(2, SwlPadAnima.W - 14 - PW, 296, 1, C[2])); var n:Array = [0, 0, 0]; for (i = 0; i < LINES.length; i++) rows.push(row(boxes[LINES[i][3]], i, n[LINES[i][3]]++));
        var names:Array = []; for (i = 0; i < rows.length; i++) names.push(rows[i].name); SwlPadArt.level(names); for (i = 0; i < names.length; i++) SwlPadArt.short(names[i], names[i].text, names[i]._width - 4); // with larger letters as far as the longest has room
        text("about", 16, SwlPadGear.ldb("SkillhiveGUI", "CombatTriangle", "Anima Allocation"), SwlPadGear.ldb("SkillhiveGUI", "CombatTriangleHelp1", "Your power rating is shared out between damage, survivability and healing."), 90);
        text("how", 148, SwlPadGear.ldb("SkillhiveGUI", "Preview", "Preview"), "The marker shows what would change. Nothing counts until you commit it. The white outline is what is saved now.", 90);
        state = new SwlPadHint(mc, "state", CX - 235, 458, 470, 14, "center", false, SwlPadArt.SOFT); go = SwlPadArt.clip(mc, "go"); go._x = CX - 120; go._y = 490; SwlPadArt.plate(go, 0, 0, 240, 32, 3, 100); goes = new SwlPadHint(go, "t", 0, 5, 240, 15, "center", false, SwlPadArt.TEXT); goes.text = "Cross: " + SwlPadGear.ldb("GenericGUI", "Commit", "Commit");
        ask = new SwlPadSure(mc, "ask", CX - 235, 490, 470, 32); pick = new SwlPadPick(mc, "pick", a.host, SwlPadAnima.W, SwlPadAnima.H);
    }
    // ---- drawn once ----
    static function corners():Array { var h:Number = SwlPadAnimaMath.high(SIDE); return [{x:CX, y:TOP}, {x:CX - SIDE / 2, y:TOP + h}, {x:CX + SIDE / 2, y:TOP + h}]; }
    static function dist(p:Object, q:Object):Number { return Math.sqrt((p.x - q.x) * (p.x - q.x) + (p.y - q.y) * (p.y - q.y)); }
    static function half(p:Object, q:Object):Object { return {x:(p.x + q.x) / 2, y:(p.y + q.y) / 2}; }
    static function field(m:MovieClip, V:Array, mid:Object, i:Number, col:Number):Void { var p:Object = half(V[i], V[(i + 1) % 3]); var q:Object = half(V[i], V[(i + 2) % 3]); m.beginFill(col, 100); m.moveTo(V[i].x, V[i].y); m.lineTo(p.x, p.y); m.lineTo(mid.x, mid.y); m.lineTo(q.x, q.y); m.lineTo(V[i].x, V[i].y); m.endFill(); }
    static function line(m:MovieClip, p:Object, q:Object):Void { m.moveTo(p.x, p.y); m.lineTo(q.x, q.y); }
    static function between(p:Object, q:Object, k:Number):Object { return {x:p.x + (q.x - p.x) * k, y:p.y + (q.y - p.y) * k}; }
    static function grid(m:MovieClip, V:Array, mid:Object):Void { // every quarter a thin line, between the fields a clearer one, and the frame
        m.lineStyle(1, SwlPadArt.LINE, 14); for (var i:Number = 0; i < 3; i++) for (var k:Number = 1; k < 4; k++) line(m, between(V[i], V[(i + 1) % 3], k / 4), between(V[i], V[(i + 2) % 3], k / 4));
        m.lineStyle(1.5, SwlPadArt.LINE, 60); for (var j:Number = 0; j < 3; j++) line(m, mid, half(V[j], V[(j + 1) % 3])); outline(m, V, mid, 0, 2.5, 95); outline(m, V, mid, 9, 1, 45);
    }
    static function outline(m:MovieClip, V:Array, mid:Object, by:Number, t:Number, al:Number):Void { m.lineStyle(t, SwlPadArt.LINE, al); var k:Number = 1 + by / (SIDE * .577); var p:Array = []; for (var i:Number = 0; i < 3; i++) p.push(between(mid, V[i], k)); m.moveTo(p[0].x, p[0].y); m.lineTo(p[1].x, p[1].y); m.lineTo(p[2].x, p[2].y); m.lineTo(p[0].x, p[0].y); m.lineStyle(); }
    static function arc(m:MovieClip, c:Object, r:Number, from:Number, to:Number):Void { var n:Number = Math.ceil(Math.abs(to - from) / 5); for (var i:Number = 0; i <= n; i++) { var w:Number = (from + (to - from) * i / n) * Math.PI / 180; var x:Number = c.x + r * Math.cos(w); var y:Number = c.y + r * Math.sin(w); if (i) m.lineTo(x, y); else m.moveTo(x, y); } }
    static function circles(m:MovieClip, c:Object, r:Number):Void { // over the top from one lower emblem to the other; white here, and in the colour of the largest share later
        var A:Array = [[r + 9, 1, 40], [r, 5, 26], [r - 9, 1, 55], [r - 22, 1, 22]]; for (var i:Number = 0; i < A.length; i++) { m.lineStyle(A[i][1], 0xFFFFFF, A[i][2]); arc(m, c, A[i][0], -205, 25); } m.lineStyle(1, 0xFFFFFF, 45); for (var d:Number = -200; d <= 20; d += 10) { var w:Number = d * Math.PI / 180; var o:Number = d % 30 ? 12 : 17; m.moveTo(c.x + (r - 9) * Math.cos(w), c.y + (r - 9) * Math.sin(w)); m.lineTo(c.x + (r - o) * Math.cos(w), c.y + (r - o) * Math.sin(w)); }
    }
    static function links(m:MovieClip, E:Array):Void { // from emblem to emblem, and from each to its box
        m.lineStyle(1, SwlPadArt.LINE, 40); for (var i:Number = 0; i < 3; i++) { var p:Object = E[i]; var q:Object = E[(i + 1) % 3]; var l:Number = dist(p, q); var nx:Number = (q.y - p.y) / l * 2.5; var ny:Number = -(q.x - p.x) / l * 2.5; line(m, {x:p.x + nx, y:p.y + ny}, {x:q.x + nx, y:q.y + ny}); line(m, {x:p.x - nx, y:p.y - ny}, {x:q.x - nx, y:q.y - ny}); }
        m.lineStyle(1.5, SwlPadArt.LINE, 65); line(m, {x:CX + 35, y:38}, {x:SwlPadAnima.W - 14 - PW, y:38}); for (var k:Number = -1; k < 2; k += 2) { var x:Number = CX + k * (CX - 14 - PW); m.moveTo(x, 318); m.lineTo(x - k * 8, 318); m.lineTo(E[k < 0 ? 1 : 2].x + k * 26, E[1].y - 33); }
    }
    static function arrow(m:MovieClip, r:Number):Void { m.moveTo(0, -r); m.lineTo(r * .95, r * .72); m.lineTo(-r * .95, r * .72); m.lineTo(0, -r); }
    static function disc(m:MovieClip, r:Number):Void { m.moveTo(r, 0); for (var i:Number = 1; i <= 48; i++) m.lineTo(r * Math.cos(i * Math.PI / 24), r * Math.sin(i * Math.PI / 24)); }
    function emblem(i:Number, p:Object, C:Array):Object { // a dark disc that fills up with its share
        var m:MovieClip = SwlPadArt.clip(mc, "emblem" + i); m._x = p.x; m._y = p.y; m.beginFill(SwlPadArt.GROUND, 100); disc(m, R + 3); m.endFill(); for (var g:Number = 0; g < 3; g++) { m.lineStyle(3, C[0], 34 - g * 10); disc(m, R + 5 + g * 3); } m.lineStyle();
        var d:MovieClip = SwlPadArt.clip(m, "dark"); d.beginFill(C[1], 100); disc(d, R - 1); d.endFill(); var f:MovieClip = SwlPadArt.clip(m, "full"); f.beginFill(C[0], 100); disc(f, R - 1); f.endFill(); var k:MovieClip = SwlPadArt.clip(m, "level"); k.beginFill(0, 100); SwlPadArt.path(k, -R, 0, 2 * R, 2 * R, 0); k.endFill(); f.setMask(k);
        var s:MovieClip = SwlPadArt.clip(m, "sign"); sign(s, i); var e:MovieClip = SwlPadArt.clip(m, "rim"); e.lineStyle(2, SwlPadArt.LINE, 95); disc(e, R); e.lineStyle(1, SwlPadArt.LINE, 60); disc(e, R - 4); return {mc:m, level:k};
    }
    static function shape(m:MovieClip, col:Number, p:Array):Void { m.beginFill(col, 100); m.moveTo(p[0], p[1]); for (var i:Number = 2; i < p.length; i += 2) m.lineTo(p[i], p[i + 1]); m.lineTo(p[0], p[1]); m.endFill(); }
    static function sign(m:MovieClip, i:Number):Void { // sword, shield, cross: light, with a darker half
        var L:Number = 0xF4F4F4; var D:Number = 0xC4C8CC; m.lineStyle(1, SwlPadArt.GROUND, 45);
        if (i == 0) { shape(m, L, [0, -31, -5, -23, -5, 9, 0, 9]); shape(m, D, [0, -31, 5, -23, 5, 9, 0, 9]); shape(m, L, [-14, 9, 14, 9, 14, 14, -14, 14]); shape(m, D, [-3, 14, 3, 14, 3, 25, -3, 25]); shape(m, L, [-5, 25, 5, 25, 5, 30, -5, 30]); m._rotation = 45; return; }
        if (i == 2) { shape(m, L, [-7.5, -24, 7.5, -24, 7.5, -7.5, 24, -7.5, 24, 7.5, 7.5, 7.5, 7.5, 24, -7.5, 24, -7.5, 7.5, -24, 7.5, -24, -7.5, -7.5, -7.5]); return; }
        for (var k:Number = -1; k < 2; k += 2) { m.beginFill(k < 0 ? L : D, 100); m.moveTo(0, -26); m.curveTo(k * 10, -19, k * 21, -19); m.lineTo(k * 21, 0); m.curveTo(k * 20, 18, 0, 27); m.lineTo(0, -26); m.endFill(); }
    }
    function box(i:Number, x:Number, y:Number, n:Number, C:Array):Object { // name, share, how it differs from the saved one, a bar with a mark where that is, and room for n lines
        var m:MovieClip = SwlPadArt.clip(mc, "box" + i); m._x = x; m._y = y; var h:Number = 110 + n * 24; m.beginGradientFill("linear", [C[1], C[3]], [100, 100], [0, 255], {matrixType:"box", x:0, y:0, w:PW, h:h, r:Math.PI / 2}); SwlPadArt.path(m, 0, 0, PW, h, 3); m.endFill(); SwlPadArt.ring(m, .5, .5, PW - 1, h - 1, 3, 1, C[0], 75);
        SwlPadArt.heading(m, "name", 0, 0, PW, SwlPadGear.ldb(FIELD[i][0], FIELD[i][1], FIELD[i][2])); var f:MovieClip = SwlPadArt.clip(m, "big"); f.steady = true; var big:TextField = SwlPadArt.text(f, "n", 8, 17, 130, 50, "left", false, SwlPadArt.COIN); var diff:TextField = SwlPadArt.text(f, "d", 128, 28, PW - 138, 20, "right", false, SwlPadArt.TEXT); var was:TextField = SwlPadArt.text(m, "was", 118, 58, PW - 128, 13, "right", false, SwlPadArt.SOFT);
        var t:MovieClip = SwlPadArt.clip(m, "bar"); t._x = 10; t._y = 90; SwlPadArt.box(t, 0, 0, PW - 20, 6, 0, SwlPadArt.GROUND, 100); var b:MovieClip = SwlPadArt.clip(t, "b"); SwlPadArt.box(b, 0, 0, PW - 20, 6, 0, C[0], 100); var k:MovieClip = SwlPadArt.clip(t, "k"); SwlPadArt.box(k, -1, -3, 2, 12, 0, SwlPadArt.TEXT, 100); return {mc:m, big:big, diff:diff, was:was, bar:b, tick:k};
    }
    function row(b:Object, i:Number, n:Number):Object { var y:Number = 104 + n * 24; var L:Array = LINES[i]; var t:TextField = SwlPadArt.text(b.mc, "l" + i, 8, y, 112, 14, "left", false, SwlPadArt.SOFT); t.text = SwlPadGear.ldb(L[0], L[1], L[2]); return {name:t, value:SwlPadArt.text(b.mc, "v" + i, 112, y, 58, 14, "right", false, SwlPadArt.TEXT), diff:SwlPadArt.text(b.mc, "c" + i, 170, y, PW - 178, 14, "right", false, SwlPadArt.GOOD)}; }
    function text(n:String, y:Number, head:String, body:String, h:Number):Void { SwlPadArt.heading(mc, n + "head", 14, y, PW, head); var t:TextField = SwlPadArt.text(mc, n, 19, y + 26, PW - 10, 14, "left", false, SwlPadArt.SOFT); t.multiline = t.wordWrap = true; t._height = h; SwlPadArt.words(t, body); }

    // ---- what changes ----
    static function figure(v:Number, i:Number):String { if (isNaN(v)) return "?"; var r:Number = Math.round(Math.abs(v) * 10); var w:Number = Math.floor(r / 10); return (v < 0 && r ? "-" : "") + SwlPadQuestData.number(w) + (r % 10 || i == 4 ? "." + r % 10 : "") + (i == 4 ? "%" : ""); }
    static function plus(d:Number, i:Number):String { return !d ? "" : (d > 0 ? "+" : "-") + figure(Math.abs(d), i); }
    static function say(t:TextField, s:String, col:Number):Void { if (t.text != s) SwlPadArt.label(t, s); if (t.textColor != col) t.textColor = col; }
    function move():Void { mark._x = CX - SIDE / 2 + a.at.x * SIDE; mark._y = TOP + a.at.y * SIDE; }
    function draw():Void {
        var c:Boolean = a.changed(); var known:Boolean = a.saved != undefined; move(); ghost._visible = c; if (c) { var g:Object = SwlPadAnimaMath.place(a.saved, SIDE); ghost._x = CX - SIDE / 2 + g.x; ghost._y = TOP + g.y; } mark._visible = known; tri._alpha = known && !a.low ? 100 : 60;
        var most:Number = Math.max(a.now[0], Math.max(a.now[1], a.now[2])); var first:Number = -1; for (var i:Number = 0; i < 3; i++) {
            var n:Number = known ? a.now[i] : 0; var o:Object = boxes[i]; var d:Number = c ? n - a.saved[i] : 0; if (first < 0 && known && n == most) first = i; hot[i]._visible = known && n == most; emblems[i].level._y = R - 2 * R * n / 100;
            o.big.text = known ? String(n) : "?"; o.diff.text = plus(d, 0); o.diff.textColor = d > 0 ? SwlPadArt.GOOD : SwlPadArt.BAD; SwlPadArt.label(o.was, c ? "saved " + a.saved[i] : ""); o.bar._xscale = n; o.tick._visible = c; if (c) o.tick._x = (PW - 20) * a.saved[i] / 100; }
        if (first != lead) { lead = first; var k:Color = new Color(ring); k.setRGB(first < 0 ? 0x808080 : [RED, BLUE, GREEN][first][0]); }
        for (var r:Number = 0; r < rows.length; r++) { var w:Number = ORDER[r]; var by:Number = a.gain(w); say(rows[r].value, figure(a.shown(w), w), SwlPadArt.TEXT); say(rows[r].diff, plus(by, w), by > 0 ? SwlPadArt.GOOD : SwlPadArt.BAD); }
        var asks:Boolean = a.asking(); var can:Boolean = c && a.wait == undefined && !a.low && !a.fight; ask.show("Cross again: commit " + a.now[0] + " damage, " + a.now[1] + " survivability and " + a.now[2] + " healing"); go._visible = !asks; SwlPadArt.able(go, can); say_(asks ? "" : a.said != "" ? a.said : !known ? a.stuck() : a.low ? SwlPadAnima.locked() : a.wait != undefined ? "Saving ..." : a.fight ? "You are in a fight. You can look, but not commit." : c ? "A preview. Nothing is saved yet." : "This is what is saved now.", a.said == "" ? SwlPadArt.SOFT : a.bad ? SwlPadArt.BAD : SwlPadArt.GOOD);
    }
    function say_(t:String, col:Number):Void { state.textColor = col; state.text = t; }
}
