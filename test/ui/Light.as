// Tells the driver which texts are on the screen, and hides them, so that it can compare each with what is really behind it (light() in drive.mjs).
class Light {
  static var gone:Array = [];
  static function log(s:String):Void { flash.external.ExternalInterface.call("swllog", s); }
  static function two(n:Number):Number { return Math.round(n * 10) / 10; }
  static function clean(s:String):String { return s.split("\n").join(" ").split("\r").join(" ").split("\t").join(" ").substr(0, 60); }
  static function texts():Void { gone = []; var r:MovieClip = SwlPadBar.inst.root; walk(r, "", 100, 0) /* ours stand below depth 100, the stand-ins for the game above */; log("TEXTS end"); }
  static function walk(m:MovieClip, path:String, alpha:Number, depth:Number):Void {
    for (var k:String in m) { var c:Object = m[k]; var kind:String = typeof(c);
      if (kind == "movieclip") { if (k == "crosshaircontroller" || k == "mousemodeoverlay") continue; /* the game's */  if (c._parent == m && c._name == k && (depth || c.getDepth() < 100) && c._visible && c._alpha > 0 && depth < 24) walk(MovieClip(c), path + "/" + k, alpha * Math.min(100, c._alpha) / 100, depth + 1); continue; }
      if (kind != "object" || !(c instanceof TextField) || c._parent != m || !c._visible || !(c.textWidth > 0)) continue;
      var f:TextFormat = c.getTextFormat(0, 1); var cols:Array = tones(TextField(c)); if (!cols.length) continue; // the dark copy around a text belongs to its ground
      var w:Number = Math.min(c._width, c.textWidth + 4); var x:Number = c._x + (f.align == "right" ? c._width - w : f.align == "center" ? (c._width - w) / 2 : 0); var a:Object = {x:x, y:c._y}; var b:Object = {x:x + w, y:c._y + Math.min(c._height, c.textHeight + 5)}; m.localToGlobal(a); m.localToGlobal(b);
      for (var i:Number = 0; i < cols.length; i++) log("TEXTS " + [path + "/" + k, two(a.x), two(a.y), two(b.x), two(b.y), cols[i], two(alpha * Math.min(100, c._alpha) / 100), f.size, f.bold ? 1 : 0, two((b.x - a.x) / w), clean(c.text)].join("\t")); gone.push(c); }
  }
  static function tones(t:TextField):Array { // every colour in a text but the dark ones; most texts have one
    var o:Array = []; var was:Number = -1; for (var i:Number = 0; i < Math.min(400, t.length); i++) { var c:Number = t.getTextFormat(i, i + 1).color; if (c == was || c == undefined) continue; was = c; if (((c >> 16) & 255) + ((c >> 8) & 255) + (c & 255) < 60) continue; var j:Number = 0; while (j < o.length && o[j] != c) j++; if (j == o.length) o.push(c); } return o; }
  static var held:Array = [];
  static function hold(m:MovieClip, depth:Number):Void { if (m.onEnterFrame != undefined) { held.push(m, m.onEnterFrame); delete m.onEnterFrame; } for (var k:String in m) { var c:Object = m[k]; if (typeof(c) == "movieclip" && c._parent == m && c._name == k && (depth || c.getDepth() < 100) && depth < 24) hold(MovieClip(c), depth + 1); } }
  static function hide(v:Boolean):Void { // our clocks stand still meanwhile, or the dark edge of a number would show the next one
    if (v) { held = []; hold(SwlPadBar.inst.root, 0); } else { for (var h:Number = 0; h < held.length; h += 2) held[h].onEnterFrame = held[h + 1]; held = []; }
    for (var i:Number = 0; i < gone.length; i++) gone[i]._visible = !v; }
  static function start():Void { flash.external.ExternalInterface.addCallback("swltexts", null, texts); flash.external.ExternalInterface.addCallback("swltextless", null, hide); }
}
