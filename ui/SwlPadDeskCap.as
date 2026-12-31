// Keys of the keyboard, for the window of the hotbars for mouse and keyboard: their names in swlpad.ini, how they are drawn, and what the game itself does with them.
class SwlPadDeskCap {
    static var HIGH:Number = 26; static var GAME:Object = pairs(["W", "walking", "A", "walking", "S", "walking", "D", "walking", "SPACE", "jumping", "F", "talking and opening", "X", "sprinting", "TAB", "the potion", "Q", "ability 1", "1", "ability 3", "2", "ability 5", "E", "ability 6", "Z", "the ultimate", "C", "the gadget", "B", "the browser", "V", "the camera", "R", "answering in the chat", "SHIFT+1", "quick item 1", "SHIFT+2", "quick item 2", "SHIFT+3", "quick item 3", "SHIFT+R", "changing the weapon"]); // as they come; the windows are in SwlPadDesk.NAMES
    static function pairs(a:Array):Object { var o:Object = {}; for (var i:Number = 0; i < a.length; i += 2) o[a[i]] = a[i + 1]; return o; }
    static function code(n:Number):String { // the names of src/mapper.h
        if (n >= 48 && n <= 57 || n >= 65 && n <= 90) return String.fromCharCode(n); if (n >= 112 && n <= 123) return "F" + (n - 111); if (n >= 96 && n <= 105) return "NUM" + (n - 96); var N:Object = {k9:"TAB", k32:"SPACE", k33:"PGUP", k34:"PGDN", k35:"END", k36:"HOME", k45:"INSERT", k46:"DELETE", k106:"NUMMUL", k107:"NUMADD", k109:"NUMSUB", k110:"NUMDOT", k111:"NUMDIV", k186:"SEMICOLON", k187:"EQUALS", k188:"COMMA", k189:"MINUS", k190:"PERIOD", k191:"SLASH", k192:"GRAVE", k219:"LBRACKET", k220:"BACKSLASH", k221:"RBRACKET", k222:"QUOTE"}; return N["k" + n];
    }
    static function before(host:SwlPadDesk, k:String):String { // what the game has the key for; "": nothing we know of
        var s:String = GAME[k]; if (s != undefined) return s; var a:Array = host.named(k); return a == undefined || k == "" ? "" : "the window \"" + a[1] + "\"";
    }
    static function draw(p:MovieClip, n:String, x:Number, y:Number, k:String, lit:Boolean):Number { // the keys of a combination side by side, as they look on a keyboard; instead of what had that name before. Returns the width
        if (p[n] != undefined) p[n].removeMovieClip(); var m:MovieClip = SwlPadArt.clip(p, n); m._x = x; m._y = y; m.steady = true; var a:Array = k.split("+"); var at:Number = 0;
        for (var i:Number = 0; i < a.length; i++) {
            if (i) { SwlPadArt.text(m, "and" + i, at, 1, 18, 14, "center", false, SwlPadArt.SOFT).text = "+"; at += 18; } var c:MovieClip = SwlPadArt.clip(m, "k" + i); c._x = at; var face:MovieClip = SwlPadArt.clip(c, "face"); var t:TextField = SwlPadArt.text(c, "t", 0, 1, 260, 14, "left", true, SwlPadArt.TEXT); t.text = SwlPadDesk.pretty(a[i]); var w:Number = Math.max(HIGH, Math.round(t.textWidth) + 18); t._x = (w - t.textWidth) / 2 - 2;
            SwlPadArt.box(face, 0, 0, w, HIGH, 5, SwlPadArt.CELL, 100); SwlPadArt.box(face, 2, 1, w - 4, HIGH - 5, 4, lit ? SwlPadArt.TABON[1] : SwlPadArt.KEY, 100); SwlPadArt.ring(face, .5, .5, w - 1, HIGH - 1, 5, 1, SwlPadArt.LINE, lit ? 100 : 55); at += w; // the lower edge is darker: a key seen from above
        } return at;
    }
}
