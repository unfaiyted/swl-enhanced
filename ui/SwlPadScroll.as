// The right stick scrolls the long text of a window. The DLL hands it over while one is open, see Menu.sticks in settings.h. A screen with something to scroll has roll(d): d whole lines, down is +, false if nothing moved.
class SwlPadScroll {
    static var FASTEST:Number = 26; static var part:Number = 0; static var last:Number = 0; static var screen:Number = 0; static var free:Boolean = false; // lines a second; free: the stick has been let go of since this window came, so looking around does not scroll it
    static function frame(host:SwlPadBar):Void {
        var now:Number = getTimer(); var dt:Number = Math.min(.1, (now - last) / 1000); last = now; if (host.shown != screen) { screen = host.shown; free = false; part = 0; }
        var z:String = host.sticks; if (!(screen > 0) || screen == 18 || z.length != 9) return; var v:Number = (10 - parseInt(z.substr(6, 2), 10)) / 10; if (Math.abs(v) < .1) { free = true; part = 0; return; } if (!free) return; // up is + on the stick
        if (part == 0) part = v > 0 ? 1 : -1; else part += v * Math.abs(v) * FASTEST * dt; var n:Number = part > 0 ? Math.floor(part) : Math.ceil(part); if (n == 0) return; part -= n; if (part == 0) part = n > 0 ? .001 : -.001; // the first line at once
        var s:Object = host.screens[screen]; if (s.roll != undefined) s.roll(n);
    }
    // For a text field. One that was cut to its room with dots, see cut(), shows all of it from the first step down.
    static function field(t:TextField, d:Number):Boolean {
        if (!t._visible) return false; if (t["whole"] != undefined) { if (d < 0) return false; t.text = t["whole"]; t["whole"] = undefined; }
        var to:Number = Math.max(1, Math.min(t.maxscroll, t.scroll + d)); if (to == t.scroll) return false; t.scroll = to; return true;
    }
    static function cut(t:TextField, s:String, dots:String, room:Number):Void { // room: how high the words may be, undefined: as the field is
        var k:String = s + "/" + t._height + "/" + SwlPadArt.grown; if (t["of"] == k) return; t["of"] = k; t["whole"] = undefined; SwlPadArt.words(t, s); t.scroll = 1; var n:Number = t.text.length; var all:String = t.text;
        while ((room == undefined ? t.maxscroll > 1 : t.textHeight > room) && n > 8) { var to:Number = all.lastIndexOf(" ", n - 5); n = to < 8 ? 8 : to; t.text = all.substr(0, n) + dots; } if (n < all.length) t["whole"] = all;
    }
    static function more(t:TextField):Boolean { return t["whole"] != undefined || t.maxscroll > 1; }
}
