// Markers and a place to walk about in, for the map scene. Made-up markers in Kingsmouth's numbers.
import com.GameInterface.Game.Character; import com.Utils.ID32;
class MapStub {
  static var all:Object;
  static function start():Void {
    com.GameInterface.QuestsBase.setup(); var T:Object = _global.Enums.WaypointType; var N:Array = ["TeamMember", "MerchantNPC", "QuestGiverNPC", "ResurrectionPoint", "Destination", "TravelNPC", "BankerNPC", "Quest_Action", "Quest_Story", "Custom", "PlayfieldBoss"]; for (var i:Number = 0; i < N.length; i++) T["e_RMWP" + N[i]] = 20 + i; _global.Enums.AttractorPlace = {e_Ground:1};
    all = {}; add("a", "ResurrectionPoint", 300, 300, "", 0, 0); add("b", "MerchantNPC", 330, 420, "Flappy's Gas", 0, 0); add("c", "QuestGiverNPC", 262, 382, "Sheriff Bannerman", 0, 0); add("d", "Quest_Action", 400, 500, "Search the fishing boats", 1022, 40); add("e", "Quest_Story", 900, 800, "Somewhere far off", 555, 0); add("f", "TeamMember", 340, 350, "Mate21", 0, 0); add("g", "BankerNPC", 210, 330, "Bank", 0, 0); add("h", "Destination", 550, 240, "The harbour", 0, 0);
    _root.createEmptyMovieClip("waypoints", 5050); // the shop stand-in has taken the depth of the first one
    _root["waypoints"].m_CurrentPFInterface = {m_Waypoints:all}; _root["waypoints"].m_PlayfieldID = Character.pf; }
  static function add(id:String, kind:String, x:Number, z:Number, label:String, n:Number, r:Number):Void { all[id] = {m_WaypointType:_global.Enums.WaypointType["e_RMWP" + kind], m_Label:label, m_Id:new ID32(1, n), m_WorldPosition:{x:x, y:0, z:z}, m_WaypointState:id == "e" || id == "d" ? 1 : 2, m_IsScreenWaypoint:n > 0, m_Radius:r, m_Color:0xFFB347, m_DistanceToCam:50}; }
  static function tell(a:Array):Void {
    if (a[1] == "at") { Character.px = Number(a[2]); Character.pz = Number(a[3]); } else if (a[1] == "walk") { Character.vx = Number(a[2]); Character.vz = Number(a[3]); } else if (a[1] == "pointer") com.GameInterface.Game.CharacterBase.aiming = false; else if (a[1] == "turn") Character.rot = Number(a[2]); else if (a[1] == "place") { Character.pf = Number(a[2]); _root["waypoints"].m_PlayfieldID = Character.pf; }
    else if (a[1] == "gone") delete all[a[2]]; else if (a[1] == "quest") SwlPadMapWin.quest(Number(a[2]));
    else if (a[1] == "tell") { var m:Object = SwlPadBar.inst.map; var n:Number = 0; for (var b:String in m.blocks) n++; var ok:Number = 0; for (var c:String in m.blocks) if (m.blocks[c].p.c._width > 100) ok++; com.GameInterface.LogBase.Warning("MAPSTATE", "MAPSTATE " + [m.open, m.focused, Math.round(m.mc._alpha), Math.round(m.k * 100), Math.round(m.cx), Math.round(m.cz), m.sel.name, n, ok, m.base.p.c._width > 100, Math.round(m.W), Math.round(m.H), m.list.length, m.zone.text, Math.round(m.mc._x), Math.round(m.mc._y), Math.round(m.heading * 57.3), m.fit].join("|")); } }
}
