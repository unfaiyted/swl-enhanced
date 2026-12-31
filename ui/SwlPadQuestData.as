// Quest facts in the shape our screens need, read fresh from the game each time.
import com.GameInterface.QuestsBase;
import com.GameInterface.DistributedValue;
import com.GameInterface.Game.Character;
class SwlPadQuestData {
    static var SORTS:Array = ["Type", "On this map first", "Level", "Name"];
    static function tracked():Number { return Number(DistributedValue.GetDValue("ActiveQuestID", 0)); }
    static function track(id:Number):Void { DistributedValue.SetDValue("ActiveQuestID", id); } // the game's own tracker follows this and moves the waypoint
    static var rev:Number = 0; // goes up whenever the game says that something about quests has changed, see SwlPadTrack.onQuests
    static var raw:Array; // what list() was told last
    static function mark(a:Array):String { var s:String = ""; for (var i:Number = 0; i < a.length; i++) { var t:Object = a[i].m_CurrentTask; s += a[i].m_ID + "." + t.m_ID + "." + t.m_Tier + "." + t.m_Timeout + "." + a[i].m_MissionName + "|"; } return s; } // which quests there are and how far: much less work than list()
    static function kinds():Array { // [name, colour, quest types], in display order
        if (kinds_ != undefined) return kinds_; var t:Object = _global.Enums.MainQuestType;
        var a:Array = [["Story", 0x7CC4D6, [t.e_Story]], ["Main", 0xEA9C80, [t.e_Action, t.e_Sabotage, t.e_Challenge, t.e_StoryRepeat]], ["Investigation", 0xA9C268, [t.e_Investigation]],
            ["Dungeon", 0xB49BDD, [t.e_Lair, t.e_Group, t.e_Raid, t.e_Scenario]], ["Side", 0xB9C4C0, [t.e_Item, t.e_Massacre, t.e_InvestigationSide]], ["PvP", 0xE07C93, [t.e_PvP]], ["In this area", 0xE8C66A, [t.e_AreaMission]]]; if (t.e_Story != undefined) kinds_ = a; return a; // asked for each quest and each goal: nine lists each time, the most of all we made
    } static var kinds_:Array;
    static function kind(type:Number):Number { if (type == undefined) return -1; var k:Array = kinds(); for (var i:Number = 0; i < k.length; i++) for (var j:Number = 0; j < k[i][2].length; j++) if (k[i][2][j] == type) return i; return -1; }
    static function detail(type:Number):String { // what the broad kinds leave out
        var t:Object = _global.Enums.MainQuestType; var a:Array = [t.e_Action, "Action", t.e_Sabotage, "Sabotage", t.e_StoryRepeat, "Story, repeated", t.e_Group, "For a group", t.e_Raid, "Raid", t.e_Scenario, "Scenario", t.e_InvestigationSide, "Investigation"];
        if (type != undefined) for (var i:Number = 0; i < a.length; i += 2) if (a[i] == type) return a[i + 1]; return "";
    }
    static function entry(q:Object, i:Number, k:Array):Object { // k: kinds(), passed in because completed lists are long
        var n:Number = kind(q.m_MissionType); var task:Object = q.m_CurrentTask; var level:Number = Number(task.m_PlayerLevel);
        return {id:q.m_ID, pic:SwlPadIcon.mission(q.m_MissionType), name:plain(q.m_MissionName), kind:n < 0 ? "Mission" : k[n][0], detail:detail(q.m_MissionType), colour:n < 0 ? SwlPadArt.TEXT : k[n][1], order:(n < 0 ? 5.5 : n) * 1000 + i, area:n == k.length - 1, tier:task.m_Tier, tiers:q.m_TierMax, map:q.m_CanLocateOnMap == true, level:level > 0 ? level : 0, night:q.m_MissionIsNightmare == true, quest:q};
    }
    static function list(paused:Boolean, sort:Number):Array {
        var src:Array = paused ? QuestsBase.GetAllAbandonedQuests() : QuestsBase.GetAllActiveQuests(); if (!paused) raw = src; var out:Array = []; var k:Array = kinds();
        for (var i:Number = 0; i < src.length; i++) {
            var q:Object = src[i]; if (QuestsBase.IsChallengeMission(q.m_ID)) continue; var e:Object = entry(q, i, k);
            e.pause = !paused && !e.area && q.m_MissionType != _global.Enums.MainQuestType.e_Story && !q.m_NoPause;
            if (sort == 1) e.order += e.map ? 0 : 1e5; else if (sort == 2) e.order += (e.level ? e.level : 999) * 1e5; if (e.area) e.order += 1e9; out.push(e);
        }
        if (sort == 3) out.sortOn("name", Array.CASEINSENSITIVE); else out.sortOn("order", Array.NUMERIC); return out;
    }
    static function goals(id:Number):Array { // goals of the current phase, plus solved ones of earlier phases; later phases stay a surprise
        var t:Object = QuestsBase.GetQuest(id, true, false).m_CurrentTask; var g:Array = t.m_Goals; var out:Array = []; if (g == undefined) return out; g = g.slice(0); g.sortOn("m_SortOrder", Array.NUMERIC);
        for (var i:Number = 0; i < g.length; i++) {
            var done:Boolean = !(g[i].m_SolvedTimes < g[i].m_RepeatCount); if (g[i].m_Phase > t.m_CurrentPhase || (g[i].m_Phase != t.m_CurrentPhase && !done)) continue;
            out.push({id:g[i].m_ID, name:plain(g[i].m_Name), done:done, count:g[i].m_RepeatCount > 1 ? g[i].m_SolvedTimes + " / " + g[i].m_RepeatCount : "", end:g[i].m_ExpireTime});
        }
        return out;
    }
    static function open(id:Number):Array { var g:Array = goals(id); var out:Array = []; for (var i:Number = 0; i < g.length; i++) if (!g[i].done) out.push(g[i]); return out; }
    static function goalText(g:Object, pictures:Boolean):String { return SwlPadGuide.quest(g.name, pictures == true) + (g.count == "" ? "" : "  " + g.count); }

