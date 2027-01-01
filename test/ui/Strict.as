// What of a clip takes the mouse is another matter in the client than in this player. There only these count for a clip with handlers: what is drawn into the clip itself, texts in it, pictures in it, and clips in it that have handlers of their own. Drawings in clips inside it do not, whatever they look like. Seen in the client's own code: test/findhit.sh.
// So the driver asks here before each press whether the client would give it to the same clip, and at each picture all clips of ours with handlers are gone over point by point. See "Mouse" in docs/chat-input.md.
class Strict {
  static var H:Array = ["onPress", "onRelease", "onReleaseOutside", "onRollOver", "onRollOut", "onDragOver", "onDragOut"]; static var told:Object = {}; static var seen:Object = {};
  static function hears(m:Object):Boolean { for (var i:Number = 0; i < 7; i++) if (m[H[i]] != undefined) return true; return false; }
  static function ours(m:Object):Boolean { var p:String = String(m); return p.indexOf("swlpad") >= 0 || (SwlPadBar.inst != undefined && p.indexOf(String(SwlPadBar.inst.root)) == 0 && SwlPadBar.inst.root != _root); }
  static function local(m:MovieClip, x:Number, y:Number):Object { var p:Object = {x:x, y:y}; m.globalToLocal(p); return p; }
  static function drawn(m:Object, x:Number, y:Number):Boolean { var a:Array = m.own_; if (a == undefined) return false; var p:Object = local(MovieClip(m), x, y); for (var i:Number = 0; i < a.length; i++) if (p.x >= a[i].l && p.x < a[i].r && p.y >= a[i].t && p.y < a[i].b) return true; return false; }
  // The clip or text that gets the mouse at this place of the screen. within: a clip around m has handlers; loose: as this player does it
  static function find(m:MovieClip, x:Number, y:Number, within:Boolean, loose:Boolean):Object {
    if (!m._visible || m["hitTestDisable"] === true) return undefined; if (m["mask_"] != undefined && !m["mask_"].hitTest(x, y, false)) return undefined; var me:Boolean = hears(m); var in_:Boolean = within || me; var a:Array = [];
    for (var n:String in m) { var c:Object = m[n]; if (c._parent == m && n != "_parent" && c["masks_"] != true && (typeof(c) == "movieclip" || c instanceof TextField)) a.push({c:c, d:c.getDepth()}); } a.sortOn("d", Array.NUMERIC | Array.DESCENDING);
    for (var i:Number = 0; i < a.length; i++) { var k:Object = a[i].c; if (i && k == a[i - 1].c) continue; var r:Object; if (k instanceof TextField) { var p:Object = local(m, x, y); r = k._visible && (k.selectable || in_) && p.x >= k._x && p.x < k._x + k._width && p.y >= k._y && p.y < k._y + k._height ? k : undefined; } else r = find(MovieClip(k), x, y, in_, loose); if (r != undefined) return me ? m : r; }
    if (me || (in_ && (loose || !ours(m)))) if (drawn(m, x, y)) return m; if (in_ && (m["lib_"] == true || (m._url != undefined && m._url != _root._url)) && m.hitTest(x, y, false)) return m; return undefined;
  }
  static function top(x:Number, y:Number, loose:Boolean):Object { return find(_root, x, y, false, loose); }
  static function ask(x:Number, y:Number):String { var a:Object = top(x, y, true); var b:Object = top(x, y, false); return a == b || !(ours(a) || ours(b)) ? "" : a + " here, in the client " + (b == undefined ? "nothing" : b); } // "": the client gives a click to the same clip
  static function all(m:MovieClip, o:Array):Void { if (!m._visible) return; if (hears(m) && ours(m)) o.push(m); for (var n:String in m) if (typeof(m[n]) == "movieclip" && m[n]._parent == m && n != "_parent") all(m[n], o); }
  static function look():String { // every clip of ours with handlers that is on the screen: a grid of points over it
    var o:Array = []; var bad:Array = []; all(_root, o); for (var i:Number = 0; i < o.length; i++) { var m:MovieClip = o[i]; var b:Object = m.getBounds(_root); var id:String = m + " " + Math.round(b.xMax - b.xMin) + "x" + Math.round(b.yMax - b.yMin); if (seen[id]) continue; seen[id] = true; var n:Number = 0; var miss:Number = 0; var at:String = "";
      for (var c:Number = 0; c < 9; c++) for (var r:Number = 0; r < 7; r++) { var x:Number = b.xMin + (c + .5) * (b.xMax - b.xMin) / 9; var y:Number = b.yMin + (r + .5) * (b.yMax - b.yMin) / 7; if (find(m, x, y, false, true) == undefined) continue; n++; if (find(m, x, y, false, false) == undefined) { miss++; at = Math.round(x) + "," + Math.round(y); } }
      if (miss) { var k:String = ""; var p:String = String(m); for (var j:Number = 0; j < p.length; j++) { var ch:String = p.charAt(j); if (ch < "0" || ch > "9") k += ch; } if (!told[k]) { told[k] = true; bad.push(p + ": " + miss + " of " + n + " places do not take a click in the client, as at " + at); } } } return bad.join("\n");
  }
  static function start():Void {
    var P:Object = MovieClip.prototype; var mask = P.setMask; P.setMask = function(o) { this.mask_ = o; if (o != undefined) o.masks_ = true; return mask.apply(this, arguments); }; var put = P.attachMovie; P.attachMovie = function() { var m:Object = put.apply(this, arguments); m.lib_ = true; return m; };
    _global.Mouse.getTopMostEntity = function(x:Number, y:Number, every:Boolean):Object { return Strict.top(x, y, false); }; flash.external.ExternalInterface.addCallback("swlask", null, ask); flash.external.ExternalInterface.addCallback("swllook", null, look); flash.external.ExternalInterface.addCallback("swlwho", null, function(x:Number, y:Number) { return String(Strict.top(x, y, false)); });
  }
}
