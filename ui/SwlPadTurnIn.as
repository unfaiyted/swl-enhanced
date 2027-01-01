// Hands in mission reports without the quest window: by itself as soon as a quest is finished (Quests.HandIn=2), or with Cross in the quest list, one press, one report (1). Says what you got. The way the quest window does it (SwlPadQuests.reportPress). See docs/world.md.
import com.GameInterface.QuestsBase;
class SwlPadTurnIn {
    static var WAIT:Number = 5000; static var REST:Number = 600; // how long an answer may take before a report is offered again; how long Cross rests after a report, so that a quick second press never reaches the quest below
    static var sent:Object = {}; static var busy:Boolean = false; static var last:Number = -9999; static var now:Object; static var started:Number = 0; static var tries:Object = {}; static var room:Number = -1; // now: the report under way; room: things in the bags when they were too full, -1: they were not
    static function start(T:SwlPadTrack, v:Boolean):Void { var Q:Object = QuestsBase; if (v) { sent = {}; tries = {}; busy = false; now = undefined; last = -9999; room = -1; started = getTimer(); Q.SignalQuestRewardInventorySpace.Connect(T.noRoom, T); Q.SignalQuestRewardAcceptAcknowledged.Connect(T.handed, T); } else { Q.SignalQuestRewardInventorySpace.Disconnect(T.noRoom, T); Q.SignalQuestRewardAcceptAcknowledged.Disconnect(T.handed, T); } } // through the list: a signal cannot hold a class
    static function open_():Array { var a:Array = QuestsBase.GetAllRewards(); var o:Array = []; for (var i:Number = 0; i < a.length; i++) { var t:Number = sent["r" + a[i].m_QuestTaskID]; if (t == undefined || getTimer() - t > WAIT) o.push(a[i]); } return o; } // those not on their way already
    static function filled():Number { var b:Object = SwlPadBar.inst.bag; var c:Number = 0; for (var i:Number = 0; i < b.GetMaxItems(); i++) if (b.GetItemAt(i) != undefined) c++; return c; }
    static function itself():Boolean { return SwlPadCfg.num("Quests.HandIn") == 2; }
    static function pays(r:Object):String { var p:Array = []; if (r.m_Xp > 0) p.push(SwlPadQuestData.number(r.m_Xp) + " XP"); if (r.m_Cash > 0) p.push(SwlPadQuestData.number(r.m_Cash) + " Pax"); return p.join("   "); }
    static function things(r:Object):Array { return SwlPadQuestData.items(r.m_Rewards).concat(SwlPadQuestData.items(r.m_OptionalRewards)); }
    static function row():Object { // for the quest list; undefined: nothing to hand in, or it goes by itself in a moment
        if (SwlPadCfg.num("Quests.HandIn") == 0) return undefined; var a:Array = open_(); if (!a.length) return undefined; var r:Object = a[0]; if (itself() && room < 0 && !(tries["r" + r.m_QuestTaskID] > 2)) return undefined;
        var f:String = title(r); var p:Array = []; var s:String = pays(r); if (s != "") p.push(s); var n:Number = things(r).length; if (n > 0) p.push(n == 1 ? "1 item" : n + " items"); if (a.length > 1) p.push("+ " + (a.length - 1) + " more");
        return {id:-1, turn:r.m_QuestTaskID, r:r, name:f == "" ? "Mission report ready" : "Hand in: " + f, pay:p.join("   "), colour:SwlPadArt.GOLD};
    }
    static function title(r:Object):String { var f:Object = SwlPadQuestData.finished(QuestsBase.GetMainQuestIDByQuestID(r.m_QuestTaskID)); return f.name == "Mission report" ? "" : f.name; }
    static function resting():Boolean { return getTimer() - last < REST; }
    static function give(q:Object):Void { if (resting()) return; last = getTimer(); room = -1; send(q.r); }
    static function send(r:Object):Void {
        sent["r" + r.m_QuestTaskID] = getTimer(); busy = true; now = {name:title(r), pay:pays(r), items:things(r)}; SwlPadQuestData.counted = undefined;
        QuestsBase.AcceptQuestReward(r.m_QuestTaskID, undefined); // no choice: there is none. Never MissionReportWindowOpened() here: all it does is end aiming
    }
    static function tick():Void { // a few times a second. One after the other, and not in the first seconds, when the client is still being told what you have
        if (!itself() || getTimer() - started < 8000 || !(SwlPadQuestData.waiting() > 0)) return; var B:SwlPadBar = SwlPadBar.inst; if (B.shown == 4) return; /* there you are reading them */ if (B.character.IsInCombat()) return; /* nothing by itself in a fight */ if (room >= 0) { if (filled() == room) return; room = -1; tries = {}; }
        for (var k:String in sent) if (getTimer() - sent[k] < WAIT && now != undefined) return; var a:Array = open_();
        for (var i:Number = 0; i < a.length; i++) { var id:String = "r" + a[i].m_QuestTaskID; if (tries[id] > 2) continue; tries[id] = tries[id] == undefined ? 1 : tries[id] + 1; SwlPadBar.say("quests: a report is handed in by itself" + (tries[id] > 1 ? ", try " + tries[id] : "")); send(a[i]); return; } // what the server does not answer three times stays in the list, for you
    }
    static function done():Void {
        SwlPadQuestData.counted = undefined; SwlPadStagePlay.handed++; if (!busy) return; var T:SwlPadTrack = SwlPadBar.inst.tracker;
        if (now != undefined) {
            var m:Array = []; if (now.pay != "") m.push({text:now.pay, colour:SwlPadArt.COIN}); for (var i:Number = 0; i < now.items.length; i++) { var it:Object = now.items[i]; if (i == 5 && now.items.length > 6) { m.push({text:"and " + (now.items.length - 5) + " more items", colour:SwlPadArt.SOFT}); break; } m.push({text:(it.m_StackSize > 1 ? it.m_StackSize + " x " : "") + SwlPadQuestData.plain(it.m_Name), colour:SwlPadQuests.colour(it)}); }
            var s:String = now.name == "" ? "Quest handed in" : "Handed in: " + now.name; SwlPadSound.play("done"); T.note(s, SwlPadArt.GOOD, "", m); if (SwlPadCfg.num("Quests.Show") == 0) { for (var j:Number = 0; j < m.length; j++) s += (j ? ", " : ": ") + m[j].text; SwlPadPopup.message(s); }
        }
        now = undefined; if (!open_().length) { busy = false; _global.GUI.Mission.MissionSignals.SignalMissionReportWindowClosed.Emit(); } T.wake(); // the last one: the game's tracker drops its own "send report" button
    }
    static function full():Void { if (!busy) return; sent = {}; busy = false; now = undefined; if (itself()) room = filled(); var T:SwlPadTrack = SwlPadBar.inst.tracker; T.note(itself() ? "Your bags are too full for the reward. It is handed in as soon as there is room." : "No room for the reward. Make space in your bags.", SwlPadArt.BAD, ""); SwlPadSound.play("refuse"); }
}
