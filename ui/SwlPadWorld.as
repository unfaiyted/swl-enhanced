// Windows of the game that things in the world open: keypads, computers, text games, pictures and films. The game's own window stays; the choice is marked in it and a line below names the buttons.
import com.GameInterface.Game.CharacterBase;
class SwlPadWorld {
    var mc:MovieClip; var host:SwlPadBar; var open:Boolean; var clock:MovieClip; var tick:Number; var n:Number; var kinds:Array; var now:Object; var at:Number; var tries:Number; var aimAt:Number; var aimed:Boolean; var going:Boolean; var shownAt:Number; var odd:Object;
    var plate:MovieClip; var dark:MovieClip; var name:TextField; var help:SwlPadHint; var drawn:String; var note:String; var noteAt:Number; var mark:MovieClip; var marked:String; static var W:Number = 560;
    function SwlPadWorld(m:MovieClip, b:SwlPadBar) {
        mc = m; host = b; open = aimed = going = false; tick = at = tries = shownAt = noteAt = 0; aimAt = -9999; n = getTimer(); odd = {}; note = drawn = marked = ""; kinds = [new SwlPadKeypad(this), new SwlPadComputer(this), new SwlPadMedia(this)];
        plate = SwlPadArt.clip(mc, "plate"); dark = SwlPadArt.clip(plate, "dark"); plate._visible = false; name = SwlPadArt.text(plate, "name", 12, 6, W - 24, 15, "center", true, 0xFFFFFF); help = new SwlPadHint(plate, "help", 12, 30, W - 24, 14, "center", false, 0xC4D0E0);
        var self:SwlPadWorld = this; clock = b.root.createEmptyMovieClip("worldclock", 63); clock.onEnterFrame = function() { self.run(); };
    }
    function stop():Void { clock.removeMovieClip(); drop(); }
    function drop():Void { unmark(); now.end(); now = undefined; plate._visible = false; note = ""; }

    // ---- which window is up. The client loads them under names of its own, so they are known by what they are made of ----
    static function up(c:Object):Boolean { return c != undefined && c._parent != undefined; }
    function find():Object {
        for (var k:String in _root) { var c:Object = _root[k]; if (typeof(c) != "movieclip" || c == host.root || c._parent != _root) continue;
            for (var i:Number = 0; i < kinds.length; i++) if (kinds[i].like(c)) { if (kinds[i].fits(c)) return {kind:kinds[i], c:c}; strange(kinds[i].kind, c); } }
        return undefined;
    }
    function strange(kind:String, c:Object):Void { // they need a moment to build themselves
        var o:Object = odd[c._name]; if (o == undefined) odd[c._name] = {since:n, told:false}; else if (!o.told && n - o.since > 1500) { o.told = true; SwlPadBar.say("world: the game's window (" + kind + ") is not as expected, leaving it alone"); }
    }
    function run():Void {
        tick++; n = getTimer(); if (CharacterBase.IsInReticuleMode()) aimAt = n; var on1:Boolean = host.linked && SwlPadCfg.num("Settings.OurWorld") != 0;
        if (now != undefined && (!on1 || !now.alive())) { var gone:Boolean = !now.alive(); drop(); if (open) leave(); if (gone && aimed && !CharacterBase.IsInReticuleMode()) CharacterBase.SetReticuleMode(); aimed = false; return; }
        if (!on1) return; if (now == undefined) { if (tick % 8 != 0) return; var f:Object = find(); if (f == undefined) return; now = f.kind; now.begin(f.c); aimed = n - aimAt < 1500; tries = 0; at = 0; SwlPadBar.say("world: " + now.kind + " window, " + (aimed ? "aiming before" : "pointer before")); }
        now.tick(open); if (now == undefined) return; if (open) { draw(); return; } plate._visible = false;
        if (host.shown != 0 || now.w._visible == false || tries > 4 || (tries > 0 && n - at < 1500)) return; tries++; at = n; if (now.light) SwlPadCfg.askLight(28); else host.request(28); // again if the DLL missed it
    }
    function leave():Void { going = true; host.showScreen(0); SwlPadCfg.tap("NONE"); going = false; }
    function show(v:Boolean):Void {
        if (v == open) return; open = v; if (v) { if (now == undefined) { open = false; leave(); return; } shownAt = n; tries = 0; now.shown(); draw(); return; }
        plate._visible = false; unmark(); now.hidden(); if (going || now == undefined || host.next != 0) return; if (now.back()) return; now.close(); // Circle, which the DLL has already acted on
    }
    function press(b:Number):Void { if (now == undefined || n - shownAt < 150) return; if (note != "") note = ""; now.press(b); if (open && now != undefined) draw(); }
    function frame():Void {}

