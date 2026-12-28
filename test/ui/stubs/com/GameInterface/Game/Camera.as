// The camera as the client reports it: nothing until somebody asks, and the angle against the clock. MapStub fills it.
class com.GameInterface.Game.Camera { static var m_AngleY:Object; static var m_Pos:Object; static var asked:Number = 0; static var look:Number = 0; static var far:Number = 6;
  static function RequestCameraPosRotUpdates(v:Boolean):Void { asked = v ? asked + 1 : 0; } }
