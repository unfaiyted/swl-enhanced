// The game's subtitles and other messages as far as SwlPadMoved touches them. moved:say:<size>:<text>, moved:start, moved:hint, moved:tell
class MovedStub {
  static var n:Number = 0;
  static function log(s:String):Void { flash.external.ExternalInterface.call("swllog", s); }
  static function fire(a:Array):Void {
    var v:Object = Stage["visibleRect"]; var k:String = a[0]; if (k == "say") say(Number(a[1]), a.slice(2).join(":"));
    if (k == "start") { var f:MovieClip = _root.createEmptyMovieClip("fifoclip", _root.getNextHighestDepth()); f._x = v.width / 2; f._y = 50; SwlPadArt.text(f, "t", -200, 60, 400, 20, "center", false, 0xFFFFFF).text = "Inventory is full"; var was:Function = _global.com.Utils.HUDController.GetModule; if (_global.com.Utils.HUDController == undefined) _global.com.Utils.HUDController = {}; _global.com.Utils.HUDController.GetModule = function(m) { return m == "FIFO" ? _root.fifoclip : was(m); };
      var m:MovieClip = _root.createEmptyMovieClip("missiontiertexteffect", _root.getNextHighestDepth()); var g:MovieClip = PromptStub.module("geteffectscontroller"); g.m_TutorialStartPos = {x:100, y:400}; g.m_GetEffectStartPos = {x:600, y:200}; g.m_LoreStartPos = {x:600, y:580}; }
    if (k == "layout") { _root.fifoclip._x = v.width / 2; _root.fifoclip._y = 50; _root.geteffectscontroller.m_TutorialStartPos = {x:110, y:410}; }
    if (k == "tell") { var g2:MovieClip = _root.geteffectscontroller; var c:MovieClip = _root["Layer2DText_" + n]; var b:Object = c.getBounds(_root); log("MOVED " + "{\"fifo\":[" + Math.round(_root.fifoclip._x) + "," + Math.round(_root.fifoclip._y) + "," + Math.round(_root.fifoclip._xscale) + "],\"hint\":[" + g2.m_TutorialStartPos.x + "," + g2.m_TutorialStartPos.y + "],\"reward\":[" + g2.m_GetEffectStartPos.x + "," + g2.m_GetEffectStartPos.y + "]" + (c == undefined ? "" : ",\"sub\":[" + Math.round(b.xMin) + "," + Math.round(b.yMin) + "," + Math.round(b.xMax) + "," + Math.round(b.yMax) + "," + Math.round(c._xscale) + "]") + "}"); }
  }
  static function say(size:Number, s:String):Void { // as ProjectUtils.Show2DText does it
    var v:Object = Stage["visibleRect"]; _root["Layer2DText_" + n].removeMovieClip(); n++; var c:MovieClip = _root.createEmptyMovieClip("Layer2DText_" + n, _root.getNextHighestDepth()); c.createTextField("label", 1, 0, 0, 0, 0); var l:TextField = c.label; l.multiline = l.wordWrap = true; l.autoSize = "center"; l._width = v.width - 120; l.html = true; l.selectable = false;
    l.htmlText = "<p align='center'><font face='_StandardFont' size='" + size + "' color='#DDDDDD'>" + s + "</font></p>"; c._x = v.x + 60; c._y = Math.min(v.height - 125, .95 * v.height - 70) + v.y; l._y = -l._height;
  }
}
