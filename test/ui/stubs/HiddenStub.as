// The game's displays of your health and your target as far as their effects go: a list that hears its character's signals, a timer for each effect that ends, a new list when the setting for effects is switched. For "Let hidden displays rest" (HUD.RestHidden).
import com.GameInterface.Game.*; import com.Utils.*;
class HiddenStub extends MovieClip {
  static var beats:Number = 0; static var made:Number = 0; static var P:MovieClip; static var T:MovieClip; static var seen:Object;
  var held:Array; var of:Object; // the effects shown, and whose
  function SetCharacter(c:Object):Void { empty(); if (of != undefined) { of.SignalBuffAdded.Disconnect(put, this); of.SignalBuffUpdated.Disconnect(put, this); of.SignalBuffRemoved.Disconnect(take, this); } of = c; if (c == undefined) return; of.SignalBuffAdded.Connect(put, this); of.SignalBuffUpdated.Connect(put, this); of.SignalBuffRemoved.Connect(take, this); for (var k:String in c.m_BuffList) put(Number(k)); }
  function GetBuffCount():Number { return held.length; }
  function empty():Void { while (held.length > 0) take(held[0].id); if (held == undefined) held = []; }
  function take(id:Number):Void { for (var i:Number = 0; i < held.length; i++) if (held[i].id == id) { clearInterval(held[i].timer); held.splice(i, 1); return; } }
  function put(id:Number):Void { for (var i:Number = 0; i < held.length; i++) if (held[i].id == id) return; made++; held.push({id:id, timer:of.m_BuffList[id].m_TotalTime > 0 ? setInterval(function() { HiddenStub.beats++; }, 16) : undefined}); }
  static function list(c:MovieClip):Void { if (c["m_Buffs"] != undefined) c["m_Buffs"].removeMovieClip(); var m:MovieClip = c.createEmptyMovieClip("buffs", c.getNextHighestDepth()); m["__proto__"] = HiddenStub.prototype; m["held"] = []; c["m_Buffs"] = m; }
  static function show(c:MovieClip, id:ID32):Void { var o:Object = id == undefined ? undefined : Character.GetCharacter(id); c["m_Dynel"] = o == undefined ? undefined : {GetID:function() { return id; }}; c["m_Buffs"].SetCharacter(o); }
  static function aimed(id:ID32):Void { show(T, id); }
  static function begin(a:Array):Void {
    var k:String = a[0]; if (k == "start") { _global.Enums.TypeID.e_Type_GC_Character = 50000; P = _root.playerinfo; T = _root.targetinfo; var two:Array = [P, T]; for (var i:Number = 0; i < 2; i++) { list(two[i]); two[i].createEmptyMovieClip("m_EditModeMask", two[i].getNextHighestDepth())._visible = false; two[i].m_EditModeMask = two[i]["m_EditModeMask"]; } show(P, new ID32(50000, 77)); Character.GetCharacter(new ID32(50000, 77))["SignalOffensiveTargetChanged"].Connect(aimed, HiddenStub); aimed(TargetingInterface.foe); }
    else if (k == "anew") { list(T); show(T, TargetingInterface.foe); } // its setting for effects, off and on
    else if (k == "without") T["m_Buffs"].removeMovieClip();
    else if (k == "edit") P["m_EditModeMask"]._visible = T["m_EditModeMask"]._visible = a[1] == "1";
    else if (k == "gone") { FramesStub.begin(["reload"]); begin(["tell", a[1]]); } // our UI goes; looked at in the same step, before it is back
    else if (k == "tell") { var w:Array = []; var C:Array = [P, T]; for (var j:Number = 0; j < 2; j++) { var b:Object = C[j].m_Buffs; var e:Array = []; for (var n:Number = 0; n < b.held.length; n++) e.push(b.held[n].id); e.sort(); w.push((b.of == undefined ? "nobody" : b.of.no) + "=" + e.join(",") + (b.hasOwnProperty("SetCharacter") ? "!" : "")); } GameWindows.log("HIDDEN " + a[1] + " " + w.join(" ") + " beats=" + beats + " made=" + made); beats = made = 0; }
  }
}
