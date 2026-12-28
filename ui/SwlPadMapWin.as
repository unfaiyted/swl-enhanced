// The map window: a small map that stays open while you play. Fades while you walk, takes the pad when it is selected.
// The game's own map is drawn by the client and cannot be moved from here, so this one shows the same pictures (addmaps.py) and the same markers itself. See docs/map.md.
import com.GameInterface.Game.CharacterBase; import com.GameInterface.QuestsBase;
class SwlPadMapWin {
    static var HEAD:Number = 26; static var EDGE:Number = 3; static var BLOCK:Number = 256; static var CLOSEST:Number = 4; static var REACH:Number = 24; // metres a block covers; most pixels per metre; how near the cursor counts, in pixels
    static var FILTERS:Array = ["Everything", "Quests", "Services", "People"]; static var PATHS:Array = ["SwlPad/maps/", "maps/", "SwlPad\\maps\\"];
    static var KINDS:Array = [["TeamMember", "player", "Your group", 3], ["MerchantNPC", "shop", "Shop", 2], ["QuestGiverNPC", "missiongiver", "Mission giver", 1], ["QuestGiverNPCNew", "missiongiver_new", "Mission giver, new", 1], ["QuestGiverItem", "missionitem", "Mission item", 1], ["QuestGiverItemNew", "missionitem_new", "Mission item, new", 1], ["QuestProgressNPC", "missiongiver", "Quest", 1], // the game's name for it, picture, words, filter
        ["ResurrectionPoint", "resurrectionpoint", "Anima well", 2], ["MurderResurrectionPoint", "resurrectionpoint_red", "Anima well", 2], ["Destination", "marker_green", "Place", 0], ["Custom", "marker", "Your marker", 0], ["TrackingTarget", "tracking", "Tracked", 0], ["TombStone", "tombstone", "Where you died", 0], ["TravelNPC", "entrance_zone", "Travel", 2], ["Door", "entrance_zone", "Way through", 2], ["Dungeon", "entrance_dungeon", "Dungeon", 2], ["Region", "entrance_zone", "Region", 2], ["Hub", "entrance_agartha", "Agartha", 2], ["TrainerNPC", "npc", "Trainer", 2], ["BankerNPC", "npc", "Bank", 2], ["BindNPC", "npc", "Anchor", 2],
        ["QuestGoalUnselected", "questlocation", "Quest goal", 1], ["QuestGoalSelected", "questlocation", "Quest goal", 1], ["QuestGoalHighlighted", "questlocation", "Quest goal", 1], ["Quest_Sabotage", "questlocation", "Sabotage quest", 1], ["Quest_Investigation", "questlocation", "Investigation", 1], ["Quest_Story", "questlocation", "Story quest", 1], ["Quest_Action", "questlocation", "Action quest", 1], ["Quest_Dungeon", "questlocation", "Dungeon quest", 1], ["Quest_Raid", "questlocation", "Raid quest", 1], ["Quest_Scenario", "questlocation", "Scenario", 1], ["Quest_PvP", "questlocation", "PvP quest", 1], ["Quest_Item", "questlocation", "Side quest", 1], ["Quest_Lair", "questlocation", "Lair quest", 1], ["Quest_Massacre", "questlocation", "Massacre", 1], ["Quest_Group", "questlocation", "Group quest", 1],
        ["PlayerDragons", "player_dragons", "Dragon", 3], ["PlayerIlluminati", "player_illuminati", "Illuminati", 3], ["PlayerTemplars", "player_templars", "Templar", 3], ["Tower", "tower", "Tower", 0], ["Facility", "facility", "Facility", 0], ["Scenario_Boss", "boss", "Boss", 0], ["Scenario_EnemySpawns", "enemy_spawns", "Enemies arrive here", 0], ["Scenario_NPCHelp", "npc_help", "Needs help", 0], ["PlayfieldBoss", "boss", "Champion", 0], ["PlayfieldBossDefeated", "boss_grey", "Champion, defeated", 0], ["ScannerBlip", "radar_blip", "Signal", 0], ["Energy_Cybernetic", "energy_cybernetic", "Energy", 0],
        ["ControlDragons", "control_dragons", "Held by the Dragon", 0], ["ControlIlluminati", "control_illuminati", "Held by the Illuminati", 0], ["ControlTemplars", "control_templars", "Held by the Templars", 0], ["SpawnDragons", "spawn_dragons", "Dragon camp", 0], ["SpawnIlluminati", "spawn_illuminati", "Illuminati camp", 0], ["SpawnTemplars", "spawn_templars", "Templar camp", 0], ["HotSpot", "hotspot", "Fight", 0]];
    static var ARROWS:Object = {player:"playerdirection", questlocation:"questdirection", tombstone:"tombstonedirection"}; // what the game shows at the edge for those further away
    var mc:MovieClip; var host:SwlPadBar; var open:Boolean; var focused:Boolean; var leaving:Boolean; var ready:Boolean; var W:Number; var H:Number; var VW:Number; var VH:Number; var k:Number; var cx:Number; var cz:Number; var px:Number; var pz:Number; var heading:Number; // centre of the view and you, in metres; k: pixels per metre
    var back:MovieClip; var view:MovieClip; var mask:MovieClip; var ground:MovieClip; var base:MovieClip; var tiles:MovieClip; var marks:MovieClip; var me:MovieClip; var cross:MovieClip; var ring:MovieClip; var head:MovieClip; var foot:MovieClip; var edge:MovieClip; var cone:MovieClip; var dot:MovieClip; var zone:TextField; var filterName:TextField; var info:TextField; var none:TextField; var hint:SwlPadHint; var keys:Array;
    var maps:Object; var pf:Number; var pic:Object; var floor:Number; var way:Number; var sure:Boolean; var loader:MovieClipLoader; var blocks:Object; var source:Object; var sourceOf:Number; var kinds:Object; var list:Array; var filter:Number; var sel:Object;
    var x:Number; var y:Number; var follow:Boolean; var moved:Number; var last:Number; var seenX:Number; var seenZ:Number; var view_:Number; var camera:Object; var checked:Boolean; var drawn:Object; var stirred:Number; var drag:String; var dx:Number; var dy:Number; var travelled:Number; var mouseX:Number; var mouseY:Number; var hover:Boolean; var stale:Boolean; var fit:String; var goal:Object; var wheel:Object;

