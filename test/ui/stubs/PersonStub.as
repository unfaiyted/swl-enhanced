// The game's menu for a player: rows with their own highlight, a signal per entry, gone after a choice.
import com.GameInterface.Game.*; import com.Utils.*;
class PersonStub {
  static function log(s:String):Void { flash.external.ExternalInterface.call("swllog", s); }
  static function start(how:String):Void {
    var f:MovieClip = _root.friendlymenu; if (f == undefined) f = _root.createEmptyMovieClip("friendlymenu", 5004); f.m_Name = "Ann"; f.m_ReticuleMode = true; _global.com.Utils.GlobalSignal.SignalShowFriendlyMenu = {Emit:function(id, name, mouse) { PersonStub.open(f, name); }}; if (how != "wait") open(f, "Ann"); }
  static function open(f:MovieClip, who:String):Void {
    f.m_Name = who; f.m_CharID = new ID32(50000, 21); log("PERSON for " + who); f.m_RightClickMenu.removeMovieClip(); var m:MovieClip = f.createEmptyMovieClip("m_RightClickMenu", f.getNextHighestDepth()); m._x = 700; m._y = 200; SwlPadArt.box(m, 0, 0, 200, 170, 0, 0x101010, 95); m.CloseSelf = function() { PersonStub.log("PERSON closed"); m.removeMovieClip(); };
    var n:Array = ["sendAMessageMenuItem", "Trade", "Inspect", "", "InviteToGroup", "RemoveFromGroup"]; m.m_DataProvider = []; var c:MovieClip = m.createEmptyMovieClip("m_ItemsContainer", 1); c._x = c._y = 8; var y:Number = 0;
    for (var i:Number = 0; i < n.length; i++) { var r:MovieClip = c.createEmptyMovieClip("m_RightClickItemRenderer_" + i, i); r._y = y; y += n[i] == "" ? 8 : 24; var b:MovieClip = r.createEmptyMovieClip("m_Background", 1); SwlPadArt.box(b, 0, 0, 184, 24, 0, 0x3A5A7A, 100); b._visible = false; r.m_Label = SwlPadArt.text(r, "m_Label", 6, 3, 170, 13, "left", false, 0xFFFFFF); r.m_Label.text = n[i]; m.m_DataProvider.push(entry(n[i], m)); } }
  static function entry(s:String, m:MovieClip):Object { return {m_Label:s, m_IsSeparator:s == "", m_IsHeadline:false, IsEnabled:function() { return true; }, SignalItemClicked:{Emit:function(l) { PersonStub.log("CHOSE " + l); if (l == "Inspect" && InspectStub.ready) InspectStub.start(["ask", "21"]); m.CloseSelf(); }}}; }
}
