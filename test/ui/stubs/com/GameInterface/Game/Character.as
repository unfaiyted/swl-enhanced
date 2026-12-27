import com.Utils.*;
class com.GameInterface.Game.Character { var m_InvisibleBuffList:Object = {}; var SignalPotionCooldown:Signal; var SignalEndPotionCooldown:Signal; function Character() { SignalPotionCooldown = new Signal(); SignalEndPotionCooldown = new Signal(); }
  static function GetClientCharacter():Character { return new Character(); } static function GetClientCharID():ID32 { return new ID32(5, 77); } function GetTokens(t:Number):Number { return t == 10 ? 123456 : 30; } function GetStat(n:Number):Number { return 3; } }
