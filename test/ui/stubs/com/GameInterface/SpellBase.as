class com.GameInterface.SpellBase { static function CastTeleportFromTag(id:Number):Void { flash.external.ExternalInterface.call("swllog", "TELEPORT " + id); }
  static var passives:Array = [53110, 0, 0, 0, 0, 0, 0, 0]; static var m_PassivesList:Object = {}; static function log(s:String):Void { flash.external.ExternalInterface.call("swllog", s); }
  static function GetPassiveAbility(i:Number):Number { return passives[i]; } static function late(a:Array):Void { setTimeout(function() { com.GameInterface.SpellBase.passives = a; }, 300); }
  static function EquipPassiveAbility(i:Number, id:Number):Void { log("PASSIVE " + id + " at " + i); var a:Array = passives.slice(); a[i] = id; late(a); }
  static function UnequipPassiveAbility(i:Number):Void { log("PASSIVE off " + i); var a:Array = passives.slice(); a[i] = 0; late(a); }
  static function MovePassiveAbility(f:Number, t:Number):Void { log("PASSIVE " + f + " to " + t); var a:Array = passives.slice(); a[f] = passives[t]; a[t] = passives[f]; late(a); }
  static function GetSpellData(id:Number):com.GameInterface.SpellData { var f = _global.com.GameInterface.FeatInterface.m_FeatList[id - 50000]; if (f == undefined) return undefined; var s:com.GameInterface.SpellData = new com.GameInterface.SpellData(); s.m_Icon = f.m_IconID; s.m_Name = f.m_Name; return s; }
  static function GetSpellDescription(id:Number):String { return "Deals <font color='#ff0000'>magical damage</font> to your target and up to four others near it.<br>Builds 1 resource. Lasts 8 seconds and cannot be cleansed, unless the caster dies or walks too far away."; } }
