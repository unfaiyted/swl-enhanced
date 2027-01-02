// The game's own messages at places the player has chosen, second group of the HUD layout, and what the mouse can move: subtitles, short messages, hints and so on. The game has no settings for these.
// Everything is an offset from where the game puts it, so its own rules for screens and languages stay. 0 / 0 / 100: not touched at all.
// Each of our two UIs has a class of its own on top of this one: where the settings come from, and when things are being moved.
class SwlPadMessages {
    // key in [Moved], label, kind: "t" subtitles, "m" a module (its name for HUDController or _root), "p" start places inside GetEffectsController, "s" our own sign for unread mail (SwlPadMail), which puts itself there. Then an example.
    static var PARTS:Array = [["Subtitles", "Subtitles", "t", "What people say appears here."], ["Fifo", "Short messages", "m", "A short message of the game", "FIFO"], ["Mission", "Mission progress", "m", "Mission tier complete", "MissionTierTextEffect"],
        ["Hint", "Hints for new players", "p", "A hint for new players", ["m_TutorialStartPos"]], ["Reward", "Rewards, titles and levels", "p", "You receive something", ["m_GetEffectStartPos", "m_TitleEffectStartPos", "m_LevelEffectStartPos"]], ["Lore", "Achievements and lore", "p", "Lore found", ["m_AchievementStartPos", "m_LoreStartPos"]], ["Pointer", "Line shown with the pointer", "m", "Press a button to aim again", "MouseModeOverlay"], ["Mail", "Sign for new mail", "s", "Mail"]]; static var MAIL:Array = PARTS[PARTS.length - 1];
    var titles:Array; var tick:Number; var told:Object; var chosen:Array; var some:Boolean; // chosen: what the player chose for each, read when the settings are others; asking for all of it in every frame costs more than the rest of the UI. some: is any of them moved?
    function SwlPadMessages() { titles = []; chosen = []; tick = 0; told = {}; some = false; }
    function parts():Array { return PARTS; } // for SwlPadMove, a clip of its own
    function setting(key:String, usual:Number):Number { return usual; }
    function opened():Boolean { return false; } // are they being moved?
    function stamp():Object { return undefined; } // another one when the settings are others
    function say(s:String):Void {}
    function sign():Void {} // the settings were read: our own sign takes its place
    function get(id:String, what:String):Number { return setting("Moved." + id + what, what == "Scale" ? 100 : 0); }
    static function scales(p:Array):Boolean { return p[2] != "p"; } // the game draws those in one size for all
    static function part(n:String):MovieClip { var c:MovieClip = _root[n.toLowerCase()]; return c == undefined ? _root[n] : c; }
    static function module(p:Array):MovieClip { var c:MovieClip = p[4] == "FIFO" ? _global.com.Utils.HUDController.GetModule("FIFO") : part(p[4]); if (c == null) c = undefined; return p[0] == "Pointer" ? c.m_OverlayText : c; }
    static function unit():Number { var n:Number = Number(com.GameInterface.DistributedValue.GetDValue("GUIResolutionScale")); return n > 0 ? n : 1; }

