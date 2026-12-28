// Looks through everything of ours that is on the screen: windows that stick out, texts that are cut off or lie over each other. fire("sizes:look") logs "SIZES [...]", one line for each fault.
class SizesStub {
  static var boxes:Array; static var texts:Array; static var out:Array;
  static function init():Void { var A:Object = SwlPadArt; if (A.fitted != undefined) return; A.fitted = A.fit; A.fit = function(m, w, h) { m.boxed = {w:w, h:h}; A.fitted(m, w, h); }; }
  static function fault(kind:String, path:String, s:String):Void { out.push(HubStub.text(kind + " " + path + " \"" + s.split("\n").join(" ").split("\r").join(" ").split("\t").join(" ").substr(0, 60) + "\"")); }
  static function walk(m:MovieClip, path:String, win:MovieClip):Void {
    if (!m._visible || m._alpha < 1) return; if (m.boxed != undefined) win = m;
    for (var n:String in m) { var o = m[n]; if (n == "_parent" || o == undefined || o._parent != m || !o._visible) continue; if (typeof(o) == "movieclip") { if (n != "probe") walk(o, path + "." + n, win); continue; } if (o.getNewTextFormat != undefined && o.text != "") field(m, n, path + "." + n, win); } }
  static function field(m:MovieClip, n:String, path:String, win:MovieClip):Void {
    var t:TextField = m[n]; if (t._alpha < 1 || t.text == "") return; var k:Number = t._xscale / 100; var f:TextFormat = t.getTextFormat(); var w:Number = t.textWidth; var h:Number = t.textHeight; if (n == "bodytext" || n == "body" || n == "note") h = Math.min(h, t._height - 4); /* these scroll */ var hint:Boolean = m._parent.hint != undefined; if (!hint && !t.wordWrap && w * k > t._width - 3) fault("CUT", path, t.text); if (h > t._height - 1) fault("LOW", path, t.text);
    var x:Number = t._x + 2; if (f.align == "right") x = t._x + t._width - 2 - w * k; if (f.align == "center") x = t._x + (t._width - w * k) / 2; var a:Object = {x:x, y:t._y + 2 + h * .15}; var b:Object = {x:x + w * k, y:t._y + 2 + h * .85}; m.localToGlobal(a); m.localToGlobal(b); var r:Object = {path:path, s:t.text, x0:a.x, y0:a.y, x1:b.x, y1:b.y, of:hint ? m._parent : undefined};
    if (win != undefined) { var c:Object = {x:0, y:0}; var d:Object = {x:win.boxed.w, y:win.boxed.h}; win.localToGlobal(c); win.localToGlobal(d); if (r.x0 < c.x - 1 || r.y0 < c.y - 1 || r.x1 > d.x + 1 || r.y1 > d.y + 1) fault("OUTSIDE", path, t.text); }
    var v:Object = Stage["visibleRect"]; if (r.x0 < v.x - 1 || r.y0 < v.y - 1 || r.x1 > v.x + v.width + 1 || r.y1 > v.y + v.height + 1) fault("OFFSCREEN", path, t.text);
    for (var i:Number = 0; i < texts.length; i++) { var q:Object = texts[i]; if (q.of != undefined && q.of == r.of) continue; var dx:Number = Math.min(q.x1, r.x1) - Math.max(q.x0, r.x0); var dy:Number = Math.min(q.y1, r.y1) - Math.max(q.y0, r.y0); if (dx > 1.5 && dy > 1.5 && (dx > 3 || dy > 3)) fault("OVER", path + " " + q.path, t.text + "|" + q.s); } texts.push(r); }
  static function fire(a:Array):Void {
    var B:SwlPadBar = SwlPadBar.inst; texts = []; out = []; var v:Object = Stage["visibleRect"]; var m:MovieClip; var wins:Array = [];
    var ours:Array = ["person", "world", "popups"]; for (var i:Number = 1; i < B.screens.length; i++) if (B.screens[i].mc._parent == B.root) ours.push(B.screens[i].mc._name); // the game's own windows are not our business
    for (var j:Number = 0; j < ours.length; j++) { var n:String = ours[j]; m = B.root[n]; if (m == undefined || !m._visible || m.steady) continue; walk(m, n, undefined); if (m.boxed != undefined) frame(m, n, v, wins); if (m.body.boxed != undefined && m.body._visible) frame(m.body, n, v, wins); }
    GameWindows.log("SIZES {\"text\":" + SwlPadArt.grown + ",\"windows\":[" + wins.join(",") + "],\"faults\":[" + out.join(",") + "]}"); }
  static function frame(m:MovieClip, n:String, v:Object, wins:Array):Void { var k:Number = m._xscale / 100; var x:Number = m._x; var y:Number = m._y; wins.push("[" + HubStub.text(n) + "," + [Math.round(k * 1000) / 1000, Math.round(x), Math.round(y), Math.round(x + m.boxed.w * k), Math.round(y + m.boxed.h * k)].join(",") + "]"); if (x < v.x + 4 || y < v.y + 4 || x + m.boxed.w * k > v.x + v.width - 4 || y + m.boxed.h * k > v.y + v.height - 4) fault("WINDOW", n, ""); }
}
