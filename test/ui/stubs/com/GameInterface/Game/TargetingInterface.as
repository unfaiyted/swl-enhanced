import com.Utils.*;
class com.GameInterface.Game.TargetingInterface { static var now:ID32; static function SetTarget(i:ID32):Void { now = i; flash.external.ExternalInterface.call("swllog", "TARGET " + i.GetInstance()); } }
