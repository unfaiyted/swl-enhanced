// Drawing helpers, in the look of the game's own windows; docs/style.md has the measurements. Everything is drawn once and then only shown, hidden or scaled.
// addfonts.py embeds the game's fonts: _StandardFont (regular) and _Headline (heavy).
class SwlPadArt {
    // ---- colours: the only place for them ----
    static var TEXT:Number = 0xFFFFFF; static var SOFT:Number = 0xD2D2D2; static var FAINT:Number = 0xAAAAAA; static var OFF:Number = 0x808080; // text: normal, long texts and help, side notes, not available
    static var GOLD:Number = 0xFFD24A; static var COIN:Number = 0xFFD98A; static var BAD:Number = 0xFF8A7A; static var GOOD:Number = 0x9BE3B0; // the cursor and questions, amounts, refused, done
    static var GROUND:Number = 0x000000; static var LINE:Number = 0xFFFFFF; static var CELL:Number = 0x1C1C1C; static var PANE:Number = 0x2C2C2C; static var KEY:Number = 0x3A3A3A; static var THUMB:Number = 0xDBDBDB; static var TRACK:Number = 0x444444;
    static var TAB:Array = [0x5D5D5D, 0x464646]; static var TABON:Array = [0x868686, 0x646464]; static var RULE:Number = 0x656565; static var CLEAR:Number = 88; // of a window, in percent; the game has 80, ours carry more text
    static var BAR:Array = [0x0375BE, 0x36ACEA]; static var FULL:Array = [0x3E8F5E, 0x9BE3B0]; static var BUZZ:Array = [0x0375BE, 0x02548A]; static var FILTH:Array = [0x66731A, 0x434C10]; static var MURK:Number = 0xCDD3B4; // how far one is, in the blue of the game's achievements, and all of it done; found lore of its two sides, dark enough for white letters; long texts of the second side
    // The blue-greys our screens were first written with. They still come in as numbers, so they are turned into the game's greys here.
    static var OLD:Array = [0xE6EDF7, TEXT, 0xD3DCE8, SOFT, 0xC4D0E0, SOFT, 0xB4C2D6, SOFT, 0x9FB2CC, SOFT, 0x9FB0C4, FAINT, 0x8FA3BD, FAINT, 0x76839A, OFF, 0x9FC7FF, TEXT, 0x0B0E14, GROUND, 0x141B27, 0x101010, 0x1A212D, CELL, 0x2B3442, KEY, 0x2A3548, KEY, 0x75849A, 0x7A7A7A, 0x27415F, KEY, 0x2F6FC4, 0x646464];
    static var now:Object;
    static function tone(c:Number):Number { if (now == undefined) { now = {}; for (var i:Number = 0; i < OLD.length; i += 2) now[OLD[i]] = OLD[i + 1]; } return now[c] == undefined ? c : now[c]; }