    function SwlPadMapWin(m:MovieClip, b:SwlPadBar) {
        mc = m; host = b; open = focused = leaving = ready = sure = hover = false; mc._visible = false; way = floor = filter = moved = 0; list = []; blocks = {}; heading = stirred = 0; checked = false; drawn = {}; follow = true; drag = ""; k = 1; cx = cz = px = pz = 0; pf = -1; W = H = 0; last = getTimer(); x = y = 0; stale = true;
        back = SwlPadArt.clip(mc, "back"); view = SwlPadArt.clip(mc, "view"); view._x = EDGE; view._y = HEAD; mask = SwlPadArt.clip(mc, "mask"); mask._x = EDGE; mask._y = HEAD; view.setMask(mask);
        var all:MovieClip = SwlPadArt.clip(view, "all"); ground = SwlPadArt.clip(view, "ground"); base = SwlPadArt.clip(ground, "base"); tiles = SwlPadArt.clip(ground, "tiles"); none = SwlPadArt.text(view, "none", 0, 0, 300, 13, "center", false, SwlPadArt.SOFT); cone = SwlPadArt.clip(view, "cone"); fan(cone); marks = SwlPadArt.clip(view, "marks"); me = SwlPadArt.clip(view, "me"); ring = SwlPadArt.clip(view, "ring"); SwlPadArt.ring(ring, -14, -14, 28, 28, 14, 2.5, SwlPadArt.GOLD, 100); cross = SwlPadArt.clip(view, "cross");
        // The cursor is four golden corners around an open middle: nothing like your own sign, and it does not cover what it stands on
        for (var o:Number = 0; o < 2; o++) { cross.lineStyle(o ? 2 : 5, o ? SwlPadArt.GOLD : SwlPadArt.GROUND, o ? 100 : 60); for (var a:Number = 0; a < 4; a++) { var c:Number = a & 1 ? 1 : -1; var s:Number = a & 2 ? 1 : -1; cross.moveTo(c * 19, s * 11); cross.lineTo(c * 19, s * 19); cross.lineTo(c * 11, s * 19); } } cross.lineStyle(); dot = SwlPadArt.clip(cross, "dot"); SwlPadArt.box(dot, -3, -3, 6, 6, 3, SwlPadArt.GROUND, 70); SwlPadArt.box(dot, -1.75, -1.75, 3.5, 3.5, 1.75, SwlPadArt.GOLD, 100);
        head = SwlPadArt.clip(mc, "head"); var grab:MovieClip = SwlPadArt.clip(head, "grab"); zone = SwlPadArt.text(head, "zone", 8, 3, 200, 13, "left", true, SwlPadArt.TEXT); filterName = SwlPadArt.text(head, "filter", 0, 3, 90, 13, "center", true, SwlPadArt.TEXT); keys = [SwlPadArt.key(head, "from", 0, 1, "L1"), SwlPadArt.key(head, "to", 0, 1, "R1")];
        var shut:MovieClip = SwlPadArt.clip(head, "shut"); SwlPadArt.box(shut, 0, 0, 20, 20, 4, SwlPadArt.KEY, 0); shut.lineStyle(2, SwlPadArt.SOFT, 90); shut.moveTo(6, 6); shut.lineTo(14, 14); shut.moveTo(14, 6); shut.lineTo(6, 14); shut._y = 3;
        foot = SwlPadArt.clip(mc, "foot"); foot._x = EDGE; info = SwlPadArt.text(foot, "info", 8, 4, 200, 14, "left", true, SwlPadArt.TEXT); hint = new SwlPadHint(foot, "hint", 8, 24, 200, 13, "left", false, SwlPadArt.SOFT); edge = SwlPadArt.clip(mc, "edge"); var grip:MovieClip = SwlPadArt.clip(mc, "grip");
        SwlPadArt.box(grip, -18, -18, 20, 20, 0, 0, 0); grip.lineStyle(1.5, SwlPadArt.SOFT, 80); for (var g:Number = 1; g < 4; g++) { grip.moveTo(-3, -4 * g); grip.lineTo(-4 * g, -3); }
        var self:SwlPadMapWin = this; var take = function(c:MovieClip, n:String) { c.useHandCursor = false; c.onPress = function() { self.grab(n); }; c.onRelease = c.onReleaseOutside = function() { self.drop(); }; };
        take(grab, "move"); take(grip, "size"); take(all, "pan"); shut.onRelease = function() { self.close(); };
        wheel = {onMouseWheel:function(d) { if (self.inside()) self.zoom(d > 0 ? 1.2 : 1 / 1.2, self.view._xmouse, self.view._ymouse, true); }}; _global.Mouse.addListener(wheel);
        loader = new MovieClipLoader(); loader.addListener({onLoadInit:function(t) { if (!self.sure) { self.sure = true; SwlPadBar.say("map pictures come from " + SwlPadMapWin.PATHS[self.way]); } }, onLoadError:function(t, e) { self.missing(e); }});
        camera = _global.com.GameInterface.Game.Camera; if (me.attachMovie("map_arrowself", "a", 1) == undefined) { SwlPadBar.say("map: the game's own sign for you is missing"); me.lineStyle(1.5, 0, 80); me.beginFill(0xFF9A1F, 100); me.moveTo(0, -10); me.lineTo(7, 8); me.lineTo(0, 4); me.lineTo(-7, 8); me.lineTo(0, -10); me.endFill(); }
        var index:XML = new XML(); index.ignoreWhite = true; index.onLoad = function(ok:Boolean) { self.maps = {}; if (ok) for (var n:XMLNode = index.firstChild.firstChild; n != null; n = n.nextSibling) { var a:Object = n.attributes; self.maps["m" + a.i] = {i:a.i, w:Number(a.w), h:Number(a.h), v:String(a.v), same:a["as"]}; } else SwlPadBar.say("maps.xml not readable: the map has no pictures"); self.pf = -1; }; index.load("SwlPad/maps/maps.xml");
    }
    function stop():Void { _global.Mouse.removeListener(wheel); }

