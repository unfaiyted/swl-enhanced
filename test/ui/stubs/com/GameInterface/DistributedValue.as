import com.Utils.Signal;
class com.GameInterface.DistributedValue { static var v:Object = {}; static var all:Object = {}; var name:String; var SignalChanged:Signal;
  function DistributedValue(n:String) { name = n; SignalChanged = new Signal(); }
  static function Create(n:String):DistributedValue { if (all[n] == undefined) all[n] = new DistributedValue(n); return all[n]; }
  function GetValue() { return GetDValue(name); } function SetValue(x):Void { SetDValue(name, x); }
  static function GetDValue(n:String, d) { return n == "ShowVicinityNPCNametags" || n == "AutoLoot" ? v[n] === true : n == "ActiveQuestID" ? (v[n] == undefined ? 101 : v[n]) : v[n] == undefined ? true : v[n]; }
  static function SetDValue(n:String, x):Void { var was = v[n]; v[n] = x; flash.external.ExternalInterface.call("swllog", "dv " + n + "=" + x); if (was !== x) all[n].SignalChanged.Emit(all[n]); } }
