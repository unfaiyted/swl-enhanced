// A conversation while the mouse is as in The Secret World ([Style1] ClassicMouse, docs/classic.md): walking away ends it, as in the game.
// There the first step aims again, and with that signal the game's window closes itself (DialogueWindow.SlotEnteredReticuleMode). In this mode nothing ever aims, so the window stayed wherever you went. Here the same function of the same window is called, and nothing else: it only shuts, and sends nothing.
import com.GameInterface.QuestsBase; import com.GameInterface.Game.Character; import com.Utils.ID32;
class SwlPadDeskTalk {
    static var STEP:Number = .7; static var RUN:Number = 4; // metres: from where you stood, and if you were still running when it opened
    var host:SwlPadDesk; var who:ID32; var open:Boolean; var tries:Number; var from:Object; var last:Object; var stood:Boolean;
    function SwlPadDeskTalk(h:SwlPadDesk) { host = h; QuestsBase.SignalOpenMissionWindow.Connect(heard, this); }
    function stop():Void { QuestsBase.SignalOpenMissionWindow.Disconnect(heard, this); who = undefined; }
    function heard(id:ID32):Void { if (host.num("ClassicMouse") == 0) return; who = id; open = stood = false; tries = 0; from = last = undefined; } // the same signal opens and closes it, and the game may hear it after us
    static function apart(a:Object, b:Object):Number { var x:Number = a.x - b.x; var z:Number = a.z - b.z; return Math.sqrt(x * x + z * z); } // on the ground. Turning on the spot, or jumping, is not leaving
    function frame(tick:Number):Void {
        if (who == undefined || tick % 3 != 0) return; var w:Object = _root["dialoguecontroller"]["m_DialogueWindows"][String(who)]; // as in SwlPadTalk.gameWin
        if (w == undefined || !w["IsLocked"]()) { if (open || ++tries > 20) { if (!open && w == undefined) SwlPadDesk.say("talk: the game's window was not found, leaving it alone"); who = undefined; } return; }
        open = true; var p:Object = Character.GetClientCharacter().GetPosition(_global.Enums.AttractorPlace.e_Ground); if (p == undefined || isNaN(p.x)) return; if (from == undefined) { from = last = p; return; }
        if (!stood && apart(last, p) < .02) { stood = true; from = p; } last = p; var d:Number = apart(from, p); if (d < (stood ? STEP : RUN)) return;
        who = undefined; w["SlotEnteredReticuleMode"](); SwlPadDesk.say("talk: you walked away (" + Math.round(d * 10) / 10 + "m), so the game's window " + (w["IsLocked"]() ? "was told to close, but stays" : "is closed"));
    }
}
