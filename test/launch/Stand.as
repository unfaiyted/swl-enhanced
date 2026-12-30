// Puts the launcher's own Patcher.swf (the installed one, never a copy in here) where the launcher has it, and answers what the program would. The page can read any value and send signals.
import flash.external.ExternalInterface;
class Stand {
  static function main(r) {
    var g = _global; g.Enums = {StandardButtonID: {e_ButtonIDYes: 1, e_ButtonIDNo: 2}, DisplayModes: {e_DisplayMode_Fullscreen: 0, e_DisplayMode_Windowed: 1, e_DisplayMode_WindowedBorderless: 2}};
    Stage["visibleRect"] = {x: 0, y: 0, width: 792, height: 692};
    r.createEmptyMovieClip("patcher", 1); r.patcher.loadMovie("Patcher.swf"); var n = 0;
    r.onEnterFrame = function() { if (++n == 20) { r.patcher.onLoad(); r.patcher.m_Options.onLoad(); Stand.texts(r.patcher); } };
    ExternalInterface.addCallback("look", null, function(all) { var a = all.split(","), o = []; for (var i = 0; i < a.length; i++) { var v = eval(a[i]); var t = (typeof(v)); if (t == "boolean") o.push(v ? "b1" : "b0"); else if (t == "number") o.push("n" + v); else o.push("u"); } return o.join(","); });
    ExternalInterface.addCallback("tell", null, function(what, x) { var p = r.patcher; if (what == "done") p.SlotPatcherDone(x == "1"); if (what == "again") p.SlotPatcherRestared(); if (what == "ask") p.QuitPatcherActivated(); if (what == "licence") p.SlotEULATextUpdated("text"); });
  }
  static function texts(p) { p.m_AccountButton.label = "ACCOUNT"; p.m_NotesButton.label = "PATCH NOTES"; p.m_OptionsButton.label = "OPTIONS"; p.m_StartButton.textField.text = "START GAME"; }
}
