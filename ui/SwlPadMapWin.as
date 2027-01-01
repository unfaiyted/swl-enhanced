// The map window: a small map that stays open while you play. Fades while you walk, takes the pad when it is selected. Triangle makes it large, with the goals of your quests beside it (SwlPadMapGoals).
// The game's own map is drawn by the client and cannot be moved from here, so this one shows the same pictures (addmaps.py) and the same markers itself. See docs/map.md.
import com.GameInterface.QuestsBase;
class SwlPadMapWin {
    static var HEAD:Number = 26; static var EDGE:Number = 3; static var BLOCK:Number = 256; static var CLOSEST:Number = 4; static var REACH:Number = 24; // metres a block covers; most pixels per metre; how near the cursor counts, in pixels
    static var FILTERS:Array = ["Everything", "Quests", "Services", "People"]; static var PATHS:Array = ["SwlPad/maps/", "maps/", "SwlPad\\maps\\"];
    var mc:MovieClip; var host:SwlPadBar; var open:Boolean; var focused:Boolean; var leaving:Boolean; var ready:Boolean; var W:Number; var H:Number; var VW:Number; var VH:Number; var k:Number; var cx:Number; var cz:Number; var px:Number; var pz:Number; var heading:Number; // centre of the view and you, in metres; k: pixels per metre
    var pane:MovieClip; var areas:MovieClip; var view:MovieClip; var mask:MovieClip; var ground:MovieClip; var base:MovieClip; var tiles:MovieClip; var marks:MovieClip; var me:MovieClip; var cross:MovieClip; var ring:MovieClip; var head:MovieClip; var foot:MovieClip; var edge:MovieClip; var cone:MovieClip; var dot:MovieClip; var zone:TextField; var filterName:TextField; var info:TextField; var none:TextField; var hint:SwlPadHint; var keys:Array;
    var maps:Object; var pf:Number; var pic:Object; var floor:Number; var way:Number; var sure:Boolean; var loader:MovieClipLoader; var blocks:Object; var source:Object; var sourceOf:Number; var list:Array; var filter:Number; var sel:Object;
    var x:Number; var y:Number; var follow:Boolean; var moved:Number; var last:Number; var seenX:Number; var seenZ:Number; var view_:Number; var camera:Object; var checked:Boolean; var drawn:Object; var stirred:Number; var stale:Boolean; var fit:String; var goal:Object; var hand:SwlPadMapMouse; var wells:SwlPadMapWells; var signs:SwlPadMapMarks;
    var numbers:SwlPadMapSpot; var face:SwlPadMapLook; var line:SwlPadMapHelp; var todo:TextField; var big:Boolean; var goals:SwlPadMapGoals; var side:MovieClip; var origin:Number; var kept:Boolean; var smallK:Number; var smallFilter:Number; var want:Number; // large: the quest window it was opened from (its screen, or 0), whether the small map was open before, and what that goes back to; want: the quest to go to first

