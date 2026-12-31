// The six levels of the sprint: feats named by game tweaks, the first free, the others learned by buying an item.
import com.GameInterface.*;
class SpeedStub {
  static var IDS:Array = [[], [9306766], [9306768, 9306765], [9306769, 9306764], [9306770], [9306771]];
  static function level(id:Number):Number { for (var i:Number = 1; i < 6; i++) for (var k:Number = 0; k < IDS[i].length; k++) if (IDS[i][k] == id) return i; return -1; }
  static function learn(i:Number):Void { FeatInterface.m_FeatList[60001 + i].m_Trained = true; FeatInterface["SignalFeatTrained"].Emit(60001 + i); }
  static function start(n:String):Void { // how many are learned
    BuyStub.start(); SwlPadBar.inst.bag["GetFirstFreeItemSlot"] = function() { return 3; }; var U:Object = _global.com.GameInterface.Utils; var was:Function = U.GetGameTweak; U.GetGameTweak = function(s) { var a:Array = String(s).split("SprintTier"); return a.length == 2 ? 60000 + Number(a[1].charAt(0)) : was(s); };
    for (var i:Number = 0; i < 6; i++) FeatInterface.m_FeatList[60001 + i] = {m_Id:60001 + i, m_Trained:i < Number(n), m_ClusterIndex:9999, m_Cost:0}; var T:Object = FeatInterface; if (T.plain == undefined) { T.plain = T.TrainFeat; T.TrainFeat = function(id) { if (id < 60001 || id > 60006) return FeatInterface["plain"](id); BuyStub.log("TRAIN " + id); setTimeout(function() { SpeedStub.learn(id - 60001); }, 300); return true; }; } }
}
