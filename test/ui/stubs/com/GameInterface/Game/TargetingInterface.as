import com.Utils.*;
class com.GameInterface.Game.TargetingInterface { static var foe:ID32; static var friend:ID32; // the game sorts them the same way
  static function SetTarget(i:ID32):Void { if (i.b == 0) foe = friend = undefined; else if (i.b >= 20 || i.b == 4) friend = i; else foe = i; flash.external.ExternalInterface.call("swllog", "TARGET " + i.b); } }