    function SwlPadMapWin(m:MovieClip, b:SwlPadBar) {
        mc = m; host = b; open = focused = leaving = ready = sure = big = kept = false; origin = want = 0; mc._visible = false; way = floor = filter = moved = 0; list = []; blocks = {}; heading = stirred = 0; checked = false; drawn = {}; follow = true; k = 1; cx = cz = px = pz = 0; pf = -1; W = H = 0; last = getTimer(); x = y = 0; stale = true;
        pane = SwlPadArt.clip(mc, "back"); view = SwlPadArt.clip(mc, "view"); view._x = EDGE; view._y = HEAD; mask = SwlPadArt.clip(mc, "mask"); mask._x = EDGE; mask._y = HEAD; view.setMask(mask);
        var all:MovieClip = SwlPadArt.clip(view, "all"); ground = SwlPadArt.clip(view, "ground"); base = SwlPadArt.clip(ground, "base"); tiles = SwlPadArt.clip(ground, "tiles"); none = SwlPadArt.text(view, "none", 0, 0, 300, 13, "center", false, SwlPadArt.SOFT); areas = SwlPadArt.clip(view, "areas"); cone = SwlPadArt.clip(view, "cone"); SwlPadMapSigns.fan(cone); marks = SwlPadArt.clip(view, "marks"); me = SwlPadArt.clip(view, "me"); ring = SwlPadArt.clip(view, "ring"); SwlPadArt.ring(ring, -14, -14, 28, 28, 14, 2.5, SwlPadArt.GOLD, 100); cross = SwlPadArt.clip(view, "cross");
        SwlPadMapSigns.cursor(cross); dot = cross.dot;
        head = SwlPadArt.clip(mc, "head"); var grab:MovieClip = SwlPadArt.clip(head, "grab"); zone = SwlPadArt.text(head, "zone", 8, 3, 200, 13, "left", true, SwlPadArt.TEXT); filterName = SwlPadArt.text(head, "filter", 0, 3, 90, 13, "center", true, SwlPadArt.TEXT); keys = [SwlPadArt.key(head, "from", 0, 1, "L1"), SwlPadArt.key(head, "to", 0, 1, "R1")];
        var shut:MovieClip = SwlPadArt.clip(head, "shut"); SwlPadArt.box(shut, 0, 0, 20, 20, 4, SwlPadArt.KEY, 0); shut.lineStyle(2, SwlPadArt.SOFT, 90); shut.moveTo(6, 6); shut.lineTo(14, 14); shut.moveTo(14, 6); shut.lineTo(6, 14); shut._y = 3; SwlPadMapLook.sign(SwlPadArt.clip(head, "look"));
        foot = SwlPadArt.clip(mc, "foot"); foot._x = EDGE; info = SwlPadArt.text(foot, "info", 8, 4, 200, 14, "left", true, SwlPadArt.TEXT); todo = SwlPadArt.text(foot, "todo", 8, 23, 200, 13, "left", false, SwlPadArt.TEXT); hint = new SwlPadHint(foot, "hint", 8, 24, 200, 13, "left", false, SwlPadArt.SOFT); side = SwlPadArt.clip(mc, "side"); goals = new SwlPadMapGoals(side, this, b); numbers = new SwlPadMapSpot(this); face = new SwlPadMapLook(this); line = new SwlPadMapHelp(this); edge = SwlPadArt.clip(mc, "edge"); var grip:MovieClip = SwlPadArt.clip(mc, "grip");
        SwlPadArt.box(grip, -18, -18, 20, 20, 0, 0, 0); grip.lineStyle(1.5, SwlPadArt.SOFT, 80); for (var g:Number = 1; g < 4; g++) { grip.moveTo(-3, -4 * g); grip.lineTo(-4 * g, -3); }
        var self:SwlPadMapWin = this; hand = new SwlPadMapMouse(this, b); wells = new SwlPadMapWells(this); signs = new SwlPadMapMarks(this);
        loader = new MovieClipLoader(); loader.addListener({onLoadInit:function(t) { if (!self.sure) { self.sure = true; SwlPadBar.say("map pictures come from " + SwlPadMapWin.PATHS[self.way]); } }, onLoadError:function(t, e) { self.missing(t, e); }});
        camera = _global.com.GameInterface.Game.Camera; if (me.attachMovie("map_arrowself", "a", 1) == undefined) { SwlPadBar.say("map: the game's own sign for you is missing"); me.lineStyle(1.5, 0, 80); me.beginFill(0xFF9A1F, 100); me.moveTo(0, -10); me.lineTo(7, 8); me.lineTo(0, 4); me.lineTo(-7, 8); me.lineTo(0, -10); me.endFill(); }
        var index:XML = new XML(); index.ignoreWhite = true; index.onLoad = function(ok:Boolean) { self.maps = {}; if (ok) for (var n:XMLNode = index.firstChild.firstChild; n != null; n = n.nextSibling) { var a:Object = n.attributes; self.maps["m" + a.i] = {i:a.i, w:Number(a.w), h:Number(a.h), v:String(a.v), same:a["as"]}; } else SwlPadBar.say("maps.xml not readable: the map has no pictures"); self.pf = -1; }; index.load("SwlPad/maps/maps.xml");
    }
    function stop():Void { goals.end(); hand.stop(); host.mouse.mini.stop(); }

    // ---- opening, for everything that offers a map ----
    static function get():SwlPadMapWin { return SwlPadMapWin(SwlPadBar.inst.screens[18]); }
    static function start():Void { // our window, or the game's if the settings say so
        var h:SwlPadBar = SwlPadBar.inst; if (SwlPadCfg.num("Map.Use") != 0) { h.showScreen(0); SwlPadCfg.tap("M"); return; }
        if (!get().open) get().appear(); if (h.shown != 0) h.showScreen(18); SwlPadCfg.ask(18); // the DLL has to know too, even if a screen of ours has the pad already
    }
    static function quest(id:Number):Void { // where a quest goes on, on the large map. In another place, or without a marker, the game's map knows more
        var m:SwlPadMapWin = get(); m.locate(); if (SwlPadCfg.num("Map.Use") != 0 || !m.goals.here(id, m.waypoints())) { QuestsBase.ShowQuestOnMap(id); SwlPadBar.inst.showScreen(0); SwlPadCfg.tap("NONE"); return; }
        var from:Number = SwlPadBar.inst.shown == 4 ? 4 : 0; m.want = id; if (m.big) { m.whole(); return; } m.enlarge(from); start();
    }
    function show(v:Boolean):Void { // v: it gets the pad. Losing it to another screen, to Square or by walking off leaves the window where it is, Circle closes it
        if (v == focused) return; focused = v; if (!v && big) { shrink(); if (!open) { leaving = false; return; } } if (v) { if (!open) appear(); x = VW / 2; y = VH / 2; leaving = false; stale = true; paint(); return; }
        if (!leaving && host.next == 0 && host.sticks.charAt(8) != "2") close(); else { leaving = false; follow = SwlPadCfg.num("Map.Follow") != 0; goal = undefined; remember(); paint(); }
    }
    function appear(quiet:Boolean):Void { open = true; mc._visible = true; mc._alpha = 0; follow = true; goal = undefined; moved = 0; wells.opened(); signs.opened(); watchCamera(); place(); where(); cx = px; cz = pz; stale = true; if (!quiet && SwlPadCfg.num("Map.Open") != 1) SwlPadCfg.change("Map.Open", "1"); }
    function close():Void { if (focused) { leaving = true; host.showScreen(0); SwlPadCfg.tap("NONE"); } open = false; mc._visible = false; hand.drop(false); hand.hush(); remember(); SwlPadCfg.change("Map.Open", "0"); }
    function release():Void { leaving = true; host.showScreen(0); SwlPadCfg.tap("NONE"); }
    // Large, over the whole screen: everything the game knows about your quests here. The player does not walk meanwhile; as soon as he does, it is the small map again.
    function enlarge(from:Number):Void {
        if (big) return; kept = open; smallK = k; smallFilter = filter; origin = from; if (!open) appear(true); locate(); big = true; filter = 0; follow = false; head.shut._visible = mc.grip._visible = false; W = 0; place(); goals.start(VH); choose(); whole();
    }
    function shrink():Void { if (!big) return; big = false; goals.end(); goal = undefined; k = smallK; filter = smallFilter; follow = true; mc.grip._visible = true; W = 0; open = kept; if (!open) mc._visible = false; place(); choose(); cx = px; cz = pz; keep(); x = VW / 2; y = VH / 2; read(); }
    function whole():Void { // all of this place, or the quest that was asked for
        read(); k = least(); cx = Number(pic.w) / 2; cz = Number(pic.h) / 2; if (pic == undefined) face.bare(); keep(); x = sx(px); y = sy(pz); var id:Number = want; want = 0; if (id) for (var i:Number = 0; i < goals.rows.length; i++) if (goals.rows[i].q.id == id) { k = Math.max(k, 1.2); keep(); goals.go(goals.rows[i]); break; } paint();
    }
    function deep():Boolean { return big; }
    function back():Void { hand.used = false; if (goals.pick.open) { goals.pick.hide(); words(); } else if (origin) quests(goals.current().q.id); else if (kept) shrink(); else close(); } // without a small map before, nothing may stay behind that has the pad but cannot be seen
    function quests(id:Number):Void { if (id != undefined) host.quests.focus(id); if (focused) host.showScreen(4); else host.request(4); } // the other screen takes the pad, and the map goes back to what it was
    function remember():Void { var z:Number = Math.round(k * 100); if (z != SwlPadCfg.num("Map.Zoom")) SwlPadCfg.change("Map.Zoom", String(z)); }

