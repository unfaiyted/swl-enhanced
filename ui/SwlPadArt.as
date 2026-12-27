// Drawing helpers. addfonts.py embeds the game's fonts: _StandardFont (regular) and _Headline (heavy).
class SwlPadArt {
    static function path(m:MovieClip, x:Number, y:Number, w:Number, h:Number, r:Number):Void {
        m.moveTo(x + r, y); m.lineTo(x + w - r, y); m.curveTo(x + w, y, x + w, y + r); m.lineTo(x + w, y + h - r); m.curveTo(x + w, y + h, x + w - r, y + h);
        m.lineTo(x + r, y + h); m.curveTo(x, y + h, x, y + h - r); m.lineTo(x, y + r); m.curveTo(x, y, x + r, y);
    }
    static function box(m:MovieClip, x:Number, y:Number, w:Number, h:Number, r:Number, col:Number, a:Number):Void { m.lineStyle(); m.beginFill(col, a); path(m, x, y, w, h, r); m.endFill(); }
    static function ring(m:MovieClip, x:Number, y:Number, w:Number, h:Number, r:Number, t:Number, col:Number, a:Number):Void { m.lineStyle(t, col, a); path(m, x, y, w, h, r); m.lineStyle(); }
    static function circle(m:MovieClip, r:Number, col:Number):Void { m.lineStyle(1.5, col, 70); m.beginFill(col, 18); m.moveTo(r, 0); for (var i:Number = 1; i <= 16; i++) { var a:Number = i * Math.PI / 8; var c:Number = r / Math.cos(Math.PI / 16); m.curveTo(c * Math.cos(a - Math.PI / 16), c * Math.sin(a - Math.PI / 16), r * Math.cos(a), r * Math.sin(a)); } m.endFill(); m.lineStyle(); } // an area on the map
    static function clip(p:MovieClip, n:String):MovieClip { return p.createEmptyMovieClip(n, p.getNextHighestDepth()); }
    // [name, embedFonts, bold]. SAFE is confirmed to draw in the real client; _Headline with embedFonts and no bold is confirmed to draw boxes.
    static var SAFE:Array = ["_StandardFont", true, false]; static var REGULAR:Array = [SAFE, ["_StandardFont", false, false]];
    static var HEAVY:Array = [["_Headline", true, true], ["_Headline", false, false], ["_Headline", false, true], ["Futura Heavy Fix", true, true], ["_StandardFont", false, true], SAFE];
    static var regular:Array = SAFE; static var heavy:Array = SAFE;
    static function style(t:TextField, c:Array, f:TextFormat):Void { f.font = c[0]; f.bold = c[2]; t.embedFonts = c[1]; t.setNewTextFormat(f); }
    static function width(p:MovieClip, c:Array, s:String):Number {
        p.createTextField("probe", 9999, 0, 0, 400, 40); var t:TextField = p["probe"]; var f:TextFormat = new TextFormat(); f.size = 20; style(t, c, f); t.text = s; var w:Number = t.textWidth; t.removeTextField(); return w;
    }
    static function works(p:MovieClip, c:Array):Boolean { return width(p, c, "WWWW") > width(p, c, "iiii") * 1.5; } // a missing font draws the same box for every letter
    static function chooseFonts(p:MovieClip):String {
        var out:String = ""; for (var h:Number = 0; h < 2; h++) {
            var L:Array = h ? HEAVY : REGULAR; var i:Number = 0; while (i < L.length && !works(p, L[i])) i++;
            var c:Array = i < L.length ? L[i] : SAFE; if (h) heavy = c; else regular = c;
            out += (h ? ", heavy " : "regular ") + (i < L.length ? i + " " + c[0] : "NONE") + " (" + Math.round(width(p, c, "WWWW")) + "/" + Math.round(width(p, c, "iiii")) + ")";
        }
        return out;
    }
    static function panel(m:MovieClip, w:Number, h:Number, title:String):Void {
        box(m, 0, 0, w, h, 14, 0x0B0E14, 93); ring(m, 0, 0, w, h, 14, 1.5, 0x9FC7FF, 45); text(m, "head", 22, 12, 300, 18, "left", true, 0xFFFFFF).text = title;
    }
    static function tab(m:MovieClip, n:String, x:Number, y:Number, w:Number, label:String):MovieClip {
        var t:MovieClip = clip(m, n); t._x = x; t._y = y; var hot:MovieClip = clip(t, "hot"); box(hot, 0, 0, w, 25, 7, 0x2F6FC4, 100); text(t, "t", 0, 3, w, 13, "center", true, 0xFFFFFF).text = label; return t;
    }
    static function key(m:MovieClip, n:String, x:Number, y:Number, name:String):MovieClip { var k:MovieClip = clip(m, n); k._x = x; k._y = y; SwlPadHint.icon(k, SwlPadHint.find(name), 16); return k; }
    // A row of tabs with the buttons that go through them drawn at its ends. x and w include those buttons. The result's "ends" are the two pictures.
    static function strip(m:MovieClip, n:String, x:Number, y:Number, w:Number, gap:Number, labels:Array, a:String, b:String):Array {
        var room:Number = 33; var each:Number = (w - 2 * room + gap) / labels.length; var o:Array = []; for (var i:Number = 0; i < labels.length; i++) o.push(tab(m, n + i, x + room + i * each, y, each - gap, labels[i]));
        o["ends"] = [key(m, n + "from", x, y, a == undefined ? "L1" : a), key(m, n + "to", x + w - 28.8, y, b == undefined ? "R1" : b)]; return o;
    }
    static function lit(t:MovieClip, v:Boolean):Void { t.hot._visible = v; t.t._alpha = v ? 100 : 60; }
    static function scale():Number { return Math.max(.7, Math.min(1, Stage["visibleRect"].height / 850)) * SwlPadCfg.num("HUD.MenuSize") / 100; } // of our menus: as large as the game draws its own, never blown up
    static function place(m:MovieClip, w:Number, h:Number):Void { var v:Object = Stage["visibleRect"]; var k:Number = scale(); m._xscale = m._yscale = k * 100; m._x = v.x + (v.width - w * k) / 2; m._y = v.y + Math.max(20, (v.height - h * k) * .3); }
    static function shadow(m:MovieClip, w:Number, h:Number):Void { // soft oval that is fully gone before its edge
        m.lineStyle(); m.beginGradientFill("radial", [0x05070B, 0x05070B, 0x05070B, 0x05070B], [78, 62, 22, 0], [0, 95, 175, 250], {matrixType:"box", x:-w / 2, y:-h / 2, w:w, h:h, r:0});
        m.moveTo(-w / 2, -h / 2); m.lineTo(w / 2, -h / 2); m.lineTo(w / 2, h / 2); m.lineTo(-w / 2, h / 2); m.lineTo(-w / 2, -h / 2); m.endFill();
    }
    static function text(p:MovieClip, n:String, x:Number, y:Number, w:Number, size:Number, align:String, bold:Boolean, col:Number):TextField {
        p.createTextField(n, p.getNextHighestDepth(), x, y, w, size * 1.6);
        var t:TextField = p[n]; var f:TextFormat = new TextFormat(); f.size = size; f.color = col; f.align = align;
        t.selectable = false; style(t, bold ? heavy : regular, f); return t;
    }
    // d-pad arrow (0 up, 1 right, 2 down, 3 left) or PlayStation shape (triangle, circle, cross, square), centred on the clip
    static function glyph(c:MovieClip, face:Boolean, i:Number, k:Number):Void {
        if (!face) { c.lineStyle(); c.beginFill(0xFFFFFF, 90); c.moveTo(0, -4 * k); c.lineTo(4 * k, 3 * k); c.lineTo(-4 * k, 3 * k); c.lineTo(0, -4 * k); c.endFill(); c._rotation = i * 90; return; }
        var w:Number = 1.6 * k;
        if (i == 0) { c.lineStyle(w, 0x40E2A0, 100); c.moveTo(0, -4 * k); c.lineTo(4 * k, 3 * k); c.lineTo(-4 * k, 3 * k); c.lineTo(0, -4 * k); }
        else if (i == 1) { c.lineStyle(w, 0xFF6666, 100); c.moveTo(4 * k, 0); for (var a:Number = 1; a <= 16; a++) c.lineTo(4 * k * Math.cos(a * Math.PI / 8), 4 * k * Math.sin(a * Math.PI / 8)); }
        else if (i == 2) { c.lineStyle(w, 0x8CC0F5, 100); c.moveTo(-3.5 * k, -3.5 * k); c.lineTo(3.5 * k, 3.5 * k); c.moveTo(3.5 * k, -3.5 * k); c.lineTo(-3.5 * k, 3.5 * k); }
        else { c.lineStyle(w, 0xFF85F9, 100); c.moveTo(-3.5 * k, -3.5 * k); c.lineTo(3.5 * k, -3.5 * k); c.lineTo(3.5 * k, 3.5 * k); c.lineTo(-3.5 * k, 3.5 * k); c.lineTo(-3.5 * k, -3.5 * k); }
        c.lineStyle();
    }
}