    // ---- opening, for everything that offers a map ----
    static function get():SwlPadMapWin { return SwlPadMapWin(SwlPadBar.inst.screens[18]); }
    static function start():Void { // our window, or the game's if the settings say so
        var h:SwlPadBar = SwlPadBar.inst; if (SwlPadCfg.num("Map.Use") != 0) { h.showScreen(0); SwlPadCfg.tap("M"); return; }
        if (!get().open) get().appear(); if (h.shown != 0) h.showScreen(18); SwlPadCfg.ask(18); // the DLL has to know too, even if a screen of ours has the pad already
    }
    static function quest(id:Number):Void { // where a quest goes on. In another place, or without a marker, the game's map knows more
        var m:SwlPadMapWin = get(); var w:Object = SwlPadCfg.num("Map.Use") != 0 ? undefined : m.markerOf(id); if (w == undefined) { QuestsBase.ShowQuestOnMap(id); SwlPadBar.inst.showScreen(0); SwlPadCfg.tap("NONE"); return; }
        start(); if (!m.open) m.appear(); m.filter = 0; m.look(w.m_WorldPosition.x, w.m_WorldPosition.z);
    }
    function show(v:Boolean):Void { // v: it gets the pad. Losing it to another screen, to Square or by walking off leaves the window where it is, Circle closes it
        if (v == focused) return; focused = v; if (v) { if (!open) appear(); x = VW / 2; y = VH / 2; leaving = false; stale = true; paint(); return; }
        if (!leaving && host.next == 0 && host.sticks.charAt(8) != "2") close(); else { leaving = false; follow = SwlPadCfg.num("Map.Follow") != 0; goal = undefined; remember(); paint(); }
    }
    function appear():Void { open = true; mc._visible = true; mc._alpha = 0; follow = true; goal = undefined; moved = 0; watchCamera(); place(); where(); cx = px; cz = pz; stale = true; if (SwlPadCfg.num("Map.Open") != 1) SwlPadCfg.change("Map.Open", "1"); }
    function close():Void { if (focused) { leaving = true; host.showScreen(0); SwlPadCfg.tap("NONE"); } open = false; mc._visible = false; drag = ""; remember(); SwlPadCfg.change("Map.Open", "0"); }
    function release():Void { leaving = true; host.showScreen(0); SwlPadCfg.tap("NONE"); }
    function remember():Void { var z:Number = Math.round(k * 100); if (z != SwlPadCfg.num("Map.Zoom")) SwlPadCfg.change("Map.Zoom", String(z)); }