    // ---- the window itself ----
    function apply():Void { if (hand.drag != "") return; if (!ready) { ready = true; k = SwlPadCfg.num("Map.Zoom") / 100; if (SwlPadCfg.num("Map.Open") != 0 && SwlPadCfg.num("Map.Use") == 0) appear(); } if (SwlPadCfg.num("Map.Use") != 0 && open && !focused) { open = false; mc._visible = false; } place(); choose(); if (open) { watchCamera(); stale = true; } }
    function place():Void {
        if (big) { var a:Object = Stage["visibleRect"]; var f:Number = SwlPadArt.scale(); mc._xscale = mc._yscale = f * 100; var wide:Number = Math.min(a.width - 40, Math.max(1500 * f, a.width * .8)); var high:Number = Math.min(a.height - 60, Math.max(900 * f, a.height * .8)); mc._x = Math.round(a.x + (a.width - wide) / 2); mc._y = Math.round(a.y + (a.height - high) / 2); size(wide / f, high / f); side._x = W - EDGE - SwlPadMapGoals.W; side._y = HEAD; goals.fit(VH); return; }
        var v:Object = Stage["visibleRect"]; var w:Number = Math.min(v.width - 20, SwlPadCfg.num("Map.Width")); var h:Number = Math.min(v.height - 20, SwlPadCfg.num("Map.Height"));
        var f:Number = Math.min(SwlPadCfg.size("Map") / 100, Math.min(w / 240, h / 170)); if (f < 1 && SwlPadCfg.size("Map") >= 100) f = 1; /* letters and signs in their size; the window itself is as large as it was made */
        var p:Object = stand(v, w, h); mc._xscale = mc._yscale = f * 100; mc._x = v.x + Math.max(0, Math.min(v.width - w, p.x)); mc._y = v.y + Math.max(0, Math.min(v.height - h, p.y)); size(w / f, h / f);
    }
    function stand(v:Object, w:Number, h:Number):Object { // Left alone in its standard place it makes room for the party list: below it if the chat leaves enough there, else beside it. Never into the middle of the screen
        var o:Object = {x:SwlPadCfg.num("Map.X"), y:SwlPadCfg.num("Map.Y")}; if (o.x != Number(SwlPadCfg.def("Map.X")) || o.y != Number(SwlPadCfg.def("Map.Y")) || !host.party.active) return o; var p:Object = host.party.place(); var a:Number = p.xMax - v.x; var b:Number = p.yMax - v.y;
        if (o.x >= a || o.x + w <= p.xMin - v.x || o.y >= b || o.y + h <= p.yMin - v.y) return o; if (b + 8 + h <= (host.log.mc._visible ? host.log.mc._y - v.y - 8 : v.height)) o.y = b + 8; else if (a + 8 + w <= v.width * .45) o.x = a + 8; return o;
    }
    function settle():Void { if (open && hand.drag == "") place(); }
    function keepPlace():Void { var v:Object = Stage["visibleRect"]; var x0:Number = Math.round(mc._x - v.x); var y0:Number = Math.round(mc._y - v.y); if (x0 != SwlPadCfg.num("Map.X")) SwlPadCfg.change("Map.X", String(x0)); if (y0 != SwlPadCfg.num("Map.Y")) SwlPadCfg.change("Map.Y", String(y0)); } // moving starts where it stands
    function size(w:Number, h:Number):Void {
        if (w == W && h == H) return; W = w; H = h; VW = W - 2 * EDGE - (big ? SwlPadMapGoals.W + 4 : 0); VH = H - HEAD - EDGE; SwlPadArt.wipe(pane); SwlPadArt.glass(pane, 0, 0, W, H, 6, 92); if (big) SwlPadArt.box(pane, EDGE + VW, HEAD, W - VW - 2 * EDGE, VH, 5, SwlPadArt.CELL, 100); SwlPadArt.wipe(mask); SwlPadArt.box(mask, 0, 0, VW, VH, 5, 0xFFFFFF, 100);
        SwlPadArt.wipe(view.all); SwlPadArt.box(view.all, 0, 0, VW, VH, 0, SwlPadArt.CELL, 100); SwlPadArt.wipe(head.grab); SwlPadArt.box(head.grab, 0, 0, W, HEAD, 0, 0, 0); mc.grip._x = W; mc.grip._y = H; head.shut._x = W - 24; head.look._x = W - 46; none._x = 0; none._width = VW; none._y = 46; x = Math.min(x, VW); y = Math.min(y, VH); stale = true; paint();
    }
    function paint():Void { // what depends on who has the pad
        SwlPadArt.wipe(edge); if (focused && !big) SwlPadArt.ring(edge, 0, 0, W, H, 6, 2.5, SwlPadArt.GOLD, 100); keys[0]._visible = keys[1]._visible = filterName._visible = focused; var o:Number = line.look ? 22 : 0; /* room for the button of the other map */ keys[1]._x = W - 57 - o; filterName._x = W - 142 - o; keys[0]._x = W - 170 - o; filterName.text = FILTERS[filter]; zone._width = focused ? W - 182 - o : W - 62; words(); face.tell();
    }
    function words():Void {
        if (big) goals.draw(); var row:Object = big ? goals.current() : undefined;
        var n:Number = floors(); SwlPadArt.short(zone, placeName() + (n > 1 ? "  -  floor " + (floor + 1) : "")); var s:Object = sel; var q:Boolean = s != undefined && s.kind[3] == 1 && !s.sign; var h:Object = row == undefined && !big ? goals.about(s) : undefined; info._x = todo._x = h != undefined && foot.signW > 0 ? 16 + foot.signW : 8; info._width = todo._width = VW - 8 - info._x; var away_:Number = Math.round(Math.sqrt((s.x - px) * (s.x - px) + (s.z - pz) * (s.z - pz))); var far:String = "   " + (away_ < s.radius ? "you are in the area" : away_ + " m"); if (s == undefined || row != undefined) info.text = ""; else { SwlPadArt.short(info, h == undefined ? s.name : h.q.name, info._width - (away_ < s.radius ? 150 : 70)); info.text += far; }
        var sign:String = h == undefined || info.text == "" ? "" : SwlPadMapSigns.drawing(h.sort); if (foot.sign !== sign) { foot.sign = sign; foot.signW = SwlPadIcon.quest(foot, "pic", sign, "", 8, 4, 34); } // the picture of its kind, its name, and what is to be done
        var two:Boolean = (h != undefined || s.well != undefined) && info.text != ""; todo._visible = two; if (two && h == undefined) SwlPadArt.short(todo, wells.about(s.well), todo._width - 8); else if (two) SwlPadMapGoals.brief(todo, h, SwlPadQuestData.plain(s.w.m_Label));
        line.tell(big ? largeCross(row) : s == undefined ? "" : s.well != undefined ? wells.verb(s.well) : "Cross: " + (s.flag ? "clear" : h != undefined && !SwlPadMapGoals.canTrack(h.q) ? "open it" : q ? "track it" : "flag"), n > 1, goals.rows.length > 0); var tall:Number = (two ? 42 : info.text != "" ? 22 : 4) + (hint.text != "" ? hint.high : 4); hint.mc._y = line.more.mc._y = two ? 44 : info.text != "" ? 24 : 5;
        foot._visible = hint.text != "" || info.text != ""; if (foot.tall != tall || foot.wide != VW) { foot.tall = tall; foot.wide = VW; SwlPadArt.wipe(foot); SwlPadArt.box(foot, 0, 0, VW, tall, 5, SwlPadArt.GROUND, 80); } foot._y = H - EDGE - tall;
    }
    function largeCross(row:Object):String { var q:Object = row.q; var a:Object = row != undefined ? row.well : sel.well; return a != undefined ? wells.verb(a) : q != undefined ? "Cross: " + (SwlPadMapGoals.canTrack(q) ? "track" : "quest window") : "Cross: " + (sel.flag ? "clear" : "flag"); }
    // The mouse, see SwlPadMapMouse
    function spot(ax:Number, ay:Number):Object { return hand.spot(ax, ay); }
    function click(ax:Number, ay:Number):Void { x = ax; y = ay; goals.at = ""; pick(); if (big) cross_(); else act(); } // on the map: the cursor goes there, then it is Cross