    // The client does not blend two fills of one clip: where they overlap, the later one takes the place of the earlier. A thin white over a dark ground is then a thin white over the scenery.
    // So whatever can be seen through and comes after something else in a clip goes into a second one, right above its drawing and below all of its children. What draws by itself has to do the same, see sheet().
    static function sheet(m:MovieClip, a:Number):MovieClip { // the clip to draw the next fill of m in; a: how solid it is
        if (m.over_) return m["ink"]; if (!m.inked || a > 94) { m.inked = true; return m; } if (m["ink"] == undefined) m.createEmptyMovieClip("ink", -15000); m.over_ = true; return m["ink"];
    }
    static function wipe(m:MovieClip):Void { m.clear(); m["ink"].clear(); m.inked = m.over_ = false; } // instead of m.clear(): such a clip below zero cannot be removed, so it stays, empty
    static function mix(a:Number, b:Number):Number { return 100 - (100 - a) * (100 - b) / 100; } // white of a percent on black of b percent, as one fill: how solid it is
    static function grey(a:Number, b:Number):Number { var c:Number = Math.round(255 * a / mix(a, b)); return c << 16 | c << 8 | c; } // and its colour
    static function path(m:MovieClip, x:Number, y:Number, w:Number, h:Number, r:Number):Void {
        m.moveTo(x + r, y); m.lineTo(x + w - r, y); m.curveTo(x + w, y, x + w, y + r); m.lineTo(x + w, y + h - r); m.curveTo(x + w, y + h, x + w - r, y + h);
        m.lineTo(x + r, y + h); m.curveTo(x, y + h, x, y + h - r); m.lineTo(x, y + r); m.curveTo(x, y, x + r, y);
    }
    static function box(m:MovieClip, x:Number, y:Number, w:Number, h:Number, r:Number, col:Number, a:Number):Void {
        // these colours have always meant a certain part of a window, so they get that part's look
        if ((col == 0x27415F || col == 0x2F6FC4) && w > h * 1.3) { chosen(m, x, y, w, h, a); return; } if (col == 0x1A212D && w > h * 1.3) { plate(m, x, y, w, h, r, a); return; }
        if (col == 0x0B0E14 && w > 60) { glass(m, x, y, w, h, Math.min(r, 6), a); return; } if (col == 0x9FC7FF && Math.min(w, h) <= 1) { rule(m, x, y, w, h, a * 1.6); return; } if (col == 0x9FC7FF && h == 100) { col = THUMB; a = 85; }
        m = sheet(m, a); m.lineStyle(); m.beginFill(tone(col), a); path(m, x, y, w, h, r); m.endFill();
    }
    static function ring(m:MovieClip, x:Number, y:Number, w:Number, h:Number, r:Number, t:Number, col:Number, a:Number):Void { if (m.over_) m = m["ink"]; m.lineStyle(t, tone(col), a); path(m, x, y, w, h, r); m.lineStyle(); }
    static function circle(m:MovieClip, r:Number, col:Number, fill:Number, t:Number, a_:Number):Void { m.lineStyle(t, col, a_); if (fill) m.beginFill(col, fill); m.moveTo(r, 0); for (var i:Number = 1; i <= 16; i++) { var a:Number = i * Math.PI / 8; var c:Number = r / Math.cos(Math.PI / 16); m.curveTo(c * Math.cos(a - Math.PI / 16), c * Math.sin(a - Math.PI / 16), r * Math.cos(a), r * Math.sin(a)); } if (fill) m.endFill(); m.lineStyle(); } // an area on the map; box() is not round enough for one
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
    static function fade(m:MovieClip, x:Number, y:Number, w:Number, h:Number, down:Boolean, cols:Array, alphas:Array, stops:Array):MovieClip { m = sheet(m, alphas[0] > 94 && alphas[alphas.length - 1] > 94 ? 100 : 0); m.lineStyle(); m.beginGradientFill("linear", cols, alphas, stops, {matrixType:"box", x:x, y:y, w:w, h:h, r:down ? Math.PI / 2 : 0}); return m; } // begin a fill; the caller draws the outline and ends it, in the clip this gives back
    static function wash(m:MovieClip, x:Number, y:Number, w:Number, h:Number, a:Number, b:Number, down:Boolean):Void { m = fade(m, x, y, w, h, down, [LINE, LINE], [a, b], [0, 255]); path(m, x, y, w, h, 0); m.endFill(); } // white from a to b percent
    static function rule(m:MovieClip, x:Number, y:Number, w:Number, h:Number, a:Number):Void { m = fade(m, x, y, w, h, h > w, [LINE, LINE, LINE], [0, Math.min(100, a), 0], [0, 128, 255]); path(m, x, y, w, h, 0); m.endFill(); } // a hairline that is gone at both ends
    static function glass(m:MovieClip, x:Number, y:Number, w:Number, h:Number, r:Number, a:Number, tint:Number):Void { // the ground of every window: black, lighter at the top, with a hairline around it and a soft shadow. tint: how far down the light reaches
        if (h > 100) for (var i:Number = 1; i < 4; i++) ring(m, x - i * 1.5, y - i * 1.5, w + i * 3, h + i * 3, r + i * 1.5, 3, 0, 30 - i * 8);
        var b:Number = h > 100 ? 22 : 10; var at:Number = 255 * Math.min(tint == undefined ? 60 : tint, h * .6) / h; var g:MovieClip = fade(m, x, y, w, h, true, [grey(b, a), GROUND, GROUND], [mix(b, a), a, a], [0, at, 255]); path(g, x, y, w, h, r); g.endFill(); ring(m, x + .5, y + .5, w - 1, h - 1, r, 1, LINE, 26); // one fill, see sheet()
    }
    static function panel(m:MovieClip, w:Number, h:Number, title:String):Void { glass(m, 0, 0, w, h, 6, CLEAR, 39); rule(m, 14, 39, w - 28, 1, 55); label(text(m, "head", 22, 11, 300, 18, "left", false, TEXT), title); } // the light ends at the line: what is below stands on an even ground
    static function heading(m:MovieClip, n:String, x:Number, y:Number, w:Number, label:String):TextField { // of a part of a window, 22 high: a ground that runs out to the right between two hairlines
        var g:MovieClip = clip(m, n + "under"); /* a clip of its own: it may stand on a group's box */ wash(g, x, y, w, 22, 29, 0); wash(g, x, y, w, 1, 75, 0); wash(g, x, y + 21, w, 1, 75, 0); var t:TextField = text(m, n, x + 5, y, w - 10, 14, "left", false, TEXT); SwlPadArt.label(t, label); return t;
    }
    static function group(m:MovieClip, x:Number, y:Number, w:Number, h:Number):Void { // a box around things that belong together: a solid ground a little lighter than the window. No white gradient here, long texts stand on it
        box(m, x, y, w, h, 5, PANE, 95); ring(m, x + .5, y + .5, w - 1, h - 1, 5, 1, LINE, 22);
    }
    static function plate(m:MovieClip, x:Number, y:Number, w:Number, h:Number, r:Number, a:Number):Void { // a button at rest: light at its left, running out to the right
        r = Math.min(r, 3); var g:MovieClip = fade(m, x, y, w, h, false, [LINE, LINE], [.24 * a, .05 * a], [0, 255]); path(g, x, y, w, h, r); g.endFill(); wash(m, x, y, w, 1, .6 * a, .12 * a); wash(m, x, y + h - 1, w, 1, .6 * a, .12 * a); wash(m, x, y + 1, 1, h - 2, .6 * a, .6 * a, true);
    }
    static function chosen(m:MovieClip, x:Number, y:Number, w:Number, h:Number, a:Number):Void { // where the cursor is, for rows and buttons. Brighter than the game's own, as there is no mouse pointer to show the place
        var g:MovieClip = fade(m, x, y, w, h, false, [grey(.31 * a, .7 * a), grey(.21 * a, .7 * a)], [mix(.31 * a, .7 * a), mix(.21 * a, .7 * a)], [0, 255]); path(g, x, y, w, h, 0); g.endFill(); /* white on black, the same over any ground */ wash(m, x, y, w, 1, .75 * a, .3 * a); wash(m, x, y + h - 1, w, 1, .75 * a, .3 * a); g = sheet(m, 100); g.beginFill(GOLD, a); path(g, x, y, 3, h, 0); g.endFill();
    }
    // Where a button, a card or a row takes the mouse: all of this rectangle, drawn unseen into m itself, the clip with the handlers, before anything else is drawn into it. The client only counts what is drawn into that very clip, and the texts and pictures in it:
    // boxes in clips inside it look the same and take nothing, so only the words could be clicked. Seen in the client's own code (test/findhit.sh); our browser test does the same (test/ui/Strict.as). See "Mouse" in docs/chat-input.md.
    static function target(m:MovieClip, x:Number, y:Number, w:Number, h:Number):Void { m.lineStyle(); m.beginFill(0, 0); path(m, x, y, w, h, 0); m.endFill(); }
    // A button, used like a tab: lit(b, true) is the cursor on it, able(b, false) greys it out, b.t is its text.
    static function button(p:MovieClip, n:String, x:Number, y:Number, w:Number, h:Number, label:String):MovieClip { var b:MovieClip = clip(p, n); b._x = x; b._y = y; plate(b, 0, 0, w, h, 3, 100); var hot:MovieClip = clip(b, "hot"); chosen(hot, 0, 0, w, h, 100); hot._visible = false; SwlPadArt.label(text(b, "t", 4, (h - 21) / 2 - 1, w - 8, 14, "center", false, TEXT), label); return b; }
    static function able(b:MovieClip, v:Boolean):Void { b._alpha = v ? 100 : 55; }
    // The place in a long list: a thin bar on a dark one. place it with slide().
    static function scroller(p:MovieClip, n:String, x:Number, y:Number, h:Number):MovieClip { var s:MovieClip = clip(p, n); s._x = x; s._y = y; s.high = 0; box(clip(s, "track"), 0, 0, 4, 100, 0, TRACK, 80); box(clip(s, "thumb"), 0, 0, 4, 100, 0, THUMB, 100); slide(s, 0, 1, 1, h); return s; }
    static function slide(s:MovieClip, first:Number, seen:Number, all:Number, h:Number):Void { if (h != undefined && h != s.high) { s.high = h; s.track._yscale = h; } s._visible = all > seen; if (!s._visible) return; s.thumb._yscale = s.high * seen / all; s.thumb._y = s.high * first / all; }
    // Puts a text into a field, cut to its width with dots. The results are kept, as measuring is slow; font and size belong to what they are kept under.
    static var cuts:Object = {}; static var held:Number = 0;
    static function short(t:TextField, s:String, room:Number):Void {
        var own:Object = t._parent.sized[t._name]; own.room = room; own.full = s; own.cut = undefined; if (grown != 1 && !(own.mates.length > 1)) { own.mates = undefined; resize(t, letters(own.size, growth(t._parent))); } t.text = s; if (room == undefined) room = t._width - 5; if (!(t.textWidth > room)) return; var f:TextFormat = t.getTextFormat(); var k:String = Math.round(room) + "/" + f.size + f.font + s; var c:String = cuts[k];
        if (c == undefined) { if (held++ > 600) { cuts = {}; held = 0; } c = s; while (t.textWidth > room && c.length > 1) { c = c.substr(0, c.length - 1); t.text = c + "..."; } while (c.charAt(c.length - 1) == " ") c = c.substr(0, c.length - 1); cuts[k] = c += "..."; } t.text = c; own.cut = c;
    }
    static function appear(m:MovieClip):Void { // a quick fade in; the game's own windows are simply there, so this is short
        m._alpha = 25; var at:Number = getTimer(); for (var i:Number = fades.length - 1; i >= 0; i--) if (fades[i].m == m) fades.splice(i, 1); fades.push({m:m, at:at});
    }
    static var fades:Array = []; static function fade_():Void { var n:Number = getTimer(); for (var i:Number = fades.length - 1; i >= 0; i--) { var f:Object = fades[i]; var a:Number = 25 + (n - f.at) * .7; if (f.m._parent != undefined) f.m._alpha = a < 100 ? a : 100; if (!(a < 100) || f.m._parent == undefined) fades.splice(i, 1); } } // from frame() of the bar, of the small UI and of the login screens; a handler set and deleted would cost the client a look at everything there is

