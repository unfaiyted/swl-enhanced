import com.Utils.Signal;
class com.GameInterface.DistributedValue { static var v:Object = {}; static var all:Object = {}; static var declared:Boolean = false; // like the game, which forgets values of ours that CharPrefs.xml did not declare when it started
  static function lost(n:String):Boolean { return !declared && n.substr(0, 10) == "SwlPadChat"; } var name:String; var SignalChanged:Signal;
  function DistributedValue(n:String) { name = n; SignalChanged = new Signal(); }
  static function Create(n:String):DistributedValue { if (all[n] == undefined) all[n] = new DistributedValue(n); return all[n]; }
  function GetValue() { return GetDValue(name); } function SetValue(x):Void { SetDValue(name, x); }
  static function GetDValue(n:String, d) { return lost(n) || (n == "SwlPadSmall" && !Modules.known) || (n == "SwlPadDesk" && !Modules.knowsDesk) || (n == "SwlPadMove" && !Modules.knowsMove) ? d : n == "SwlPadSmall" || n == "SwlPadDesk" || n == "SwlPadMove" ? v[n] === true : n == "CameraFollow" ? (v[n] == undefined ? 0 : v[n]) : n == "SwlPadKept" || n == "SwlPadDeskDo" ? (v[n] == undefined ? "none" : v[n]) : n == "challengeJournal_window" || n == "dailyLogin_window" || n == "ShowVicinityNPCNametags" || n == "ShowVicinityPlayerNametags" || n == "AutoLoot" ? v[n] === true : n == "ActiveQuestID" ? (v[n] == undefined ? 101 : v[n]) : v[n] == undefined ? true : v[n]; }
  static function SetDValue(n:String, x):Void { var was = v[n]; if (!lost(n)) v[n] = x; flash.external.ExternalInterface.call("swllog", "dv " + n + "=" + x); if (was !== x) all[n].SignalChanged.Emit(all[n]); } }