    // ---- choosing by place, and showing the choice in the game's window ----
    static function way(b:Number):Boolean { return b == SwlPadMenu.UP || b == SwlPadMenu.DOWN || b == SwlPadMenu.LEFT || b == SwlPadMenu.RIGHT; }
    static function next(a:Array, sel:Number, b:Number):Number { // a: places {xMin, xMax, yMin, yMax}
        var x:Number = a[sel].xMin + a[sel].xMax; var y:Number = a[sel].yMin + a[sel].yMax; var best:Number = sel; var score:Number = 1e9; var tall:Boolean = b == SwlPadMenu.UP || b == SwlPadMenu.DOWN; var back:Boolean = b == SwlPadMenu.UP || b == SwlPadMenu.LEFT;
        for (var i:Number = 0; i < a.length; i++) { if (i == sel) continue; var dx:Number = a[i].xMin + a[i].xMax - x; var dy:Number = a[i].yMin + a[i].yMax - y; var f:Number = (tall ? dy : dx) * (back ? -1 : 1); var o:Number = Math.abs(tall ? dx : dy); if (f > 10 && o <= f * 2.5 && f + o * 2 < score) { score = f + o * 2; best = i; } }
        return best;
    }
    function put(m:MovieClip, r:Object, glyph:Boolean):Void {
        var s:String = Math.round(r.xMin) + " " + Math.round(r.yMin) + " " + Math.round(r.xMax) + " " + Math.round(r.yMax); if (s == marked && mark._parent == m) return; unmark(); marked = s; mark = m.createEmptyMovieClip("swlpadmark", m.getNextHighestDepth()); mark._x = r.xMin; mark._y = r.yMin; var w:Number = r.xMax - r.xMin; var h:Number = r.yMax - r.yMin;
        SwlPadArt.box(mark, -2, -2, w + 4, h + 4, 5, 0x5CC8FF, 20); SwlPadArt.ring(mark, -2, -2, w + 4, h + 4, 5, 2, 0xBFE6FF, 95); if (!glyph) return;
        var g:MovieClip = mark.createEmptyMovieClip("g", 1); g._x = w; g._y = h; SwlPadArt.box(g, -8, -8, 16, 16, 8, 0x0A0C10, 95); SwlPadArt.glyph(g.createEmptyMovieClip("x", 1), true, 2, 1);
    }
    function unmark():Void { mark.removeMovieClip(); mark = undefined; marked = ""; }

    // ---- the line below the window ----
    function tell(s:String):Void { note = s; noteAt = n; }
    function draw():Void {
        if (note != "" && n - noteAt > 4000) note = ""; var b:Object = now.box().getBounds(mc); if (now.hint() == "" || b == undefined || b.xMin > 100000 || b.yMin == undefined) { plate._visible = false; return; }
        var s:String = note != "" ? note : now.title(); var h:String = now.hint(); var one:Boolean = s == ""; var v:Object = Stage["visibleRect"]; var k:Number = Math.max(.9, Math.min(1.5, v.height / 850)); plate._visible = true; plate._xscale = plate._yscale = k * 100;
        if (drawn != s + "|" + h) { drawn = s + "|" + h; name.text = s; name.textColor = note != "" ? 0xFFD24A : 0xFFFFFF; help.text = h; help.mc._y = one ? 7 : 30; dark.clear(); SwlPadArt.box(dark, 0, 0, W, (one ? 14 : 37) + help.high, 10, 0x0B0E14, 85); }
        var tall:Number = ((one ? 14 : 37) + help.high) * k; plate._x = Math.max(v.x + 4, Math.min(v.x + v.width - W * k - 4, (b.xMin + b.xMax) / 2 - W * k / 2)); var y:Number = b.yMax + 8; if (y + tall > v.y + v.height) y = b.yMin - tall - 8; if (y < v.y + 4) y = v.y + v.height - tall - 6; plate._y = y;
    }
}