    // ---- the window itself ----
    function apply():Void { if (drag != "") return; if (!ready) { ready = true; k = SwlPadCfg.num("Map.Zoom") / 100; if (SwlPadCfg.num("Map.Open") != 0 && SwlPadCfg.num("Map.Use") == 0) appear(); } if (SwlPadCfg.num("Map.Use") != 0 && open && !focused) { open = false; mc._visible = false; } place(); choose(); if (open) { watchCamera(); stale = true; } }
    function place():Void {
        var v:Object = Stage["visibleRect"]; var w:Number = Math.min(v.width - 20, SwlPadCfg.num("Map.Width")); var h:Number = Math.min(v.height - 20, SwlPadCfg.num("Map.Height"));
        var p:Object = spot(v, w, h); mc._x = v.x + Math.max(0, Math.min(v.width - w, p.x)); mc._y = v.y + Math.max(0, Math.min(v.height - h, p.y)); size(w, h);
    }
    function spot(v:Object, w:Number, h:Number):Object { // Left alone in its standard place it makes room for the party list: below it if the chat leaves enough there, else beside it. Never into the middle of the screen
        var o:Object = {x:SwlPadCfg.num("Map.X"), y:SwlPadCfg.num("Map.Y")}; if (o.x != Number(SwlPadCfg.def("Map.X")) || o.y != Number(SwlPadCfg.def("Map.Y")) || !host.party.active) return o; var p:Object = host.party.place(); var a:Number = p.xMax - v.x; var b:Number = p.yMax - v.y;
        if (o.x >= a || o.x + w <= p.xMin - v.x || o.y >= b || o.y + h <= p.yMin - v.y) return o; if (b + 8 + h <= (host.log.mc._visible ? host.log.mc._y - v.y - 8 : v.height)) o.y = b + 8; else if (a + 8 + w <= v.width * .45) o.x = a + 8; return o;
    }
    function settle():Void { if (open && drag == "") place(); }
    function keepPlace():Void { var v:Object = Stage["visibleRect"]; var x0:Number = Math.round(mc._x - v.x); var y0:Number = Math.round(mc._y - v.y); if (x0 != SwlPadCfg.num("Map.X")) SwlPadCfg.change("Map.X", String(x0)); if (y0 != SwlPadCfg.num("Map.Y")) SwlPadCfg.change("Map.Y", String(y0)); } // moving starts where it stands
    function size(w:Number, h:Number):Void {
        if (w == W && h == H) return; W = w; H = h; VW = W - 2 * EDGE; VH = H - HEAD - EDGE; back.clear(); SwlPadArt.glass(back, 0, 0, W, H, 6, 92); mask.clear(); SwlPadArt.box(mask, 0, 0, VW, VH, 5, 0xFFFFFF, 100);
        view.all.clear(); SwlPadArt.box(view.all, 0, 0, VW, VH, 0, SwlPadArt.CELL, 100); head.grab.clear(); SwlPadArt.box(head.grab, 0, 0, W, HEAD, 0, 0, 0); mc.grip._x = W; mc.grip._y = H; head.shut._x = W - 24; none._x = 0; none._width = VW; none._y = 10; x = Math.min(x, VW); y = Math.min(y, VH); stale = true; paint();
    }
    function paint():Void { // what depends on who has the pad
        edge.clear(); if (focused) SwlPadArt.ring(edge, 0, 0, W, H, 6, 2.5, SwlPadArt.GOLD, 100); keys[0]._visible = keys[1]._visible = filterName._visible = focused; keys[1]._x = W - 57; filterName._x = W - 142; keys[0]._x = W - 170; filterName.text = FILTERS[filter]; zone._width = focused ? W - 182 : W - 40; words();
    }
    function words():Void {
        var n:Number = floors(); SwlPadArt.short(zone, placeName() + (n > 1 ? "  -  floor " + (floor + 1) : "")); var s:Object = sel; var q:Boolean = s != undefined && s.kind[3] == 1; info._width = VW - 16; var far:String = "   " + Math.round(Math.sqrt((s.x - px) * (s.x - px) + (s.z - pz) * (s.z - pz))) + " m"; if (s == undefined) info.text = ""; else { SwlPadArt.short(info, s.name, info._width - 70); info.text += far; }
        hint.w = VW - 16; hint.text = !focused ? "" : host.help(["Cross: " + (s.flag ? "clear" : q ? "track it" : "flag"), "Square: play on", "Triangle: full map", "L1 + right stick zooms", n > 1 ? "L2 / R2: floor" : "", "R3: back to you", "D-pad: next marker"]); var tall:Number = (info.text != "" ? 22 : 4) + (focused ? hint.high : 4); hint.mc._y = info.text != "" ? 24 : 5;
        foot._visible = focused || info.text != ""; if (foot.tall != tall || foot.wide != VW) { foot.tall = tall; foot.wide = VW; foot.clear(); SwlPadArt.box(foot, 0, 0, VW, tall, 5, SwlPadArt.GROUND, 80); } foot._y = H - EDGE - tall;
    }
    // The pointer is over the window; there is none while aiming
    function inside():Boolean { return open && CharacterBase.IsInReticuleMode() != true && mc._xmouse >= 0 && mc._xmouse <= W && mc._ymouse >= 0 && mc._ymouse <= H; }
    function grab(n:String):Void { drag = n; dx = mc._xmouse; dy = mc._ymouse; travelled = 0; }
    function drop():Void {
        var n:String = drag; drag = ""; var v:Object = Stage["visibleRect"];
        if (n == "move") { SwlPadCfg.change("Map.X", String(Math.round(mc._x - v.x))); SwlPadCfg.change("Map.Y", String(Math.round(mc._y - v.y))); } else if (n == "size") { SwlPadCfg.change("Map.Width", String(Math.round(W))); SwlPadCfg.change("Map.Height", String(Math.round(H))); }
        else if (n == "pan" && travelled < 5) { x = view._xmouse; y = view._ymouse; pick(); act(); }
    }
    function dragging():Void {
        var v:Object = Stage["visibleRect"]; var ax:Number = mc._xmouse - dx; var ay:Number = mc._ymouse - dy; travelled += Math.abs(ax) + Math.abs(ay);
        if (drag == "move") { mc._x = Math.max(v.x, Math.min(v.x + v.width - W, mc._x + ax)); mc._y = Math.max(v.y, Math.min(v.y + v.height - H, mc._y + ay)); }
        else { if (drag == "size") size(Math.max(260, Math.min(v.x + v.width - mc._x, W + ax)), Math.max(180, Math.min(v.y + v.height - mc._y, H + ay))); else if (travelled >= 5) pan(-ax, -ay); dx = mc._xmouse; dy = mc._ymouse; }
    }

