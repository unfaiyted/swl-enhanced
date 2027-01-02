// For the scene "examples": no quests, or some; the game's list of quests with and without one; and which example stands where.
class ExStub {
  static var list:MovieClip;
  static function fire(a:Array):Void {
    var k:String = a[0]; var Q:Object = com.GameInterface.QuestsBase; if (k == "none") { Q.empty = a[1] == "1"; if (Q.empty) Q.rewards = []; SwlPadPlaces.askedAt = -9999; Q.SignalPlayerTiersChanged.Emit(); } // as the game says it when its list is another one
    else if (k == "list") { var H:Object = _global.com.Utils.HUDController; list = GameWindows.box(_root, "missiontracker", 5, 0x404040); list._x = 1140; list._y = 375; var was:Function = H.GetModule; H.GetModule = function(n) { return n == "MissionTracker" ? ExStub.list : was(n); }; }
    else if (k == "item") { var M:MovieClip = _global.com.Utils.HUDController.GetModule("MissionTracker"); if (a[1] == "1") M.m_MissionTrackerItem = {}; else delete M.m_MissionTrackerItem; }
    else if (k == "away") delete HudStub.clips[a[1]];
    else if (k == "track") { var B:SwlPadBar = SwlPadBar.inst; var n:Array = []; for (var i:Number = 0; i < B.tracker.rows.length; i++) n.push(B.tracker.rows[i].name + (B.tracker.rows[i].fake ? "*" : "")); var r:Object = B.tracker.area(); GameWindows.log("TRACK " + [n.join(";"), Math.round(r.xMin), Math.round(r.yMin), Math.round(r.xMax), Math.round(r.yMax), B.tracker.mc._visible ? 1 : 0].join("|")); }
    else if (k == "layout") { var L:SwlPadLayout = SwlPadLayout(SwlPadBar.inst.screens[13]); var e:Object = L.example.getBounds(_root); GameWindows.log("LAYOUTS " + [L.head.text.split("     ")[0], L.example._visible && L.mc._visible ? 1 : 0, Math.round(e.xMin), Math.round(e.yMin), Math.round(e.xMax), Math.round(e.yMax), L.parts.length].join("|")); }
    else if (k == "move") { var o:Array = []; var P:Array = SwlPadMove.inst.parts; for (var j:Number = 0; j < P.length; j++) if (P[j].seen && P[j].ex != "") o.push(P[j].name); GameWindows.log("EXAMPLES " + o.join("|")); }
  }
}