    function frame():Void { var open:Boolean = opened(); if (open || (tick % 10 == 0 && of !== stamp())) { of = open ? undefined : stamp(); read(open); } tick++; if (some) apply(false); } var of:Object; /* the settings as they were read */ var made:Number; var many:Number; var until:Number; // made, many: the client's list of windows as it was last; until: the step up to which one of them may still become a subtitle
    function read(open:Boolean):Void { sign(); some = false; for (var i:Number = 0; i < PARTS.length; i++) { var p:Array = PARTS[i]; var o:Object = {x:get(p[0], "X"), y:get(p[0], "Y"), k:scales(p) ? get(p[0], "Scale") : 100}; o.on_ = p[2] != "s" && (open || chosen[i].on_ == true || o.x != 0 || o.y != 0 || o.k != 100); chosen[i] = o; if (o.on_) some = true; } } // on_: moved, now or before; the others are left alone altogether
    function apply(home:Boolean):Void { // home: everything back to where the game had it
        for (var i:Number = 0; i < PARTS.length; i++) { if (chosen[i].on_ != true) continue; var p:Array = PARTS[i]; if (p[2] == "p" && !home && tick % 10 != 1 && !opened()) continue; /* only read when the game shows one, and made anew when the screen changes */ var x:Number = home ? 0 : chosen[i].x; var y:Number = home ? 0 : chosen[i].y; var k:Number = home ? 100 : chosen[i].k;
            if (p[2] == "t") subtitles(x, y, k); else if (p[2] == "m") place(module(p), x, y, k / 100, middle(p)); else { var g:Object = part("GetEffectsController"); for (var j:Number = 0; j < p[4].length; j++) point(g[p[4][j]], x, y, p[0] == "Hint" ? 10 : undefined); } }
    }
    static function middle(p:Array):Object { var v:Object = Stage["visibleRect"]; return p[0] == "Mission" ? {x:v.x + v.width / 2, y:v.y + v.height * .35} : {x:0, y:0}; } // the point that stays when it grows, in the module's own coordinates
    static function point(o:Object, x:Number, y:Number, low:Number):Void { // read by the game whenever it shows one of these; it makes new points when the screen changes
        if (o == undefined || (o.swlx == undefined && x == 0 && y == 0)) return; if (o.swlx == undefined) { o.swlx = o.x; o.swly = o.y; } o.x = (o.swlx < low && (x != 0 || y != 0) ? low : o.swlx) + x; o.y = o.swly + y; // low: on a screen narrower than 1430 the game puts its hints partly beyond the left edge. What is moved counts from inside, as its frame does
    }
    static function place(c:MovieClip, x:Number, y:Number, k:Number, at:Object):Void {
        if (c._parent == undefined) return; var o:Object = c.swlmoved; if (o == undefined) { if (x == 0 && y == 0 && k == 1) return; o = {}; c.swlmoved = o; }
        if (o.x == undefined || Math.abs(c._x - o.x) > .2) o.bx = c._x; if (o.y == undefined || Math.abs(c._y - o.y) > .2) o.by = c._y; if (o.s == undefined || Math.abs(c._xscale - o.s) > .2) o.bs = c._xscale; // the game has put it somewhere anew
        var f:Number = o.bs / 100; var s:Number = o.bs * k; var tx:Number = o.bx + x + at.x * f * (1 - k); var ty:Number = o.by + y + at.y * f * (1 - k); if (Math.abs(c._xscale - s) > .05) c._xscale = c._yscale = s; if (Math.abs(c._x - tx) > .06) c._x = tx; if (Math.abs(c._y - ty) > .06) c._y = ty; o.x = c._x; o.y = c._y; o.s = c._xscale; // what stands right is not set again: the client would draw it anew each time
    }