    // ---- which picture ----
    function placeName():String { var s:String = _global.com.Utils.LDBFormat.LDBGetText("Playfieldnames", pf); return s == undefined || s == "" ? "Map" : s; }
    function floors():Number { return SwlPadMapLook.floors(pic).length; }
    function choose():Void { // after a change of place, floor or kind of picture
        var w:Object = maps["m" + pf]; if (w.same != undefined) w = maps["m" + w.same]; pic = w; if (floor >= floors()) floor = 0; var f:String = face.pick(w, floor); if (f == fit) return; fit = f; clear(); stale = true; none.text = f == "" ? "There is no picture of this place" : ""; if (f != "") load(base, f, size512() / 512); words();
    }
    function size512():Number { return Math.max(Number(pic.w), Number(pic.h)); }
    function clear():Void { for (var b:String in blocks) blocks[b].removeMovieClip(); blocks = {}; left0 = undefined; base.p.removeMovieClip(); }
    var left0:Number; var right0:Number; var top0:Number; var low0:Number; var fit0:String; var big0:Boolean; // what fill() saw to last
    function load(into:MovieClip, f:String, scale:Number):Void { var c:MovieClip = into.createEmptyMovieClip("p", 1); c._xscale = c._yscale = scale * 100; loader.loadClip(PATHS[way] + f + ".swf", c.createEmptyMovieClip("c", 1)); }
    function missing(t:MovieClip, e:String):Void { if (fit == "" || (sure && t._parent._parent != base)) return; /* only a sharper piece: the whole picture is there */ if (!sure && way + 1 < PATHS.length) { way++; var f:String = fit; fit = undefined; choose(); return; } SwlPadBar.say("map picture " + fit + " does not load: " + e); fit = ""; none.text = "The picture of this place does not load"; pic = undefined; stale = true; if (big && goals.at == "") whole(); }
    function fill():Void { // the sharper pieces, only those in sight and only when they show more than the whole picture
        var x0:Number = 0; var x1:Number = -1; var y0:Number = 0; var y1:Number = -1; if (fit != "" && k * 1.1 > 512 / size512()) { var h:Number = Number(pic.h); x0 = Math.max(0, Math.floor((cx - VW / 2 / k) / BLOCK)); x1 = Math.min(Math.ceil(Number(pic.w) / BLOCK) - 1, Math.floor((cx + VW / 2 / k) / BLOCK)); y0 = Math.max(0, Math.floor((h - cz - VH / 2 / k) / BLOCK)); y1 = Math.min(Math.ceil(h / BLOCK) - 1, Math.floor((h - cz + VH / 2 / k) / BLOCK)); }
        if (x0 == left0 && x1 == right0 && y0 == top0 && y1 == low0 && fit == fit0 && big == big0) return; left0 = x0; right0 = x1; top0 = y0; low0 = y1; fit0 = fit; big0 = big; // on the move this is asked in every step, and the pieces in sight are others only now and then
        var need:Object = {}; if (x1 >= x0) {
            if (!big || (x1 - x0 + 1) * (y1 - y0 + 1) <= 36) for (var by:Number = y0; by <= y1; by++) for (var bx:Number = x0; bx <= x1; bx++) { var n:String = bx + "_" + by; need[n] = true; if (blocks[n] != undefined) continue; var c:MovieClip = SwlPadArt.clip(tiles, "b" + n); c._x = bx * BLOCK; c._y = by * BLOCK; blocks[n] = c; load(c, fit + "_" + n, .5); }
        }
        var many:Number = 0; for (var a:String in blocks) many++; if (many > (big ? 40 : 16)) for (var b:String in blocks) if (!need[b]) { blocks[b].removeMovieClip(); delete blocks[b]; }
    }

