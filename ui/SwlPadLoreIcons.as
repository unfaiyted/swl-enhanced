// Pictures of achievements for the rows that can be seen. The clips go along when the list moves, so one step down loads one picture and not all of them, and running through the list loads none until it rests.
class SwlPadLoreIcons {
    static var REST:Number = 170; static var ATONCE:Number = 2; // milliseconds without a change before anything is loaded; how many in one frame
    var mc:MovieClip; var size:Number; var cells:Array; var loads:MovieClipLoader; var changed:Number; var wait:Boolean; var started:Number;
    function SwlPadLoreIcons(p:MovieClip, n:String, s:Number, many:Number) {
        mc = SwlPadArt.clip(p, n); size = s; cells = []; changed = started = 0; wait = false; for (var i:Number = 0; i < many; i++) { var c:MovieClip = SwlPadArt.clip(mc, "c" + i); SwlPadArt.box(c, 0, 0, s, s, 3, SwlPadArt.CELL, 100); var o:Object = {mc:c, hold:SwlPadArt.clip(c, "hold"), want:"", path:"", ready:"", used:false}; SwlPadArt.ring(SwlPadArt.clip(c, "edge"), .5, .5, s - 1, s - 1, 3, 1, SwlPadArt.LINE, 45); o.hold.cell = o; c._visible = false; cells.push(o); }
        var self:SwlPadLoreIcons = this; loads = new MovieClipLoader(); loads.addListener({onLoadInit:function(c:MovieClip) { self.loaded(c); }});
    }
    function show(w:Array):Void { // what is to be seen now: {path, x, y, dim}
        var i:Number; var j:Number; var c:Object; var left:Array = []; for (i = 0; i < cells.length; i++) cells[i].used = false;
        for (i = 0; i < w.length; i++) { c = undefined; for (j = 0; j < cells.length; j++) if (!cells[j].used && cells[j].want == w[i].path) { c = cells[j]; break; } if (c == undefined) left.push(w[i]); else set(c, w[i]); }
        for (i = 0; i < left.length; i++) { c = undefined; for (j = 0; j < cells.length; j++) if (!cells[j].used && (c == undefined || cells[j].at < c.at)) c = cells[j]; if (c == undefined) break; c.want = left[i].path; c.hold._visible = c.ready == c.want && c.want != ""; if (c.want != c.path && c.want != "") { changed = getTimer(); wait = true; } set(c, left[i]); } // the one not seen for the longest time
        for (i = 0; i < cells.length; i++) cells[i].mc._visible = cells[i].used;
    }
    function set(c:Object, e:Object):Void { c.used = true; c.at = getTimer(); c.mc._x = e.x; c.mc._y = e.y; c.hold._alpha = e.dim ? 35 : 100; }
    function frame():Void {
        if (!wait || getTimer() - changed < REST) return; var n:Number = 0; for (var i:Number = 0; i < cells.length; i++) { var c:Object = cells[i]; if (!c.used || c.want == "" || c.want == c.path) continue; if (n++ == ATONCE) return; c.path = c.want; c.ready = ""; started++; loads.loadClip(c.path, c.hold.createEmptyMovieClip("icon", 1)); } wait = false;
    }
    function loaded(m:MovieClip):Void { // as large as the place, whatever the picture's own size is
        var c:Object = m._parent.cell; var w:Number = m._width; var h:Number = m._height; if (c == undefined || !(w > 0 && h > 0)) return; var k:Number = (size - 4) / Math.max(w, h); m._xscale = m._yscale = 100 * k; m._x = (size - w * k) / 2; m._y = (size - h * k) / 2; c.ready = c.path; c.hold._visible = c.path == c.want;
    }
}