    // ---- which picture ----
    function placeName():String { var s:String = _global.com.Utils.LDBFormat.LDBGetText("Playfieldnames", pf); return s == undefined || s == "" ? "Map" : s; }
    function floors():Number { var a:Array = pic.v.split(","); var n:Number = 0; for (var i:Number = 0; i < a.length; i++) if (Number(a[i]) % 2 == 0) n++; return n; }
    function choose():Void { // after a change of place, floor or kind of picture
        var w:Object = maps["m" + pf]; if (w.same != undefined) w = maps["m" + w.same]; pic = w; if (floor >= floors()) floor = 0; var f:String = ""; if (w != undefined) { var has:String = "," + w.v + ","; var n:Number = floor * 2; if (SwlPadCfg.num("Map.Style") != 0 && has.indexOf("," + (n + 1) + ",") >= 0) n++; f = w.i + "_" + n; }
        if (f == fit) return; fit = f; clear(); stale = true; none.text = f == "" ? "There is no picture of this place" : ""; if (f != "") load(base, f, size512() / 512); words();
    }
    function size512():Number { return Math.max(Number(pic.w), Number(pic.h)); }
    function clear():Void { for (var b:String in blocks) blocks[b].removeMovieClip(); blocks = {}; base.p.removeMovieClip(); }
    function load(into:MovieClip, f:String, scale:Number):Void { var c:MovieClip = into.createEmptyMovieClip("p", 1); c._xscale = c._yscale = scale * 100; loader.loadClip(PATHS[way] + f + ".swf", c.createEmptyMovieClip("c", 1)); }
    function missing(e:String):Void { if (sure || fit == "") return; if (way + 1 < PATHS.length) { way++; var f:String = fit; fit = undefined; choose(); return; } SwlPadBar.say("map picture " + fit + " does not load: " + e); fit = ""; none.text = "The picture of this place does not load"; pic = undefined; }
    function fill():Void { // the sharper pieces, only those in sight and only when they show more than the whole picture
        var need:Object = {}; if (fit != "" && k * 1.1 > 512 / size512()) {
            var h:Number = Number(pic.h); var x0:Number = Math.max(0, Math.floor((cx - VW / 2 / k) / BLOCK)); var x1:Number = Math.min(Math.ceil(Number(pic.w) / BLOCK) - 1, Math.floor((cx + VW / 2 / k) / BLOCK)); var y0:Number = Math.max(0, Math.floor((h - cz - VH / 2 / k) / BLOCK)); var y1:Number = Math.min(Math.ceil(h / BLOCK) - 1, Math.floor((h - cz + VH / 2 / k) / BLOCK));
            for (var by:Number = y0; by <= y1; by++) for (var bx:Number = x0; bx <= x1; bx++) { var n:String = bx + "_" + by; need[n] = true; if (blocks[n] != undefined) continue; var c:MovieClip = SwlPadArt.clip(tiles, "b" + n); c._x = bx * BLOCK; c._y = by * BLOCK; blocks[n] = c; load(c, fit + "_" + n, .5); }
        }
        var many:Number = 0; for (var a:String in blocks) many++; if (many > 16) for (var b:String in blocks) if (!need[b]) { blocks[b].removeMovieClip(); delete blocks[b]; }
    }

