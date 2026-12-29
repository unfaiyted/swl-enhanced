// Hands in mission reports straight from the quest list: one press, one report, the way the quest window does it (SwlPadQuests.reportPress). See docs/world.md.
import com.GameInterface.QuestsBase;
class SwlPadTurnIn {
    static var WAIT:Number = 5000; static var REST:Number = 600; // how long an answer may take before a report is offered again; how long Cross rests after a report, so that a quick second press never reaches the quest below
    static var sent:Object = {}; static var busy:Boolean = false; static var last:Number = -9999; static var name:String = "";
    static function start(T:SwlPadTrack, v:Boolean):Void { var Q:Object = QuestsBase; if (v) { sent = {}; busy = false; last = -9999; Q.SignalQuestRewardInventorySpace.Connect(T.noRoom, T); Q.SignalQuestRewardAcceptAcknowledged.Connect(T.handed, T); } else { Q.SignalQuestRewardInventorySpace.Disconnect(T.noRoom, T); Q.SignalQuestRewardAcceptAcknowledged.Disconnect(T.handed, T); } } // through the list: a signal cannot hold a class
    static function open_():Array { var a:Array = QuestsBase.GetAllRewards(); var o:Array = []; for (var i:Number = 0; i < a.length; i++) { var t:Number = sent["r" + a[i].m_QuestTaskID]; if (t == undefined || getTimer() - t > WAIT) o.push(a[i]); } return o; } // those not on their way already
    static function row():Object { // for the quest list; undefined: nothing to hand in
        if (SwlPadCfg.num("Quests.HandIn") == 0) return undefined; var a:Array = open_(); if (!a.length) return undefined; var r:Object = a[0]; var f:Object = SwlPadQuestData.finished(QuestsBase.GetMainQuestIDByQuestID(r.m_QuestTaskID));
        var p:Array = []; if (r.m_Xp > 0) p.push(SwlPadQuestData.number(r.m_Xp) + " XP"); if (r.m_Cash > 0) p.push(SwlPadQuestData.number(r.m_Cash) + " Pax"); var n:Number = SwlPadQuestData.items(r.m_Rewards).concat(SwlPadQuestData.items(r.m_OptionalRewards)).length; if (n > 0) p.push(n == 1 ? "1 item" : n + " items"); if (a.length > 1) p.push("+ " + (a.length - 1) + " more");
        return {id:-1, turn:r.m_QuestTaskID, count:a.length, name:f.name == "Mission report" ? "Mission report ready" : "Hand in: " + f.name, of:f.name == "Mission report" ? "" : f.name, pay:p.join("   "), colour:SwlPadArt.GOLD};
    }
    static function resting():Boolean { return getTimer() - last < REST; }
    static function give(q:Object):Void {
        if (resting()) return; last = getTimer(); sent["r" + q.turn] = last; busy = true; name = q.of; SwlPadQuestData.counted = undefined; SwlPadSound.play("done");
        QuestsBase.MissionReportWindowOpened(); QuestsBase.AcceptQuestReward(q.turn, undefined); // the game's own window tells the server the same before it accepts. No choice: there is none
    }
    static function done():Void { SwlPadQuestData.counted = undefined; if (!busy) return; var T:SwlPadTrack = SwlPadBar.inst.tracker; if (name != "") T.tell("Handed in: " + name, SwlPadArt.GOOD, ""); name = ""; if (!open_().length) { busy = false; _global.GUI.Mission.MissionSignals.SignalMissionReportWindowClosed.Emit(); } T.wake(); } // the last one: the game's tracker drops its own "send report" button
    static function full():Void { if (!busy) return; sent = {}; busy = false; name = ""; var T:SwlPadTrack = SwlPadBar.inst.tracker; T.note("No room for the reward. Make space in your bags.", SwlPadArt.BAD, ""); SwlPadSound.play("refuse"); }
}