    static function tab(m:MovieClip, n:String, x:Number, y:Number, w:Number, label:String):MovieClip {
        var t:MovieClip = clip(m, n); t._x = x; t._y = y; target(t, 0, 0, w, 25); for (var i:Number = 0; i < 2; i++) { var g:MovieClip = clip(t, i ? "hot" : "cold"); fade(g, 0, 0, w, 25, true, i ? TABON : TAB, i ? [100, 100] : [75, 75], [0, 255]); cap(g, 0, 0, w, 25, 4); g.endFill(); if (i) wash(g, 4, 0, w - 8, 1, 70, 70); }
        SwlPadArt.label(text(t, "t", 0, 3, w, 13, "center", false, TEXT), label); return t;
    }
    static function key(m:MovieClip, n:String, x:Number, y:Number, name:String):MovieClip { var k:MovieClip = clip(m, n); k.steady = true; k.btn = name; k._x = x; k._y = y; k.picture = true; press(k); return k; }
    static function press(k:MovieClip):Void { wipe(k); for (var c:String in k) { if (k[c]._parent != k || c == "_parent" || c == "ink") continue; if (typeof(k[c]) == "movieclip") k[c].removeMovieClip(); else if (k[c] instanceof TextField) k[c].removeTextField(); } SwlPadHint.icon(k, SwlPadHint.find(k.btn), 16); } // draws the picture of a key(), again if the buttons changed
    static function named(t:TextField, s:String):Void { var o:Object = t._parent.sized[t._name]; o.named = s; t.text = o.saying = SwlPadHint.words(s); } // a plain text with "{L2}" in it, which follows the buttons
    // A row of tabs with the buttons that go through them drawn at its ends. x and w include those buttons. The result's "ends" are the two pictures.
    static function strip(m:MovieClip, n:String, x:Number, y:Number, w:Number, gap:Number, labels:Array, a:String, b:String):Array {
        var room:Number = 33; var each:Number = (w - 2 * room + gap) / labels.length; var o:Array = []; o["base"] = clip(m, n + "base"); box(o["base"], x + room, y + 25, w - 2 * room, 1, 0, RULE, 100); for (var i:Number = 0; i < labels.length; i++) o.push(tab(m, n + i, x + room + i * each, y, each - gap, labels[i])); var all:Array = []; for (var j:Number = 0; j < o.length; j++) all.push(o[j].t); level(all);
        o["ends"] = [key(m, n + "from", x, y, a == undefined ? "L1" : a), key(m, n + "to", x + w - 28.8, y, b == undefined ? "R1" : b)]; o["base"].tabs = o; o["base"].from = a == undefined ? "L1" : a; o["base"].to = b == undefined ? "R1" : b; return o; // tabs, from, to: for the mouse
    }
    static function lit(t:MovieClip, v:Boolean):Void { t.hot._visible = v; t.t._alpha = v ? 100 : 72; }
    // ---- size and place ----
    // Of our menus: as large as the game draws its own on a small screen, larger on a high one, and as the player wants it. w and h: what has to fit on the screen with a margin, if given.
    static function scale(w:Number, h:Number):Number {
        var v:Object = Stage["visibleRect"]; var k:Number = plain() * wanted(); if (w == undefined) return k; return Math.min(k, Math.min((v.width - 2 * EDGE) / w, (v.height - 2 * EDGE) / h));
    }
    static function plain():Number { var h:Number = Stage["visibleRect"].height; return h > 1000 ? Math.min(1.8, h / 1000) : Math.max(.7, Math.min(1, h / 850)); } // by the screen alone: for what has a size of its own, as the hotbars for keys
    static var EDGE:Number = 12; static var menus:Number; static function wanted():Number { return (menus == undefined ? SwlPadCfg.num("HUD.MenuSize") : menus) / 100; } // menus: "Size of all menus" in the clips for mouse and keyboard, which read the settings by themselves
    static function strip_(w:Number):Number { var v:Object = Stage["visibleRect"]; return Math.min(Math.min(2, Math.max(.9, Math.min(1.5, v.height / 850)) * wanted()), (v.width - 8) / w); } // of the lines and tags at the game's own windows, which are w wide
    static function fit(m:MovieClip, w:Number, h:Number, large:Boolean):Void { var v:Object = Stage["visibleRect"]; var k:Number = large && v.width <= 1280 && v.height <= 800 ? Math.min(1.44, Math.min((v.width - 2 * EDGE) / w, (v.height - 2 * EDGE) / h)) : scale(w, h); /* large: as large as fits on a small screen, for what asks before anybody has chosen a size */ m._xscale = m._yscale = k * 100; m._x = v.x + (v.width - w * k) / 2; var free:Number = v.height - h * k; m._y = v.y + Math.max(Math.min(20, free / 2), free * .3); }
    static function place(m:MovieClip, w:Number, h:Number, large:Boolean):Void { fit(m, w, h, large); appear(m); }
    // Darkness behind a text that stands on the scenery: a percent inside x, y, w, h and gone r further out on all sides, so that it is no box. Lines of text about r apart flow into one.
    static function shade(m:MovieClip, x:Number, y:Number, w:Number, h:Number, r:Number, a:Number):Void {
        m = sheet(m, a); /* its pieces lie side by side */ var C:Array = [GROUND, GROUND]; var D:Array = [0, 255]; var F:Function = function(x1:Number, y1:Number, w1:Number, h1:Number, down:Boolean, c1:Array):Void { m.beginGradientFill("linear", C, c1, D, {matrixType:"box", x:x1, y:y1, w:w1, h:h1, r:down ? Math.PI / 2 : 0}); }; m.lineStyle(); if (h > 0) { m.lineStyle(); m.beginFill(GROUND, a); path(m, x, y, w, h, 0); m.endFill(); }
        for (var i:Number = 0; i < 2; i++) { var up:Number = i ? y + h : y - r; F(x, up, w, r, true, i ? [a, 0] : [0, a]); path(m, x, up, w, r, 0); m.endFill(); var at:Number = i ? x + w : x - r; if (h > 0) { F(at, y, r, h, false, i ? [a, 0] : [0, a]); path(m, at, y, r, h, 0); m.endFill(); }
            for (var k:Number = 0; k < 2; k++) { m.beginGradientFill("radial", C, [a, 0], D, {matrixType:"box", x:(i ? x + w : x) - r, y:(k ? y + h : y) - r, w:2 * r, h:2 * r, r:0}); path(m, at, k ? y + h : y - r, r, r, 0); m.endFill(); } }
    }
    static function shadow(m:MovieClip, w:Number, h:Number):Void { // soft oval that is fully gone before its edge
        m.lineStyle(); m.beginGradientFill("radial", [0x05070B, 0x05070B, 0x05070B, 0x05070B], [78, 62, 22, 0], [0, 95, 175, 250], {matrixType:"box", x:-w / 2, y:-h / 2, w:w, h:h, r:0});
        m.moveTo(-w / 2, -h / 2); m.lineTo(w / 2, -h / 2); m.lineTo(w / 2, h / 2); m.lineTo(-w / 2, h / 2); m.lineTo(-w / 2, -h / 2); m.endFill();
    }
    static function text(p:MovieClip, n:String, x:Number, y:Number, w:Number, size:Number, align:String, bold:Boolean, col:Number, depth:Number):TextField { // depth: only if it is not to be the next one
        p.createTextField(n, depth == undefined ? p.getNextHighestDepth() : depth, x, y, w, size * 1.6);
        var t:TextField = p[n]; var f:TextFormat = new TextFormat(); f.size = size; f.color = tone(col); f.align = align;
        t.selectable = false; style(t, bold ? heavy : regular, f); if (p.sized == undefined) p.sized = {}; p.sized[n] = {size:size, now:size, y:y, at:y, high:size * 1.6}; if (grown != 1) resize(t, letters(size, growth(p))); return t;
    }
    // ---- "Text size in menus". Every field remembers the size it was made with, so that it can follow the setting at any time ----
    // A clip with steady = true keeps its sizes, and so does everything in it: the parts of the HUD, which have a size of their own, and small pictures with a letter on them.
    // Set before anything is made in it: what is made earlier follows the setting once, as the settings are read on the way, and the dark copies of a text (SwlPadEdge) come later still.
    static function still(p:MovieClip, n:String, depth:Number):MovieClip { var m:MovieClip = p.createEmptyMovieClip(n, depth); m.steady = true; return m; }
    static var grown:Number = 1; static var base:MovieClip; static var todo:Array = []; // base: the clip all of ours are in; what is outside (marks in the game's windows) goes with the game
    static function growth(p:MovieClip):Number { if (grown == 1) return 1; for (var c:MovieClip = p; c != undefined; c = c._parent) { if (c.steady) return 1; if (c == base || c.grows) return grown; } return 1; }
    static function letters(size:Number, k:Number):Number { return k == 1 ? size : Math.round(size * k); }
    static function resize(t:TextField, z:Number):Void { // the middle of its first line stays where it is. A place or height that a screen has given it since is kept
        var o:Object = t._parent.sized[t._name]; if (o == undefined || o.now == z) return; o.now = z; var f:TextFormat = new TextFormat(); f.size = z; t.setTextFormat(f); var g:TextFormat = t.getNewTextFormat(); g.size = z; t.setNewTextFormat(g);
        if (Math.abs(t._height - o.high) < 1) { o.high = z * 1.6; t._height = o.high; } if (Math.abs(t._y - o.at) < .1) { o.at = o.y - (z - o.size) * .65; t._y = o.at; }
    }
    static function grow(root:MovieClip, k:Number):Boolean { // what is on the screen follows at once, the rest one clip a frame, see work()
        base = root; root.grows = true; k = Math.max(.9, Math.min(1.25, k)); var same:Boolean = k == grown && (root.grew == undefined || root.grew == k); root.grew = k; if (same) return false; grown = k; todo = []; for (var n:String in root) { var c:MovieClip = root[n]; if (typeof(c) == "movieclip" && c._parent == root && !c.steady) { if (c._visible) again(c); else todo.push(c); } } return true;
    }
    static function work(all:Boolean):Void { while (todo.length) { again(MovieClip(todo.pop())); if (!all) return; } }
    static function again(m:MovieClip):Void {
        if (m.hint instanceof SwlPadHint) { m.hint.draw(); return; } if (m.steady) return; var k:Number = growth(m); for (var n:String in m.sized) { var t:TextField = m[n]; var o:Object = m.sized[n]; if (t._parent != m) continue; if (o.mates != undefined) { level(o.mates); continue; } resize(t, letters(o.size, k)); if (o.cut != undefined && t.text == o.cut) short(t, o.full, o.room); if (o.tall) words(t, t.text); }
        for (var c:String in m) if (typeof(m[c]) == "movieclip" && m[c]._parent == m && c != "_parent") again(m[c]);
    }
    static function level(a:Array):Void { // labels that belong together: all as large as the setting says, or as much of it as the longest has room for
        var o:Object = a[0]._parent.sized[a[0]._name]; var z:Number = letters(o.size, growth(a[0]._parent)); for (;; z--) { var ok:Boolean = true; for (var i:Number = 0; i < a.length; i++) { var t:TextField = a[i]; t._parent.sized[t._name].mates = a; resize(t, z); if (t.textWidth > t._width - 4) ok = false; } if (ok || z <= o.size) return; }
    }
    static function label(t:TextField, s:String):Void { t.text = s; if (grown == 1) { var o:Object = t._parent.sized[t._name]; if (o.now == o.size) { if (o.mates == undefined) o.mates = [t]; return; } } level([t]); } // one alone; use it instead of "text =" for whatever has no other lines below it
    static function words(t:TextField, s:String):Void { // a paragraph in a field with a fixed height: larger letters only as far as there is room
        var o:Object = t._parent.sized[t._name]; o.tall = true; t.text = s; if (grown == 1 && o.now == o.size) return; var z:Number = letters(o.size, growth(t._parent)); for (;; z--) { resize(t, z); if (z <= o.size || t.textHeight + 4 <= t._height) return; }
    }
    // d-pad arrow (0 up, 1 right, 2 down, 3 left) or one of the four buttons (triangle, circle, cross, square; Y, B, A, X), centred on the clip. These need a clip of their own: it is cleared when the buttons change
    static function glyph(c:MovieClip, face:Boolean, i:Number, k:Number):Void {
        if (!face) { c.lineStyle(); c.beginFill(0xFFFFFF, 90); c.moveTo(0, -4 * k); c.lineTo(4 * k, 3 * k); c.lineTo(-4 * k, 3 * k); c.lineTo(0, -4 * k); c.endFill(); c._rotation = i * 90; return; }
        c.shape = i; c.shapeK = k; var w:Number = 1.6 * k; if (SwlPadHint.xbox) { letter(c, i, k); return; }
        if (i == 0) { c.lineStyle(w, 0x40E2A0, 100); c.moveTo(0, -4 * k); c.lineTo(4 * k, 3 * k); c.lineTo(-4 * k, 3 * k); c.lineTo(0, -4 * k); }
        else if (i == 1) { c.lineStyle(w, 0xFF6666, 100); c.moveTo(4 * k, 0); for (var a:Number = 1; a <= 16; a++) c.lineTo(4 * k * Math.cos(a * Math.PI / 8), 4 * k * Math.sin(a * Math.PI / 8)); }
        else if (i == 2) { c.lineStyle(w, 0x8CC0F5, 100); c.moveTo(-3.5 * k, -3.5 * k); c.lineTo(3.5 * k, 3.5 * k); c.moveTo(3.5 * k, -3.5 * k); c.lineTo(-3.5 * k, 3.5 * k); }
        else { c.lineStyle(w, 0xFF85F9, 100); c.moveTo(-3.5 * k, -3.5 * k); c.lineTo(3.5 * k, -3.5 * k); c.lineTo(3.5 * k, 3.5 * k); c.lineTo(-3.5 * k, 3.5 * k); c.lineTo(-3.5 * k, -3.5 * k); }
        c.lineStyle();
    }
    static function letter(c:MovieClip, i:Number, k:Number):Void { // Y, B, A or X, as strokes: the fonts have no letters of this size that are strong enough
        c.lineStyle(1.7 * k, [0xFFD24A, 0xFF7A70, 0x86DE6A, 0x7DB9FF][i], 100); var x:Number = 3.1 * k; var y:Number = 4 * k;
        if (i == 0) { c.moveTo(-x, -y); c.lineTo(0, 0); c.lineTo(x, -y); c.moveTo(0, 0); c.lineTo(0, y); }
        else if (i == 1) { c.moveTo(-2.4 * k, 0); c.lineTo(-2.4 * k, -y); c.lineTo(.6 * k, -y); c.curveTo(2.7 * k, -y, 2.7 * k, -2 * k); c.curveTo(2.7 * k, 0, .6 * k, 0); c.lineTo(-2.4 * k, 0); c.lineTo(-2.4 * k, y); c.lineTo(.8 * k, y); c.curveTo(x, y, x, 2 * k); c.curveTo(x, 0, .8 * k, 0); }
        else if (i == 2) { c.moveTo(-x, y); c.lineTo(0, -y); c.lineTo(x, y); c.moveTo(-2 * k, 1.4 * k); c.lineTo(2 * k, 1.4 * k); }
        else { c.moveTo(-x, -y); c.lineTo(x, y); c.moveTo(x, -y); c.lineTo(-x, y); }
        c.lineStyle();
    }
}