    // ---- markers ----
    function waypoints():Object {
        var g:Object = _root["waypoints"]; if (g.m_CurrentPFInterface.m_Waypoints != undefined && (g.m_PlayfieldID == undefined || g.m_PlayfieldID == pf)) return g.m_CurrentPFInterface.m_Waypoints; // the game's own copy, unless its display is switched off
        if (sourceOf != pf) { sourceOf = pf; var C = _global.com.GameInterface.WaypointInterface; source = undefined; if (C.prototype.GetExistingWaypoints != undefined) { source = new C(pf); source.GetExistingWaypoints(pf); } } return source.m_Waypoints;
    }
    function kindOf(type:Number):Array { if (kinds == undefined) { var T:Object = _global.Enums.WaypointType; kinds = {}; for (var i:Number = 0; i < KINDS.length; i++) if (T["e_RMWP" + KINDS[i][0]] != undefined) kinds["t" + T["e_RMWP" + KINDS[i][0]]] = KINDS[i]; } return kinds["t" + type]; }
    function flag():Object { var a:Array = SwlPadCfg.str("Map.Flag").split("."); return a.length == 3 && Number(a[0]) == pf ? {x:Number(a[1]), z:Number(a[2])} : undefined; }
    function read():Void { // the markers may come, go and move at any time
        var all:Object = waypoints(); var S:Object = _global.Enums.QuestWaypointState; var was:Object = {}; for (var i:Number = 0; i < list.length; i++) was[list[i].id] = list[i]; var o:Array = [];
        for (var n:String in all) { var w:Object = all[n]; var d:Array = kindOf(w.m_WaypointType); if (d == undefined || w.m_WorldPosition.x == undefined || (d[3] == 1 && w.m_WaypointState != undefined && w.m_WaypointState == S.e_WPStateHidden) || (filter && filter != d[3])) continue; o.push(mark(was, "w" + n, d, w.m_WorldPosition.x, w.m_WorldPosition.z, SwlPadQuestData.plain(w.m_Label), w)); }
        var f:Object = flag(); if (f != undefined) { o.push(mark(was, "flag", ["", "", "Your flag", 0], f.x, f.z, "Your flag", undefined)); o[o.length - 1].flag = true; }
        for (var r:String in was) if (!was[r].keep) was[r].mc.removeMovieClip(); for (var j:Number = 0; j < o.length; j++) o[j].keep = false; list = o; if (sel.mc._x == undefined) sel = undefined;
    }
    function mark(was:Object, id:String, d:Array, wx:Number, wz:Number, label:String, w:Object):Object {
        var m:Object = was[id]; if (m == undefined || m.kind[1] != d[1]) { m.mc.removeMovieClip(); m = {id:id, mc:SwlPadArt.clip(marks, id)}; if (d[1] == "") pennant(m.mc); else if (m.mc.attachMovie("map_" + d[1], "i", 2) == undefined) { SwlPadArt.box(m.mc, -6, -6, 12, 12, 6, SwlPadArt.GROUND, 90); SwlPadArt.box(m.mc, -4, -4, 8, 8, 4, d[3] == 1 ? 0xFFB347 : d[3] == 2 ? SwlPadArt.GOOD : SwlPadArt.TEXT, 100); } if (ARROWS[d[1]] != undefined) { m.arrow = m.mc.attachMovie("map_" + ARROWS[d[1]], "arrow", 3); m.arrow._visible = false; } }
        if (d[1] == "questlocation") { var q:Number = tint(w); if (m.col != q) { m.col = q; m.drawn = undefined; stale = true; for (var n:Number = 0; n < 2; n++) { var paint_ = new Color(n ? m.arrow : m.mc.i); paint_.setTransform({ra:(q >> 16) / 2.55, ga:(q >> 8 & 255) / 2.55, ba:(q & 255) / 2.55, aa:100, rb:0, gb:0, bb:0, ab:0}); } } } // the signs themselves are white
        if (m.x != wx || m.z != wz) stale = true; m.kind = d; m.x = wx; m.z = wz; m.name = label == undefined || label == "" ? d[2] : label == d[2] ? label : label + " (" + d[2] + ")"; m.w = w; m.keep = true; m.flag = false;
        var active:Boolean = w.m_WaypointState == undefined || w.m_WaypointState != _global.Enums.QuestWaypointState.e_WPStateInactive; m.mc._alpha = active ? 100 : 60; var wide:Number = d[3] == 1 && active && w.m_Radius > 0 ? w.m_Radius : 0; var stays:Boolean = id == "flag" || d[1] == "player" || d[1] == "tombstone" || (d[3] == 1 && w.m_WaypointState == _global.Enums.QuestWaypointState.e_WPStateActive && w.m_IsScreenWaypoint == true); if (m.radius != wide || m.edge != stays) stale = true; m.radius = wide; m.edge = stays; return m;
    }
    static function tint(w:Object):Number { return w.m_Color > 0 && w.m_Color < 0xFFFFFF ? w.m_Color : 0xFFB347; }
    static function pennant(c:MovieClip):Void { for (var o:Number = 0; o < 2; o++) { c.lineStyle(o ? 2 : 5, o ? SwlPadArt.TEXT : SwlPadArt.GROUND, o ? 100 : 70); c.moveTo(0, 0); c.lineTo(0, -20); if (o) c.lineStyle(); c.beginFill(0xE5383B, 100); c.moveTo(1, -20); c.lineTo(13, -15); c.lineTo(1, -10); c.lineTo(1, -20); c.endFill(); } c.lineStyle(); }
    function pick():Void { // the marker the cursor is on or near
        var best:Object = undefined; var d:Number = REACH * REACH; for (var i:Number = 0; i < list.length; i++) { var m:Object = list[i]; var a:Number = m.mc._x - x; var b:Number = m.mc._y - y; if (m.mc._visible && a * a + b * b < d) { d = a * a + b * b; best = m; } } sel = best;
    }
    function jump(ax:Number, ay:Number):Void { // the next marker that way, also just outside the window
        var best:Object = undefined; var score:Number = 1e9; for (var i:Number = 0; i < list.length; i++) { var m:Object = list[i]; var a:Number = sx(m.x) - x; var b:Number = sy(m.z) - y; var on_:Number = a * ax + b * ay; var off:Number = Math.abs(a * ay) + Math.abs(b * ax); if (m != sel && on_ > 6 && off <= on_ * 1.4 && on_ + off * 1.5 < score) { score = on_ + off * 1.5; best = m; } }
        if (best == undefined) return; follow = false; goal = undefined; var nx:Number = sx(best.x); var ny:Number = sy(best.z); var tx:Number = Math.max(40, Math.min(VW - 40, nx)); var ty:Number = Math.max(40, Math.min(VH - 80, ny)); pan(nx - tx, ny - ty); x = sx(best.x); y = sy(best.z); draw(); pick();
    }
    // Waypoints do not say which quest they belong to. Their number is probably that of the goal; failing that, the names tell.
    static function numbered(w:Object, id:Number):Boolean {
        var n:Number = w.m_Id.m_Instance; if (n == undefined) n = w.m_Id.GetInstance(); if (!(n > 0)) return false; if (n == id) return true;
        var t:Object = QuestsBase.GetQuest(id, true, true).m_CurrentTask; if (n == t.m_ID) return true; var g:Array = t.m_Goals; for (var i:Number = 0; i < g.length; i++) if (g[i].m_ID == n) return true; return false;
    }
    static function named(w:Object, id:Number):Boolean {
        var s:String = w.m_Label; if (s == undefined || s == "") return false; var q:Object = QuestsBase.GetQuest(id, true, true); if (s == q.m_MissionName) return true;
        var g:Array = q.m_CurrentTask.m_Goals; for (var i:Number = 0; i < g.length; i++) if (g[i].m_Name == s) return true; return false;
    }
    function questOf(w:Object):Number {
        var a:Array = QuestsBase.GetAllActiveQuests(); var now:Number = SwlPadQuestData.tracked(); var i:Number; for (i = 0; i < a.length; i++) if (numbered(w, a[i].m_ID)) return a[i].m_ID;
        if (named(w, now)) return now; for (i = 0; i < a.length; i++) if (named(w, a[i].m_ID)) return a[i].m_ID; return undefined;
    }
    function markerOf(id:Number):Object {
        var all:Object = waypoints(); var S:Object = _global.Enums.QuestWaypointState; var live:Object = undefined; for (var n:String in all) { var w:Object = all[n]; if (kindOf(w.m_WaypointType)[3] != 1 || w.m_WorldPosition.x == undefined) continue; var q:Number = questOf(w); if (q == id) return w; if (q == undefined && w.m_WaypointState == S.e_WPStateActive && w.m_IsScreenWaypoint) live = w; }
        return SwlPadQuestData.tracked() == id ? live : undefined;
    }
    function act():Void { // Cross, or a click
        if (sel.flag) { SwlPadCfg.change("Map.Flag", "0"); sel = undefined; }
        else { var q:Number = sel.kind[3] == 1 ? questOf(sel.w) : undefined; if (q != undefined) SwlPadQuestData.track(q); else { var gx:Number = sel != undefined ? sel.x : cx + (x - VW / 2) / k; var gz:Number = sel != undefined ? sel.z : cz - (y - VH / 2) / k; SwlPadCfg.change("Map.Flag", pf + "." + Math.max(0, Math.round(gx)) + "." + Math.max(0, Math.round(gz))); } }
        read(); draw(); words();
    }

