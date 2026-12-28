// Drawing helpers, in the look of the game's own windows; docs/style.md has the measurements. Everything is drawn once and then only shown, hidden or scaled.
// addfonts.py embeds the game's fonts: _StandardFont (regular) and _Headline (heavy).
class SwlPadArt {
    // ---- colours: the only place for them ----
    static var TEXT:Number = 0xFFFFFF; static var SOFT:Number = 0xD2D2D2; static var FAINT:Number = 0xAAAAAA; static var OFF:Number = 0x808080; // text: normal, long texts and help, side notes, not available
    static var GOLD:Number = 0xFFD24A; static var COIN:Number = 0xFFD98A; static var BAD:Number = 0xFF8A7A; static var GOOD:Number = 0x9BE3B0; // the cursor and questions, amounts, refused, done
    static var GROUND:Number = 0x000000; static var LINE:Number = 0xFFFFFF; static var CELL:Number = 0x1C1C1C; static var PANE:Number = 0x2C2C2C; static var KEY:Number = 0x3A3A3A; static var THUMB:Number = 0xDBDBDB; static var TRACK:Number = 0x444444;
    static var TAB:Array = [0x5D5D5D, 0x464646]; static var TABON:Array = [0x868686, 0x646464]; static var RULE:Number = 0x656565; static var CLEAR:Number = 88; // of a window, in percent; the game has 80, ours carry more text
    // The blue-greys our screens were first written with. They still come in as numbers, so they are turned into the game's greys here.
    static var OLD:Array = [0xE6EDF7, TEXT, 0xD3DCE8, SOFT, 0xC4D0E0, SOFT, 0xB4C2D6, SOFT, 0x9FB2CC, SOFT, 0x9FB0C4, FAINT, 0x8FA3BD, FAINT, 0x76839A, OFF, 0x9FC7FF, TEXT, 0x0B0E14, GROUND, 0x141B27, 0x101010, 0x1A212D, CELL, 0x2B3442, KEY, 0x2A3548, KEY, 0x75849A, 0x7A7A7A, 0x27415F, KEY, 0x2F6FC4, 0x646464];
    static var now:Object;
    static function tone(c:Number):Number { if (now == undefined) { now = {}; for (var i:Number = 0; i < OLD.length; i += 2) now[OLD[i]] = OLD[i + 1]; } return now[c] == undefined ? c : now[c]; }