    // ---- markers ----
    function waypoints():Object {
        var g:Object = _root["waypoints"]; if (g.m_CurrentPFInterface.m_Waypoints != undefined && (g.m_PlayfieldID == undefined || g.m_PlayfieldID == pf)) return g.m_CurrentPFInterface.m_Waypoints; // the game's own copy, unless its display is switched off
        if (sourceOf != pf) { sourceOf = pf; var C = _global.com.GameInterface.WaypointInterface; source = undefined; if (C.prototype.GetExistingWaypoints != undefined) { source = new C(pf); source.GetExistingWaypoints(pf); } } return source.m_Waypoints;
    }
    function shows(w:Object):Boolean { return w.m_WorldPosition.x != undefined && !(w.m_WaypointState != undefined && w.m_WaypointState == _global.Enums.QuestWaypointState.e_WPStateHidden); }
    function flag():Object { var a:Array = SwlPadCfg.str("Map.Flag").split("."); return a.length == 3 && Number(a[0]) == pf ? {x:Number(a[1]), z:Number(a[2])} : undefined; }
    function read():Void { // the markers may come, go and move at any time
        var all:Object = waypoints(); var S:Object = _global.Enums.QuestWaypointState; var was:Object = {}; for (var i:Number = 0; i < list.length; i++) was[list[i].id] = list[i]; var o:Array = []; if (big) goals.begin(); var now:Number = SwlPadQuestData.tracked();
        for (var n:String in all) { var w:Object = all[n]; var d:Array = SwlPadMapSigns.kindOf(w.m_WaypointType); if (d == undefined || (wells.list.length && d[2] == "Anima well") || w.m_WorldPosition.x == undefined || (d[3] == 1 && w.m_WaypointState != undefined && w.m_WaypointState == S.e_WPStateHidden) ) continue; var h:Object = undefined; if (big) { if (d[1] == "questlocation") h = goals.add("w" + n, w); if (goals.only && d[3] == 1 && h.q.id != goals.only) continue; } if (filter && filter != d[3]) continue;
            var m:Object = mark(was, "w" + n, d, w.m_WorldPosition.x, w.m_WorldPosition.z, SwlPadQuestData.plain(w.m_Label), w); SwlPadMapSigns.halo(m, h == undefined ? 0 : h.q != undefined && h.q.id == now ? 2 : 1); if (d[1] == "questlocation") { var mine:Boolean = h == undefined ? m.edge : h.q != undefined && h.q.id == now; if (m.mine !== mine) { m.mine = mine; m.drawn = undefined; stale = true; } SwlPadMapSigns.corner(m, big && !(m.radius > 0) && SwlPadMapSigns.coloured()); } o.push(m); }
        if ((!filter || filter == 2) && !(big && goals.only)) for (var e:Number = 0; e < wells.list.length; e++) { var u:Object = wells.list[e]; var v:Object = mark(was, "a" + u.id, SwlPadMapWells.kind(u), u.x, u.z, u.name, undefined); v.well = u; o.push(v); }
        if (!(big && goals.only)) signs.add(o, was, filter);
        var f:Object = flag(); if (f != undefined) { o.push(mark(was, "flag", ["", "", "Your flag", 0], f.x, f.z, "Your flag", undefined)); o[o.length - 1].flag = true; }
        for (var r:String in was) if (!was[r].keep) { was[r].mc.removeMovieClip(); was[r].area.removeMovieClip(); } for (var j:Number = 0; j < o.length; j++) o[j].keep = false; list = o; if (sel.mc._x == undefined) sel = undefined; if (big) goals.done(); face.colours(); face.tell();
    }
    function mark(was:Object, id:String, d:Array, wx:Number, wz:Number, label:String, w:Object):Object {
        var m:Object = was[id]; if (m == undefined || m.kind[1] != d[1]) { m.mc.removeMovieClip(); m.area.removeMovieClip(); m = {id:id, mc:SwlPadArt.clip(marks, id)}; if (d[1] == "") SwlPadMapSigns.pennant(m.mc); else if (d[1] != "none" && m.mc.attachMovie("map_" + d[1], "i", 2) == undefined) { SwlPadArt.box(m.mc, -6, -6, 12, 12, 6, SwlPadArt.GROUND, 90); SwlPadArt.box(m.mc, -4, -4, 8, 8, 4, d[3] == 1 ? 0xFFB347 : d[3] == 2 ? SwlPadArt.GOOD : SwlPadArt.TEXT, 100); } if (SwlPadMapSigns.ARROWS[d[1]] != undefined) { m.arrow = m.mc.attachMovie("map_" + SwlPadMapSigns.ARROWS[d[1]], "arrow", 3); m.arrow._visible = false; } }
        if (d[1] == "questlocation") { var q:Number = SwlPadMapSigns.tint(w, d); var tone:Number = SwlPadMapSigns.coloured() ? q : undefined; if (m.tone !== tone) { m.tone = tone; m.drawn = undefined; stale = true; } if (m.col != q) { m.col = q; m.drawn = undefined; stale = true; for (var n:Number = 0; n < 2; n++) { var paint_ = new Color(n ? m.arrow : m.mc.i); paint_.setTransform({ra:(q >> 16) / 2.55, ga:(q >> 8 & 255) / 2.55, ba:(q & 255) / 2.55, aa:100, rb:0, gb:0, bb:0, ab:0}); } } } // the signs themselves are white
        if (m.x != wx || m.z != wz) stale = true; m.kind = d; m.x = wx; m.z = wz; m.name = SwlPadMapSigns.name(d, label); m.w = w; m.keep = true; m.flag = false;
        var active:Boolean = w.m_WaypointState == undefined || w.m_WaypointState != _global.Enums.QuestWaypointState.e_WPStateInactive; m.mc._alpha = active || (big && d[1] == "questlocation") ? 100 : 60; var wide:Number = w.m_Radius > 0 && SwlPadCfg.num("Map.Areas") != 0 ? w.m_Radius : 0; /* the game shows the area of any marker that has one, also of quests that are not tracked */ if (m.active != active) { m.active = active; m.drawn = undefined; stale = true; } var stays:Boolean = id == "flag" || d[1] == "player" || d[1] == "tombstone" || (d[3] == 1 && w.m_WaypointState == _global.Enums.QuestWaypointState.e_WPStateActive && w.m_IsScreenWaypoint == true); if (m.radius != wide || m.edge != stays) stale = true; m.radius = wide; m.edge = stays; return m;
    }
    function pick():Void { // the marker the cursor is on or near, or the one the D-pad has chosen, even under others
        if (goals.at != "") { sel = undefined; for (var j:Number = 0; j < list.length; j++) if (list[j].id == goals.at) sel = list[j]; return; }
        sel = near(x, y);
    }
    function near(ax:Number, ay:Number):Object { // a sign, else the name of a place, which is as wide as in the game
        var best:Object = undefined; for (var n:Number = 0; n < 2 && best == undefined; n++) { var d:Number = n ? 40 * 40 : REACH * REACH; for (var i:Number = 0; i < list.length; i++) { var m:Object = list[i]; if ((m.kind[1] == "none") != (n == 1)) continue; var a:Number = m.mc._x - ax; var b:Number = m.mc._y - ay; if (m.mc._visible && a * a + b * b < d) { d = a * a + b * b; best = m; } } } return best;
    }
    function jump(ax:Number, ay:Number):Void { // the next marker that way, also just outside the window
        var best:Object = undefined; var score:Number = 1e9; for (var i:Number = 0; i < list.length; i++) { var m:Object = list[i]; var a:Number = sx(m.x) - x; var b:Number = sy(m.z) - y; var on_:Number = a * ax + b * ay; var off:Number = Math.abs(a * ay) + Math.abs(b * ax); if (m != sel && m.kind[1] != "none" && on_ > 6 && off <= on_ * 1.4 && on_ + off * 1.5 < score) { score = on_ + off * 1.5; best = m; } }
        if (best == undefined) return; follow = false; goal = undefined; var nx:Number = sx(best.x); var ny:Number = sy(best.z); var tx:Number = Math.max(40, Math.min(VW - 40, nx)); var ty:Number = Math.max(40, Math.min(VH - 80, ny)); pan(nx - tx, ny - ty); x = sx(best.x); y = sy(best.z); draw(); pick();
    }
    function act():Void { // Cross, or a click
        if (sel.well != undefined) { wells.go(sel.well); return; } if (sel.flag) { SwlPadCfg.change("Map.Flag", "0"); sel = undefined; }
        else { var q:Object = undefined; if (sel.kind[3] == 1 && !sel.sign) { goals.stale = true; q = goals.hit(sel.w, sel.kind[1] == "questlocation").q; } if (q != undefined) { if (!SwlPadMapGoals.canTrack(q)) { quests(q.id); return; } SwlPadQuestData.track(q.id); SwlPadSound.play("done"); } else { plant(); } }
        read(); draw(); words();
    }

