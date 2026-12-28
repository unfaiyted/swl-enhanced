// The real mouse on the game's minimap while you aim. The client draws the minimap itself (HUDMapView) and gives it the mouse only while it shows a pointer, so what a click does is done here, by the same ways the controller has. See docs/map.md.
import com.GameInterface.DistributedValue;
class SwlPadMiniMouse {
    static var SHOWN:String = "hud_map_window"; static var KEPT:String = "HUDMapConfig"; static var ZOOM:String = "map_scale"; static var MOST:Number = 2; static var STEP:Number = .5; static var ASKED:Number = -7; static var LONG:Number = 40; // its zoom goes from 0 to 2 in halves; ASKED: stands in for it until the game writes the real one; LONG: frames it may take
    static var BUTTONS:Array = ["in", "out", "group", "map"]; static var BW:Number = 20; static var BH:Number = 21; // the small ones in its lower right corner, from the right
    var host:SwlPadBar; var level:Number; var steps:Number; var since:Number; var broken:Boolean; var clock:MovieClip; // level: undefined when it is not known; steps: turns of the wheel still to be done; since: the minimap is away since that frame, 0 when it is not
    function SwlPadMiniMouse(b:SwlPadBar) { host = b; steps = since = 0; broken = false; var a:Object = kept(); level = a == undefined ? undefined : read(a, 1); if (!(level >= 0 && level <= MOST)) level = undefined; }
    static function kept():Object { var a:Object = DistributedValue.GetDValue(KEPT); return a.FindEntry != undefined && a.ReplaceEntry != undefined ? a : undefined; }
    static function read(a:Object, other:Number):Number { return Number(a.FindEntry(ZOOM, other)); }
    static function on_(k:String):Boolean { return Boolean(DistributedValue.GetDValue(k)); }
    function area():Object { return host.screens[13].area(["", "", "Minimap"]); }
    function button(a:Object, px:Number, py:Number):Number { if (!on_("ShowMinimapButtons") || py < a.yMax - BH - 5) return -1; var i:Number = Math.floor((a.xMax - 3 - px) / BW); return i < 0 ? 0 : i < BUTTONS.length ? i : -1; }

    function spot(px:Number, py:Number):Object { // px, py in _root
        if (host.shown == 13 || !on_(SHOWN)) return undefined; var a:Object = area(); if (px < a.xMin || px >= a.xMax || py < a.yMin || py >= a.yMax) return undefined; var self:SwlPadMiniMouse = this; var o:Object = {key:"all", rect:a, right:function() { self.host.request(11); }, wheel:function(n:Number) { self.turn(n); }}; var b:Number = button(a, px, py);
        if (b >= 0) { var x:Number = a.xMax - 3 - BW * (b + 1); var y:Number = a.yMax - 3 - BH; o.key = BUTTONS[b]; o.rect = {xMin:x, yMin:y, xMax:x + BW, yMax:y + BH}; o.name = ["Zoom in", "Zoom out", "Group search", "The game's full map"][b]; o.left = function() { self.push(b); }; return o; }
        o.left = function() { self.large(); }; var m:Object = marker(a, px, py); if (m != undefined) { o.key = m.id; o.name = m.name; } return o;
    }
    function push(b:Number):Void { if (b < 2) turn(b ? -1 : 1); else if (b == 2) host.request(27); else { if (host.shown) host.showScreen(0); SwlPadCfg.tap("M"); } } // what its own buttons do
    function large():Void { if (SwlPadCfg.num("Map.Use") == 0 && !host.map.big) host.map.enlarge(0); SwlPadMapWin.start(); }

    // ---- what is under it ----
    // Its zoom is not told, only kept when the minimap goes away. So a name is given only while it is known, and none rather than a wrong one.
    static function scale(z:Number):Number { return 4 * (.1 + .9 * (Math.pow(2, z) - 1) / 3); } // pixels per metre: 4 are the finest picture, see RegionMapRenderer.xml
    function marker(a:Object, px:Number, py:Number):Object {
        if (level == undefined || since) return undefined; var p:Object = host.character.GetPosition(_global.Enums.AttractorPlace.e_Ground); if (p.x == undefined) return undefined; var g:Object = _root["waypoints"]; var pf:Number = Number(host.character.GetPlayfieldID()); if (g.m_PlayfieldID != undefined && g.m_PlayfieldID != pf) return undefined;
        var all:Object = g.m_CurrentPFInterface.m_Waypoints; var k:Number = scale(level); var cx:Number = (a.xMin + a.xMax) / 2; var cy:Number = (a.yMin + a.yMax) / 2; var near:Number = 13 * 13; var best:Object = undefined;
        for (var n:String in all) { var w:Object = all[n]; var d:Array = SwlPadMapSigns.kindOf(w.m_WaypointType); if (d == undefined || !host.map.shows(w) || (d[1] == "questlocation" && !on_("ShowQuestIndicatorsInMinimap")) || (d[1] == "boss_grey" && !on_("MinimapShowDefeatedChampions"))) continue;
            var x:Number = cx + (w.m_WorldPosition.x - p.x) * k - px; var y:Number = cy - (w.m_WorldPosition.z - p.z) * k - py; if (x * x + y * y < near) { near = x * x + y * y; best = {id:"w" + n, name:SwlPadMapSigns.name(d, SwlPadQuestData.plain(w.m_Label))}; } }
        return best;
    }
    function pointer():Void { // with a pointer its own buttons may change the zoom, and nobody says so
        if (level == undefined || host.mouse.live || !SwlPadLog.pointer() || !on_("ShowMinimapButtons")) return; var a:Object = area(); if (_root._xmouse >= a.xMin && _root._xmouse < a.xMax && _root._ymouse >= a.yMin && _root._ymouse < a.yMax && button(a, _root._xmouse, _root._ymouse) >= 0) level = undefined;
    }

    // ---- its zoom ----
    // There is no call for it. The minimap writes its zoom into a setting of the game as it goes away and reads it as it comes, so it is taken away for a moment. That it has written is seen by the number put there before.
    function turn(n:Number):Void {
        if (broken) return; if (since) { steps += n; return; } if (level != undefined && Math.max(0, Math.min(MOST, level + n * STEP)) == level) return; var a:Object = kept();
        if (a != undefined) { a.ReplaceEntry(ZOOM, ASKED); DistributedValue.SetDValue(KEPT, a); a = kept(); } if (a == undefined || read(a, 0) != ASKED) { fail("its settings cannot be written"); return; }
        steps = n; since = host.tick; DistributedValue.SetDValue(SHOWN, false); var self:SwlPadMiniMouse = this; if (clock == undefined) clock = host.root.createEmptyMovieClip("miniclock", 75); clock.onEnterFrame = function() { self.wait(); };
    }
    function wait():Void {
        var a:Object = kept(); var z:Number = read(a, ASKED); if (!(z >= 0)) { if (host.tick - since > LONG) { fail("it did not say its zoom"); back(); } return; }
        level = Math.max(0, Math.min(MOST, z + steps * STEP)); a.ReplaceEntry(ZOOM, level); DistributedValue.SetDValue(KEPT, a); back();
    }
    function back():Void { if (!since) return; since = steps = 0; delete clock.onEnterFrame; DistributedValue.SetDValue(SHOWN, true); }
    function fail(s:String):Void { broken = true; level = undefined; SwlPadBar.say("minimap: the wheel cannot zoom it, " + s); var a:Object = kept(); if (a != undefined && read(a, 1) == ASKED) { a.ReplaceEntry(ZOOM, 1); DistributedValue.SetDValue(KEPT, a); } }
    function stop():Void { back(); } // it never stays away
}
