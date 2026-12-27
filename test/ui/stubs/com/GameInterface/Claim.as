import com.Utils.Signal;
class com.GameInterface.Claim { // the login reward calendars: each {length, at, ready}
  static var SignalClaimsUpdated:Signal = new Signal(); static var SignalRewardClaimed:Signal = new Signal(); static var SignalRewardsUpdated:Signal = new Signal(); static var all:Array = []; static var broken:Boolean = false;
  static function GetNumRewardTracks():Number { return all.length; } static function GetRewardTrackLength(i:Number):Number { return all[i].length; } static function GetRewardTrackPos(i:Number):Number { return all[i].at; } static function RewardAvailable(i:Number):Boolean { return all[i].ready == true; }
  static function GetReward(i:Number, d:Number):Array { return i == 1 ? [900 + d % 5] : d % 7 == 6 ? [905, 906] : [900 + d % 5, 906]; }
  static function ClaimReward(i:Number):Void { flash.external.ExternalInterface.call("swllog", "CLAIM " + i); if (broken) return; setTimeout(function() { var C:Object = com.GameInterface.Claim; C.all[i].ready = false; C.all[i].at++; C.SignalRewardsUpdated.Emit(i); C.SignalRewardClaimed.Emit(i); }, 400); } }
