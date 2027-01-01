// Windows of the game that things in the world open: keypads, computers, text games, pictures and films. The game's own window stays; the choice is marked in it and a line below names the buttons.
import com.GameInterface.Game.CharacterBase;
class SwlPadWorld {
    var mc:MovieClip; var host:SwlPadBar; var open:Boolean; var tick:Number; var n:Number; var kinds:Array; var now:Object; var at:Number; var tries:Number; var aimed:Boolean; var going:Boolean; var shownAt:Number; var odd:Object;
    var plate:MovieClip; var dark:MovieClip; var name:TextField; var help:SwlPadHint; var drawn:String; var said:String; var full:Number; var note:String; var noteAt:Number; var mark:MovieClip; var marked:String; static var W:Number = 560;
    function SwlPadWorld(m:MovieClip, b:SwlPadBar) {
        mc = m; host = b; open = aimed = going = false; tick = at = tries = shownAt = noteAt = 0; n = getTimer(); odd = {}; note = drawn = said = marked = ""; kinds = [new SwlPadKeypad(this), new SwlPadComputer(this), new SwlPadMedia(this)];
        plate = SwlPadArt.clip(mc, "plate"); dark = SwlPadArt.clip(plate, "dark"); plate._visible = false; name = SwlPadArt.text(plate, "name", 12, 6, W - 24, 15, "center", true, SwlPadArt.TEXT); help = new SwlPadHint(plate, "help", 12, 30, W - 24, 14, "center", false, SwlPadArt.SOFT);
        SwlPadRota.add(b, "worldclock", this, true, "run");
    }
    function stop():Void { SwlPadRota.end(this); drop(); }
    function drop():Void { unmark(); now.end(); now = undefined; plate._visible = false; note = ""; }

    // ---- which window is up. The client loads them under names of its own, so they are known by what they are made of ----
    static function up(c:Object):Boolean { return c != undefined && c._parent != undefined; }
    var born:Object; var wholeAt:Number; var whole_:Number; var part:Number; // when each clip of the client was first seen: new ones are looked at each time, the others every two seconds, a quarter of them at a time
    function find():Object {
        if (born == undefined || whole_++ > 500) { born = {}; whole_ = wholeAt = part = 0; }         for (var o:String in odd) if (!up(_root[o])) delete odd[o]; // the names are made by the client and never come again
        var whole:Boolean = n - wholeAt > 450; if (whole) { wholeAt = n; part = (part + 1) % 4; } var j:Number = 0; for (var k:String in _root) { j++; if (born[k] == undefined) born[k] = n; else if (!(whole && j % 4 == part) && n - born[k] > 5000) continue; var c:Object = _root[k]; if (typeof(c) != "movieclip" || c == host.root || c._parent != _root) continue;
            for (var i:Number = 0; i < kinds.length; i++) if (kinds[i].like(c)) { if (kinds[i].fits(c)) return {kind:kinds[i], c:c}; strange(kinds[i].kind, c); } }
        return undefined;
    }
    function strange(kind:String, c:Object):Void { // they need a moment to build themselves
        var o:Object = odd[c._name]; if (o == undefined) odd[c._name] = {since:n, told:false}; else if (!o.told && n - o.since > 1500) { o.told = true; SwlPadBar.say("world: the game's window (" + kind + ") is not as expected, leaving it alone"); }
    }
    var due:Object; // a window of ours that a picture was opened from, and that comes back after it
    function from(screen:Number):Void { due = {screen:screen, at:getTimer(), seen:false, gone:0}; }
    function again():Void {
        if (now != undefined) { due.seen = true; return; } if (!due.seen) { if (n - due.at > 6000) due = undefined; return; } if (due.gone == 0) { due.gone = n; return; } if (n - due.gone < 200) return;
        var s:Number = due.screen; due = undefined; if (host.shown != 0 || !host.linked || com.GameInterface.Game.Character.GetClientCharacter().IsInCombat() == true) return; host.quests.resume.again = true; host.request(s);
    }
    function rests():Boolean { return now == undefined && !open && due == undefined; } // see SwlPadRota
    function run():Void {
        tick++; n = getTimer(); if (due != undefined) again(); var on1:Boolean = host.linked && SwlPadCfg.num("Settings.OurWorld") != 0;
        if (now != undefined && (!on1 || !now.alive())) { var gone:Boolean = !now.alive(); drop(); if (open) leave(); if (gone && aimed && !CharacterBase.IsInReticuleMode()) CharacterBase.SetReticuleMode(); aimed = false; return; }
        if (!on1) return; if (now == undefined) { if (!SwlPadRota.resting() && tick % 4 != 0) return; var f:Object = find(); if (f == undefined) return; now = f.kind; now.begin(f.c); aimed = n - SwlPadRota.aimAt < 1500; tries = 0; at = 0; SwlPadBar.say("world: " + now.kind + " window, " + (aimed ? "aiming before" : "pointer before")); }
        now.tick(open); if (now == undefined) return; if (open) { draw(); return; } plate._visible = false;
        if (host.shown != 0 || now.w._visible == false || tries > 4 || (tries > 0 && n - at < 1500)) return; tries++; at = n; if (now.light) SwlPadCfg.askLight(28, now.pages == true); else host.request(28); // again if the DLL missed it
    }
    function leave():Void { going = true; host.showScreen(0); SwlPadCfg.tap("NONE"); going = false; }
    function show(v:Boolean):Void {
        if (v == open) return; open = v; if (v) { if (now == undefined) { open = false; leave(); return; } shownAt = n; tries = 0; now.shown(); draw(); return; }
        plate._visible = false; unmark(); now.hidden(); if (going || now == undefined || host.next != 0) return; if (now.typing) { now.words_(); return; } now.close(); // Circle, which the DLL has already acted on; from the keyboard over a computer it goes back to the words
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
        var s:String = Math.round(r.xMin) + " " + Math.round(r.yMin) + " " + Math.round(r.xMax) + " " + Math.round(r.yMax); if (s == marked && mark._parent == m) return; unmark(); marked = s; var w:Number = r.xMax - r.xMin; var h:Number = r.yMax - r.yMin; mark = SwlPadPopup.mark(m, r.xMin, r.yMin, w, h, glyph ? w : undefined, h);
    }
    function unmark():Void { mark.removeMovieClip(); mark = undefined; marked = ""; }

