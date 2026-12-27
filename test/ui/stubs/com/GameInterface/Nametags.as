import com.Utils.*;
class com.GameInterface.Nametags { static var SignalNametagAdded:Signal = new Signal(); static var SignalNametagRemoved:Signal = new Signal(); static var SignalAllNametagsRemoved:Signal = new Signal(); static var SignalNametagAddedToHatelist:Signal = new Signal();
  static function RefreshNametags():Void { flash.external.ExternalInterface.call("swllog", "REFRESH"); for (var i:Number = 1; i <= 7; i++) SignalNametagAdded.Emit(new ID32(50000, i)); } }