    static function path(m:MovieClip, x:Number, y:Number, w:Number, h:Number, r:Number):Void {
        m.moveTo(x + r, y); m.lineTo(x + w - r, y); m.curveTo(x + w, y, x + w, y + r); m.lineTo(x + w, y + h - r); m.curveTo(x + w, y + h, x + w - r, y + h);
        m.lineTo(x + r, y + h); m.curveTo(x, y + h, x, y + h - r); m.lineTo(x, y + r); m.curveTo(x, y, x + r, y);
    }
    static function box(m:MovieClip, x:Number, y:Number, w:Number, h:Number, r:Number, col:Number, a:Number):Void {
        // these colours have always meant a certain part of a window, so they get that part's look
        if ((col == 0x27415F || col == 0x2F6FC4) && w > h * 1.3) { chosen(m, x, y, w, h, a); return; } if (col == 0x1A212D && w > h * 1.3) { plate(m, x, y, w, h, r, a); return; }
        if (col == 0x0B0E14 && w > 60) { glass(m, x, y, w, h, Math.min(r, 6), a); return; } if (col == 0x9FC7FF && Math.min(w, h) <= 1) { rule(m, x, y, w, h, a * 1.6); return; } if (col == 0x9FC7FF && h == 100) { col = THUMB; a = 85; }
        m.lineStyle(); m.beginFill(tone(col), a); path(m, x, y, w, h, r); m.endFill();
    }
    static function ring(m:MovieClip, x:Number, y:Number, w:Number, h:Number, r:Number, t:Number, col:Number, a:Number):Void { m.lineStyle(t, tone(col), a); path(m, x, y, w, h, r); m.lineStyle(); }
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
    // ---- the parts of a window ----
    static function cap(m:MovieClip, x:Number, y:Number, w:Number, h:Number, r:Number):Void { m.moveTo(x, y + h); m.lineTo(x, y + r); m.curveTo(x, y, x + r, y); m.lineTo(x + w - r, y); m.curveTo(x + w, y, x + w, y + r); m.lineTo(x + w, y + h); m.lineTo(x, y + h); } // round at the top only
    static function fade(m:MovieClip, x:Number, y:Number, w:Number, h:Number, down:Boolean, cols:Array, alphas:Array, stops:Array):Void { m.lineStyle(); m.beginGradientFill("linear", cols, alphas, stops, {matrixType:"box", x:x, y:y, w:w, h:h, r:down ? Math.PI / 2 : 0}); } // begin a fill; the caller draws the outline and ends it
    static function wash(m:MovieClip, x:Number, y:Number, w:Number, h:Number, a:Number, b:Number, down:Boolean):Void { fade(m, x, y, w, h, down, [LINE, LINE], [a, b], [0, 255]); path(m, x, y, w, h, 0); m.endFill(); } // white from a to b percent
    static function rule(m:MovieClip, x:Number, y:Number, w:Number, h:Number, a:Number):Void { fade(m, x, y, w, h, h > w, [LINE, LINE, LINE], [0, Math.min(100, a), 0], [0, 128, 255]); path(m, x, y, w, h, 0); m.endFill(); } // a hairline that is gone at both ends
    static function glass(m:MovieClip, x:Number, y:Number, w:Number, h:Number, r:Number, a:Number):Void { // the ground of every window: black, lighter at the top, with a hairline around it and a soft shadow
        if (h > 100) for (var i:Number = 1; i < 4; i++) ring(m, x - i * 1.5, y - i * 1.5, w + i * 3, h + i * 3, r + i * 1.5, 3, 0, 30 - i * 8);
        m.lineStyle(); m.beginFill(GROUND, a); path(m, x, y, w, h, r); m.endFill();
        var g:Number = Math.min(66, h * .6); fade(m, x, y, w, g, true, [LINE, LINE], [h > 100 ? 22 : 16, 0], [0, 255]); cap(m, x, y, w, g, r); m.endFill(); ring(m, x + .5, y + .5, w - 1, h - 1, r, 1, LINE, 26);
    }
    static function panel(m:MovieClip, w:Number, h:Number, title:String):Void { glass(m, 0, 0, w, h, 6, CLEAR); rule(m, 14, 39, w - 28, 1, 55); text(m, "head", 22, 11, 300, 18, "left", false, TEXT).text = title; }
    static function heading(m:MovieClip, n:String, x:Number, y:Number, w:Number, label:String):TextField { // of a part of a window, 22 high: a ground that runs out to the right between two hairlines
        wash(m, x, y, w, 22, 29, 0); wash(m, x, y, w, 1, 75, 0); wash(m, x, y + 21, w, 1, 75, 0); var t:TextField = text(m, n, x + 5, y, w - 10, 14, "left", false, TEXT); t.text = label; return t;
    }
    static function group(m:MovieClip, x:Number, y:Number, w:Number, h:Number):Void { // a box around things that belong together: a solid ground a little lighter than the window. No white gradient here, long texts stand on it
        box(m, x, y, w, h, 5, PANE, 95); ring(m, x + .5, y + .5, w - 1, h - 1, 5, 1, LINE, 22);
    }
    static function plate(m:MovieClip, x:Number, y:Number, w:Number, h:Number, r:Number, a:Number):Void { // a button at rest: light at its left, running out to the right
        r = Math.min(r, 3); fade(m, x, y, w, h, false, [LINE, LINE], [.24 * a, .05 * a], [0, 255]); path(m, x, y, w, h, r); m.endFill(); wash(m, x, y, w, 1, .6 * a, .12 * a); wash(m, x, y + h - 1, w, 1, .6 * a, .12 * a); wash(m, x, y + 1, 1, h - 2, .6 * a, .6 * a, true);
    }
    static function chosen(m:MovieClip, x:Number, y:Number, w:Number, h:Number, a:Number):Void { // where the cursor is, for rows and buttons. Brighter than the game's own, as there is no mouse pointer to show the place
        m.lineStyle(); m.beginFill(GROUND, .7 * a); path(m, x, y, w, h, 0); m.endFill(); /* the same over any ground */ fade(m, x, y, w, h, false, [LINE, LINE], [.34 * a, .26 * a], [0, 255]); path(m, x, y, w, h, 0); m.endFill(); wash(m, x, y, w, 1, .75 * a, .3 * a); wash(m, x, y + h - 1, w, 1, .75 * a, .3 * a); m.beginFill(GOLD, a); path(m, x, y, 3, h, 0); m.endFill();
    }
    // A button, used like a tab: lit(b, true) is the cursor on it, able(b, false) greys it out, b.t is its text.
    static function button(p:MovieClip, n:String, x:Number, y:Number, w:Number, h:Number, label:String):MovieClip { var b:MovieClip = clip(p, n); b._x = x; b._y = y; plate(b, 0, 0, w, h, 3, 100); var hot:MovieClip = clip(b, "hot"); chosen(hot, 0, 0, w, h, 100); hot._visible = false; text(b, "t", 4, (h - 21) / 2 - 1, w - 8, 14, "center", false, TEXT).text = label; return b; }
    static function able(b:MovieClip, v:Boolean):Void { b._alpha = v ? 100 : 55; }
    // The place in a long list: a thin bar on a dark one. place it with slide().
    static function scroller(p:MovieClip, n:String, x:Number, y:Number, h:Number):MovieClip { var s:MovieClip = clip(p, n); s._x = x; s._y = y; s.high = 0; box(clip(s, "track"), 0, 0, 4, 100, 0, TRACK, 80); box(clip(s, "thumb"), 0, 0, 4, 100, 0, THUMB, 100); slide(s, 0, 1, 1, h); return s; }
    static function slide(s:MovieClip, first:Number, seen:Number, all:Number, h:Number):Void { if (h != undefined && h != s.high) { s.high = h; s.track._yscale = h; } s._visible = all > seen; if (!s._visible) return; s.thumb._yscale = s.high * seen / all; s.thumb._y = s.high * first / all; }
    // Puts a text into a field, cut to its width with dots. The results are kept, as measuring is slow; font and size belong to what they are kept under.
    static var cuts:Object = {}; static var held:Number = 0;
    static function short(t:TextField, s:String, room:Number):Void {
        t.text = s; if (room == undefined) room = t._width - 5; if (!(t.textWidth > room)) return; var f:TextFormat = t.getTextFormat(); var k:String = Math.round(room) + "/" + f.size + f.font + s; var c:String = cuts[k];
        if (c == undefined) { if (held++ > 600) { cuts = {}; held = 0; } c = s; while (t.textWidth > room && c.length > 1) { c = c.substr(0, c.length - 1); t.text = c + "..."; } while (c.charAt(c.length - 1) == " ") c = c.substr(0, c.length - 1); cuts[k] = c += "..."; } t.text = c;
    }
    static function appear(m:MovieClip):Void { // a quick fade in; the game's own windows are simply there, so this is short
        m._alpha = 25; var at:Number = getTimer(); var f:MovieClip = m.createEmptyMovieClip("fadein", -9); f.onEnterFrame = function() { var a:Number = 25 + (getTimer() - at) * .7; m._alpha = a < 100 ? a : 100; if (!(a < 100)) delete this.onEnterFrame; }; // depth below zero: getNextHighestDepth does not see it. Such a clip cannot be removed, so it stays, empty
    }