    // ---- the line below the window ----
    function tell(s:String):Void { note = s; noteAt = n; SwlPadSound.play("refuse"); }
    function draw():Void {
        if (note != "" && n - noteAt > 4000) note = ""; var b:Object = now.box().getBounds(mc); if (now.hint() == "" || b == undefined || b.xMin > 100000 || b.yMin == undefined) { plate._visible = false; return; }
        var s:String = note != "" ? note : now.title(); var h:String = now.hint(); var v:Object = Stage["visibleRect"]; var k:Number = SwlPadArt.strip_(W); plate._visible = true; plate._xscale = plate._yscale = k * 100;
        if (said != s + "|" + h) { said = s + "|" + h; full = fill(s, h, W); } // its height when it is as wide as it likes
        var w:Number = W; var tall:Number = full * k; var x:Number = (b.xMin + b.xMax) / 2 - W * k / 2; var y:Number = b.yMax + 8; if (y + tall > v.y + v.height) y = b.yMin - tall - 8;
        if (y < v.y + 4) { // no room above or below: beside it, on the wider side and as narrow as that is, or over its lower part
            var l:Number = b.xMin - v.x; var r:Number = v.x + v.width - b.xMax; var most:Number = Math.max(l, r) / k - 16; if (most > 140) { w = Math.floor(Math.min(W, most)); x = l > r ? b.xMin - w * k - 8 : b.xMax + 8; y = Math.max(v.y + 4, b.yMin); } else y = v.y + v.height - tall - 6;
        }
        fill(s, h, w); plate._x = Math.max(v.x + 4, Math.min(v.x + v.width - w * k - 4, x));
        plate._y = y;
    }
    function fill(s:String, h:String, w:Number):Number { // returns the height
        var one:Boolean = s == ""; var top:Number = one ? 14 : 37; if (drawn == s + "|" + h + "|" + w) return top + help.high; drawn = s + "|" + h + "|" + w; name._width = w - 24; SwlPadArt.short(name, s); name.textColor = note != "" ? SwlPadArt.BAD : SwlPadArt.TEXT;
        if (help.w != w - 24) { help.w = w - 24; help.text = ""; } help.text = h; help.mc._y = one ? 7 : 30; SwlPadArt.wipe(dark); SwlPadArt.glass(dark, 0, 0, w, top + help.high, 6, SwlPadArt.CLEAR); return top + help.high;
    }
}
