// Challenges and login rewards as our window needs them, read fresh from the game. The game never asks for money for any of this, and neither does this file.
import com.GameInterface.Claim;
import com.GameInterface.QuestsBase;
import com.GameInterface.DistributedValue;
class SwlPadDailyData {
    static var DAILY:Array = ["Mission", "Dungeon", "RandomDungeon", "PvP", "MassivePvP", "Scenario"]; static var WEEKLY:Array = ["Mission", "Dungeon", "Raid", "PvP", "Scenario"];
    static var READY:Number = 0; static var GOING:Number = 1; static var LATER:Number = 2; static var DONE:Number = 3; static var WAIT:Number = 4000; // ms the game gets to hand a reward over
    static var RESET:Number = 7; // the hour (UTC) at which challenges and login rewards start over, as in the game's own windows
    static var MEMBERS:Number = 9310069; // what members get on top of every challenge; the game's journal has the same fixed number
    static var made:Object = {}; static var counted:Number; static var some:Object;

    static function period(type:Number):Number { // 1 daily, 2 weekly, 0 something else
        var t:Object = _global.Enums.MainQuestType; if (type == undefined) return 0; var i:Number; for (i = 0; i < DAILY.length; i++) if (t["e_Daily" + DAILY[i]] == type) return 1; for (i = 0; i < WEEKLY.length; i++) if (t["e_Weekly" + WEEKLY[i]] == type) return 2; return 0;
    }
    static function pic(p:MovieClip, n:String, type:Number, x:Number, y:Number, h:Number):Void { // the game's mission picture; a letter where there is none. The only place that needs SwlPadIcon
        var I:Object = _global["SwlPadIcon"]; if (I != undefined && I.put(p, n, I.mission(type), x, y, h) > 0) return;
        if (p[n] != undefined) p[n].removeMovieClip(); var k:Number = period(type); var c:MovieClip = SwlPadArt.clip(p, n); c._x = x; c._y = y; SwlPadArt.box(c, 0, 0, h, h, 6, k == 2 ? 0x7A4FB0 : k ? 0x2F6FC4 : 0x8A6A2A, 100); SwlPadArt.text(c, "t", -4, (h - 21) / 2, h + 8, 14, "center", true, 0xFFFFFF).text = k == 2 ? "W" : k ? "D" : "!";
    }

    // ---- challenges ----
    static function challenges():Object { // {list, done, all (of the daily ones), locked}; ready to claim first, then in progress, then done
        var wait:Object = {}; var r:Array = QuestsBase.GetAllChallengeRewards(); var i:Number; for (i = 0; i < r.length; i++) wait["t" + r[i].m_QuestTaskID] = r[i];
        var o:Array = []; var seen:Object = {}; var c:Object = {list:o, done:0, all:0, locked:false}; var src:Array = [QuestsBase.GetAllActiveChallenges(), QuestsBase.GetAllCompletedChallenges()];
        for (var s:Number = 0; s < 2; s++) for (i = 0; i < src[s].length; i++) {
            var q:Object = src[s][i]; var p:Number = period(q.m_MissionType); var t:Object = q.m_CurrentTask; var w:Object = wait["t" + t.m_ID]; if ((!p && w == undefined) || seen["q" + q.m_ID]) continue; seen["q" + q.m_ID] = true; delete wait["t" + t.m_ID];
            var over:Boolean = s == 1 || q.m_CooldownExpireTime != undefined || w != undefined; if (p == 1) { c.all++; if (over) c.done++; }
            var g:Object = t.m_Goals[0]; var need:Number = g.m_RepeatCount > 0 ? g.m_RepeatCount : 1; o.push(entry(q, w, t.m_ID, p, over ? need : g.m_SolvedTimes > 0 ? g.m_SolvedTimes : 0, need, w != undefined ? READY : over ? DONE : GOING, q.m_SortOrder > 0 ? q.m_SortOrder : i));
        }
        for (var k:String in wait) { var id:Number = wait[k].m_QuestTaskID; var m:Object = QuestsBase.GetQuest(QuestsBase.GetMainQuestIDByQuestID(id), false, false); o.push(entry(m == undefined ? {} : m, wait[k], id, period(m.m_MissionType), 1, 1, READY, 999)); } // a reward for something the lists no longer have
        if (c.done < c.all) { // the game shows the weekly ones only after the daily ones
            for (i = o.length - 1; i >= 0; i--) if (o[i].period == 2 && o[i].state == GOING) { o.splice(i, 1); c.locked = true; }
            if (c.locked) o.push({id:"weekly", period:2, type:_global.Enums.MainQuestType.e_WeeklyMission, name:"Weekly challenges", text:SwlPadQuestData.plain(word("GenericGUI", "BonusBlockerText")), state:LATER, items:[], order:LATER * 1e6});
        }
        o.sortOn("order", Array.NUMERIC); return c;
    }
    static function entry(q:Object, w:Object, task:Number, p:Number, have:Number, need:Number, state:Number, i:Number):Object {
        var it:Array = SwlPadQuestData.items(w.m_Rewards); if (!it.length) it = SwlPadQuestData.items(q.m_Rewards); if (SwlPadQuestData.member() && q.m_ID != undefined) { var more:Object = make(MEMBERS); if (more != undefined) it.push(more); }
        var name:String = SwlPadQuestData.plain(q.m_MissionName); return {id:"t" + task, task:task, period:p, type:q.m_MissionType, name:name == "" ? "Challenge reward" : name, text:SwlPadQuestData.plain(q.m_MissionDesc), have:have, need:need, state:state, xp:w.m_Xp > 0 ? w.m_Xp : q.m_Xp, cash:w.m_Cash > 0 ? w.m_Cash : q.m_Cash, items:it, end:q.m_CooldownExpireTime, order:state * 1e6 + (p == 2 ? 1e5 : 0) + i};
    }
    static function claim(e:Object):Void { QuestsBase.AcceptQuestReward(e.task, undefined); counted = undefined; } // undefined: there is nothing to choose, as in the game's journal