    // ---- subtitles: ProjectUtils.Show2DText of the game makes a clip Layer2DText_<number> for each, at the bottom of the screen ----
    function subtitles(x:Number, y:Number, k:Number):Void {
        for (var i:Number = titles.length - 1; i >= 0; i--) if (titles[i]._parent == undefined) titles.splice(i, 1);
        if (x != 0 || y != 0 || k != 100 || opened()) { var S:Object = _global.GUIFramework.SFClipLoader; var a:Number = S.m_NextClipID; var b:Number = S.s_TopLevelClips.length; if (a !== made || b !== many) { made = a; many = b; until = tick + 30; } if (!(a > 0) || tick < until || tick % 30 == 0) fresh(); } // a new one is in the list at once, its text a little later
        for (var j:Number = 0; j < titles.length; j++) title(titles[j], x, y, k);
    }
    // The game keeps a list of its clips (GUIFramework.SFClipLoader), sorted by layer, modal ones last. Subtitles are in the topmost layer, so a new one is among the last few, and nobody has to go through every name in _root in each step.
    // That is still done twice a second, and in every step if the list is not there or not as expected.
    var way:String;
    function fresh():Void {
        var L:Array = _global.GUIFramework.SFClipLoader.s_TopLevelClips; var top:Number = _global.Enums.ViewLayer.e_ViewLayerSplashScreenTop; var good:Boolean = L.length > 0 && top != undefined; var w:String = good ? "the game's list" : "all names"; if (w != way) { way = w; say("moved: subtitles are found by " + w); }
        if (good) for (var i:Number = L.length - 1; i >= 0; i--) { var o:Object = L[i]; if (!(o.m_ModalLevel > 0) && !(o.m_DepthLayer >= top)) break; if (String(o.m_ObjectName).substr(0, 12) == "Layer2DText_") found(o.m_Movie); }
        if (!good || tick % 30 == 0) for (var n:String in _root) if (n.substr(0, 12) == "Layer2DText_") found(_root[n]);
    }
    function found(c:MovieClip):Void { if (c.swltitle == undefined && c.label != undefined) begin(c); }
    function begin(c:MovieClip):Void { // the same function also writes headlines (44) and small notes (11)
        var s:Number = Number(c.label.getTextFormat().size); c.swltitle = {x:c._x, y:c._y, s:c._xscale, w:c.label._width, said:""}; if (!told["s" + s]) { told["s" + s] = true; say("moved: a text of the game, letters " + s); } if (s == 44 || s == 11) return; titles.push(c);
    }
    static function title(c:MovieClip, x:Number, y:Number, k:Number):Void {
        var o:Object = c.swltitle; var said:String = x + " " + y + " " + k; if (o.said == said) return; o.said = said; var l:TextField = c.label; if (x == 0 && y == 0 && k == 100) { c._xscale = c._yscale = o.s; l._width = o.w; c._x = o.x; c._y = o.y; l._y = -l._height; return; }
        var v:Object = Stage["visibleRect"]; var s:Number = o.s * k / 100; var wide:Number = o.w * o.s / 100; var at:Number = o.x + wide / 2 + x; var w:Number = Math.min(wide, Math.max(260, 2 * Math.min(at - v.x, v.x + v.width - at) - 20)); // narrower beside the edge, with more lines instead of words outside
        c._xscale = c._yscale = s; l._width = w * 100 / s; l._y = -l._height; c._x = Math.max(v.x + 10, Math.min(v.x + v.width - w - 10, at - w / 2)); c._y = Math.max(v.y + l._height * s / 100 + 6, Math.min(v.y + v.height - 6, o.y + y));
    }

    // ---- for whoever moves them: where it is, or would be ----
    function live(p:Array):Object {
        if (p[2] == "s") return opened() ? area(p) : undefined; // it stands there itself
        if (p[2] == "t") { var c:MovieClip = titles[titles.length - 1]; if (c._parent == undefined) return undefined; var a:Object = c.getBounds(_root); return a; } // whole width: that is how far lines may go
        var m:MovieClip = p[2] == "m" ? module(p) : p[0] == "Hint" ? part("GetEffectsController").m_TutorialClip : undefined; if (m._parent == undefined || !m._visible || !(m._width > 4)) return undefined; return m.getBounds(_root);
    }
    function area(p:Array):Object {
        var v:Object = Stage["visibleRect"]; var u:Number = unit(); var k:Number = scales(p) ? get(p[0], "Scale") / 100 : 1; var x:Number = v.x + v.width / 2; var y:Number; var w:Number = 400 * u; var h:Number = 44 * u; // as the game works it out
        if (p[0] == "Subtitles") { w = Math.min(760 * u, v.width - 120) * k; h = 46 * u * k; y = v.y + Math.min(v.height - 125 * u, v.height * .95 - 70 * u) - h / 2; } else if (p[0] == "Fifo") { w *= k; h *= k; y = v.y + 50 + 80 * u * k; } else if (p[0] == "Mission") { w *= k; h *= k; y = v.y + v.height * .35; }
        else if (p[0] == "Hint") { w = 380 * u; h = 110 * u; x = Math.max(v.x + 10, x - 715 * u) + w / 2; /* see point */ y = v.y + v.height - 350 * u + h / 2; } else if (p[0] == "Reward") { h = 90 * u; y = v.y + 200 * u; } else if (p[0] == "Mail") { w = 30 * u * k; h = 26 * u * k; x = v.x + v.width - Math.max(225, 225 * u) - 15 * u; y = v.y + 3 * u + h / 2; /* left of the minimap, above the counters of missions */ } else if (p[0] == "Lore") { h = 90 * u; y = v.y + v.height - 235 * u; } else { w *= k; h *= k; y = v.y + 75 + h / 2; }
        x += get(p[0], "X"); y += get(p[0], "Y"); return {xMin:x - w / 2, xMax:x + w / 2, yMin:y - h / 2, yMax:y + h / 2};
    }
    function stop():Void { if (some) apply(true); some = false; }
}
