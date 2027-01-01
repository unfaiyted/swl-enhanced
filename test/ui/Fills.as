// The client does not blend two fills of one clip, this player does: so every see-through fill over an earlier one in the same clip is told to the driver. See SwlPadArt.sheet().
class Fills {
  static var told:Object = {};
  static function over(P:Object, k:String, before:Function):Void { var f = P[k]; P[k] = function() { before(this, arguments); return f.apply(this, arguments); }; }
  static function begin(m:MovieClip, a:Number):Void { done(m); m.fill_ = {a:a == undefined ? 100 : a}; }
  static function at(m:MovieClip, x:Number, y:Number):Void { m.x_ = x; m.y_ = y; var f:Object = m.fill_; if (f == undefined) return; if (f.l == undefined) { f.l = f.r = x; f.t = f.b = y; return; } if (x < f.l) f.l = x; if (x > f.r) f.r = x; if (y < f.t) f.t = y; if (y > f.b) f.b = y; }
  static function done(m:MovieClip):Void {
    var f:Object = m.fill_; if (f == undefined) return; m.fill_ = undefined; if (f.l == undefined) return; if (m.own_ == undefined) m.own_ = []; m.own_.push(f); /* for Strict.as */ if (!(f.a > 0)) { if (m.fills_.length) tell(m, f, f.r - f.l, f.b - f.t); return; } if (m.fills_ == undefined) m.fills_ = []; var a:Array = m.fills_;
    if (f.a < 95) for (var i:Number = 0; i < a.length; i++) { var w:Number = Math.min(f.r, a[i].r) - Math.max(f.l, a[i].l); var h:Number = Math.min(f.b, a[i].b) - Math.max(f.t, a[i].t); if (w > 2 && h > 2) { tell(m, f, w, h); break; } }
    a.push(f);
  }
  static function tell(m:MovieClip, f:Object, w:Number, h:Number):Void {
    var p:String = String(m); if (p.indexOf("swlpadmark") < 0 && (SwlPadBar.inst == undefined || p.indexOf(String(SwlPadBar.inst.root)) != 0)) return; var k:String = ""; for (var i:Number = 0; i < p.length; i++) { var c:String = p.charAt(i); if (c < "0" || c > "9") k += c; }
    if (told[k]) return; told[k] = true; flash.external.ExternalInterface.call("swllog", "FILLS " + p + " " + Math.round(w) + "x" + Math.round(h) + " at " + Math.round(f.a) + "%");
  }
  static function start():Void {
    var P:Object = MovieClip.prototype; over(P, "clear", function(m, a) { m.fill_ = m.fills_ = m.own_ = undefined; }); over(P, "beginFill", function(m, a) { Fills.begin(m, a[1]); }); over(P, "beginGradientFill", function(m, a) { var most:Number = 100; for (var i:Number = 0; i < a[2].length; i++) most = Math.min(most, a[2][i]); Fills.begin(m, most > 0 ? most : 1); });
    over(P, "moveTo", function(m, a) { Fills.at(m, a[0], a[1]); }); over(P, "lineTo", function(m, a) { Fills.at(m, a[0], a[1]); }); over(P, "curveTo", function(m, a) { Fills.at(m, a[2], a[3]); }); over(P, "endFill", function(m, a) { Fills.done(m); });
  }
}
