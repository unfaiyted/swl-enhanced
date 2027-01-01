// Windows of the game that something in the world has opened, while the mouse is as in The Secret World ([Style1] ClassicMouse, docs/classic.md): loot, keypads, computers, looking at somebody, and the small menus. Walking away closes them, as SwlPadDeskTalk does it for a talk.
// In the game each of them closes itself when the next step aims again. Here nothing aims, so the same function of the same window is called, and nothing else. What the player opened with a key, such as the bags, is not in this list.
// The museum is left out on purpose: its function also begins to aim, which would take the pointer away.
// Costs: a look at a few known places six times a second, and where you are only while one of them is open. Nothing at all with ClassicMouse off.
import com.GameInterface.Game.Character;
class SwlPadDeskAway {
    static var BEAT:Number = 10; static var STILL:Number = .05; // frames between two looks; metres you may move between two looks and still count as standing
    var host:SwlPadDesk; var on_:Boolean; var list:Array; var turn:Number;
    function SwlPadDeskAway(h:SwlPadDesk) { host = h; on_ = false; list = []; turn = 0; }
    function config():Void { on_ = host.num("ClassicMouse") != 0; if (!on_) list = []; }
    function there(w:Object, name:String, f:String):Void { // f: what the window itself does when you aim
        for (var i:Number = 0; i < list.length; i++) if (list[i].w == w) { list[i].turn = turn; return; } if (typeof(w[f]) == "function") list.push({w:w, name:name, f:f, turn:turn, stood:false});
    }
    static function up(m:Object):Boolean { return m != undefined && m._parent != undefined && m._visible != false; }
    function find():Void {
        var a:Array = _root["lootcontroller"]["m_LootBags"]; for (var i:Number = 0; i < a.length; i++) if (a[i].m_LootBag != undefined) there(a[i].m_LootBag, "loot", "CloseLootbag");
        var o:Object = _root["inspectioncontroller"]["m_InspectionWindows"]; for (var k:String in o) if (up(o[k])) there(o[k].GetContent(), "inspect", "Close");
        var c:Object = SwlPadDeskGame.world; if (c != undefined) { if (!up(c)) SwlPadDeskGame.world = undefined; else if (c.m_ComputerInterfaceWindow != undefined) there(c.m_ComputerInterfaceWindow, "computer", "SlotCharacterEnteredReticuleMode"); else there(c, "keypad", "CloseButtonHandler"); }
        var m:Object = _root["friendlymenu"]["m_RightClickMenu"]; if (up(m)) there(m, "menu", "CloseSelf"); var g:Object = _root["teamgui"]; if (g == undefined) return;
        m = g["m_CurrentTeam"]["m_GroupMenu"]; if (up(m)) there(m, "menu", "RemoveMenu"); m = g["m_CurrentRaid"]["m_TeamMenu"]; if (up(m)) there(m, "menu", "RemoveMenu"); m = g["m_DefensiveTargetClip"]["m_DefensiveMenu"]; if (up(m)) there(m, "menu", "RemoveMenu");
    }
    function frame(tick:Number):Void {
        if (tick % BEAT != 7) return; turn++; find(); if (!list.length) return; var i:Number; for (i = list.length - 1; i >= 0; i--) if (list[i].turn != turn) list.splice(i, 1); if (!list.length) return;
        var p:Object = Character.GetClientCharacter().GetPosition(_global.Enums.AttractorPlace.e_Ground); if (p == undefined || isNaN(p.x)) return;
        for (i = list.length - 1; i >= 0; i--) {
            var e:Object = list[i]; if (e.from == undefined) { e.from = e.last = p; continue; } if (!e.stood && SwlPadDeskTalk.apart(e.last, p) < STILL) { e.stood = true; e.from = p; } e.last = p; var d:Number = SwlPadDeskTalk.apart(e.from, p); if (d < (e.stood ? SwlPadDeskTalk.STEP : SwlPadDeskTalk.RUN)) continue; // still running when it opened: a little longer
            list.splice(i, 1); e.w[e.f](); SwlPadDesk.say("away: you walked away (" + Math.round(d * 10) / 10 + "m), so the game's window for " + e.name + " was told to close");
        }
    }
}
