import com.Utils.*; import com.GameInterface.Game.ShortcutData;
class com.GameInterface.Game.Shortcut { static var SignalCooldownTime:Signal = new Signal(); static var SignalShortcutEnabled:Signal = new Signal(); static var SignalShortcutRangeEnabled:Signal = new Signal(); static var SignalShortcutUsed:Signal = new Signal();
  static var m_ShortcutList:Object = make();
  static function make():Object { var o:Object = {}; var n:Array = ["Savage Sweep", "Ripper", "Wild Howl", "Eviscerate", "Invigorate", "Berserk"]; for (var i:Number = 0; i < 6; i++) { var s:ShortcutData = new ShortcutData(); s.m_Icon = new ID32(1, i); s.m_Name = n[i]; s.m_SpellId = 53000 + i; o[100 + i] = s; } var u = new ShortcutData(); u.m_Icon = new ID32(1, 6); u.m_Name = "Primal Wrath"; o[1000] = u; var p = new ShortcutData(); p.m_InventoryId = new ID32(2, 0); p.m_InventoryPos = 0; o[200] = p; return o; }
  // bar changes land late; the server silently refuses spell 53012
  static function log(s:String):Void { flash.external.ExternalInterface.call("swllog", s); }
  static function AddSpell(p:Number, id:Number):Void { log("ADD " + id + " at " + p); if (id == 53012) return; setTimeout(function() { var f = _global.com.GameInterface.FeatInterface.m_FeatList[id - 50000]; var s:ShortcutData = new ShortcutData(); s.m_SpellId = id; s.m_Name = f.m_Name; s.m_Icon = f.m_IconID; com.GameInterface.Game.Shortcut.m_ShortcutList[p] = s; }, 300); }
  static function MoveShortcut(a:Number, b:Number):Void { log("SWAP " + a + " and " + b); setTimeout(function() { var l:Object = com.GameInterface.Game.Shortcut.m_ShortcutList; var x = l[a]; l[a] = l[b]; l[b] = x; }, 300); }
  static function UseShortcut(p:Number):Void { log("USE " + p); }
  static function RemoveFromShortcutBar(p:Number):Boolean { log("REMOVE " + p); setTimeout(function() { delete com.GameInterface.Game.Shortcut.m_ShortcutList[p]; }, 300); return true; }
  static function RefreshShortcuts(p:Number, c:Number):Void { if (p == 105) { SignalCooldownTime.Emit(p, com.GameInterface.Utils.GetGameTime() - 8, com.GameInterface.Utils.GetGameTime() + 14, 1); } if (p == 100) SignalShortcutRangeEnabled.Emit(p, false); } }