    // ---- time ----
    static function until(end:Number):Number { if (!(end > 0)) return 0; var s:Number = Math.round(end - com.GameInterface.Utils.GetServerSyncedTime()); return s > 0 ? s : 0; }
    static function pad(n:Number):String { return (n < 10 ? "0" : "") + n; }
    static function span(s:Number):String { // 4:07, 2h 05m, 1d 4h
        if (s < 3600) return Math.floor(s / 60) + ":" + pad(s % 60); var h:Number = Math.floor(s / 3600); return h < 24 ? h + "h " + pad(Math.floor(s % 3600 / 60)) + "m" : Math.floor(h / 24) + "d " + h % 24 + "h";
    }
    static function timeLeft(q:Object, g:Array):String { // the tier's timer, or the nearest one of its open goals
        var s:Number = until(q.m_CurrentTask.m_Timeout); for (var i:Number = 0; i < g.length; i++) { var e:Number = g[i].done ? 0 : until(g[i].end); if (e > 0 && (s == 0 || e < s)) s = e; } return s > 0 ? span(s) : "";
    }

    // ---- level, rewards, media ----
    static function level(n:Number):Object { // measured against yours, with the same steps as the game's journal
        var d:Number = n - Number(Character.GetClientCharacter()["GetStat"](_global.Enums.Stat.e_Level, 2)); if (!(n > 0)) return undefined; if (isNaN(d)) return {text:"Level " + n, colour:SwlPadArt.SOFT};
        return d <= -2 ? {text:"Level " + n + ", easy", colour:SwlPadArt.GOOD} : d <= 0 ? {text:"Level " + n + ", fair", colour:SwlPadArt.TEXT} : d <= 2 ? {text:"Level " + n + ", challenging", colour:SwlPadArt.COIN} : {text:"Level " + n + ", hard", colour:SwlPadArt.BAD};
    }
    static function number(n:Number):String { var s:String = String(Math.round(n)); for (var i:Number = s.length - 3; i > 0; i -= 3) s = s.substring(0, i) + "," + s.substring(i); return s; }
    static function member():Boolean { return Character.GetClientCharacter()["IsMember"]() == true; }
    static function money(xp:Number, cash:Number):String { // with what members get on top; a text with icons
        var out:Array = []; var a:Array = [[xp, "{Icon_XP}", "SubscriberBonusXPPercent"], [cash, "{Icon_Cash}", "SubscriberBonusPaxPercent"]];
        for (var i:Number = 0; i < 2; i++) if (a[i][0] > 0) { var more:Number = Math.ceil(a[i][0] * com.GameInterface.Utils.GetGameTweak(a[i][2]) / 100); out.push(number(a[i][0]) + " " + a[i][1] + (more > 0 ? "  {#" + (member() ? "FFD98A" : "A39E8C") + "}+" + number(more) + (SwlPadIcon.ok("Icon_Member") ? " {Icon_Member}" : member() ? " as a member" : "") + (member() ? "" : " members only") + "{#}" : "")); }
        return out.join("          ");
    }
    static function items(r:Array):Array { var out:Array = []; for (var i:Number = 0; i < r.length; i++) { var it:Object = r[i].m_InventoryItem != undefined ? r[i].m_InventoryItem : r[i]; if (it.m_Name != undefined || it.m_Icon != undefined) out.push(it); } return out; } // quests wrap their items, reports do not
    static function media(q:Object, last:Number):Array { // pictures, recordings and films attached to the tiers you have seen
        var out:Array = []; var m:Object = _global.Enums.QuestMediaType; var r:Object = _global.Enums.RDBID; if (m == undefined || r == undefined) return out;
        for (var i:Number = 0; i < q.m_Tiers.length && i < last; i++) {
            var t:Object = q.m_CurrentTask.m_Tier == i + 1 && q.m_CurrentTask.m_MediaRDBID != undefined ? q.m_CurrentTask : q.m_Tiers[i]; if (!(t.m_MediaRDBID > 0)) continue; var y:Number = t.m_MediaType;
            if (y == m.QuestGiverList_QuestMediaType_Image) out.push({label:"Look at the picture", what:"l", type:r.e_RDB_GUI_Image, id:t.m_MediaRDBID, tier:i + 1}); else if (y == m.QuestGiverList_QuestMediaType_Audio) out.push({label:"Play the recording", what:"p", type:r.e_RDB_FlashFile, id:t.m_MediaRDBID, tier:i + 1});
            else if (y == m.QuestGiverList_QuestMediaType_Video) out.push({label:"Play the film", what:"f", type:r.e_RDB_USM_Movie, id:t.m_MediaRDBID, tier:i + 1});
        }
        return out;
    }
    static function newest(q:Object, last:Number):Object { var a:Array = media(q, last); return a[a.length - 1]; } // what belongs to the step you are at, or to the last one that had something
    static function inTeam(me:Object):Boolean { return _global.com.GameInterface.Game.TeamInterface.IsInTeam(me) == true; }