    // ---- login rewards. The game calls a calendar a track, and shows the last one first ----
    static function allowed():Boolean { return SwlPadBar.inst.character["CanReceiveItems"]() != false; }
    static function tracks():Array { var o:Array = []; for (var i:Number = Claim.GetNumRewardTracks() - 1; i > -1; i--) { var n:Number = Claim.GetRewardTrackLength(i); if (n > 0) o.push({no:i, length:n, at:Claim.GetRewardTrackPos(i), ready:Claim.RewardAvailable(i) == true}); } return o; }
    static function reward(track:Number, day:Number):Array { // [item, what members get on top]; making them is slow, so once
        var k:String = track + ":" + day; if (made[k] != undefined) return made[k]; var a:Array = Claim.GetReward(track, day); return made[k] = [make(a[0]), make(a[1])];
    }
    static function make(id:Number):Object { if (!(id > 0)) return undefined; var k:String = "i" + id; if (made[k] == undefined) { var I:Object = _global.com.GameInterface.Inventory; if (I.CreateACGItemFromTemplate == undefined) I = _global.com.GameInterface.InventoryBase; made[k] = I.CreateACGItemFromTemplate(id, 0, 0, 1); } return made[k]; }

    // ---- both ----
    static function ready():Object { // {challenges, login}: how many rewards wait; the main menu asks often, so remembered for a moment
        if (counted != undefined && getTimer() - counted < 1500) return some; counted = getTimer(); var t:Array = allowed() ? tracks() : []; var n:Number = 0; for (var i:Number = 0; i < t.length; i++) if (t[i].ready) n++;
        var c:Number = QuestsBase.GetAllChallengeRewards().length; return some = {challenges:c > 0 ? c : 0, login:n};
    }
    static function waiting():Number { var r:Object = ready(); return r.challenges + r.login; }
    static function left():Number { var d:Date = new Date(); return (RESET * 3600 - d.getUTCHours() * 3600 - d.getUTCMinutes() * 60 - d.getUTCSeconds() + 86399) % 86400 + 1; } // seconds until everything starts over
    static function word(c:String, k:String):String { return _global.com.Utils.LDBFormat.LDBGetText(c, k); }
    static function label(it:Object):String { return it == undefined ? "" : it.m_Name + (it.m_StackSize > 1 ? "  x" + it.m_StackSize : ""); }
    static function open():Boolean { return DistributedValue.GetDValue("ChallengeJournal_Allowed") != false; } // new characters do not have challenges yet
}
