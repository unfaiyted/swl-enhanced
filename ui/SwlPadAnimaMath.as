// The arithmetic of the anima allocation, without the game and without drawing. An allocation is three whole numbers that add up to 100: damage, survivability, healing.
// Places are in a triangle with equal sides, measured from the upper left corner of the box around it: damage at the top, survivability at the lower left, healing at the lower right.
class SwlPadAnimaMath {
    static var UP:Number = 0; static var DOWN:Number = 1; static var LEFT:Number = 2; static var RIGHT:Number = 3; // the same numbers as the buttons
    static function high(side:Number):Number { return side * Math.sqrt(3) / 2; }
    static function valid(p:Array):Boolean { var sum:Number = 0; for (var i:Number = 0; i < 3; i++) { if (!(p[i] >= 0 && p[i] <= 100) || p[i] != Math.floor(p[i])) return false; sum += p[i]; } return p.length == 3 && sum == 100; }
    static function same(a:Array, b:Array):Boolean { return a[0] == b[0] && a[1] == b[1] && a[2] == b[2] && a != undefined && b != undefined; }
    static function whole(f:Array):Array { // shares that add up to 100 as whole numbers that still do: rounded down, and what is missing goes to those that lost most
        var o:Array = []; var left:Number = 100; for (var i:Number = 0; i < 3; i++) { o[i] = Math.max(0, Math.min(100, Math.floor(f[i] + .000001))); left -= o[i]; }
        while (left > 0) { var best:Number = 0; for (var j:Number = 1; j < 3; j++) if (f[j] - o[j] > f[best] - o[best] + .000001) best = j; o[best]++; left--; } return o;
    }
    static function place(p:Array, side:Number):Object { return {x:side * (p[0] / 2 + p[2]) / 100, y:high(side) * (1 - p[0] / 100)}; }
    static function shares(x:Number, y:Number, side:Number):Array { var d:Number = 1 - y / high(side); var h:Number = x / side - d / 2; return [d * 100, (1 - d - h) * 100, h * 100]; } // negative outside of the triangle
    static function inside(x:Number, y:Number, side:Number):Object { // the place itself, or the nearest one on the edge
        var s:Array = shares(x, y, side); if (s[0] >= 0 && s[1] >= 0 && s[2] >= 0) return {x:x, y:y}; var C:Array = [{x:side / 2, y:0}, {x:0, y:high(side)}, {x:side, y:high(side)}]; var best:Object; var least:Number;
        for (var i:Number = 0; i < 3; i++) { var a:Object = C[i]; var b:Object = C[(i + 1) % 3]; var dx:Number = b.x - a.x; var dy:Number = b.y - a.y; var t:Number = Math.max(0, Math.min(1, ((x - a.x) * dx + (y - a.y) * dy) / (side * side))); var q:Object = {x:a.x + t * dx, y:a.y + t * dy}; var far:Number = (q.x - x) * (q.x - x) + (q.y - y) * (q.y - y); if (best == undefined || far < least) { best = q; least = far; } } return best;
    }
    // One press of the d-pad. Up and down change damage, and the other two keep their ratio (part: how much of the rest is survivability). Left and right move between those two, and take from damage once the other has nothing left.
    static function push(p:Array, way:Number, n:Number, part:Number):Array {
        if (way == UP || way == DOWN) { var d:Number = Math.max(0, Math.min(100, p[0] + (way == UP ? n : -n))); var t:Number = Math.round(part * (100 - d)); return [d, t, 100 - d - t]; }
        var to:Number = way == LEFT ? 1 : 2; var from:Number = 3 - to; var o:Array = [p[0], p[1], p[2]]; n = Math.min(n, 100 - o[to]); var a:Number = Math.min(n, o[from]); o[to] += n; o[from] -= a; o[0] -= n - a; return o;
    }
    static function ratio(p:Array, before:Number):Number { return p[1] + p[2] > 0 ? p[1] / (p[1] + p[2]) : before; } // with nothing left for them, what it was before
    static function pace(run:Number):Number { return run < 8 ? 1 : run < 20 ? 2 : 4; } // per cent a repeat, after that many without a pause
}