    static function tab(m:MovieClip, n:String, x:Number, y:Number, w:Number, label:String):MovieClip {
        var t:MovieClip = clip(m, n); t._x = x; t._y = y; for (var i:Number = 0; i < 2; i++) { var g:MovieClip = clip(t, i ? "hot" : "cold"); fade(g, 0, 0, w, 25, true, i ? TABON : TAB, i ? [100, 100] : [75, 75], [0, 255]); cap(g, 0, 0, w, 25, 4); g.endFill(); if (i) wash(g, 4, 0, w - 8, 1, 70, 70); }
        text(t, "t", 0, 3, w, 13, "center", false, TEXT).text = label; return t;
    }
    static function key(m:MovieClip, n:String, x:Number, y:Number, name:String):MovieClip { var k:MovieClip = clip(m, n); k._x = x; k._y = y; SwlPadHint.icon(k, SwlPadHint.find(name), 16); return k; }
    // A row of tabs with the buttons that go through them drawn at its ends. x and w include those buttons. The result's "ends" are the two pictures.
    static function strip(m:MovieClip, n:String, x:Number, y:Number, w:Number, gap:Number, labels:Array, a:String, b:String):Array {
        var room:Number = 33; var each:Number = (w - 2 * room + gap) / labels.length; var o:Array = []; o["base"] = clip(m, n + "base"); box(o["base"], x + room, y + 25, w - 2 * room, 1, 0, RULE, 100); for (var i:Number = 0; i < labels.length; i++) o.push(tab(m, n + i, x + room + i * each, y, each - gap, labels[i]));
        o["ends"] = [key(m, n + "from", x, y, a == undefined ? "L1" : a), key(m, n + "to", x + w - 28.8, y, b == undefined ? "R1" : b)]; return o;
    }
    static function lit(t:MovieClip, v:Boolean):Void { t.hot._visible = v; t.t._alpha = v ? 100 : 72; }
    static function scale():Number { return Math.max(.7, Math.min(1, Stage["visibleRect"].height / 850)) * SwlPadCfg.num("HUD.MenuSize") / 100; } // of our menus: as large as the game draws its own, never blown up
    static function place(m:MovieClip, w:Number, h:Number):Void { var v:Object = Stage["visibleRect"]; var k:Number = scale(); m._xscale = m._yscale = k * 100; m._x = v.x + (v.width - w * k) / 2; m._y = v.y + Math.max(20, (v.height - h * k) * .3); appear(m); }
    // Darkness behind a text that stands on the scenery: a percent inside x, y, w, h and gone r further out on all sides, so that it is no box. Lines of text about r apart flow into one.
    static function shade(m:MovieClip, x:Number, y:Number, w:Number, h:Number, r:Number, a:Number):Void {
        var C:Array = [GROUND, GROUND]; var D:Array = [0, 255]; if (h > 0) { m.lineStyle(); m.beginFill(GROUND, a); path(m, x, y, w, h, 0); m.endFill(); }
        for (var i:Number = 0; i < 2; i++) { var up:Number = i ? y + h : y - r; fade(m, x, up, w, r, true, C, i ? [a, 0] : [0, a], D); path(m, x, up, w, r, 0); m.endFill(); var at:Number = i ? x + w : x - r; if (h > 0) { fade(m, at, y, r, h, false, C, i ? [a, 0] : [0, a], D); path(m, at, y, r, h, 0); m.endFill(); }
            for (var k:Number = 0; k < 2; k++) { m.beginGradientFill("radial", C, [a, 0], D, {matrixType:"box", x:(i ? x + w : x) - r, y:(k ? y + h : y) - r, w:2 * r, h:2 * r, r:0}); path(m, at, k ? y + h : y - r, r, r, 0); m.endFill(); } }
    }
    static function shadow(m:MovieClip, w:Number, h:Number):Void { // soft oval that is fully gone before its edge
        m.lineStyle(); m.beginGradientFill("radial", [0x05070B, 0x05070B, 0x05070B, 0x05070B], [78, 62, 22, 0], [0, 95, 175, 250], {matrixType:"box", x:-w / 2, y:-h / 2, w:w, h:h, r:0});
        m.moveTo(-w / 2, -h / 2); m.lineTo(w / 2, -h / 2); m.lineTo(w / 2, h / 2); m.lineTo(-w / 2, h / 2); m.lineTo(-w / 2, -h / 2); m.endFill();
    }
    static function text(p:MovieClip, n:String, x:Number, y:Number, w:Number, size:Number, align:String, bold:Boolean, col:Number):TextField {
        p.createTextField(n, p.getNextHighestDepth(), x, y, w, size * 1.6);
        var t:TextField = p[n]; var f:TextFormat = new TextFormat(); f.size = size; f.color = tone(col); f.align = align;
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
