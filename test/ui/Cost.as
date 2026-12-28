// How much our UI does: counts every call of our functions and of the drawing functions of the player, and measures how long the parts of a frame take. For the scene "cost".
class Cost {
  static var n:Object; static var on1:Boolean = false; static var done:Object = {};
  static function wrap(o:Object, k:String, name:String):Void { var f = o[k]; if (typeof(f) != "function" || f.counted) return; var g = function() { if (Cost.on1) { var c = Cost.n[name]; Cost.n[name] = c == undefined ? 1 : c + 1; } return f.apply(this, arguments); }; g.counted = true; g.prototype = f.prototype; o[k] = g; }
  static function all(names:Array):Void {
    for (var i:Number = 0; i < names.length; i++) { var c:Object = _global[names[i]]; if (c == undefined || done[names[i]]) continue; done[names[i]] = true; _global.ASSetPropFlags(c.prototype, null, 0, 1); var L:Array = []; var k:String; var j:Number; for (k in c.prototype) if (k != "constructor" && k != "__constructor__" && k.substr(0, 7) != "__get__" && k.substr(0, 7) != "__set__") L.push(k); for (j = 0; j < L.length; j++) wrap(c.prototype, L[j], names[i] + "." + L[j]);
      L = []; for (k in c) if (typeof(c[k]) == "function" && k != "main" && k != "run") L.push(k); for (j = 0; j < L.length; j++) wrap(c, L[j], names[i] + "." + L[j]); }
    if (done.native) return; done.native = true; var P:Object = MovieClip.prototype; var D:Array = ["clear", "beginFill", "lineTo", "curveTo", "createEmptyMovieClip", "createTextField", "removeMovieClip"]; for (var d:Number = 0; d < D.length; d++) wrap(P, D[d], "native." + D[d]); wrap(XML.prototype, "load", "native.XML.load");
  }
  static function run(what:String):String {
    var a:Array = what.split(":"); var o:Array = []; var B:SwlPadBar = SwlPadBar.inst;
    if (a[0] == "wrap") { all(a[1].split(",")); return ""; }
    if (a[0] == "start") { n = {}; on1 = true; return ""; }
    if (a[0] == "stop") { on1 = false; for (var k:String in n) o.push("\"" + k + "\":" + n[k]); return "{" + o.join(",") + "}"; }
    if (a[0] == "time") { // microseconds for each part, many times in a row
      var many:Number = Number(a[1]); var L:Array = []; L.push(["whole frame", B, "frame"]); for (var c:String in B.root) if (typeof(B.root[c]) == "movieclip" && typeof(B.root[c].onEnterFrame) == "function") L.push([c, B.root[c], "onEnterFrame"]); var P:Array = ["keepHidden", "refresh"]; for (var p:Number = 0; p < P.length; p++) L.push([P[p], B, P[p]]);
      var X:Array = ["target", "cast", "party", "tracker"]; for (var x:Number = 0; x < X.length; x++) L.push([X[x], B[X[x]], x == 3 ? "redraw" : "frame"]); L.push(["log", B.log, "always"], ["map", B.map, "always"], ["frames", B.frames, "always"], ["pets", B.screens[22], "always"], ["data", SwlPadData, "frame"]);
      for (var i:Number = 0; i < L.length; i++) { var t:Number = getTimer(); for (var j:Number = 0; j < many; j++) L[i][1][L[i][2]](B); o.push("\"" + L[i][0] + "\":" + Math.round((getTimer() - t) * 1000 / many)); } return "{" + o.join(",") + "}"; }
    return "";
  }
}
