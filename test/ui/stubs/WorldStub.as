// The game's hints, keypads, computers and media windows, as far as our UI uses them, with the names and places from the game's sources and files. world:<which>:<how>
class WorldStub {
  static function log(s:String):Void { flash.external.ExternalInterface.call("swllog", s); }
  static function module(n:String, x:Number, y:Number):MovieClip { if (_root[n] != undefined) _root[n].removeMovieClip(); var c:MovieClip = _root.createEmptyMovieClip(n, n == "abilitybar" ? 5000 : _root.getNextHighestDepth()); c._x = x; c._y = y; return c; }
  static function start(a:Array):Void {
    var k:String = a[0]; if (k == "box") box(a[1], a[2]); else if (k == "nobox") _root.crosshaircontroller.m_UseBox.removeMovieClip(); else if (k == "bar") bar(); else if (k == "overlay") overlay(a[1]);
    else if (k == "hints") log("HINTS " + _root.crosshaircontroller.m_UseBox.UseBoxHotKey._visible + "," + _root.crosshaircontroller.m_UseBox.UseBoxHotKey.text + " " + _root.abilitybar.m_HotkeyLabel0.m_HotkeyText._visible + "," + _root.abilitybar.m_LMB_Hotkey._visible + "," + _root.abilitybar.m_HotkeyLabel0.m_Background._visible + " " + _root.mousemodeoverlay.m_OverlayText.m_OverlayText._visible + " pictures " + count());
    else if (k == "unload") { SwlPadBar.inst.stop(); }
  }
  static function count():String { var h:Array = SwlPadBar.inst.keys.held; var o:Array = []; for (var i:Number = 0; i < h.length; i++) o.push(h[i].said); return o.join("|"); }
  // the crosshair's box: a new one for every thing looked at, at half size
  static function box(what:String, key:String):Void {
    var c:MovieClip = _root.crosshaircontroller; if (c == undefined) c = module("crosshaircontroller", 0, 0); c.m_UseBox.removeMovieClip(); var m:MovieClip = c.createEmptyMovieClip(what + "-Frame", c.getNextHighestDepth()); c.m_UseBox = m; m._x = 720; m._y = 362; m._xscale = m._yscale = 50;
    SwlPadArt.box(m, 16, 16, 104, 104, 8, 0x101010, 80); SwlPadArt.ring(m, 16, 16, 104, 104, 8, 3, 0xEAE8E8, 80); SwlPadArt.box(m, 60, 40, 36, 60, 10, 0xEAE8E8, 90); SwlPadArt.box(m, 127, 70, 253, 2, 0, 0xEAE8E8, 80); SwlPadArt.text(m, "UseBoxAction", 126, 34, 380, 26, "left", false, 0xEAE8E8).text = what; SwlPadArt.text(m, "UseBoxName", 126, 80, 600, 26, "left", false, 0xEAE8E8).text = "Deputy Andy";
    if (what == "Empty") return; SwlPadArt.text(m, "UseBoxHotKey", 23, 17, 16, 20, "center", true, 0xFFF288); m.UseBoxHotKey._height = 32; m.UseBoxHotKey.text = key == "raw" ? "<variable name='hotkey:ActionModeTargeting_Use'/>" : key; }
  static function label(p:MovieClip, n:String, x:Number, y:Number, s:String):Void { var m:MovieClip = p.createEmptyMovieClip(n, p.getNextHighestDepth()); m._x = x; m._y = y; var b:MovieClip = m.createEmptyMovieClip("m_Background", 1); SwlPadArt.box(b, 0, 0, 22, 22, 3, 0x000000, 80); SwlPadArt.text(m, "m_HotkeyText", 1, 1, 20, 14, "center", false, 0xEEEEEE).text = s; }
  static function bar():Void { var c:MovieClip = module("abilitybar", 360, 560); var N:Array = ["Q", "", "1", "", "2", "E"]; for (var i:Number = 0; i < 6; i++) { SwlPadArt.box(c, i * 60, 0, 50, 50, 4, 0x203050, 100); label(c, "m_HotkeyLabel" + i, i * 60 + 14, 34, N[i]); }
    for (var j:Number = 0; j < 2; j++) { var m:MovieClip = c.createEmptyMovieClip(j ? "m_RMB_Hotkey" : "m_LMB_Hotkey", c.getNextHighestDepth()); m._x = (j ? 3 : 1) * 60 + 14; m._y = 34; SwlPadArt.box(m, 0, 0, 22, 22, 3, 0xAAAAAA, 100); } label(c, "m_HotkeyLabel_Gadget", 400, 34, "C"); }
  static function overlay(odd:String):Void { com.Utils.LDBFormat.more["MouseModeOverlayContinue"] = odd == "odd" ? "Go on" : "Press <b>%s</b> to go on playing"; var c:MovieClip = module("mousemodeoverlay", 0, 0); var m:MovieClip = c.createEmptyMovieClip("m_OverlayText", 1); m._x = 390; m._y = 75; SwlPadArt.text(m, "m_OverlayText", 0, 0, 418, 20, "center", false, 0xFFFFFF).text = "Press ALT to go on playing"; }
}
