// The game's menu for a player: rows with their own highlight, a signal per entry, gone after a choice.
import com.GameInterface.Game.*; import com.Utils.*;
class PersonStub {
  static function log(s:String):Void { flash.external.ExternalInterface.call("swllog", s); }
  static function start(how:String):Void { // nothing: the game opens it for the player 21; <id>: for that one; mouse: at the pointer; wait: only makes it possible
    var f:MovieClip = _root.friendlymenu; var U:Object = _global.com.Utils; if (U.GlobalSignal == undefined) U.GlobalSignal = {}; var G:Object = U.GlobalSignal; if (f == undefined) { f = _root.createEmptyMovieClip("friendlymenu", 5004); f.m_Name = "Ann"; G.SignalShowFriendlyMenu = new Signal(); G.SignalShowFriendlyMenu.Connect(slot, f); f.m_ReticuleMode = true; }
    if (how == "wait") return; var n:Number = Number(how) > 0 ? Number(how) : 21; G.SignalShowFriendlyMenu.Emit(new ID32(50000, n), n == 21 ? "Ann" : SwlPadTarget.named(new ID32(50000, n)), how == "mouse"); }
  static function slot(id:ID32, name:String, mouse:Boolean):Void { var f:MovieClip = _root.friendlymenu; f.m_CharID = id; f.m_ReticuleMode = true; PersonStub.open(f, name); }
  static function open(f:MovieClip, who:String):Void {
    f.m_Name = who; PersonStub.log("PERSON for " + who); f.m_RightClickMenu.removeMovieClip(); var m:MovieClip = f.createEmptyMovieClip("m_RightClickMenu", f.getNextHighestDepth()); m._x = 700; m._y = 200; SwlPadArt.box(m, 0, 0, 200, 170, 0, 0x101010, 95); m.CloseSelf = function() { PersonStub.log("PERSON closed"); m.removeMovieClip(); };
    var n:Array = f.m_CharID.b == 77 ? ["LeaveGroup"] : ["sendAMessageMenuItem", "Trade", "Inspect", "", "InviteToGroup", "RemoveFromGroup"]; var a:Array = []; for (var i:Number = 0; i < n.length; i++) a.push(entry(n[i], m));
    m.addProperty("dataProvider", function() { return this.m_DataProvider; }, function(v) { PersonStub.fill(this, v); }); m.dataProvider = a; }
  static function fill(m:MovieClip, a:Array):Void { // as the game's menu does when it is given its entries, also a second time
    m.m_ItemsContainer.removeMovieClip(); m.m_DataProvider = a; var c:MovieClip = m.createEmptyMovieClip("m_ItemsContainer", 1); c._x = c._y = 8; var y:Number = 0;
    for (var i:Number = 0; i < a.length; i++) { var s:String = a[i].m_Label; var r:MovieClip = c.createEmptyMovieClip("m_RightClickItemRenderer_" + i, i); r._y = y; y += s == "" ? 8 : 24; var b:MovieClip = r.createEmptyMovieClip("m_Background", 1); SwlPadArt.box(b, 0, 0, 184, 24, 0, 0x3A5A7A, 100); b._visible = false; r.m_Label = SwlPadArt.text(r, "m_Label", 6, 3, 170, 13, "left", false, 0xFFFFFF); r.m_Label.text = s; a[i].SignalItemClicked.Connect(m.CloseSelf, m); } }
  static function labels():String { var o:Array = []; var a:Array = _root.friendlymenu.m_RightClickMenu.m_DataProvider; for (var i:Number = 0; i < a.length; i++) o.push(a[i].m_Label == "" ? "-" : a[i].m_Label); return o.join(" "); }
  static function click(s:String):Void { var a:Array = _root.friendlymenu.m_RightClickMenu.m_DataProvider; for (var i:Number = 0; i < a.length; i++) if (a[i].m_Label == s) { a[i].SignalItemClicked.Emit(s); return; } PersonStub.log("PERSON has no " + s); }
  static function entry(s:String, m:MovieClip):Object { var e:PersonItem = new PersonItem(s, false, "left"); e.SignalItemClicked.Connect(function(l) { PersonStub.log("CHOSE " + l); PersonStub.log("FOR " + _root.friendlymenu.m_CharID.b); if (l == "Inspect" && InspectStub.ready) InspectStub.start(["ask", "21"]); }, m); return e; }
}
