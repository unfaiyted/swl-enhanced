// A line of help in which the names of buttons are drawn as the buttons: "Cross: open     L1 / R1: page". Used like a text field: text, textColor. Also takes the game's icons and colours, see SwlPadIcon.
class SwlPadHint {
    static var KEYS:Array = [["Up / Down", "d", 5], ["Left / Right", "d", 10], ["D-pad up", "d", 1], ["D-pad right", "d", 2], ["D-pad down", "d", 4], ["D-pad left", "d", 8], ["D-pad", "d", 15], // name, kind, what: arms lit, 1 up 2 right 4 down 8 left
        ["Triangle", "f", 0], ["Circle", "f", 1], ["Cross", "f", 2], ["Square", "f", 3], ["L1", "s", 0], ["R1", "s", 0], ["L2", "s", 0], ["R2", "s", 0], ["L3", "r", 0], ["R3", "r", 0], ["Right stick", "y", 0], ["Touchpad", "t", 0], ["Options", "o", 0]];
    static var CREATE:Array = ["Create", "w", 0]; static var STICK:Array = ["Left stick", "y", 1]; // only as "{Create}", as it is an ordinary word, and "{Left stick}"
    // ---- PlayStation or Xbox: the only place that knows. Everywhere else a button has its PlayStation name, also for the mouse (btn); only what is seen changes ----
    static var xbox:Boolean = false; static var LETTERS:Object = {Cross:"A", Circle:"B", Square:"X", Triangle:"Y", L1:"LB", R1:"RB", L2:"LT", R2:"RT", Options:"Menu", Create:"View", Touchpad:"View", shape:"A, B, X or Y"}; static var SHAPES:Object = {Touchpad:"the touchpad", shape:"a shape"};
    static function word(n:String):String { var o:Object = xbox ? LETTERS : SHAPES; return o[n] == undefined ? n : o[n]; }
    static function words(s:String):String { // for plain texts: "{Cross}" becomes the name of the button. In a line of help it becomes its picture
        if (s.indexOf("{") < 0) return s; for (var n:String in LETTERS) if (s.indexOf("{" + n + "}") >= 0) s = s.split("{" + n + "}").join(word(n)); return s;
    }
    static function pads(b:String):Boolean { if ((b != "1" && b != "2") || xbox == (b == "2")) return false; xbox = b == "2"; return true; } // b of state.xml; an older DLL has none. True: draw everything again, see repaint()
    static function repaint(m:MovieClip):Void { // what is there already, in m and all it holds. Once for each change, never in a step
        if (m == undefined) return; if (m.hint instanceof SwlPadHint) { m.hint.draw(); return; } /* not merely "is there": a clip may hold a line of help of that name, as the tip and the map do */ if (m.picture == true) { SwlPadArt.press(m); return; } if (m.shape != undefined) { m.clear(); SwlPadArt.glyph(m, true, m.shape, m.shapeK); }
        for (var n:String in m.sized) { var o:Object = m.sized[n]; if (o.named != undefined && m[n].text == o.saying) SwlPadArt.named(m[n], o.named); }
        for (var c:String in m) if (typeof(m[c]) == "movieclip" && m[c]._parent == m && c != "_parent") repaint(m[c]);
    }
    var mc:MovieClip; var w:Number; var size:Number; var align:String; var bold:Boolean; var col:Number; var said:String; var count:Number; var high:Number; var rows:Number; var room:Number; var edge:Boolean; // edge: with a dark edge, where nothing dark is behind it; rows: how many lines it took; room: how high it may become, if that matters
    function SwlPadHint(p:MovieClip, n:String, x:Number, y:Number, wide:Number, s:Number, a:String, b:Boolean, c:Number) { mc = SwlPadArt.clip(p, n); mc._x = x; mc._y = y; w = wide; size = s; align = a; bold = b; col = c; said = ""; high = 0; mc.hint = this; mc.steady = true; } // steady: draw() sees to the size of its words itself
    static function line(p:MovieClip, n:String, x:Number, y:Number, wide:Number, s:Number, a:String, b:Boolean, c:Number, words:String):SwlPadHint { var h:SwlPadHint = new SwlPadHint(p, n, x, y, wide, s, a, b, c); h.text = words; return h; }
    function get text():String { return said; }
    function set text(s:String):Void { s = s == undefined ? "" : s; if (s == said) return; said = s; draw(); }
    function get textColor():Number { return col; }
    function set textColor(c:Number):Void { if (c == col) return; col = c; draw(); }
    function get visible():Boolean { return mc._visible; }
    function set visible(v:Boolean):Void { mc._visible = v; }
    static function find(s:String):Array { if (s == "Create") return CREATE; if (s == "Left stick") return STICK; for (var i:Number = 0; i < KEYS.length; i++) if (KEYS[i][0] == s) return KEYS[i]; return undefined; }
    static function known(s:String):Boolean { for (var i:Number = 0; i < KEYS.length; i++) if (KEYS[i][0] == s) return true; return false; }
    static var heads:String; static function any(s:String):Boolean { // is there a button anywhere in it? Only where a name of one can begin is it looked at closely: that was a call for each letter
        if (heads == undefined) { heads = "{"; for (var k:Number = 0; k < KEYS.length; k++) heads += KEYS[k][0].charAt(0); } for (var i:Number = 0; i < s.length; i++) { var c:String = s.charAt(i); if (heads.indexOf(c) >= 0 && (c == "{" || i == 0 || " \n(".indexOf(s.charAt(i - 1)) >= 0) && starts(s, i) != undefined) return true; } return false;
    }
    static function starts(s:String, at:Number):Array { // is there a button at this place? The shapes are also ordinary words, so those need a sign that the button is meant
        if (s.charAt(at) == "{") { var z:Number = s.indexOf("}", at); var f:Array = z < 0 || z - at > 14 ? undefined : find(s.substring(at + 1, z)); return f == undefined ? undefined : [s.substring(at, z + 1), f[1], f[2], f[0]]; } // "{Cross}": always the button
        if (at > 0 && s.charAt(at - 1) != " " && s.charAt(at - 1) != "\n" && s.charAt(at - 1) != "(") return undefined;
        for (var i:Number = 0; i < KEYS.length; i++) { var k:Array = KEYS[i]; var e:Number = at + k[0].length; if (s.substring(at, e) != k[0]) continue; var next:String = s.charAt(e); if (next != "" && next != " " && next != ":" && next != "." && next != "," && next != "\n") continue; if (k[1] != "f") return k;
            var rest:String = s.substr(e, 7); var before:String = s.substring(Math.max(0, at - 2), at); if (next == ":" || (next == "" && at == 0) || rest.substr(0, 6) == " again" || rest.substr(0, 3) == " / " || rest.substr(0, 4) == " to " || before == "/ " || before == "+ ") return k; }
        return undefined;
    }
    function draw():Void { // "Text size in menus": larger as long as it takes no more lines than it was laid out for
        var z:Number = SwlPadArt.letters(size, SwlPadArt.growth(mc._parent)); lay(z); if (z <= size || (rows == 1 && !(high > room))) return; var got:Number = rows; lay(size); var most:Number = rows; if (got <= most && !(size * .1 + high * z / size > room)) { lay(z); return; } while (--z > size) { lay(z); if (rows <= most && !(high > room)) return; } lay(size);
    }
    function lay(size:Number):Void {
        for (var c:String in mc) if (typeof(mc[c]) == "movieclip") mc[c].removeMovieClip(); count = 0; rows = 1; var s:String = said; var space:Number = size * .3; var x:Number = 0; var row:Array = []; var up:Number = (size - this.size) * .65; var y:Number = -up; var i:Number = 0; var n:Number = s.length; var gap:Number = 0; var wasKey:Boolean = false; var now:Number = col;
        while (i < n) {
            var ch:String = s.charAt(i); if (ch == "\n") { finish(row, x); row = []; x = 0; gap = 0; y += size * 1.5; rows++; i++; wasKey = false; continue; } if (ch == " ") { gap += space; i++; continue; }
            var k:Array = SwlPadIcon.starts(s, i); if (k == undefined) k = starts(s, i); if (k[1] == "c") { now = k[2] == undefined ? col : k[2]; i += k[0].length; continue; }
            var m:MovieClip = SwlPadArt.clip(mc, "p" + (count++)); var wide:Number; var key:Boolean = k != undefined;
            if (key) { if (k[1] != "i") m.btn = k[3] == undefined ? k[0] : k[3]; i += k[0].length; if (k[1] != "i" && s.charAt(i) == ":") i++; wide = icon(m, k, size, now); } // the picture stands for "Cross:" with its colon
            else { var e:Number = i; while (e < n && s.charAt(e) != " " && s.charAt(e) != "\n" && (e == i || SwlPadIcon.starts(s, e) == undefined)) e++; var word:String = s.substring(i, e); if (word == "/" && wasKey && starts(s, e + 1) != undefined) { m.removeMovieClip(); count--; i = e; gap = 0; wasKey = true; continue; } if (edge) { var o:SwlPadEdge = new SwlPadEdge(m, "t", -2, 0, w, size, "left", bold, now); o.text = word; wide = o.t.textWidth; } else { var t:TextField = SwlPadArt.text(m, "t", -2, 0, w, size, "left", bold, now); t.text = word; wide = t.textWidth; } i = e; }
            m.lead = gap > space * 4; gap = Math.max(gap, key || wasKey ? space * 1.2 : 0); if (row.length && x + gap + wide > w) { // the button that this word belongs to goes along with all of its words, so that no part of a line of help is torn
                var at:Number = row.length; if (!m.lead) { while (at > 0 && row[at - 1].key) at--; var j0:Number = row.length - 1; while (j0 > 0 && !row[j0].lead) j0--; if (j0 > 0 && x - row[j0]._x + gap + wide <= w) at = j0; } var along:Array = at > 0 ? row.splice(at, row.length - at) : []; finish(row, row[row.length - 1]._x + row[row.length - 1].wide); row = []; x = 0; y += size * 1.5; rows++;
                var from:Number = along[0]._x; for (var j:Number = 0; j < along.length; j++) { along[j]._x -= from; along[j]._y = y; row.push(along[j]); x = along[j]._x + along[j].wide; } if (!row.length) gap = 0; } if (row.length) x += Math.max(gap, key || wasKey ? space * 1.2 : 0); m._x = x; m._y = y; m.key = key; m.wide = wide; row.push(m); x += wide; gap = 0; wasKey = key;
        }
        finish(row, x); high = y + size * 1.6;
    }
    function wide():Number { var o:Number = 0; for (var i:Number = 0; i < count; i++) o = Math.max(o, align == "right" ? w - mc["p" + i]._x : mc["p" + i]._x + mc["p" + i].wide); return o; } // of what is written
    function finish(row:Array, wide:Number):Void { var d:Number = align == "center" ? (w - wide) / 2 : align == "right" ? w - wide : 0; for (var i:Number = 0; i < row.length; i++) row[i]._x += d; }