    // ---- moving about ----
    function sx(wx:Number):Number { return VW / 2 + (wx - cx) * k; }
    function sy(wz:Number):Number { return VH / 2 - (wz - cz) * k; }
    function pan(a:Number, b:Number):Void { follow = false; goal = undefined; cx += a / k; cz -= b / k; keep(); }
    function look(wx:Number, wz:Number):Void { follow = false; goal = {x:wx, z:wz}; }
    function zoom(f:Number, ax:Number, ay:Number, save:Boolean):Void { var gx:Number = cx + (ax - VW / 2) / k; var gz:Number = cz - (ay - VH / 2) / k; k = Math.max(least(), Math.min(CLOSEST, k * f)); if (!follow) { cx = gx - (ax - VW / 2) / k; cz = gz + (ay - VH / 2) / k; } keep(); if (save) remember(); }
    function least():Number { return pic == undefined ? .1 : Math.min(CLOSEST, Math.min(VW / Number(pic.w), VH / Number(pic.h))); }
    function keep():Void { // inside the picture; a side that fits is centred
        stale = true; k = Math.max(least(), k); if (pic == undefined) return; var w:Number = Number(pic.w); var h:Number = Number(pic.h); var a:Number = VW / 2 / k; var b:Number = VH / 2 / k; cx = 2 * a >= w ? w / 2 : Math.max(a, Math.min(w - a, cx)); cz = 2 * b >= h ? h / 2 : Math.max(b, Math.min(h - b, cz));
    }
    function where():Void { // you: place, direction, and whether you are walking
        var c:Object = host.character; var p:Object = c.GetPosition(_global.Enums.AttractorPlace.e_Ground); if (p.x == undefined) return; var now:Number = getTimer(); px = p.x; pz = p.z;
        if (seenX == undefined || Math.abs(px - seenX) + Math.abs(pz - seenZ) > 40) { seenX = px; seenZ = pz; } var a:Number = px - seenX; var b:Number = pz - seenZ; var r:Number = Number(c.GetRotation());
        if (a * a + b * b > .09) { moved = now; seenX = px; seenZ = pz; if (isNaN(r)) heading = Math.atan2(a, b); }
        if (!isNaN(r)) heading = -r; // 0 is up the map. The game counts against the clock, for you and for the camera, and turns the sign on its own map just so (docs/map.md)
    }
    // Where the camera looks. The client writes it into its Camera class once somebody has asked, as the game's compass always has; asking again changes nothing, and switching it off would stop the compass too.
    function watchCamera():Void { if (SwlPadCfg.num("Map.Cone") != 0 && camera.RequestCameraPosRotUpdates != undefined) camera.RequestCameraPosRotUpdates(true); }
    function looking():Number { // NaN: not known, so no cone. That is also the answer while the camera is somewhere else, as in scenes
        if (SwlPadCfg.num("Map.Cone") == 0) return NaN; var v:Number = Number(camera.m_AngleY); var a:Number = px - Number(camera.m_Pos.x); var b:Number = pz - Number(camera.m_Pos.z); var far:Number = a * a + b * b; if (isNaN(v) || !(far < 3600)) return NaN;
        if (!checked && far > 9) { checked = true; SwlPadBar.say("map: camera looks " + degrees(-v) + ", you are " + degrees(Math.atan2(a, b)) + " from it, facing " + degrees(heading)); } return -v; // it stands behind you, so the first two must be about the same
    }
    static function degrees(a:Number):Number { return (Math.round(a * 180 / Math.PI) % 360 + 360) % 360; }
    static function fan(m:MovieClip):Void { // 60 degrees of light. Several on top of each other, so that the sides are soft as well; the first is a little shade, or it would not be seen on pale ground
        for (var i:Number = 0; i < 5; i++) { var w:Number = [36, 33, 30, 26, 21][i] * Math.PI / 180; var r:Number = 80; var c:Number = i < 2 ? SwlPadArt.GROUND : SwlPadArt.LINE; var a:Number = i < 2 ? 20 : 42; m.lineStyle(); m.beginGradientFill("radial", [c, c, c], [a, a * .7, 0], [20, 120, 255], {matrixType:"box", x:-r, y:-r, w:2 * r, h:2 * r, r:0}); m.moveTo(0, 0); m.lineTo(-Math.sin(w) * r, -Math.cos(w) * r); m.curveTo(0, -r / Math.cos(w), Math.sin(w) * r, -Math.cos(w) * r); m.lineTo(0, 0); m.endFill(); }
    }
    static function apart(a:Number, b:Number):Boolean { return isNaN(a) != isNaN(b) || Math.abs(a - b) > .004; }
    function aim():Void { me._rotation = heading * 180 / Math.PI; cone._visible = !isNaN(view_); if (cone._visible) cone._rotation = view_ * 180 / Math.PI; drawn.h = heading; drawn.v = view_; } // turning on the spot moves nothing else
    function draw():Void {
        ground._xscale = ground._yscale = k * 100; ground._x = VW / 2 - cx * k; ground._y = VH / 2 - (Number(pic.h) - cz) * k; if (pic != undefined) fill();
        for (var i:Number = 0; i < list.length; i++) {
            var m:Object = list[i]; var c:MovieClip = m.mc; var a:Number = sx(m.x); var b:Number = sy(m.z); var out:Boolean = a < 0 || b < 0 || a > VW || b > VH; c._visible = !out || m.edge || m.radius * k > 20; if (m.arrow != undefined) { c.i._visible = !(out && m.edge); m.arrow._visible = out && m.edge; if (out && m.edge) m.arrow._rotation = Math.atan2(a - VW / 2, VH / 2 - b) * 180 / Math.PI; } if (out && m.edge) { a = Math.max(12, Math.min(VW - 12, a)); b = Math.max(12, Math.min(VH - 12, b)); } c._x = a; c._y = b;
            var r:Number = out && m.edge ? 0 : m.radius * k; if (m.drawn != r) { m.drawn = r; if (c.area == undefined) c.createEmptyMovieClip("area", 1); c.area.clear(); if (r > 8) SwlPadArt.circle(c.area, r, tint(m.w)); }
        }
        me._x = cone._x = sx(px); me._y = cone._y = sy(pz); drawn.x = px; drawn.z = pz; aim(); stale = false;
    }
    function sticks(dt:Number):Void {
        var z:String = host.sticks; if (z.length != 9) return; var v:Array = []; for (var i:Number = 0; i < 4; i++) { var n:Number = (parseInt(z.substr(i * 2, 2), 10) - 10) / 10; v.push(n * Math.abs(n)); } var l1:Boolean = z.charAt(8) == "1"; // squared: small pushes are for aiming
        if (l1) { if (v[3]) zoom(Math.exp(v[3] * 2.2 * dt), follow ? VW / 2 : x, follow ? VH / 2 : y, false); return; } // the left stick walks, see Menu.sticks in settings.h
        if (v[2] || v[3]) { x += v[2] * 420 * dt; y -= v[3] * 420 * dt; var ox:Number = x < 24 ? x - 24 : x > VW - 24 ? x - VW + 24 : 0; var top:Number = VH - foot.tall - 14; var oy:Number = y < 24 ? y - 24 : y > top ? y - top : 0; if (ox || oy) { x -= ox; y -= oy; pan(ox, oy); } }
    }
    function press(b:Number):Void {
        if (b == SwlPadMenu.CROSS) act(); else if (b == SwlPadMenu.SQUARE) { release(); return; } else if (b == SwlPadMenu.TRIANGLE) { leaving = true; host.showScreen(0); SwlPadCfg.tap("M"); return; }
        else if (b == SwlPadMenu.UP) jump(0, -1); else if (b == SwlPadMenu.DOWN) jump(0, 1); else if (b == SwlPadMenu.LEFT) jump(-1, 0); else if (b == SwlPadMenu.RIGHT) jump(1, 0);
        else if (b == SwlPadMenu.L1 || b == SwlPadMenu.R1) { filter = (filter + (b == SwlPadMenu.L1 ? FILTERS.length - 1 : 1)) % FILTERS.length; read(); stale = true; paint(); }
        else if (b == 16 || b == 17) { var n:Number = floors(); if (n > 1) { floor = (floor + (b == 16 ? n - 1 : 1)) % n; choose(); } } else if (b == 7) { follow = true; goal = undefined; x = VW / 2; y = VH / 2; }
    }
    function frame():Void {}
    function always():Void { // every frame, with or without the pad
        var now:Number = getTimer(); var dt:Number = Math.min(.1, (now - last) / 1000); last = now; if (!open || maps == undefined) return; var t:Number = host.tick;
        if (pf < 0 || t % 15 == 0) { var p:Number = Number(host.character.GetPlayfieldID()); if (p != pf && p > 0) { pf = p; floor = 0; fit = undefined; choose(); where(); cx = px; cz = pz; keep(); read(); stale = true; } }
        if (t % 3 == 0 || now - stirred < 400) { where(); view_ = looking(); if (Math.abs(px - drawn.x) + Math.abs(pz - drawn.z) > .01) { stirred = now; stale = true; } else if (apart(heading, drawn.h) || apart(view_, drawn.v)) { stirred = now; aim(); } } if (t % 12 == 0) read(); // every frame while something moves
        if (drag != "") dragging(); else if (focused) sticks(dt);
        var to:Object = goal != undefined ? goal : follow ? {x:px, z:pz} : undefined; if (to != undefined) { var need:Boolean = stale; var a:Number = cx; var b:Number = cz; cx += (to.x - cx) * .25; cz += (to.z - cz) * .25; keep(); if (goal != undefined && Math.abs(cx - a) + Math.abs(cz - b) < .2) { x = sx(goal.x); y = sy(goal.z); goal = undefined; } else if (Math.abs(cx - a) + Math.abs(cz - b) < .02) stale = need; }
        if (stale) draw(); var mine:Boolean = inside(); if (mine && (mc._xmouse != mouseX || mc._ymouse != mouseY)) { hover = true; x = Math.max(0, Math.min(VW, view._xmouse)); y = Math.max(0, Math.min(VH, view._ymouse)); } else if (!mine) hover = false; mouseX = mc._xmouse; mouseY = mc._ymouse;
        var before:Object = sel; if (focused || hover) pick(); else sel = undefined; if (sel != before || (sel != undefined && t % 10 == 0)) words(); cross._visible = focused; cross._x = x; cross._y = y; dot._visible = sel == undefined && Math.abs(x - me._x) + Math.abs(y - me._y) > 14; ring._visible = sel != undefined; ring._x = sel.mc._x; ring._y = sel.mc._y;
        var full:Number = focused || hover || drag != "" ? 100 : now - moved < 700 && moved > 0 ? SwlPadCfg.num("Map.Walk") : SwlPadCfg.num("Map.Opacity"); if (Math.abs(mc._alpha - full) > .8) mc._alpha += (full - mc._alpha) * Math.min(1, dt * 7); head.shut._visible = hover; mc.grip._alpha = hover ? 100 : 35;
    }
}
