// What our map (SwlPadMapWin) looks like: which of the game's two sets of pictures lies under it, for the small and the large map, the button that changes it, and the list of colours on the large map.
// Both sets are in the same files of the game and equally large, so nothing moves when they are changed, and only the one that is shown is loaded. See "Pictures" in docs/map.md.
class SwlPadMapLook {
    static var BUTTON:Number = 6; static var STAY:Number = 5000; // L3; how long the small map says without the pad that a set is missing
    var win:SwlPadMapWin; var two:Boolean; var lacks:Boolean; var until:Number; var note:MovieClip; var said:TextField; var legend:MovieClip; var drawn:String; // two: both sets are there; lacks: not the one that is wanted
    function SwlPadMapLook(w:SwlPadMapWin) {
        win = w; two = lacks = false; until = 0; drawn = ""; note = SwlPadArt.clip(w.mc, "note"); said = SwlPadArt.text(note, "t", 8, 1, 380, 13, "left", false, SwlPadArt.TEXT); legend = SwlPadArt.clip(w.mc, "legend"); note._visible = legend._visible = false;
    }
    // ---- the picture ----
    // The number of a picture is floor * 2, and one more for the set of the minimap. Many dungeons have only that one.
    function key():String { return win.big ? "Map.BigStyle" : "Map.Style"; }
    function plain():Boolean { return SwlPadCfg.num(key()) != 0; }
    static function floors(w:Object):Array { var o:Array = []; if (w.v == undefined) return o; var a:Array = w.v.split(","); for (var i:Number = 0; i < a.length; i++) { var n:Number = Math.floor(Number(a[i]) / 2); if (o[o.length - 1] !== n) o.push(n); } return o; } // they are in order
    function pick(w:Object, floor:Number):String { // the file to show; the other set where the wanted one has none, as the game does it
        two = lacks = false; var f:Array = floors(w); if (!f.length) return ""; var has:String = "," + w.v + ","; var n:Number = f[floor] * 2; var a:Boolean = has.indexOf("," + n + ",") >= 0; var b:Boolean = has.indexOf("," + (n + 1) + ",") >= 0;
        two = a && b; lacks = plain() ? !b : !a; return w.i + "_" + (b && (plain() || !a) ? n + 1 : n);
    }
    function flip():Void { SwlPadCfg.change(key(), plain() ? "0" : "1"); until = getTimer() + STAY; win.choose(); win.words(); tell(); }
    function help():String { return two ? plain() ? "L3: painted map" : "L3: minimap's map" : ""; }
    function tell():Void { // the wanted set has no picture of this place
        var on_:Boolean = lacks && win.fit != "" && (win.focused || getTimer() < until); note._visible = on_; if (!on_) return; var s:String = plain() ? "The minimap's map is missing here, this is the painted one" : "There is no painted map here, this is the minimap's"; if (said.text != s) said.text = s;
        var w:Number = Math.ceil(said.textWidth) + 20; if (note.wide != w) { note.wide = w; SwlPadArt.wipe(note); SwlPadArt.box(note, 0, 0, w, 22, 5, SwlPadArt.GROUND, 80); } note._x = SwlPadMapWin.EDGE + Math.max(4, (win.VW - w) / 2); note._y = SwlPadMapWin.HEAD + 48;
    }
    static function sign(m:MovieClip):Void { SwlPadArt.box(m, 0, 0, 20, 20, 4, SwlPadArt.KEY, 0); m.lineStyle(1.5, SwlPadArt.SOFT, 90); m.beginFill(SwlPadArt.SOFT, 55); m.moveTo(4, 5); m.lineTo(10, 7); m.lineTo(10, 16); m.lineTo(4, 14); m.lineTo(4, 5); m.endFill(); m.moveTo(10, 7); m.lineTo(16, 5); m.lineTo(16, 14); m.lineTo(10, 16); m._y = 3; } // for the mouse, in the head: a folded map, one half light

    function bare():Void { // the large map without a picture, so nothing says how large the place is: as near as the signs there and you allow
        var x0:Number = win.px; var x1:Number = x0; var z0:Number = win.pz; var z1:Number = z0; var L:Array = win.list; for (var i:Number = 0; i < L.length; i++) { var m:Object = L[i]; x0 = Math.min(x0, m.x); x1 = Math.max(x1, m.x); z0 = Math.min(z0, m.z); z1 = Math.max(z1, m.z); }
        var k:Number = L.length ? Math.min((win.VW - 80) / Math.max(1, x1 - x0), (win.VH - 80) / Math.max(1, z1 - z0)) : 1; win.cx = k < .5 ? win.px : (x0 + x1) / 2; win.cz = k < .5 ? win.pz : (z0 + z1) / 2; win.k = Math.max(.5, Math.min(2, k));
    }

    // ---- what the colours mean ----
    function colours():Void { // the kinds that are on the large map now, in its upper right corner. Drawn only when they change
        var has:Object = {}; var K:Array = []; if (win.big && SwlPadMapSigns.coloured()) for (var i:Number = 0; i < win.list.length; i++) { var d:Array = win.list[i].kind; if (SwlPadMapSigns.hue(d) != undefined && !has[d[0]]) { has[d[0]] = true; K.push(d); } }
        if (K.length > 1) K.sort(function(a:Array, b:Array):Number { return a[2] < b[2] ? -1 : a[2] > b[2] ? 1 : 0; }); var s:String = ""; for (var j:Number = 0; j < K.length; j++) s += K[j][0] + " ";
        if (K.length) { legend._x = SwlPadMapWin.EDGE + win.VW - legend.wide - 6; legend._y = SwlPadMapWin.HEAD + 6; } if (s == drawn) return; drawn = s; legend._visible = K.length > 0; for (var c:String in legend) if (typeof(legend[c]) == "movieclip") legend[c].removeMovieClip(); else if (legend[c] instanceof TextField) legend[c].removeTextField(); SwlPadArt.wipe(legend); if (!K.length) return;
        var w:Number = 0; for (var r:Number = 0; r < K.length; r++) { var y:Number = 4 + r * 20; var dot:MovieClip = SwlPadArt.clip(legend, "d" + r); dot._x = 15; dot._y = y + 10; SwlPadArt.circle(dot, 6, SwlPadMapSigns.hue(K[r]), 40, 2, 100); SwlPadIcon.put(legend, "p" + r, SwlPadMapSigns.picture(K[r]), 28, y + 2, 16); var t:TextField = SwlPadArt.text(legend, "t" + r, 52, y, 180, 13, "left", false, SwlPadArt.TEXT); t.text = K[r][2]; w = Math.max(w, t.textWidth); }
        legend.wide = Math.ceil(w) + 64; SwlPadArt.box(legend, 0, 0, legend.wide, K.length * 20 + 8, 5, SwlPadArt.GROUND, 80); legend._x = SwlPadMapWin.EDGE + win.VW - legend.wide - 6;
    }
}
