// Quest facts in the shape our screens need, read fresh from the game each time.
import com.GameInterface.QuestsBase;
import com.GameInterface.DistributedValue;
class SwlPadQuestData {
    static function tracked():Number { return Number(DistributedValue.GetDValue("ActiveQuestID", 0)); }
    static function track(id:Number):Void { DistributedValue.SetDValue("ActiveQuestID", id); } // the game's own tracker follows this and moves the waypoint
    static function kinds():Array { // [name, colour, quest types], in display order
        var t:Object = _global.Enums.MainQuestType;
        return [["Story", 0x7CC4D6, [t.e_Story]], ["Main", 0xE08A6A, [t.e_Action, t.e_Sabotage, t.e_Challenge, t.e_StoryRepeat]], ["Investigation", 0xA9C268, [t.e_Investigation]],
            ["Dungeon", 0xB49BDD, [t.e_Lair, t.e_Group, t.e_Raid, t.e_Scenario]], ["Side", 0xB9C4C0, [t.e_Item, t.e_Massacre, t.e_InvestigationSide]], ["PvP", 0xE07C93, [t.e_PvP]], ["In this area", 0xE8C66A, [t.e_AreaMission]]];
    }
    static function kind(type:Number):Number { var k:Array = kinds(); for (var i:Number = 0; i < k.length; i++) for (var j:Number = 0; j < k[i][2].length; j++) if (k[i][2][j] == type) return i; return -1; }
    static function list(paused:Boolean):Array {
        var src:Array = paused ? QuestsBase.GetAllAbandonedQuests() : QuestsBase.GetAllActiveQuests(); var out:Array = []; var k:Array = kinds();
        for (var i:Number = 0; i < src.length; i++) {
            var q:Object = src[i]; if (QuestsBase.IsChallengeMission(q.m_ID)) continue;
            var n:Number = kind(q.m_MissionType); var area:Boolean = n == k.length - 1;
            out.push({id:q.m_ID, name:plain(q.m_MissionName), kind:n < 0 ? "Mission" : k[n][0], colour:n < 0 ? 0xD5DCE6 : k[n][1], order:(n < 0 ? 50 : n * 2) * 1000 + i, area:area, tier:q.m_CurrentTask.m_Tier, tiers:q.m_TierMax, map:q.m_CanLocateOnMap,
                pause:!paused && !area && q.m_MissionType != _global.Enums.MainQuestType.e_Story && !q.m_NoPause, quest:q});
        }
        out.sortOn("order", Array.NUMERIC); return out;
    }
    static function goals(id:Number):Array { // open goals of the current phase
        var t:Object = QuestsBase.GetQuest(id, true, false).m_CurrentTask; var g:Array = t.m_Goals; var out:Array = []; if (g == undefined) return out; g = g.slice(0); g.sortOn("m_SortOrder", Array.NUMERIC);
        for (var i:Number = 0; i < g.length; i++) if (g[i].m_Phase == t.m_CurrentPhase && g[i].m_SolvedTimes < g[i].m_RepeatCount) out.push(plain(g[i].m_Name) + (g[i].m_RepeatCount > 1 ? "  " + g[i].m_SolvedTimes + " / " + g[i].m_RepeatCount : ""));
        return out;
    }
    static function timeLeft(q:Object):String { // timed tiers
        var end:Number = q.m_CurrentTask.m_Timeout; if (!(end > 0)) return ""; var s:Number = Math.round(end - com.GameInterface.Utils.GetServerSyncedTime()); if (!(s > 0)) return "";
        var m:Number = Math.floor(s / 60); return m + ":" + (s % 60 < 10 ? "0" : "") + (s % 60);
    }
    static function plain(s:String):String { // game texts may hold <localized> references and simple markup
        if (s == undefined || s == null) return ""; var L:Object = _global.com.Utils.LDBFormat; if (L.Translate != undefined && s.indexOf("<") >= 0) s = L.Translate(s);
        s = s.split("<br/>").join("\n").split("<br>").join("\n"); var out:String = ""; var a:Number;
        while ((a = s.indexOf("<")) >= 0) { var b:Number = s.indexOf(">", a); if (b < 0) break; out += s.substring(0, a); s = s.substring(b + 1); }
        return out + s;
    }
}
