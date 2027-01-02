// Moving and resizing the HUD with the d-pad: our own parts through swlpad.ini, the game's through the settings its own edit mode uses (SwlPadPlaces).
class SwlPadLayout {
    static var PARTS:Array = [["Hotbar", "", "Bar"], ["Quest list", "", "Quests"], ["Chat", "", "Chat"], ["Map window", "", "Map"], ["Your casts", "", "Cast"], ["Your target's casts", "", "CastTarget"], ["Party list", "", "Party"], ["Your health", "", "Health"], ["Your target", "", "Target"], ["Your dodge", "", "Dodge"], ["Loot list", "", "Loot"]]; // name, nothing, prefix of its settings. The game's own come after them
    static var GROUPS:Array = ["Displays", "Messages"]; // the second: what the game shows now and then, see SwlPadMoved. All of it is always listed, with an example in its place
    var mc:MovieClip; var host:SwlPadBar; var open:Boolean; var sel:Number; var parts:Array; var group:Number; var kept:Number; var tab:TextField; var example:MovieClip; var frame_:MovieClip; var box:MovieClip; var head:TextField; var sub:SwlPadHint;
    function SwlPadLayout(m:MovieClip, b:SwlPadBar) {
        mc = m; host = b; open = false; sel = group = kept = 0; mc._visible = false;
    }
    var hit:String; var made:Boolean; function make():Void { // the parts of the window: one window a frame soon after the start, see SwlPadLater, or at once when it is opened before that
        made = true; example = SwlPadArt.clip(mc, "example"); frame_ = SwlPadArt.clip(mc, "frame"); box = SwlPadArt.clip(mc, "box"); SwlPadArt.glass(box, 0, 0, 470, 116, 6, SwlPadArt.CLEAR);
        head = SwlPadArt.text(box, "head", 10, 32, 450, 18, "center", false, SwlPadArt.TEXT); SwlPadArt.key(box, "from", 14, 31, "L1"); SwlPadArt.key(box, "next", 427, 31, "R1"); tab = SwlPadArt.text(box, "tab", 60, 8, 350, 14, "center", true, SwlPadArt.GOLD); SwlPadArt.key(box, "less", 14, 7, "L2"); SwlPadArt.key(box, "more", 427, 7, "R2"); sub = new SwlPadHint(box, "sub", 10, 62, 450, 13, "center", false, SwlPadArt.SOFT);
    }
    function show(v:Boolean):Void {
        if (v == open) return; if (v && !made) make(); open = v; mc._visible = v; SwlPadPlaces.mode(v); if (!v) host.tracker.preview(false); host.cast.preview(v); host.dodge.preview(v); host.frames.preview(v); if (!v) { host.gains.preview(false); host.party.preview(false); SwlPadCfg.flush(); host.frames.gauges.fit(); return; }
        list();
        if (sel >= parts.length) sel = 0; var s:Object = Stage["visibleRect"]; var k:Number = SwlPadArt.scale(470, 116); box._xscale = box._yscale = k * 100; box._x = s.x + (s.width - 470 * k) / 2; box._y = s.y + s.height * .4; redraw();
    }
    function beside():Void { // by itself the loot list has the place of the party list: only the chosen one of the two has an example, so that one can read both. The same with the two quest lists
        var l:Boolean = group == 0 && parts[sel][2] == "Loot"; var g:Boolean = l || SwlPadCfg.num("Party.Show") == 0; if (host.gains.trying != g) host.gains.preview(g); if (host.party.trying == l) host.party.preview(!l); var q:Boolean = parts[sel][2] != "MissionTracker"; if (host.tracker.trying != q) host.tracker.preview(q);
    }
    function list():Void {
        parts = []; if (group == 1) { parts = SwlPadMessages.PARTS; return; }
        var all:Array = PARTS.concat(SwlPadPlaces.PARTS); for (var i:Number = 0; i < all.length; i++) { var p:Array = all[i]; var m:MovieClip = SwlPadPlaces.module(p[1]); if (p[1] == "" ? p[2] == "Minimap" || (p[2] == "Map" ? host.map.open : SwlPadCfg.num(p[2] + ".Show") != 0) : SwlPadPlaces.RARE[p[2]] != undefined || (m != undefined && m._visible)) parts.push(p); }
    }
    function note(p:Array):Boolean { return p[2].length == 1; }
    function own(p:Array):Boolean { return p[2] == "Bar" || p[2] == "Quests" || p[2] == "Chat" || p[2] == "Map" || p[2] == "Party" || p[2] == "Dodge" || p[2] == "Loot" || p[2] == "Health" || p[2] == "Target" || p[2].substr(0, 4) == "Cast"; }
    static function limit(key:String, v:Number):Number { var P:Array = SwlPadCfg.LOOK.concat(SwlPadCfg.QUESTS, SwlPadCfg.CHAT, SwlPadCfg.CAST, SwlPadCfg.MAP, SwlPadCfg.PARTY); for (var i:Number = 0; i < P.length; i++) if (P[i][1] == key) return Math.max(P[i][4], Math.min(P[i][5], v)); return v; }
    function move(p:Array, dx:Number, dy:Number):Void {
        if (note(p)) { var c:Object = host.moved.area(p); var e:Object = Stage["visibleRect"]; if ((dx < 0 && c.xMin + dx < e.x - 40) || (dx > 0 && c.xMax + dx > e.x + e.width + 40)) dx = 0; if ((dy < 0 && c.yMin + dy < e.y) || (dy > 0 && c.yMax + dy > e.y + e.height)) dy = 0; if (dx) shift(p, "X", host.moved.get(p[0], "X") + dx); if (dy) shift(p, "Y", host.moved.get(p[0], "Y") + dy); return; }
        if (own(p)) { if (p[2] == "Map") host.map.keepPlace(); if (dx) SwlPadCfg.change(p[2] + ".X", String(limit(p[2] + ".X", from(p, ".X", clip(p).heldX, dx)))); if (dy) SwlPadCfg.change(p[2] + ".Y", String(limit(p[2] + ".Y", from(p, ".Y", clip(p).heldY, dy)))); host.applyConfig(); return; }
        if (p[2] == "Minimap") { SwlPadPlaces.map(Math.max(0, SwlPadPlaces.num("MinimapTopOffset", 25) + dy), Math.max(0, SwlPadPlaces.num("MinimapRightOffset", 0) - dx)); return; }
        var m:MovieClip = SwlPadPlaces.module(p[1]); var s:Object = Stage["visibleRect"]; var r:Object = area(p); var x:Number = (m == undefined ? r.xMin : m._x) + SwlPadPlaces.step(dx, r.xMin, r.xMax, s.x, s.x + s.width); var y:Number = (m == undefined ? r.yMin : m._y) + SwlPadPlaces.step(dy, r.yMin, r.yMax, s.y, s.y + s.height); // some of it always stays on the screen
        SwlPadPlaces.put(p, x, y);
    }
    function clip(p:Array):MovieClip { var k:String = p[2]; return k == "Bar" ? host.bar : k == "Quests" ? host.tracker.mc : k == "Chat" ? host.log.mc : k == "Party" ? host.party.mc : k == "Dodge" ? host.dodge.mc : k == "Loot" ? host.gains.mc : k == "Health" ? host.frames.me.mc : k == "Target" ? host.frames.foe.mc : k == "Cast" ? host.cast.bars[0].mc : k == "CastTarget" ? host.cast.bars[1].mc : undefined; }
    static function from(p:Array, what:String, held:Number, d:Number):Number { // the setting after a step. A part chosen on a larger screen may be held at the edge here (SwlPadPlaces.inside): then the step goes from where it is seen, and one further out changes nothing
        var k:String = p[2] + what; var n:Number = SwlPadCfg.num(k); if (held * d < 0) return n; if (!held) held = 0; return p[2] == "Map" || p[2] == "Party" || p[2] == "Quests" || p[2] == "Chat" ? Math.round(n + held) + d : Math.round(SwlPadCfg.back(k, SwlPadCfg.at(k) + held + d)); // these four do not grow with the screen; the others go by points of it
    }
    static function shift(p:Array, what:String, v:Number):Void { SwlPadCfg.change("Moved." + p[0] + what, String(v)); }
    function size(p:Array, d:Number):Void {
        if (note(p)) { if (SwlPadMessages.scales(p)) shift(p, "Scale", Math.max(50, Math.min(200, host.moved.get(p[0], "Scale") + d))); return; }
        if (p[2] == "Map") { var S:Array = ["Map.Width", "Map.Height"]; for (var i:Number = 0; i < 2; i++) SwlPadCfg.change(S[i], String(limit(S[i], Math.round(SwlPadCfg.num(S[i]) * (1 + d / 100))))); host.applyConfig(); return; }
        if (own(p)) { SwlPadCfg.change(p[2] + ".Scale", String(limit(p[2] + ".Scale", SwlPadCfg.num(p[2] + ".Scale") + d))); host.applyConfig(); return; }
        SwlPadPlaces.size(p, SwlPadPlaces.num(p[2] + "Scale", 100) + d);
    }
    function reset(p:Array):Void {
        if (note(p)) { shift(p, "X", 0); shift(p, "Y", 0); if (SwlPadMessages.scales(p)) shift(p, "Scale", 100); return; }
        if (own(p)) { var k:Array = p[2] == "Map" ? [".X", ".Y", ".Width", ".Height"] : [".X", ".Y", ".Scale"]; for (var i:Number = 0; i < k.length; i++) SwlPadCfg.change(p[2] + k[i], SwlPadSizes.usual(p[2] + k[i], SwlPadCfg.def(p[2] + k[i]))); host.applyConfig(); return; }
        SwlPadPlaces.reset(p);
    }
    function press(b:Number):Void {
        var n:Number = parts.length; var p:Array = parts[sel];
        if (b == SwlPadMenu.L2 || b == SwlPadMenu.R2) { group = 1 - group; var was:Number = sel; list(); sel = kept < parts.length ? kept : 0; kept = was; redraw(); return; }
        if (b == SwlPadMenu.L1) sel = (sel + n - 1) % n; else if (b == SwlPadMenu.R1) sel = (sel + 1) % n;
        else if (b == SwlPadMenu.LEFT) move(p, -8, 0); else if (b == SwlPadMenu.RIGHT) move(p, 8, 0); else if (b == SwlPadMenu.UP) move(p, 0, -8); else if (b == SwlPadMenu.DOWN) move(p, 0, 8);
        else if (b == SwlPadMenu.TRIANGLE) size(p, 5); else if (b == SwlPadMenu.CROSS) size(p, -5); else if (b == SwlPadMenu.SQUARE) reset(p); redraw();
    }
    function area(p:Array):Object {
        if (note(p)) { var now:Object = host.moved.live(p); return now == undefined || !(now.xMax - now.xMin > 4) || now.xMin > 100000 ? host.moved.area(p) : now; }
        if (p[2] == "Bar") { var z:Number = host.bar._xscale / 100; return {xMin:host.bar._x - SwlPadBar.WIDE / 2 * z, xMax:host.bar._x + SwlPadBar.WIDE / 2 * z, yMin:host.bar._y - SwlPadBar.TALL / 2 * z, yMax:host.bar._y + SwlPadBar.TALL / 2 * z}; } // without its soft shadow
        if (!own(p)) return SwlPadPlaces.area(p);
        if (p[2] == "Quests") return host.tracker.area(); return (p[2] == "Chat" ? host.log.ground : p[2] == "Map" ? host.map.pane : p[2] == "Party" ? host.party.mc : p[2] == "Dodge" ? host.dodge.back : p[2] == "Loot" ? host.gains.back : p[2] == "Health" ? host.frames.me.back : p[2] == "Target" ? host.frames.foe.back : p[2] == "Cast" ? host.cast.bars[0].back : p[2] == "CastTarget" ? host.cast.bars[1].back : undefined).getBounds(_root);
    }
    function show_(p:Array, a:Object):Void { // an example, unless the real thing is there. Ours draw their own, see show()
        var key:String = note(p) ? "" : p[2]; var say:String = note(p) ? (host.moved.live(p) == undefined ? p[3] : "") : key == "Chat" ? (host.log.fade > 20 ? "" : p[0]) /* it fades away while nobody says anything */ : SwlPadPlaces.RARE[key] != undefined ? (SwlPadPlaces.there(p) ? "" : SwlPadPlaces.RARE[key][4]) : SwlPadPlaces.empty(p) ? p[0] : ""; example._visible = say != ""; if (say == "") return; var w:Number = a.xMax - a.xMin; var h:Number = a.yMax - a.yMin; example._x = a.xMin; example._y = a.yMin; var k:String = say + Math.round(w) + " " + Math.round(h); if (example.key == k) return; example.key = k; SwlPadExample.draw(example, key, say, w, h);
    }
    function redraw():Void {
        if (!open) return; beside(); var p:Array = parts[sel]; var a:Object = area(p); show_(p, a); SwlPadArt.wipe(frame_); SwlPadArt.ring(frame_, a.xMin - 4, a.yMin - 4, Math.max(20, a.xMax - a.xMin + 8), Math.max(20, a.yMax - a.yMin + 8), 8, 3, SwlPadArt.GOLD, 100);
        tab.text = GROUPS[group]; var c:Number = 0; if (note(p) && box._y < a.yMax && box._y + box._height > a.yMin) c = 1; var s:Object = Stage["visibleRect"]; var up:Number = s.y + s.height * .4; box._y = !c && !(up < a.yMax && up + box._height > a.yMin) ? up : (a.yMin + a.yMax) / 2 > s.y + s.height / 2 ? Math.max(s.y + 8, a.yMin - box._height - 16) : Math.min(s.y + s.height - box._height - 8, a.yMax + 16);
        var e:Boolean = example._visible; var at:String = (e ? Math.round(a.xMin) + " " + Math.round(a.yMin) + " " + example.key : "") + " " + Math.round(box._x) + " " + Math.round(box._y) + " " + box._xscale; if (at != hit) { hit = at; mc.clear(); SwlPadArt.target(mc, box._x, box._y, 4.7 * box._xscale, 1.16 * box._yscale); if (e) SwlPadArt.target(mc, a.xMin, a.yMin, a.xMax - a.xMin, a.yMax - a.yMin); } // for the client only what is drawn into the clip itself takes a click
        head.text = (note(p) ? p[1] : p[0]) + "     " + (sel + 1) + " / " + parts.length; sub.text = host.help(note(p) && !SwlPadMessages.scales(p) ? ["Square: standard place", "L1 / R1: part", "L2 / R2: group", "D-pad: move"] : ["Cross: smaller", "Square: standard", "Triangle: larger", "L1 / R1: part", "L2 / R2: group", "D-pad: move"]);
    }
    function frame():Void { if (host.tick % 10 == 0) redraw(); }
}
