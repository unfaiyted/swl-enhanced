// Where the game's tooltip goes. By itself the game puts its upper edge at the middle of our window, so that it hangs down over the health bar and the cross hotbar; and if there is no room at either side, right in the middle of the window, over what is being looked at.
// Here: beside the window, upper edges level. If a window leaves too little room it moves aside a little when it opens. If there is still none, the tooltip goes to the side where it hides less.
class SwlPadTipAt {
    static var GAP:Number = 8; static var EDGE:Number = 12; static var WIDE:Number = 290; // of one tooltip of the game, as wide as it was seen on the screen
    static function room(m:MovieClip, W:Number, n:Number):Void { // for a window of ours that shows n tooltips side by side, right after it got its place
        var v:Object = Stage["visibleRect"]; var w:Number = W * m._xscale / 100; var need:Number = n * WIDE + GAP + EDGE; if ((v.width - w) / 2 >= need) return; var left:Number = v.width - w - need;
        if (left < EDGE) { if (v.width - w < need / 2) return; left = EDGE; } m._x = Math.min(m._x, v.x + left);
    }
    // t: what the game's ShowTooltip gave. m: our window, W wide and H high in its own measure
    static function beside(t:Object, m:MovieClip, W:Number, H:Number):Object {
        if (t == undefined || t["SetGlobalPosition"] == undefined || t["GetSize"] == undefined) return t; var real:Function = t["SetGlobalPosition"]; var lay:Function = t["Layout"]; var turned:Boolean = false; var ours:Boolean = false;
        t["SetGlobalPosition"] = function(p:Object):Void { // the game calls this whenever the tooltip has loaded or changed its size
            var s:Object = this["GetSize"](); var q:Object = m._parent == undefined ? undefined : SwlPadTipAt.at(SwlPadTipAt.box(m, W, H), s.x, s.y); ours = q != undefined; if (ours) { turned = q.left; p.x = q.x; p.y = q.y; } real.call(this, p);
        };
        t["Layout"] = function(edge:Number, reverse:Boolean, bare:Boolean):Void { lay.call(this, edge, ours ? turned : reverse, ours ? true : bare); }; // which of two comes first, and no arrow
        if (t["IsDoneLoading"]()) t["UpdatePosition"](); return t;
    }
    static function box(m:MovieClip, W:Number, H:Number):Object { var a:Object = {x:0, y:0}; var b:Object = {x:W, y:H}; m.localToGlobal(a); m.localToGlobal(b); return {x0:a.x, y0:a.y, x1:b.x, y1:b.y}; }
    static function at(b:Object, w:Number, h:Number):Object { // {x, y, left}; undefined: leave it to the game
        if (!(w > 0) || !(h > 0) || isNaN(b.x0) || isNaN(b.y0)) return undefined; var v:Object = Stage["visibleRect"]; var end:Number = v.x + v.width; var right:Number = end - b.x1; var left:Number = b.x0 - v.x;
        var turn:Boolean = right >= w + GAP ? false : left >= w + GAP ? true : left > right; var x:Number = turn ? b.x0 - GAP - w : b.x1 + GAP; x = Math.max(v.x, Math.min(x, end - w));
        return {x:x, y:Math.max(v.y, Math.min(b.y0, v.y + v.height - h)), left:turn};
    }
}
