// The picture of a controller in three shapes, drawn by us in lines: one in the manner of a PlayStation's, one in that of an Xbox's, and a Steam Deck. No picture and no sign of anybody is in it.
// The middle is 0, 0; about 440 wide and 260 high. Every button is a clip of its own with a bright copy, so that lighting one up draws nothing. For SwlPadDiagram.
class SwlPadDiagramArt {
    static var PS:Number = 0; static var XBOX:Number = 1; static var DECK:Number = 2; static var SCALE:Array = [122, 127, 112];
    // M x y go there, L x y a line, Q cx cy x y a curve. cross, ls, rs: middle and radius; face: middle, how far the four are from it, and their radius; small: Create, and Options at the other side: 0 upright, 1 round, 2 small and round. l1 and l2 are also those at the right, the other way round
    static var SHAPES:Array = [
        {body:"M 0 -74 L 92 -74 Q 100 -84 126 -84 Q 152 -84 162 -66 Q 178 -36 191 20 Q 202 66 200 92 Q 197 122 174 124 Q 154 125 142 104 L 119 63 Q 112 51 98 51 L 0 51 L -98 51 Q -112 51 -119 63 L -142 104 Q -154 125 -174 124 Q -197 122 -200 92 Q -202 66 -191 20 Q -178 -36 -162 -66 Q -152 -84 -126 -84 Q -100 -84 -92 -74 L 0 -74",
            plates:["M -66 -74 L -60 -22 Q -58 -12 -48 -12 L 48 -12 Q 58 -12 60 -22 L 66 -74"],
            l1:"M -164 -72 Q -158 -96 -126 -98 Q -102 -98 -96 -84 L -96 -80 Q -108 -88 -126 -88 Q -150 -88 -160 -68 L -164 -72",
            l2:"M -158 -92 Q -160 -124 -136 -130 Q -112 -132 -106 -120 L -102 -101 Q -114 -104 -128 -103 Q -146 -102 -158 -92",
            cross:[-126, -34, 23], face:[126, -34, 26, 11.5], ls:[-58, 22, 27], rs:[58, 22, 27], small:[-80, -58, 0]},
        {body:"M 0 -80 L 62 -80 Q 78 -87 104 -87 Q 138 -84 150 -62 Q 170 -28 184 24 Q 194 62 192 88 Q 188 118 164 118 Q 148 117 134 98 L 108 66 Q 100 57 86 57 L 0 57 L -86 57 Q -100 57 -108 66 L -134 98 Q -148 117 -164 118 Q -188 118 -192 88 Q -194 62 -184 24 Q -170 -28 -150 -62 Q -138 -84 -104 -87 Q -78 -87 -62 -80 L 0 -80",
            plates:["M -62 -80 Q -46 -62 0 -62 Q 46 -62 62 -80"],
            l1:"M -148 -74 Q -138 -98 -104 -100 Q -78 -100 -66 -84 L -70 -80 Q -82 -90 -104 -90 Q -132 -88 -144 -70 L -148 -74",
            l2:"M -140 -94 Q -142 -126 -118 -132 Q -94 -134 -88 -121 L -84 -103 Q -94 -106 -108 -105 Q -126 -104 -140 -94",
            cross:[-52, 24, 23], face:[104, -34, 25, 11.5], ls:[-104, -34, 27], rs:[52, 24, 27], small:[-26, -34, 1]},
        {body:"M 0 -82 L 178 -82 Q 214 -82 219 -46 Q 225 2 219 48 Q 213 88 182 88 L 0 88 L -182 88 Q -213 88 -219 48 Q -225 2 -219 -46 Q -214 -82 -178 -82 L 0 -82",
            plates:["M -98 -64 L 98 -64 Q 102 -64 102 -60 L 102 62 Q 102 66 98 66 L -98 66 Q -102 66 -102 62 L -102 -60 Q -102 -64 -98 -64",
                "M -166 22 L -124 22 Q -118 22 -118 28 L -118 66 Q -118 72 -124 72 L -166 72 Q -172 72 -172 66 L -172 28 Q -172 22 -166 22",
                "M 166 22 L 124 22 Q 118 22 118 28 L 118 66 Q 118 72 124 72 L 166 72 Q 172 72 172 66 L 172 28 Q 172 22 166 22"],
            l1:"M -206 -78 Q -198 -96 -172 -96 L -128 -96 L -128 -86 L -172 -86 Q -192 -86 -202 -70 L -206 -78",
            l2:"M -198 -94 Q -196 -120 -170 -122 L -140 -122 L -136 -101 L -172 -101 Q -188 -101 -198 -94",
            cross:[-188, -32, 18], face:[187, -32, 18.5, 9.5], ls:[-135, -26, 20], rs:[135, -26, 20], small:[-160, -62, 2]}];
    var mc:MovieClip; var shape:Number; var parts:Object; // parts: by the names of SwlPadDiagramFacts {mc, cold, hot, x, y (where its line ends), box}
    var step:Number; var done:Boolean;
    function SwlPadDiagramArt(p:MovieClip, n:String, kind:Number) { mc = SwlPadArt.clip(p, n); mc.steady = true; shape = kind; parts = {}; step = 0; done = false; }
    function more():Void { // the next piece of it, about a millisecond or two each in the client: all at once would be a hitch
        var S:Object = SHAPES[shape]; var i:Number = step++; var k:Number; var c:MovieClip;
        if (i < 2) { var d:Number = i ? -1 : 1; var at:Number = shape == DECK ? 158 : shape == XBOX ? 112 : 132; shoulder(i ? "RT" : "LT", S.l2, d, -at - 4, shape == DECK ? -112 : -118); shoulder(i ? "RB" : "LB", S.l1, d, -at - (shape == DECK ? 0 : 12), shape == DECK ? -91 : -93); }
        else if (i == 2) { var b:MovieClip = SwlPadArt.clip(mc, "body"); b.lineStyle(1.6, SwlPadArt.LINE, 55); b.beginGradientFill("linear", [0x4A4A4A, 0x262626], [100, 100], [0, 255], {matrixType:"box", x:-200, y:-90, w:400, h:210, r:Math.PI / 2}); line(b, S.body, 1); b.endFill();
            for (k = 0; k < S.plates.length; k++) { var g:MovieClip = SwlPadArt.clip(b, "plate" + k); g.lineStyle(1, SwlPadArt.LINE, 32); g.beginFill(0x1B1B1B, 100); line(g, S.plates[k], 1); g.endFill(); } }
        else if (i == 3) { if (shape == PS) { var t:Object = part("Touch", 0, -30); for (k = 0; k < 2; k++) { c = k ? t.hot : t.cold; c.lineStyle(k ? 2.5 : 1, k ? SwlPadArt.GOLD : SwlPadArt.LINE, k ? 100 : 40); c.beginFill(k ? 0x4A4330 : 0x303030, 100); line(c, S.plates[0] + " L -66 -74", 1); c.endFill(); } } cross(S.cross); }
        else if (i == 4) { stick("L3", S.ls); stick("R3", S.rs); }
        else if (i == 5 || i == 6) { var F:Array = S.face; var N:Array = ["Y", "B", "A", "X"]; var X:Array = [0, 1, 0, -1]; var Y:Array = [-1, 0, 1, 0]; for (k = i == 5 ? 0 : 2; k < (i == 5 ? 2 : 4); k++) { var o:Object = part(N[k], F[0] + X[k] * F[2], F[1] + Y[k] * F[2]); round(o, F[3], 0x0A0C10); SwlPadArt.glyph(at_(o, "sign"), true, k, F[3] / 8.6); } }
        else { for (var h:Number = 0; h < 2; h++) { var s:Object = part(h ? "Start" : "Back", h ? -S.small[0] : S.small[0], S.small[1]); if (S.small[2]) { round(s, S.small[2] == 1 ? 8 : 6.5, 0x3A3A3A); small(at_(s, "sign"), h == 1, S.small[2] == 1 ? 1 : .8); } else for (k = 0; k < 2; k++) { c = k ? s.hot : s.cold; SwlPadArt.box(c, -4, -9, 8, 18, 4, 0x3A3A3A, 100); SwlPadArt.ring(c, -4, -9, 8, 18, 4, k ? 2.5 : 1.2, k ? SwlPadArt.GOLD : SwlPadArt.LINE, k ? 100 : 55); } } done = true; }
    }
    static function line(c:MovieClip, s:String, d:Number):Void { // d -1: the other way round
        var t:Array = s.split(" "); var i:Number = 0; while (i < t.length) { var w:String = t[i++]; var x:Number = Number(t[i++]) * d; var y:Number = Number(t[i++]); if (w == "M") c.moveTo(x, y); else if (w == "L") c.lineTo(x, y); else { c.curveTo(x, y, Number(t[i]) * d, Number(t[i + 1])); i += 2; } }
    }
    function part(n:String, x:Number, y:Number):Object { var m:MovieClip = SwlPadArt.clip(mc, "p" + n); m._x = x; m._y = y; var o:Object = {mc:m, cold:SwlPadArt.clip(m, "cold"), hot:SwlPadArt.clip(m, "hot"), x:x, y:y, r:0}; o.hot._visible = false; parts[n] = o; if (n == "Touch" || n.charAt(1) == "T" || n.charAt(1) == "B") { o.cold._x = o.hot._x = -x; o.cold._y = o.hot._y = -y; } return o; } // those drawn from a path have its places
    static function at_(o:Object, n:String):MovieClip { return SwlPadArt.clip(o.mc, n); }
    function shoulder(n:String, s:String, d:Number, x:Number, y:Number):Void { var o:Object = part(n, x * d, y); for (var k:Number = 0; k < 2; k++) { var c:MovieClip = k ? o.hot : o.cold; c.lineStyle(k ? 2.5 : 1.3, k ? SwlPadArt.GOLD : SwlPadArt.LINE, k ? 100 : 55); c.beginFill(k ? 0x6A5A2A : 0x3A3A3A, 100); line(c, s, d); c.endFill(); } }
    static function round(o:Object, r:Number, col:Number):Void { o.r = r; for (var k:Number = 0; k < 2; k++) { var c:MovieClip = k ? o.hot : o.cold; SwlPadArt.circle(c, r, col, 100, 0, 0); SwlPadArt.circle(c, k ? r + .8 : r, k ? SwlPadArt.GOLD : SwlPadArt.LINE, 0, k ? 2.5 : 1.2, k ? 100 : 50); } }
    function stick(n:String, a:Array):Void { var o:Object = part(n, a[0], a[1]); o.r = a[2]; for (var k:Number = 0; k < 2; k++) { var c:MovieClip = k ? o.hot : o.cold; SwlPadArt.circle(c, a[2], 0x151515, 100, 0, 0); SwlPadArt.circle(c, a[2], k ? SwlPadArt.GOLD : SwlPadArt.LINE, 0, k ? 2.5 : 1.2, k ? 100 : 50); SwlPadArt.circle(c, a[2] * .7, k ? 0x6A5A2A : 0x3E3E3E, 100, 0, 0); SwlPadArt.circle(c, a[2] * .7, SwlPadArt.LINE, 0, 1, 45); } }
    function cross(a:Array):Void { // four arms, each a button
        var r:Number = a[2]; var w:Number = r * .36; var N:Array = ["DpadUp", "DpadRight", "DpadDown", "DpadLeft"]; var under:MovieClip = SwlPadArt.clip(mc, "cross"); under._x = a[0]; under._y = a[1]; SwlPadArt.circle(under, r * 1.28, 0x1E1E1E, 100, 0, 0); SwlPadArt.box(under, -w, -w, 2 * w, 2 * w, 0, 0x555555, 100);
        for (var i:Number = 0; i < 4; i++) { var o:Object = part(N[i], a[0] + [0, 1, 0, -1][i] * r * .78, a[1] + [-1, 0, 1, 0][i] * r * .78); for (var k:Number = 0; k < 2; k++) { var c:MovieClip = k ? o.hot : o.cold; c._rotation = i * 90; c.lineStyle(k ? 2 : 1.2, k ? SwlPadArt.GOLD : SwlPadArt.LINE, k ? 100 : 50); c.beginFill(k ? 0x6A5A2A : 0x555555, 100); c.moveTo(-w, r * .78 - w); c.lineTo(-w, -r * .22 + 1.5); c.curveTo(-w, -r * .22, -w + 1.5, -r * .22); c.lineTo(w - 1.5, -r * .22); c.curveTo(w, -r * .22, w, -r * .22 + 1.5); c.lineTo(w, r * .78 - w); c.lineTo(0, r * .78); c.lineTo(-w, r * .78 - w); c.endFill(); c.lineStyle(); } }
    }
    static function small(c:MovieClip, menu:Boolean, k:Number):Void { if (menu) { for (var q:Number = -1; q < 2; q++) SwlPadArt.box(c, -3.5 * k, q * 2.6 * k - .6, 7 * k, 1.2, 0, 0xFFFFFF, 90); return; } SwlPadArt.ring(c, -3.5 * k, -3 * k, 5 * k, 4 * k, 0, 1, 0xFFFFFF, 90); SwlPadArt.ring(c, -1.5 * k, -1 * k, 5 * k, 4 * k, 0, 1, 0xFFFFFF, 90); }
    function light(n:String, v:Boolean):Void { var o:Object = parts[n]; if (o != undefined && o.hot._visible != v) { o.hot._visible = v; o.cold._visible = !v; } }
    function dim(n:String, v:Boolean):Void { var o:Object = parts[n]; if (o != undefined) o.mc._alpha = v ? 45 : 100; }
}
