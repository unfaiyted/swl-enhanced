// The client's part of loading our two UIs: each is there while its variable says so, as in ui/SwlPad/Modules.xml. Only for scenes that switch between them (native.mjs); all others have the large one on the stage itself.
import com.GameInterface.DistributedValue;
class Modules {
  static var live:Object = {}; static var ALL:Array = ["SwlPadBar", "SwlPadSmall"]; static var known:Boolean = true; // known: false until the game was restarted with our new files
  static function start():Void { var d:MovieClip = _root.createEmptyMovieClip("modules", 4998); d.onEnterFrame = look; look(); }
  static function look():Void { for (var i:Number = 0; i < 2; i++) { var n:String = ALL[i]; var v:Boolean = DistributedValue.GetDValue(n) === true; if (v && !live[n]) load(n, i); else if (!v && live[n]) drop(n); } }
  static function load(n:String, i:Number):Void { live[n] = true; GameWindows.log("MODULE + " + n); var m:MovieClip = _root.createEmptyMovieClip(n.toLowerCase(), 40 + i); if (i == 0) SwlPadBar.run(m); else SwlPadSmall.run(m); m.onLoad(); }
  static function drop(n:String):Void { live[n] = false; GameWindows.log("MODULE - " + n); var m:MovieClip = _root[n.toLowerCase()]; m.onUnload(); m.onUnload = undefined; m.removeMovieClip(); }
  static function fire(a:Array):Void { if (a[1] == "set") DistributedValue.SetDValue(a[2], a[3] == "true" ? true : a[3] == "false" ? false : isNaN(Number(a[3])) ? a[3] : Number(a[3])); else if (a[1] == "scene") { var sm:MovieClip = _root["swlpadsmall"]; if (a[2] == "begin") sm.OnModuleDeactivated(); else sm.OnModuleActivated(); sm._visible = a[2] != "begin"; } /* a cutscene with keepscene of Perf */ else if (a[1] == "tell") tell(); else if (a[1] == "again") again(); else if (a[1] == "clear") _root.dialoguecontroller._x = 3000; /* the stand-in for a conversation lies over everything */ else if (a[1] == "page") { var P:Object = SwlPadSmall.inst.page; GameWindows.log("PAGE " + P.mc._x + " " + P.mc._y + " " + P.mc._xscale / 100 + (P.open ? "" : " shut")); } else if (a[1] == "known") known = a[2] == "1"; }
  static function again():Void { for (var i:Number = 0; i < 2; i++) if (live[ALL[i]]) drop(ALL[i]); look(); } // a zone change
  static function tell():Void { // what is left on the screen, and the game's values
    var o:Array = []; for (var k:String in _root) if (k.substr(0, 6) == "swlpad" && typeof(_root[k]) == "movieclip") o.push(k + (_root[k]._visible ? "" : " hidden")); var D:Object = DistributedValue; var N:Array = ["ability_bar_visibility", "left_energy", "mission_tracker_visibility", "main_menu", "player_cast_bar", "CameraFollow", "CrosshairType", "ShowVicinityNPCNametags", "SwlPadKept"];
    for (var i:Number = 0; i < N.length; i++) o.push(N[i] + "=" + D.v[N[i]]); var C:Array = ["abilitybar", "playerinfo", "targetinfo", "xpbar"]; for (var c:Number = 0; c < C.length; c++) if (_root[C[c]] != undefined) o.push(C[c] + (_root[C[c]]._visible ? " shown" : " hidden")); GameWindows.log("LEFT " + o.join(", "));
  }
}