    // ---- completed quests: hundreds of them, so only on request ----
    static function regions():Array { // [{name, quests}], what is on cooldown first
        var src:Object = QuestsBase.GetAllCompletedQuestsByRegion(); var out:Array = []; var wait:Array = [];
        for (var n:String in src) { var a:Array = src[n]; if (!(a.length > 0)) continue; out.push({name:n == "" ? "Elsewhere" : n, quests:a}); for (var i:Number = 0; i < a.length; i++) if (until(a[i].m_CooldownExpireTime) > 0) wait.push(a[i]); }
        out.sortOn("name", Array.CASEINSENSITIVE); if (wait.length) { wait.sortOn("m_CooldownExpireTime", Array.NUMERIC); out.unshift({name:"On cooldown", quests:wait, wait:true}); } return out;
    }
    static function again(q:Object):String { var s:Number = until(q.m_CooldownExpireTime); return s > 0 ? "Again in " + span(s) : q.m_IsRepeatable ? "Can be repeated" : "Once only"; }

    // ---- mission reports ----
    static var names:Object = {}; static var counted:Number; static var count:Number = 0;
    static function waiting():Number { // reports ready to hand in; asked for by the HUD all the time, so remembered for a few seconds
        if (counted == undefined || getTimer() - counted > 4000) { counted = getTimer(); var n:Number = QuestsBase.GetAllRewards().length; count = n > 0 ? n : QuestsBase.AnyUnsentReports() ? 1 : 0; } return count;
    }
    static function finished(main:Number):Object { // {name, pic} of a finished quest, looked up once
        if (names["q" + main] != undefined) return names["q" + main]; var a:Array = QuestsBase.GetAllActiveQuests().concat(QuestsBase.GetAllCompletedQuests());
        for (var i:Number = 0; i < a.length; i++) if (a[i].m_ID == main) return names["q" + main] = {name:plain(a[i].m_MissionName), pic:SwlPadIcon.mission(a[i].m_MissionType)}; return {name:"Mission report", pic:""};
    }
    static function reports():Array {
        var src:Array = QuestsBase.GetAllRewards(); var out:Array = []; counted = undefined;
        for (var i:Number = 0; i < src.length; i++) { var r:Object = src[i]; var main:Number = QuestsBase.GetMainQuestIDByQuestID(r.m_QuestTaskID); var f:Object = finished(main); out.push({id:r.m_QuestTaskID, name:f.name, pic:f.pic, text:plain(String(QuestsBase.GetSolvedTextForQuest(main, r.m_QuestTaskID))), xp:r.m_Xp, cash:r.m_Cash, items:items(r.m_Rewards), first:items(r.m_OptionalRewards)}); }
        return out;
    }

