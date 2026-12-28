// The time between two servers: the old character is taken away, and in the client whoever then asks for one of its things ends the game. Here it is only written down.
class GoneStub {
  static var left:Boolean = false; static var set_:Boolean = false;
  static function start(v:Boolean):Void {
    if (!set_) {
      set_ = true; var P:Object = com.GameInterface.Game.Character.prototype; var stat:Function = P.GetStat; P.GetStat = function(n, how) { return GoneStub.left && n == _global.Enums.Stat.e_Level ? 0 : stat.call(this, n, how); };
      var I:Object = com.GameInterface.Inventory.prototype; var N:Array = ["GetItemAt", "GetMaxItems", "GetFirstFreeItemSlot", "CanAddItemToShortcuts"];
      for (var i:Number = 0; i < N.length; i++) guard(I, N[i]);
    }
    left = v;
  }
  static function guard(I:Object, n:String):Void { var was:Function = I[n]; I[n] = function(a, b) { if (GoneStub.left) flash.external.ExternalInterface.call("swllog", "CRASH " + n + " " + a + " type " + this.t); return was.call(this, a, b); }; }
}
