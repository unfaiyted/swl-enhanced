import com.Utils.*;
class com.GameInterface.Game.TeamInterface { static var grouped:Boolean = false; static function log(s:String):Void { flash.external.ExternalInterface.call("swllog", s); }
  static function GetClientTeamInfo():Object { return grouped ? {GetTeamMemberID:function(i) { return [new ID32(50000, 21), new ID32(5, 77), undefined, new ID32(50000, 22), new ID32(0, 0)][i]; }} : undefined; }
  static function IsInTeam(i:ID32):Boolean { return true; } static function IsInClientTeam(i:ID32):Boolean { return grouped; } static function IsClientTeamLeader():Boolean { return true; } static function CanLeaveTeam():Boolean { return grouped; }
  static function LeaveTeam():Void { log("LEFT"); } static function PromoteToLeader(i:ID32):Void { log("LEADER " + i.b); } }
