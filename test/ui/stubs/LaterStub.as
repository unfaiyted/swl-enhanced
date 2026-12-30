// The windows whose parts come some frames after the start, see SwlPadLater: made anew, as at the start, and pressed at once.
class LaterStub {
  static var CLIPS:Object = {s1:["menu", 20], s3:["hub", 22], s6:["travel", 24], s9:["shop", 27], s12:["targetmenu", 30], s13:["layout", 31], s14:["write", 32], s31:["claims", 44], s34:["hotbar", 51], s35:["padmenu", 53]};
  static function log(s:String):Void { flash.external.ExternalInterface.call("swllog", s); }
  static function parts(m:MovieClip):Number { var n:Number = 0; for (var i:String in m) { var c:Object = m[i]; if (c._parent != m) continue; if (typeof(c) == "movieclip") n += 1 + parts(MovieClip(c)); else if (c instanceof TextField) n++; } return n; }
  static function make(n:Number, m:MovieClip, h:SwlPadBar):Object { switch (n) { case 1: return new SwlPadMenu(m, h, 1); case 35: return new SwlPadMenu(m, h, 35); case 3: return new SwlPadHub(m, h); case 6: return new SwlPadTravel(m, h); case 9: return new SwlPadShop(m, h); case 12: return new SwlPadTargetMenu(m, h); case 13: return new SwlPadLayout(m, h); case 14: return new SwlPadWrite(m, h); case 34: return new SwlPadHotbar(m, h); } return new SwlPadClaim(m, h); }
  static function tell():Void { var h:SwlPadBar = SwlPadBar.inst; var o:Array = []; for (var k:String in CLIPS) { var n:Number = Number(k.substr(1)); o.push(n + " " + (h.screens[n].made == true ? 1 : 0) + " " + parts(h.screens[n].mc)); } log("LATER " + h.later.left.length + " | " + o.join(" | ")); }
  static function fire(a:Array):Void { // fresh: all anew. fresh:n: and that one opened in the same moment. tell: which are made, and with how many parts
    if (a[0] == "tell") { tell(); return; } var h:SwlPadBar = SwlPadBar.inst;
    for (var k:String in CLIPS) { var n:Number = Number(k.substr(1)); if (h.screens[n].stop != undefined) h.screens[n].stop(); h.root[CLIPS[k][0]].removeMovieClip(); h.screens[n] = make(n, h.root.createEmptyMovieClip(CLIPS[k][0], CLIPS[k][1]), h); }
    h.menu = h.screens[1]; h.write = h.screens[14]; h.later = new SwlPadLater(h, getTimer()); if (a[1] != undefined) h.showScreen(Number(a[1])); tell();
  }
}
