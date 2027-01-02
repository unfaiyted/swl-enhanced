// Is your dodge ready? The same bar as beside the controller, for mouse and keyboard: with our hotbars instead of the game's bar from the start, otherwise if you want it (docs/styles.md). What it does is in SwlPadDodgeBar.
// Its settings are in [Style1] with our hotbars instead of the game's bar, and in [Style2] otherwise, as those of the hotbars. Without a place of its own it stands right above the hotbars, or above the game's bar.
import com.GameInterface.Game.Character;
class SwlPadSmallDodge extends SwlPadDodgeBar {
    static var GAP:Number = 5; var host:SwlPadSmall; var set:Object; var who:Character; var auto:Boolean; var wide:Number; var high:Number; // auto: no place of its own; wide, high: the screen it was placed on
    function SwlPadSmallDodge(h:SwlPadSmall) { super(h.root.createEmptyMovieClip("dodge", 3)); host = h; config(); }
    static function on_(h:SwlPadSmall):Number { return h.num(key(h, ""), h.trial() ? 1 : 0); } // 0 never, 1 always, 2 in a fight and while it recharges
    static function key(h:SwlPadSmall, k:String):String { return (h.trial() ? "Style1." : "Style2.") + "Dodge" + k; }
    function config():Void { set = {}; set["Dodge.Show"] = on_(host); set["Dodge.Name"] = host.num(key(host, "Name"), 0); set["Dodge.Time"] = host.num(key(host, "Time"), 0); set["Dodge.Back"] = 0; set["Dodge.Flash"] = 1; set["Dodge.Button"] = set["Dodge.Tidy"] = 0; who = Character.GetClientCharacter(); apply(); }
    function remove():Void { mc._parent.removeMovieClip(); }
    function num(k:String):Number { return trying && k == "Dodge.Show" ? 1 : set[k]; } // while things are moved one sees it, also if it is off
    function me():Object { return who; }
    function say(s:String):Void { SwlPadSmall.say(s); }

    // ---- where it stands ----
    function size():Number { return Math.max(50, Math.min(200, host.num(key(host, "Size"), 100))); }
    function place():Void {
        var v:Object = Stage["visibleRect"]; wide = v.width; high = v.height; mc._xscale = mc._yscale = SwlPadArt.plain() * size(); var x:Number = host.num(key(host, "X"), -1); auto = !(x >= 0); if (auto) usual(); else put(v.x + v.width * x / 1000, v.y + v.height * host.num(key(host, "Y"), 0) / 1000);
    }
    function half():Object { var k:Number = mc._xscale / 100; var full:Boolean = num("Dodge.Name") != 0 || num("Dodge.Time") > 0; return {l:(num("Dodge.Name") != 0 ? 111 : 59) * k, r:(num("Dodge.Time") > 0 ? 109 : 59) * k, h:(full ? 11 : 8) * k}; } // from its middle, as shape() draws it
    function area():Object { var a:Object = half(); return {xMin:mc._x - a.l, xMax:mc._x + a.r, yMin:mc._y - a.h, yMax:mc._y + a.h}; }
    function put(x:Number, y:Number):Void { var v:Object = Stage["visibleRect"]; var a:Object = half(); x = Math.max(v.x + a.l, Math.min(v.x + v.width - a.r, x)); y = Math.max(v.y + a.h, Math.min(v.y + v.height - a.h, y)); if (mc._x != x) mc._x = x; if (mc._y != y) mc._y = y; } // never off the screen
    function usual():Void {
        var v:Object = Stage["visibleRect"]; var a:Object = half(); var R:Array = host.desk() ? _global.SwlPadDesk.inst.rows : []; /* all clips share one space for class names */ var x:Number = v.x + v.width / 2; var y:Number = v.y + v.height - 8 - a.h; var i:Number; var g:Number = Math.max(Math.min(1600, v.width) / 1702, .8); var high_:Number = v.y + v.height - 241 * g; var low:Number = v.y + v.height - (Math.max(a.l, a.r) > 97 * g ? 90 : 145) * g; /* the game's displays of the weapons, which leave too little between them; and those of their energy, if it is wider than the gap there */
        if (host.trial()) { for (i = 0; i < R.length; i++) if (R[i] != undefined) { x = R[i].x; y = R[i].y - R[i].tall() / 2 - GAP - a.h; break; } } // above the first one
        else { var m:MovieClip = _root["abilitybar"]; var b:Object = m.getBounds(_root); y = v.y + v.height * .78; if (b.yMin > v.y + v.height * .5) y = Math.min(y, b.yMin - GAP - a.h); if (m.m_BaseWidth > 0) x = m._x + m.m_BaseWidth * m._xscale / 200; }
        for (var n:Number = 0; n <= R.length + 1; n++) { var up:Boolean = false; for (i = 0; i < R.length; i++) { var r:Object = R[i]; if (r != undefined && x + a.r > r.x - r.width_() * r.k / 2 && x - a.l < r.x + r.width_() * r.k / 2 && Math.abs(y - r.y) < a.h + r.tall() / 2) { y = r.y - r.tall() / 2 - GAP - a.h; up = true; } } if (y - a.h < low && y + a.h > high_) { y = high_ - GAP - a.h; up = true; } if (!up) break; } // and past those above it
        put(x, y);
    }
    function step(tick:Number):Void { // every frame; at rest one look in two, as nothing moves then
        if (tick % 60 == 29) who = Character.GetClientCharacter(); if (tick % 30 == 17) { var v:Object = Stage["visibleRect"]; if (v.width != wide || v.height != high) place(); else if (auto) usual(); } if (tick % 2 == 0 || wait > 0 || shining) frame();
    }
}