    // Metres to the nearest waypoint the game shows for the tracked quest. The game's waypoint module has them; -1 without it or without one.
    static function distance():Number {
        var all:Object = _root["waypoints"].m_CurrentPFInterface.m_Waypoints; var t:Object = _global.Enums.WaypointType; var on_:Number = _global.Enums.QuestWaypointState.e_WPStateActive; if (all == undefined || t == undefined || on_ == undefined) return -1;
        var mine:Array = [t.e_RMWPQuest_Action, t.e_RMWPQuest_Story, t.e_RMWPQuest_Investigation, t.e_RMWPQuest_Sabotage, t.e_RMWPQuest_Item, t.e_RMWPQuest_Dungeon, t.e_RMWPQuest_Lair, t.e_RMWPQuest_Group, t.e_RMWPQuest_Raid, t.e_RMWPQuest_Scenario, t.e_RMWPQuest_Massacre, t.e_RMWPQuest_PvP]; var best:Number = -1;
        for (var id:String in all) { var w:Object = all[id]; if (!w.m_IsScreenWaypoint || w.m_WaypointState != on_ || w.m_WaypointType == undefined) continue;
            for (var i:Number = 0; i < mine.length; i++) if (mine[i] == w.m_WaypointType) { var d:Number = Math.max(0, w.m_DistanceToCam - (w.m_Radius > 0 ? w.m_Radius : 0)); if (!isNaN(d) && (best < 0 || d < best)) best = d; break; } }
        return best;
    }
    static function distanceText():String { var d:Number = distance(); return d < 0 ? "" : d < 10 ? "here" : Math.round(d) + " m"; }

    static function plain(s:String):String { // game texts may hold <localized> references and simple markup
        if (s == undefined || s == null || s == "undefined") return ""; var L:Object = _global.com.Utils.LDBFormat; if (L.Translate != undefined && s.indexOf("<") >= 0) s = L.Translate(s);
        s = s.split("<br/>").join("\n").split("<br>").join("\n"); var out:String = ""; var a:Number;
        while ((a = s.indexOf("<")) >= 0) { var b:Number = s.indexOf(">", a); if (b < 0) break; out += s.substring(0, a); s = s.substring(b + 1); }
        return out + s;
    }
}
