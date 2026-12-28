// The minimap's own settings, next to it, and the way to the big map. One of the stops of the touchpad.
import com.GameInterface.DistributedValue;
class SwlPadMap {
    static var W:Number = 270; static var H:Number = 252;
    static var ROWS:Array = [["Open the map"], ["Show the minimap", "hud_map_window"], ["Size", "MinimapScale", 50, 200, 10], ["Opacity", "MinimapOpacity", 0, 100, 10], ["Quest markers", "ShowQuestIndicatorsInMinimap"], ["Defeated champions", "MinimapShowDefeatedChampions"], ["The game's full map"]]; // name, the game's setting, least, most, step
    var mc:MovieClip; var host:SwlPadBar; var open:Boolean; var list:SwlPadList;
    function SwlPadMap(m:MovieClip, b:SwlPadBar) { mc = m; host = b; open = false; mc._visible = false; SwlPadArt.panel(mc, W, H, "Minimap"); list = new SwlPadList(mc, "list", b, 14, 46, W - 36, 7, 24, 84); SwlPadHint.line(mc, "help", 8, H - 29, W - 16, 13, "center", false, SwlPadArt.SOFT, "Cross: choose     Left / Right: change     Circle: close"); }
    function show(v:Boolean):Void { if (v == open) return; open = v; mc._visible = v; if (!v) return; list.sel = 0; SwlPadArt.place(mc, W, H); redraw(); }
    function beside():Void { // the game's minimap, wherever it was moved to: at its side with more room, level with its upper or lower edge
        var a:Object = host.screens[13].area(["", "", "Minimap"]); var v:Object = Stage["visibleRect"]; var k:Number = mc._xscale / 100; var w:Number = W * k; var h:Number = H * k; var E:Number = SwlPadArt.EDGE; var left:Boolean = a.xMin - v.x > v.x + v.width - a.xMax;
        mc._x = Math.max(v.x + E, Math.min(v.x + v.width - w - E, left ? a.xMin - w - 8 : a.xMax + 8)); mc._y = Math.max(v.y + E, Math.min(v.y + v.height - h - E, a.yMin + a.yMax > 2 * v.y + v.height ? a.yMax - h : a.yMin));
    }
    function redraw():Void { beside(); var a:Array = []; for (var i:Number = 0; i < ROWS.length; i++) { var r:Array = ROWS[i]; a.push({id:i, name:r[0], value:r[1] == undefined ? "" : r[2] == undefined ? (DistributedValue.GetDValue(r[1]) ? "On" : "Off") : "<  " + SwlPadLayout.num(r[1], 100) + "%  >"}); } list.set(a); }
    function press(b:Number):Void {
        if (list.move(b)) return; var r:Array = ROWS[list.sel]; if (r[1] == undefined) { if (b == SwlPadMenu.CROSS) { if (list.sel == 0) SwlPadMapWin.start(); else { host.showScreen(0); SwlPadCfg.tap("M"); } } return; } if (b == SwlPadMenu.SQUARE) { SwlPadMapWin.start(); return; }
        if (b != SwlPadMenu.LEFT && b != SwlPadMenu.RIGHT && b != SwlPadMenu.CROSS) return;
        if (r[2] == undefined) DistributedValue.SetDValue(r[1], !DistributedValue.GetDValue(r[1])); else if (b != SwlPadMenu.CROSS) DistributedValue.SetDValue(r[1], Math.max(r[2], Math.min(r[3], SwlPadLayout.num(r[1], 100) + (b == SwlPadMenu.LEFT ? -r[4] : r[4]))));
        redraw();
    }
    function frame():Void { if (host.tick % 6 == 0) beside(); }
}
