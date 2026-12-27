import com.Utils.*;
class com.GameInterface.Game.Character { var m_InvisibleBuffList:Object = {}; var SignalPotionCooldown:Signal; var SignalEndPotionCooldown:Signal; function Character() { SignalPotionCooldown = new Signal(); SignalEndPotionCooldown = new Signal(); }
  static function GetClientCharacter():Character { return new Character(); } static function GetClientCharID():ID32 { return new ID32(5, 77); } static var tokens:Object = {t1:21, t2:2}; function GetTokens(t:Number):Number { return tokens["t" + t] != undefined ? tokens["t" + t] : t == 10 ? 123456 : 30; } function IsInCombat():Boolean { return false; } function IsThreatened():Boolean { return false; }
  function GetName():String { return "Nick"; } function GetPlayfieldID():Number { return 3030; } function GetOffensiveTarget():ID32 { return undefined; } static function GetCharacter(i:ID32):Character { return undefined; }
  function GetStat(n:Number):Number { return 3; } }
