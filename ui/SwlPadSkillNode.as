// One ability, passive or bonus in a tree. The shape says what it is: a square can be equipped, a round one is a bonus that simply counts, the large one is the capstone. The frame, the brightness and the mark say how it stands.
class SwlPadSkillNode {
    static var S:Number = 42; // units it is drawn in, = SwlPadBar.SIZE; the clip is scaled
    static var SQUARE:Number = 0; static var ROUND:Number = 1; static var TOP:Number = 2; // shapes
    static var ON:Number = 0; static var HAVE:Number = 1; static var CAN:Number = 2; static var DEAR:Number = 3; static var LOCK:Number = 4; // equipped, learned, can be learned, not enough points, locked
    var mc:MovieClip; var ground:MovieClip; var art:MovieClip; var edge:MovieClip; var mark:MovieClip; var num:TextField; var icon:MovieClip; var path:String; var look:String; var shape:Number;
    function SwlPadSkillNode(p:MovieClip, n:String) {
        mc = SwlPadArt.clip(p, n); mc.steady = true; path = look = ""; ground = SwlPadArt.clip(mc, "ground"); art = SwlPadArt.clip(mc, "art"); edge = SwlPadArt.clip(mc, "edge"); mark = SwlPadArt.clip(mc, "mark"); num = SwlPadArt.text(mc, "num", -9, -11, 20, 15, "center", true, SwlPadArt.GROUND); num._visible = false;
    }
    function put(cx:Number, cy:Number, size:Number):Void { mc._xscale = mc._yscale = size / S * 100; mc._x = cx - size / 2; mc._y = cy - size / 2; }
    static function disc(m:MovieClip, x:Number, y:Number, r:Number):Void { var c:Number = r / Math.cos(Math.PI / 8); m.moveTo(x + r, y); for (var i:Number = 1; i <= 8; i++) { var a:Number = i * Math.PI / 4; m.curveTo(x + c * Math.cos(a - Math.PI / 8), y + c * Math.sin(a - Math.PI / 8), x + r * Math.cos(a), y + r * Math.sin(a)); } }
    static function outline(m:MovieClip, shape:Number, more:Number):Void { if (shape == ROUND) disc(m, S / 2, S / 2, S / 2 + more); else SwlPadArt.path(m, -more, -more, S + 2 * more, S + 2 * more, Math.max(2, 5 + more * .7)); } // more: this far outside
    static function line(m:MovieClip, shape:Number, more:Number, thick:Number, col:Number, a:Number):Void { m.lineStyle(thick, col, a); outline(m, shape, more); m.lineStyle(); }
    // Draws only when something has changed.
    function dress(kind:Number, state:Number, colours:Number, top:Boolean, slot:Number):Void { // colours: the ability's colour line; top: elite; slot: from 1, 0 for none
        var k:String = [kind, state, colours, top, slot].join("/"); if (k == look) return; look = k; shape = kind; SwlPadArt.wipe(ground); SwlPadArt.wipe(edge); SwlPadArt.wipe(mark); var g:Object = SwlPadSlot.groundOf(colours); var round:Boolean = kind == ROUND; var known:Boolean = state <= HAVE;
        if (round) { ground.lineStyle(); ground.beginFill(known ? SwlPadArt.KEY : SwlPadArt.CELL, 100); outline(ground, kind, 0); ground.endFill(); }
        else { SwlPadArt.fade(ground, 0, 0, S, S, true, [g.background == undefined ? SwlPadArt.CELL : g.background, g.highlight == undefined ? 0x414141 : g.highlight], [100, 100], [0, 255]); outline(ground, kind, 0); ground.endFill(); }
        art._xscale = art._yscale = round ? 74 : 100; art._x = art._y = round ? S * .13 : 0; var c:Color = new Color(art); if (round) c.setRGB(known ? SwlPadSkillFacts.PASSIVE : 0xB9B9B9); else c.setTransform({ra:100, rb:0, ga:100, gb:0, ba:100, bb:0, aa:100, ab:0}); // the game writes bonuses in one colour, too
        art._alpha = [100, 100, 62, 62, 26][state]; ground._alpha = [100, 100, 62, 62, 34][state];
        if (state == ON) { line(edge, kind, 4, 5, SwlPadArt.LINE, 26); line(edge, kind, 1, 3.5, SwlPadArt.LINE, 100); if (top) line(edge, kind, -1.5, 1.5, SwlPadSkillFacts.ELITE, 100); }
        else line(edge, kind, 0, known ? 2.2 : 1.6, top ? SwlPadSkillFacts.ELITE : known ? 0xB4B4B4 : 0x8C8C8C, state == LOCK ? 45 : known ? 100 : 80);
        num._visible = slot > 0; if (slot > 0) { SwlPadArt.box(mark, -8, -8, 18, 17, 4, SwlPadArt.LINE, 100); SwlPadArt.ring(mark, -8, -8, 18, 17, 4, 1.5, SwlPadArt.GROUND, 70); num.text = String(slot); }
        var x:Number = round ? S - 5 : S - 2; if (state == CAN || state == DEAR) { mark.lineStyle(1.5, SwlPadArt.GROUND, 85); mark.beginFill(state == CAN ? SwlPadArt.GOOD : 0x6A6A6A, 100); disc(mark, x, x, 8.5); mark.endFill(); mark.lineStyle(2.6, state == CAN ? 0x0C2A16 : 0xC4C4C4, 100); mark.moveTo(x - 4.5, x); mark.lineTo(x + 4.5, x); mark.moveTo(x, x - 4.5); mark.lineTo(x, x + 4.5); mark.lineStyle(); } // a plus: something to learn; grey while the points do not suffice
        if (state == LOCK && kind != ROUND) { x = S / 2; SwlPadArt.box(mark, x - 7, x - 1, 14, 11, 2, 0xBDBDBD, 100); mark.lineStyle(2.4, 0xBDBDBD, 100); mark.moveTo(x - 4, x - 1); mark.lineTo(x - 4, x - 4); mark.curveTo(x - 4, x - 9, x, x - 9); mark.curveTo(x + 4, x - 9, x + 4, x - 4); mark.lineTo(x + 4, x - 1); mark.lineStyle(); }
    }
}
