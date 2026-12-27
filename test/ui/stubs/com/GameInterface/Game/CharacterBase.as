import com.Utils.*;
class com.GameInterface.Game.CharacterBase { static var aiming:Boolean = true; static var SignalCharacterEnteredReticuleMode:Signal = new Signal(); static function IsInReticuleMode() { return aiming; } static function SetReticuleMode() { flash.external.ExternalInterface.call("swllog", "AIM"); aiming = true; SignalCharacterEnteredReticuleMode.Emit(); } }