    function plant():Void { var on_:Boolean = sel != undefined && sel.kind[1] != "none"; SwlPadCfg.change("Map.Flag", pf + "." + Math.max(0, Math.round(on_ ? sel.x : cx + (x - VW / 2) / k)) + "." + Math.max(0, Math.round(on_ ? sel.z : cz - (y - VH / 2) / k))); } // on a sign, or under the cursor: also where only the name of a place is
    function flagHere():Void { // at the marker or the cursor
        if (sel.flag) { SwlPadCfg.change("Map.Flag", "0"); sel = undefined; } else plant(); goals.at = ""; read(); draw(); words();
    }
    function cross_():Void { var c:Object = goals.current(); var a:Object = c != undefined ? c.well : sel.well; if (a != undefined) { wells.go(a); return; } var q:Object = c.q; if (q == undefined) flagHere(); else if (SwlPadMapGoals.canTrack(q)) { goals.track(q); words(); } else quests(q.id); } // as in the quest list on the screen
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
    static function apart(a:Number, b:Number):Boolean { return isNaN(a) != isNaN(b) || Math.abs(a - b) > .004; }
    function aim():Void { me._rotation = heading * 180 / Math.PI; cone._visible = !isNaN(view_); if (cone._visible) cone._rotation = view_ * 180 / Math.PI; drawn.h = heading; drawn.v = view_; } // turning on the spot moves nothing else
    function draw():Void {
        ground._xscale = ground._yscale = k * 100; ground._x = VW / 2 - cx * k; ground._y = VH / 2 - (Number(pic.h) - cz) * k; if (pic != undefined) fill(); var ox:Number = VW / 2 - cx * k; var oy:Number = VH / 2 + cz * k;
        for (var i:Number = 0; i < list.length; i++) {
            var m:Object = list[i]; var c:MovieClip = m.mc; var a:Number = ox + m.x * k; var b:Number = oy - m.z * k; /* sx() and sy(), for every sign in every step of a walk */ var out:Boolean = a < 0 || b < 0 || a > VW || b > VH; if (out && !m.edge && m.far === true && m.area == undefined && !(m.radius > 0)) continue; /* out of sight already */ m.far = out && !m.edge; c._visible = !m.far; if (m.arrow != undefined) { c.i._visible = !(out && m.edge); m.arrow._visible = out && m.edge; if (out && m.edge) m.arrow._rotation = Math.atan2(a - VW / 2, VH / 2 - b) * 180 / Math.PI; } if (out && m.edge) { a = Math.max(12, Math.min(VW - 12, a)); b = Math.max(12, Math.min(VH - 12, b)); } c._x = a; c._y = b;
            var r:Number = m.radius * k; if (r > 0 || m.area != undefined) { var u:Number = ox + m.x * k; var v:Number = oy - m.z * k; if (m.area == undefined) m.area = SwlPadArt.clip(areas, "a" + m.id); m.area._x = u; m.area._y = v; m.area._visible = r > 5 && u > -r && v > -r && u < VW + r && v < VH + r; if (m.drawn != r) { m.drawn = r; SwlPadMapSigns.area(m.area, r, m); } } // on a layer of its own: it stays when its middle is out of sight and its sign has become an arrow
        }
        me._x = cone._x = sx(px); me._y = cone._y = sy(pz); drawn.x = px; drawn.z = pz; aim(); stale = false;
    }
    function sticks(dt:Number):Void {
        var z:String = host.sticks; if (z.length != 9) return; var v:Array = []; for (var i:Number = 0; i < 4; i++) { var n:Number = (parseInt(z.substr(i * 2, 2), 10) - 10) / 10; v.push(n * Math.abs(n)); } var l1:Boolean = z.charAt(8) == "1"; // squared: small pushes are for aiming
        if (l1 || v[2] || v[3]) hand.used = false; if (l1) { if (v[3]) zoom(Math.exp(v[3] * 2.2 * dt), follow ? VW / 2 : x, follow ? VH / 2 : y, false); return; } // the left stick walks, see Menu.sticks in settings.h
        if (v[2] || v[3]) { goals.at = ""; if (goals.pick.open) { goals.pick.hide(); words(); } x += v[2] * 420 * dt; y -= v[3] * 420 * dt; var ox:Number = x < 24 ? x - 24 : x > VW - 24 ? x - VW + 24 : 0; var top:Number = VH - 80; /* not by the height of the line, which comes and goes: the map would jump */ var oy:Number = y < 24 ? y - 24 : y > top ? y - top : 0; if (ox || oy) { x -= ox; y -= oy; pan(ox, oy); } }
    }
    function press(b:Number):Void {
        hand.used = false;         if (big && large(b)) return; if (b == SwlPadMenu.CROSS) act(); else if (b == SwlPadMenu.SQUARE) { release(); return; } else if (b == SwlPadMenu.TRIANGLE) enlarge(0);
        else if (b == SwlPadMenu.UP) jump(0, -1); else if (b == SwlPadMenu.DOWN) jump(0, 1); else if (b == SwlPadMenu.LEFT) jump(-1, 0); else if (b == SwlPadMenu.RIGHT) jump(1, 0);
        else if (b == SwlPadMenu.L1 || b == SwlPadMenu.R1) { filter = (filter + (b == SwlPadMenu.L1 ? FILTERS.length - 1 : 1)) % FILTERS.length; read(); stale = true; paint(); }
        else if (b == 16 || b == 17) { var n:Number = floors(); if (n > 1) { floor = (floor + (b == 16 ? n - 1 : 1)) % n; choose(); } } else if (b == SwlPadMapLook.BUTTON) face.flip(); else if (b == 7) { follow = true; goal = undefined; x = VW / 2; y = VH / 2; }
    }
    function large(b:Number):Boolean { // true: used here. The filter and the floors are the same on both maps
        if (goals.pick.open) { var id:String = goals.pick.press(b); if (id != "") goals.chosen(id); else words(); return true; }
        if (b == SwlPadMenu.UP || b == SwlPadMenu.DOWN) goals.step(b == SwlPadMenu.UP ? -1 : 1); else if (b == SwlPadMenu.LEFT || b == SwlPadMenu.RIGHT) goals.narrow(b == SwlPadMenu.LEFT ? -1 : 1); else if (b == SwlPadMenu.CROSS) cross_(); else if (b == SwlPadMenu.SQUARE) goals.menu();
        else if (b == SwlPadMenu.TRIANGLE) { goals.at = ""; look(px, pz); } else if (b == 7) { leaving = true; host.showScreen(0); SwlPadCfg.tap("M"); } else return false; return true;
    }
    function frame():Void {}
    function locate():Void { // which place this is
        var p:Number = Number(host.character.GetPlayfieldID()); if (maps == undefined || p == pf || !(p > 0)) return; pf = p; floor = 0; fit = undefined; choose(); where(); cx = px; cz = pz; keep(); if (big) whole(); else read(); stale = true;
    }
    function always():Void { // every frame, with or without the pad
        var now:Number = getTimer(); var dt:Number = Math.min(.1, (now - last) / 1000); last = now; if (!open || maps == undefined) { signs.closed(); return; } var t:Number = host.tick;
        if (pf < 0 || t % 15 == 0) locate();
        if (t % 3 == 0 || now - stirred < 400) { where(); view_ = looking(); if (Math.abs(px - drawn.x) + Math.abs(pz - drawn.z) > .01) { stirred = now; stale = true; } else if (apart(heading, drawn.h) || apart(view_, drawn.v)) { stirred = now; aim(); } } wells.always(); if (!signs.always() && t % 12 == 0) read(); /* never twice in one frame: that would be twice the new signs */ // every frame while something moves
        hand.always(); line.always(now); if (hand.drag == "" && focused) sticks(dt);
        var to:Object = goal != undefined ? goal : follow ? {x:px, z:pz} : undefined; if (to != undefined) { var need:Boolean = stale; var a:Number = cx; var b:Number = cz; cx += (to.x - cx) * .25; cz += (to.z - cz) * .25; keep(); if (goal != undefined && Math.abs(cx - a) + Math.abs(cz - b) < .2) { x = sx(goal.x); y = sy(goal.z); goal = undefined; } else if (Math.abs(cx - a) + Math.abs(cz - b) < .02) stale = need; }
        if (stale) draw(); var hover:Boolean = hand.hover;
        var before:Object = sel; if (focused || hover) pick(); else sel = undefined; if (sel != before || (sel != undefined && t % 10 == 0)) { if (!big && (sel != before || t % 60 == 0)) goals.stale = true; words(); } cross._visible = focused; cross._x = x; cross._y = y; dot._visible = sel == undefined && Math.abs(x - me._x) + Math.abs(y - me._y) > 14; ring._visible = sel != undefined && sel.kind[1] != "none"; ring._x = sel.mc._x; ring._y = sel.mc._y; numbers.always(focused || hover);
        var full:Number = focused || hover || hand.drag != "" ? 100 : now - moved < 700 && moved > 0 ? SwlPadCfg.num("Map.Walk") : SwlPadCfg.num("Map.Opacity"); if (Math.abs(mc._alpha - full) > .8) mc._alpha += (full - mc._alpha) * Math.min(1, dt * 7); head.shut._visible = hover && !big; head.look._visible = hover && !big && (!focused || line.look) && face.two; mc.grip._alpha = hover ? 100 : 35;
    }
}
