// What the cabal window shows, read fresh from the game: people, ranks, rights, the log. Names and texts are only ever drawn, never logged.
import com.Utils.ID32;
class SwlPadCabalData {
    static var own:Object; static var ALL:Number = 0; static var KINDS:Array = ["All", "Bank", "Membership", "Government"]; static var COLOURS:Array = [0xE6EDF7, 0x7FDB8A, 0xFFD98A, 0x8CDCF0]; static var asked:Number = -99999;
    static var MONTHS:Array = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];
    static function game():Object { return _global.com.GameInterface; }
    static function member():Boolean { return game().Guild.GuildBase.HasGuild() == true; }
    static function guild():Object { // the game's own object once one of its windows has made it, else one of ours: the client fills both
        var g:Object = game().Guild; if (g.Guild.GetInstance != undefined) return g.Guild.GetInstance(); var C:Function = g.GuildBase; if (own == undefined && C != undefined) own = new C(); return own;
    }
    static function ask():Void { var g:Object = guild(); g.GetGeneralGuildInfo(); g.GetGuildMembers(); }
    static function plain(s):String { return s == undefined ? "" : SwlPadQuestData.plain(String(s)); }
    static function name():String { var s:String = plain(guild().m_GuildName); return s != "" ? s : plain(game().Friends.GetGuildName()); }
    static function message():String { return plain(guild().m_MessageOfTheDay).split("\r\n").join("\n").split("\r").join("\n"); }
    static function government():String { var g:Object = guild(); return g.m_GoverningformID == 255 ? "Custom" : plain(g.m_GoverningFormArray[g.m_GoverningformID]); }

    // ---- ranks ----
    static function ranks():Array { // the highest first
        var a:Array = guild().m_RanksArray; var o:Array = []; for (var i:Number = 0; i < a.length; i++) if (a[i].m_rankNr > 0) o.push({no:a[i].m_rankNr, name:plain(a[i].m_name), access:a[i].m_access}); o.sortOn("no", Array.NUMERIC | Array.DESCENDING); return o;
    }
    static function rank(no:Number):Object { var a:Array = ranks(); for (var i:Number = 0; i < a.length; i++) if (a[i].no == no) return a[i]; return undefined; }
    static function rankName(no:Number):String { var r:Object = rank(no); return r != undefined && r.name != "" ? r.name : no > 0 ? "Rank " + no : ""; }
    static function mine():Object { return rank(guild().m_RankID); }
    static function rights():Array { // without the two the game's window leaves out as well
        var a:Array = guild().m_PermissionArray; var o:Array = []; for (var i:Number = 0; i < a.length; i++) if (a[i].m_permissionId > 0 && a[i].m_permissionId != 128 && a[i].m_permissionId != 1024) o.push({id:a[i].m_permissionId, name:plain(a[i].m_permissionText)}); return o;
    }
    static function leader(r:Object):Boolean { return r.no == ranks()[0].no || (r.access & 1) != 0; } // may close the cabal

    // ---- people ----
    static function people(friends:Boolean):Array {
        var F:Object = game().Friends; var from:Object = friends ? F.m_Friends : F.m_GuildFriends; var me:ID32 = SwlPadBar.inst.me; var o:Array = [];
        for (var k:String in from) { var e:Object = from[k]; if (e.m_FriendID == undefined || e.m_Name == undefined) continue; var id:ID32 = e.m_FriendID;
            o.push({id:"p" + id.GetInstance(), who:id, name:String(e.m_Name), low:String(e.m_Name).toLowerCase(), online:e.m_Online == true, time:e.m_OnlineTime > 0 ? e.m_OnlineTime : 0, rank:friends || !(e.m_GuildRank > -1) ? 0 : e.m_GuildRank + 1, role:friends ? "" : plain(e.m_Role), place:friends ? "" : plain(e.m_Region), society:society(e.m_Faction), me:id.Equal(me)}); }
        return o;
    }
    static function society(f:Number):String { var E:Object = _global.Enums.Factions; return f == undefined ? "" : f == E.e_FactionDragon ? "Dragon" : f == E.e_FactionTemplar ? "Templars" : f == E.e_FactionIlluminati ? "Illuminati" : ""; }
    static function sort(a:Array, by:Number, friends:Boolean):Void { // online ones always come first. by: 0 name, 1 rank or society, 2 place, 3 when seen
        a.sort(function(p:Object, q:Object):Number {
            if (p.online != q.online) return p.online ? -1 : 1; var d:Number = 0; if (by == 1) d = friends ? SwlPadCabalData.order(p.society, q.society) : q.rank - p.rank; else if (by == 2) d = SwlPadCabalData.order(p.place, q.place); else if (by == 3) d = p.online ? q.rank - p.rank : q.time - p.time;
            return d != 0 ? d : SwlPadCabalData.order(p.low, q.low); });
    }
    static function order(p:String, q:String):Number { return p < q ? -1 : p > q ? 1 : 0; }
    static function midnight(d:Date):Number { var m:Date = new Date(d.getFullYear(), d.getMonth(), d.getDate()); return m.getTime(); }
    static function seen(p:Object):String {
        if (p.online) return "Online"; if (!(p.time > 0)) return "Offline"; var d:Date = new Date(p.time * 1000); var now:Date = new Date(); var days:Number = Math.round((midnight(now) - midnight(d)) / 86400000);
        return days <= 0 ? "Today" : days == 1 ? "Yesterday" : days < 7 ? days + " days ago" : d.getDate() + " " + MONTHS[d.getMonth()] + (d.getFullYear() == now.getFullYear() ? "" : " " + d.getFullYear());
    }

    // ---- what may be done with somebody. The game decides, for each person ----
    static function actions(p:Object, friends:Boolean, fighting:Boolean):Array {
        var F:Object = game().Friends; var a:Array = []; if (p.me) return a; var id:ID32 = p.who; var add:Function = function(k:String, n:String, ok) { if (ok == true) a.push({id:k, name:n}); };
        add("tell", "Whisper", p.online); add("invite", "Invite to your group", F.CanInviteToGroup(id)); add("ungroup", "Remove from the group", F.CanKickFromGroup(id)); add("meet", "Meet up", friends && p.online && !fighting);
        add("friend", "Add as a friend", F.CanAddFriend(id)); add("unfriend", "Remove from your friends", F.CanRemoveFriend(id)); add("ignore", "Ignore", F.CanIgnore(p.name)); add("unignore", "Stop ignoring", F.CanUnignore(p.name));
        if (friends) add("join", "Invite to your cabal", F.CanInviteToGuild(id)); else { add("promote", "Promote", F.CanPromote(id)); add("demote", "Demote", F.CanDemote(id)); add("remove", "Remove from the cabal", F.CanRemoveFromGuild(id)); } return a;
    }
    static function question(k:String, p:Object):Object { // {text, yes} for what cannot simply be taken back
        var to:Number = k == "promote" ? p.rank + 1 : p.rank - 1; var steps:String = p.rank > 0 ? " from " + rankName(p.rank) + " to " + rankName(to) : "";
        if (k == "promote") return {text:"Promote " + p.name + steps + "?" + (p.rank > 0 && to == ranks()[0].no ? " That is the leader's rank: you may lose it yourself." : ""), yes:"Yes, promote"};
        if (k == "demote") return {text:"Demote " + p.name + steps + "?", yes:"Yes, demote"}; if (k == "remove") return {text:"Remove " + p.name + " from the cabal? Only a new invitation brings somebody back.", yes:"Yes, remove from the cabal"};
        if (k == "ungroup") return {text:"Remove " + p.name + " from your group?", yes:"Yes, remove from the group"}; if (k == "unfriend") return {text:"Remove " + p.name + " from your friends?", yes:"Yes, remove from my friends"};
        if (k == "ignore") return {text:"Ignore " + p.name + "? You will no longer see what this person writes.", yes:"Yes, ignore"}; if (k == "leave") return {text:"Leave " + (name() == "" ? "your cabal" : name()) + "? You lose its chat and its bank, and need a new invitation to come back.", yes:"Yes, leave the cabal"}; return undefined;
    }
    static function act(k:String, p:Object):Void {
        var F:Object = game().Friends; var id:ID32 = p.who; if (k == "invite") F.InviteToGroup(id); else if (k == "ungroup") F.KickFromGroup(id); else if (k == "meet") F.MeetUp(id); else if (k == "friend") F.AddFriend(p.name); else if (k == "unfriend") F.RemoveFriend(p.name);
        else if (k == "ignore") F.Ignore(p.name); else if (k == "unignore") F.Unignore(p.name); else if (k == "join") F.InviteToGuildByName(p.name); else if (k == "promote") F.PromoteGuildMember(id); else if (k == "demote") F.DemoteGuildMember(id); else if (k == "remove") F.RemoveFromGuild(id); else if (k == "leave") game().Guild.GuildBase.LeaveGuild();
    }

    // ---- the log ----
    static function askLog(kind:Number):Void { asked = getTimer(); game().GuildLog.RequestGuildLog(kind == ALL || kind == 1, kind == ALL || kind == 2, kind == ALL || kind == 3, true, 0, 100); }
    static function kindOf(type:String):Number { for (var i:Number = 1; i < KINDS.length; i++) if (type != undefined && type == _global.com.Utils.LDBFormat.LDBGetText("GuildLog", "ActionType_" + KINDS[i])) return i; return ALL; }
    static function records(kind:Number):Array { // the old answer is still there while a new one is on its way, so look at the kind here as well
        var a:Array = game().GuildLog.m_LogRecords; var o:Array = []; var same:Object = {}; for (var i:Number = 0; i < a.length; i++) {
            var e:Object = a[i]; if (e.m_Text == undefined) continue; var k:Number = kindOf(e.m_ActionType); if (kind != ALL && k != ALL && k != kind) continue; var s:String = plain(e.m_Text); var id:String = e.m_RecordTime + s; same[id] = same[id] > 0 ? same[id] + 1 : 1;
            o.push({id:id + "#" + same[id], name:s.split("\n").join(" "), value:plain(e.m_RecordTime), vcolour:0x9FB2CC, colour:COLOURS[k], type:plain(e.m_ActionType)}); }
        return o;
    }
}