    // ---- the pictures, drawn. m's left edge, about as high as a line of text; returns the width ----
    static function icon(m:MovieClip, k:Array, size:Number, col:Number):Number {
        var r:Number = size * .72; var y:Number = size * .72 + 2 - size * .1; if (k[1] == "i") { var room:Number = SwlPadIcon.put(m, "i", k[2], 0, y - size * .68, size * 1.36); if (room) return room; var t:TextField = SwlPadArt.text(m, "t", -2, 0, 300, size, "left", false, col); t.text = SwlPadIcon.word(k[2]); return t.textWidth; }
        if (k[1] == "f") { SwlPadArt.box(m, 0, y - r, r * 2, r * 2, r, 0x0A0C10, 95); SwlPadArt.ring(m, 0, y - r, r * 2, r * 2, r, 1, 0xFFFFFF, 25); var g:MovieClip = SwlPadArt.clip(m, "g"); g._x = r; g._y = y; SwlPadArt.glyph(g, true, k[2], r / 7); return r * 2; }
        if (k[1] == "d") { var a:Number = r * .36; var X:Array = [0, a, 0, -r]; var Y:Array = [-r, 0, a, 0]; var D:Array = [[-a, -r, 2 * a, r - a], [a, -a, r - a, 2 * a], [-a, a, 2 * a, r - a], [-r, -a, r - a, 2 * a]]; SwlPadArt.box(m, r - a, y - a, 2 * a, 2 * a, 0, 0x7A7A7A, 100); for (var i:Number = 0; i < 4; i++) SwlPadArt.box(m, r + D[i][0], y + D[i][1], D[i][2], D[i][3], 1.5, (k[2] >> i & 1) ? 0xFFFFFF : 0x7A7A7A, 100); return r * 2; }
        if (k[1] == "w" && !xbox) { SwlPadArt.box(m, 0, y - r, r * 1.5, r * 2, r * .6, SwlPadArt.KEY, 100); for (var j:Number = -1; j < 2; j++) SwlPadArt.box(m, r * .75 + j * r * .35 - .75, y - r * (j ? .45 : .7), 1.5, r * .9, 0, 0xFFFFFF, 100); return r * 1.5; } // three rays
        if (xbox && (k[1] == "o" || k[1] == "t" || k[1] == "w")) { // Menu: three lines; View: two windows, one over the other
            SwlPadArt.box(m, 0, y - r, r * 2, r * 2, r, SwlPadArt.KEY, 100); SwlPadArt.ring(m, 0, y - r, r * 2, r * 2, r, 1, 0xFFFFFF, 55); if (k[1] == "o") { for (var q:Number = -1; q < 2; q++) SwlPadArt.box(m, r * .5, y + q * r * .4 - .75, r, 1.5, 0, 0xFFFFFF, 100); return r * 2; }
            SwlPadArt.box(m, r * .45, y - r * .5, r * .8, r * .65, 0, 0xFFFFFF, 100); SwlPadArt.box(m, r * .45 + 1.2, y - r * .5 + 1.2, r * .8 - 2.4, r * .65 - 2.4, 0, SwlPadArt.KEY, 100); SwlPadArt.box(m, r * .75, y - r * .15, r * .8, r * .65, 0, 0xFFFFFF, 100); SwlPadArt.box(m, r * .75 + 1.2, y - r * .15 + 1.2, r * .8 - 2.4, r * .65 - 2.4, 0, SwlPadArt.KEY, 100); return r * 2;
        }
        if (k[1] == "o") { SwlPadArt.box(m, 0, y - r, r * 1.5, r * 2, r * .6, SwlPadArt.KEY, 100); for (var l:Number = -1; l < 2; l++) SwlPadArt.box(m, r * .35, y + l * r * .5 - .75, r * .8, 1.5, 0, 0xFFFFFF, 100); return r * 1.5; }
        if (k[1] == "y") { SwlPadArt.box(m, 0, y - r, r * 2, r * 2, r, SwlPadArt.KEY, 100); SwlPadArt.ring(m, 0, y - r, r * 2, r * 2, r, 1, 0xFFFFFF, 55); var p:Number = size * .56; SwlPadArt.text(m, "n", -4, y - p * .5 - 2 - p * .15, r * 2 + 8, p, "center", true, 0xFFFFFF).text = k[2] ? "L" : "R"; var v:MovieClip = SwlPadArt.clip(m, "v"); for (var u:Number = -1; u < 2; u += 2) { v.beginFill(0xFFFFFF, 100); v.moveTo(r - r * .3, y + u * r * .58); v.lineTo(r + r * .3, y + u * r * .58); v.lineTo(r, y + u * r * .88); v.endFill(); } return r * 2; } // R or L between two arrows
        var wide:Number = k[1] == "t" ? r * 3.2 : k[1] == "r" ? r * 2 : r * 2.5; var h:Number = k[1] == "r" ? r * 2 : r * 1.75; SwlPadArt.box(m, 0, y - h / 2, wide, h, k[1] == "r" ? r : k[1] == "t" ? 3 : r * .55, SwlPadArt.KEY, 100); SwlPadArt.ring(m, 0, y - h / 2, wide, h, k[1] == "r" ? r : k[1] == "t" ? 3 : r * .55, 1, 0xFFFFFF, 55);
        if (k[1] == "t") { SwlPadArt.box(m, wide / 2 - 2, y - 2, 4, 4, 2, 0xFFFFFF, 100); return wide; } var f:Number = size * .72; SwlPadArt.text(m, "n", -4, y - f * .5 - 2 - f * .15, wide + 8, f, "center", true, 0xFFFFFF).text = word(k[3] == undefined ? k[0] : k[3]); return wide;
    }
}
