// Messages from the faction handler: hidden effects with a number, the notice GetEffectsController shows, and the envelope (AnimaWheelLink) with parts that are there but hidden.
import com.GameInterface.*;
class PostStub {
  static function log(s:String):Void { flash.external.ExternalInterface.call("swllog", s); }
  static function start(a:Array):Void { var k:String = a[0]; var hidden:Object = SwlPadBar.inst.character.m_InvisibleBuffList; var id:Number = Number(a[1]);
    if (k == "come") { _global.Enums.Stat.e_NotificationBuff = 2222; SpellBase.letters["b" + id] = id + 5; hidden[id] = {m_BuffId:id}; var T:Object = _global.com.GameInterface.Tooltip; if (T == undefined) T = _global.com.GameInterface.Tooltip = {}; if (T.TooltipDataProvider == undefined) T.TooltipDataProvider = {}; T.TooltipDataProvider.GetBuffTooltip = function(n) { return {m_Title:n == 8001 ? "The Handler" : "Somebody Else", m_Descriptions:["Report to me."]}; }; hidden[7999] = {m_BuffId:7999}; }
    else if (k == "gone") delete hidden[id];
    else if (k == "notice") { var g:MovieClip = PromptStub.module("geteffectscontroller"); g.found.removeMovieClip(); var m:MovieClip = g.createEmptyMovieClip("found", 7); m.m_Id = id; m._x = 420; m._y = 120; SwlPadArt.box(m, 0, 0, 380, 110, 4, 0x101010, 85); var t:MovieClip = m.createEmptyMovieClip("m_LoreText", 1); SwlPadArt.text(t, "m_TagName", 20, 8, 340, 16, "center", true, 0xFFFFFF).text = "The Handler"; var f:TextField = SwlPadArt.text(t, "m_TagText", 20, 40, 340, 13, "center", false, 0xFFFFFF); f.multiline = f.wordWrap = true; f._height = 60; f.text = "Report to me.";
      m.onRelease = function() { PostStub.log("NOTICE clicked"); com.GameInterface.SpellBase.ActivateNotification(id + 5); this.removeMovieClip(); }; }
    else if (k == "envelope") { var c:MovieClip = _root.createEmptyMovieClip("wheel", _root.getNextHighestDepth()); c._x = 1000; c._y = 500; SwlPadArt.box(c.createEmptyMovieClip("m_SMSIcon", 1), 0, 0, 40, 36, 3, 0x4090A0, 100); var l:MovieClip = c.createEmptyMovieClip("m_SMSList", 2); SwlPadArt.box(l, -300, -200, 300, 200, 0, 0, 100); l._visible = false; var e:MovieClip = c.createEmptyMovieClip("m_EditModeMask", 3); SwlPadArt.box(e, -10, -10, 60, 56, 0, 0xFFFFFF, 30);
      var C:Object = _global.com.Utils.HUDController; var was:Function = C.GetModule; C.GetModule = function(n) { return n == "AnimaWheelLink" ? c : was(n); }; }
    else if (k == "where") log("ENVELOPE " + Math.round(_root["wheel"]._x) + "," + Math.round(_root["wheel"]._y)); }
}
