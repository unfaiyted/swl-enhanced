// Moving and resizing the HUD with the d-pad: our own parts through swlpad.ini, the game's through the settings its own edit mode uses.
import com.GameInterface.DistributedValue;
class SwlPadLayout {
    static var PARTS:Array = [["Cross hotbar", "", "Bar"], ["Quest list", "", "Quests"], ["Chat", "", "Chat"], ["Map window", "", "Map"], ["Your casts", "", "Cast"], ["Your target's casts", "", "CastTarget"], ["Party list", "", "Party"], ["Your health", "", "Health"], ["Your target", "", "Target"], ["Your dodge", "", "Dodge"], ["Loot list", "", "Loot"], // name, the game's module, prefix of its settings
        ["The game's health display", "PlayerInfo", "PlayerInfo"], ["The game's target display", "TargetInfo", "TargetInfo"], ["The game's cast bar", "PlayerCastBar", "PlayerCastbar"], ["The game's cast bar, target", "TargetCastBar", "TargetCastbar"], ["Compass", "Compass", "Compass"], ["Left weapon gauge", "LeftWeaponStatus", "LeftWeaponStatus"], ["Right weapon gauge", "RightWeaponStatus", "RightWeaponStatus"],
        ["Left weapon energy", "LeftEnergy", "LeftEnergy"], ["Right weapon energy", "RightEnergy", "RightEnergy"], ["The game's ability bar", "AbilityBar", "AbilityBar"], ["Ultimate ability", "UltimateAbility", "UltimateAbility"], ["The game's mission tracker", "MissionTracker", "MissionTracker"], ["Notifications", "SignUpNotifications", "SignupNotifications"], ["Minimap", "", "Minimap"], ["PvP score", "PvPMiniScoreView", "PvPMiniScoreboard"], ["Envelope and other notices", "AnimaWheelLink", "AnimaWheelLink"]];
    static var GROUPS:Array = ["Displays", "Messages"]; // the second: what the game shows now and then, see SwlPadMoved. All of it is always listed, with an example in its place
    var mc:MovieClip; var host:SwlPadBar; var open:Boolean; var sel:Number; var parts:Array; var group:Number; var kept:Number; var tab:TextField; var example:MovieClip; var frame_:MovieClip; var box:MovieClip; var head:TextField; var sub:SwlPadHint;
    function SwlPadLayout(m:MovieClip, b:SwlPadBar) {
        mc = m; host = b; open = false; sel = group = kept = 0; mc._visible = false;
    }
    var made:Boolean; function make():Void { // the parts of the window: one window a frame soon after the start, see SwlPadLater, or at once when it is opened before that
        made = true; example = SwlPadArt.clip(mc, "example"); frame_ = SwlPadArt.clip(mc, "frame"); box = SwlPadArt.clip(mc, "box"); SwlPadArt.glass(box, 0, 0, 470, 116, 6, SwlPadArt.CLEAR);
        head = SwlPadArt.text(box, "head", 10, 32, 450, 18, "center", false, SwlPadArt.TEXT); SwlPadArt.key(box, "from", 14, 31, "L1"); SwlPadArt.key(box, "next", 427, 31, "R1"); tab = SwlPadArt.text(box, "tab", 60, 8, 350, 14, "center", true, SwlPadArt.GOLD); SwlPadArt.key(box, "less", 14, 7, "L2"); SwlPadArt.key(box, "more", 427, 7, "R2"); sub = new SwlPadHint(box, "sub", 10, 62, 450, 13, "center", false, SwlPadArt.SOFT);
    }
    static function num(k:String, other:Number):Number { var n:Number = Number(DistributedValue.GetDValue(k)); return isNaN(n) ? other : n; }
    static function module(n:String):MovieClip { return n == "" ? undefined : _global.com.Utils.HUDController.GetModule(n); }
    static function mode(v:Boolean):Void { _global.com.Utils.GlobalSignal.SignalSetGUIEditMode.Emit(v); } // empty displays show a placeholder then
    function show(v:Boolean):Void {
        if (v == open) return; if (v && !made) make(); open = v; mc._visible = v; mode(v); host.cast.preview(v); host.dodge.preview(v); host.gains.preview(v); host.party.preview(v); host.frames.preview(v); if (!v) { SwlPadCfg.flush(); return; }
        list();
        if (sel >= parts.length) sel = 0; var s:Object = Stage["visibleRect"]; var k:Number = SwlPadArt.scale(470, 116); box._xscale = box._yscale = k * 100; box._x = s.x + (s.width - 470 * k) / 2; box._y = s.y + s.height * .4; redraw();
    }
    function list():Void {
        parts = []; if (group == 1) { parts = SwlPadMoved.PARTS; return; }
        for (var i:Number = 0; i < PARTS.length; i++) { var p:Array = PARTS[i]; var m:MovieClip = module(p[1]); if (p[1] == "" ? p[2] == "Minimap" || (p[2] == "Map" ? host.map.open : SwlPadCfg.num(p[2] + ".Show") != 0) : m != undefined && m._visible) parts.push(p); }
    }
    function note(p:Array):Boolean { return p[2].length == 1; }
    function own(p:Array):Boolean { return p[2] == "Bar" || p[2] == "Quests" || p[2] == "Chat" || p[2] == "Map" || p[2] == "Party" || p[2] == "Dodge" || p[2] == "Loot" || p[2] == "Health" || p[2] == "Target" || p[2].substr(0, 4) == "Cast"; }
    static function limit(key:String, v:Number):Number { var P:Array = SwlPadCfg.LOOK.concat(SwlPadCfg.QUESTS, SwlPadCfg.CHAT, SwlPadCfg.CAST, SwlPadCfg.MAP, SwlPadCfg.PARTY); for (var i:Number = 0; i < P.length; i++) if (P[i][1] == key) return Math.max(P[i][4], Math.min(P[i][5], v)); return v; }
    function move(p:Array, dx:Number, dy:Number):Void {
        if (note(p)) { var c:Object = host.moved.area(p); var e:Object = Stage["visibleRect"]; if ((dx < 0 && c.xMin + dx < e.x - 40) || (dx > 0 && c.xMax + dx > e.x + e.width + 40)) dx = 0; if ((dy < 0 && c.yMin + dy < e.y) || (dy > 0 && c.yMax + dy > e.y + e.height)) dy = 0; if (dx) shift(p, "X", SwlPadMoved.get(p[0], "X") + dx); if (dy) shift(p, "Y", SwlPadMoved.get(p[0], "Y") + dy); return; }
        if (own(p)) { if (p[2] == "Map") host.map.keepPlace(); if (dx) SwlPadCfg.change(p[2] + ".X", String(limit(p[2] + ".X", SwlPadCfg.num(p[2] + ".X") + dx))); if (dy) SwlPadCfg.change(p[2] + ".Y", String(limit(p[2] + ".Y", SwlPadCfg.num(p[2] + ".Y") + dy))); host.applyConfig(); return; }
        if (p[2] == "Minimap") { map(Math.max(0, num("MinimapTopOffset", 25) + dy), Math.max(0, num("MinimapRightOffset", 0) - dx)); return; }
        var m:MovieClip = module(p[1]); var s:Object = Stage["visibleRect"]; var x:Number = m._x + dx; var y:Number = m._y + dy; var r:Object = p[1] == "AnimaWheelLink" ? area(p) : m.getBounds(_root); // some of it always stays on the screen
        if (r.xMin + dx > s.x + s.width - 30 || r.xMax + dx < s.x + 30) x = m._x; if (r.yMin + dy > s.y + s.height - 30 || r.yMax + dy < s.y + 30) y = m._y;
        m._x = x; m._y = y; DistributedValue.SetDValue(p[2] + "X", x - s.x); DistributedValue.SetDValue(p[2] + "Y", y - s.y);
    }
    static function shift(p:Array, what:String, v:Number):Void { SwlPadCfg.change("Moved." + p[0] + what, String(v)); }
    static function map(top:Number, right:Number):Void { DistributedValue.SetDValue("MinimapTopOffset", top); DistributedValue.SetDValue("MinimapRightOffset", right); _global.com.GameInterface.WaypointInterface.MoveMinimap(top, right); }
    function size(p:Array, d:Number):Void {
        if (note(p)) { if (SwlPadMoved.scales(p)) shift(p, "Scale", Math.max(50, Math.min(200, SwlPadMoved.get(p[0], "Scale") + d))); return; }
        if (p[2] == "Map") { var S:Array = ["Map.Width", "Map.Height"]; for (var i:Number = 0; i < 2; i++) SwlPadCfg.change(S[i], String(limit(S[i], Math.round(SwlPadCfg.num(S[i]) * (1 + d / 100))))); host.applyConfig(); return; }
        if (own(p)) { SwlPadCfg.change(p[2] + ".Scale", String(limit(p[2] + ".Scale", SwlPadCfg.num(p[2] + ".Scale") + d))); host.applyConfig(); return; }
        DistributedValue.SetDValue(p[2] + "Scale", Math.max(50, Math.min(200, num(p[2] + "Scale", 100) + d)));
    }
    function reset(p:Array):Void {
        if (note(p)) { shift(p, "X", 0); shift(p, "Y", 0); if (SwlPadMoved.scales(p)) shift(p, "Scale", 100); return; }
        if (own(p)) { var k:Array = p[2] == "Map" ? [".X", ".Y", ".Width", ".Height"] : [".X", ".Y", ".Scale"]; for (var i:Number = 0; i < k.length; i++) SwlPadCfg.change(p[2] + k[i], SwlPadCfg.def(p[2] + k[i])); host.applyConfig(); return; }
        if (p[2] == "Minimap") { map(25, 0); DistributedValue.SetDValue("MinimapScale", 100); return; }
        DistributedValue.SetDValue(p[2] + "X", "undefined"); DistributedValue.SetDValue(p[2] + "Y", "undefined"); DistributedValue.SetDValue(p[2] + "Scale", 100); _global.com.Utils.HUDController.Layout(); // the game works out the standard place again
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
        if (p[2] == "Minimap") { var s:Object = Stage["visibleRect"]; var k:Number = 215 * num("MinimapScale", 100) / 100; var r:Number = s.x + s.width - num("MinimapRightOffset", 0); var t:Number = s.y + num("MinimapTopOffset", 25); return {xMin:r - k, xMax:r, yMin:t, yMax:t + k}; }
        if (p[2] == "Bar") { var z:Number = host.bar._xscale / 100; return {xMin:host.bar._x - SwlPadBar.WIDE / 2 * z, xMax:host.bar._x + SwlPadBar.WIDE / 2 * z, yMin:host.bar._y - SwlPadBar.TALL / 2 * z, yMax:host.bar._y + SwlPadBar.TALL / 2 * z}; } // without its soft shadow
        if (p[1] == "AnimaWheelLink") { var e:MovieClip = module(p[1]).m_EditModeMask; if (e._visible && e._width > 4) return e.getBounds(_root); } // what it hides, its list among it, counts for Flash too
        if (p[2] == "Quests") return host.tracker.area(); return (p[2] == "Chat" ? host.log.ground : p[2] == "Map" ? host.map.pane : p[2] == "Party" ? host.party.mc : p[2] == "Dodge" ? host.dodge.back : p[2] == "Loot" ? host.gains.back : p[2] == "Health" ? host.frames.me.back : p[2] == "Target" ? host.frames.foe.back : p[2] == "Cast" ? host.cast.bars[0].back : p[2] == "CastTarget" ? host.cast.bars[1].back : module(p[1])).getBounds(_root);
    }
    function show_(p:Array, a:Object):Void { // an example, unless the real thing is there
        var say:String = note(p) && host.moved.live(p) == undefined ? p[3] : ""; example._visible = say != ""; if (say == "") return; var w:Number = a.xMax - a.xMin; var h:Number = a.yMax - a.yMin; example._x = a.xMin; example._y = a.yMin; var key:String = say + Math.round(w) + " " + Math.round(h); if (example.key == key) return; example.key = key;
        SwlPadArt.wipe(example); example.t.removeTextField(); SwlPadArt.box(example, 0, 0, w, h, 6, SwlPadArt.GROUND, 70); var z:Number = Math.max(13, Math.min(33, h * .5)); SwlPadArt.text(example, "t", 6, (h - z * 1.4) / 2, w - 12, z, "center", true, SwlPadArt.TEXT).text = say;
    }
    function redraw():Void {
        if (!open) return; var p:Array = parts[sel]; var a:Object = area(p); show_(p, a); SwlPadArt.wipe(frame_); SwlPadArt.ring(frame_, a.xMin - 4, a.yMin - 4, Math.max(20, a.xMax - a.xMin + 8), Math.max(20, a.yMax - a.yMin + 8), 8, 3, SwlPadArt.GOLD, 100);
        tab.text = GROUPS[group]; var c:Number = 0; if (note(p) && box._y < a.yMax && box._y + box._height > a.yMin) c = 1; var s:Object = Stage["visibleRect"]; var up:Number = s.y + s.height * .4; box._y = !c && !(up < a.yMax && up + box._height > a.yMin) ? up : (a.yMin + a.yMax) / 2 > s.y + s.height / 2 ? Math.max(s.y + 8, a.yMin - box._height - 16) : Math.min(s.y + s.height - box._height - 8, a.yMax + 16);
        head.text = (note(p) ? p[1] : p[0]) + "     " + (sel + 1) + " / " + parts.length; sub.text = host.help(note(p) && !SwlPadMoved.scales(p) ? ["Square: standard place", "L1 / R1: part", "L2 / R2: group", "D-pad: move"] : ["Cross: smaller", "Square: standard", "Triangle: larger", "L1 / R1: part", "L2 / R2: group", "D-pad: move"]);
    }
    function frame():Void { if (host.tick % 10 == 0) redraw(); }
}
