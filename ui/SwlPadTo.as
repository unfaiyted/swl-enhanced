// Where a line of the chat goes: the way (SwlPadWrite.WAYS) and whom. Each unfinished line has one of its own. It is fixed when the way is chosen, and only the player's choosing changes it: no new target, no new whisper, no group that ends.
// If the receiver is gone, "lost" says so in words for the player. Then nothing is sent until they choose anew. Names are never logged, and kept in memory only.
import com.GameInterface.DistributedValue; import com.GameInterface.Game.TeamInterface;
class SwlPadTo {
    static var GROUP:Number = 1; static var RAID:Number = 2; static var CABAL:Number = 3; static var REPLY:Number = 5; static var WHISPER:Number = 6; static var COMMAND:Number = 7; static var WARN:Number = 0xFFA08C; static var VAR:String = "SwlPadChatTo"; static var SOME:String = "?"; // there is one, and nothing is known of which
    static var NONE:Array = ["", "You are in no group.", "You are in no raid.", "You are in no cabal.", "", "Nobody has whispered to you.", "Nobody is chosen to whisper to.", ""]; static var OTHER:Array = ["", "This is another group now.", "This is another raid now.", "This is another cabal now.", "", "Somebody else has whispered to you.", "", ""]; static var BEFORE:String = "This line is from before.";
    var host:SwlPadBar; var way:Number; var who:String; var mark:String; var lost:String; // who: by name, for whispers and answers. mark: which group, raid or cabal; for an answer without a name the number of the whisper
    function SwlPadTo(b:SwlPadBar) { host = b; way = 0; }
    static function kept():Object { var k:Object = _global["swlpadTo"]; if (k == undefined) k = _global["swlpadTo"] = {lines:{}, order:[]}; return k; } // outlives our window at a change of area: plain values only, as our code goes with the window
    static function fresh(b:SwlPadBar):SwlPadTo { // for a new line: the way chosen last
        var t:SwlPadTo = new SwlPadTo(b); var l:Object = kept().last; if (l != undefined) { t.way = l.way; t.who = l.who; } else { var w:Number = Number(DistributedValue.GetDValue(VAR, 0)); if (w > 0 && w < COMMAND) t.way = w; } t.settle(); return t;
    }
    static function real(i:Object):String { return i == undefined || !(i.GetInstance() > 0) ? SOME : String(i.GetInstance()); }
    static function sign(i:Number):String { // which one there is now, "" for none
        var T:Object = TeamInterface; if (i == GROUP || i == RAID) { if (T.GetClientTeamInfo == undefined || T.GetClientRaidInfo == undefined) return SOME; var raid:Boolean = T.GetClientRaidInfo() != undefined; if (i == RAID) return raid ? real(T.GetClientRaidID()) : ""; return raid || T.GetClientTeamInfo() != undefined ? real(T.GetClientTeamID()) : ""; }
        if (i == CABAL) { var I:Object = _global.com.GameInterface; if (I.Guild.GuildBase.HasGuild == undefined) return SOME; if (I.Guild.GuildBase.HasGuild() != true) return ""; var s = I.Friends.GetGuildName == undefined ? undefined : I.Friends.GetGuildName(); return s == undefined || s == "" ? SOME : String(s); } return SOME;
    }
    function copy():SwlPadTo { var t:SwlPadTo = new SwlPadTo(host); t.way = way; t.who = who; t.mark = mark; t.lost = lost; return t; }
    function settle():Void { // the way has just been chosen: whom it means from now on
        lost = undefined; mark = sign(way); if (way == REPLY) { var r:Object = host.log.store.tell; who = r.who; mark = String(r.n); if (r == undefined) lost = NONE[way]; } else if (way == WHISPER && who == undefined) lost = NONE[way]; else if (mark == "") lost = NONE[way];
    }
    static function command(i:Number):String { var s:String = SwlPadWrite.word(SwlPadWrite.WAYS[i][1]); return s == undefined && i == WHISPER ? "tell" : s == undefined && i == REPLY ? "reply" : s; }
    function possible(i:Number):Boolean { return i == COMMAND || (command(i) != undefined && sign(i) != "" && (i != REPLY || host.log.store.tell != undefined) && (i != WHISPER || who != undefined || host.write.whom() != undefined)); }
    function only(i:Number):Void { way = i; if (i == WHISPER) { var w:String = host.write.whom(); if (w != undefined) who = w; } settle(); } // for this line alone: the keys for answering and whispering
    function choose(d:Number):Void { // Command always is
        var n:Number = SwlPadWrite.WAYS.length; var i:Number = way; do { i = (i + d + n) % n; } while (!possible(i)); only(i); var k:Object = kept(); k.last = {way:way, who:who}; DistributedValue.SetDValue(VAR, way);
    }
    function check():Boolean { // may a line go there? If not, lost says why, and only choosing ends that
        if (lost != undefined) return false; if (way == COMMAND) return true; if (command(way) == undefined) { lost = "The game has no word for this."; return false; } if (way == REPLY) { if (who == undefined && String(host.log.store.tell.n) != mark) lost = OTHER[way]; return lost == undefined; }
        var s:String = sign(way); if (s == "") lost = NONE[way]; else if (s != mark && s != SOME && mark != SOME) lost = OTHER[way]; return lost == undefined;
    }
    function full(s:String):String { if (way == COMMAND) return "/" + s; return "/" + command(way == REPLY && who != undefined ? WHISPER : way) + " " + (way == WHISPER || (way == REPLY && who != undefined) ? who + " " : "") + s; } // an answer goes to its name: the game's own word for it means whoever has whispered last
    function label():String { var n:String = SwlPadWrite.WAYS[way][0]; return way == WHISPER && who != undefined ? "Whisper to " + who : way == REPLY && who != undefined ? "Reply to " + who : n; }

    // ---- the lines of the typing bar, by the number the DLL gives them ----
    function keep(id:String):Void { var k:Object = kept(); if (k.lines["i" + id] == undefined) { k.order.push("i" + id); if (k.order.length > 12) delete k.lines[k.order.shift()]; } k.lines["i" + id] = {way:way, who:who, mark:mark, lost:lost}; }
    static function known(b:SwlPadBar, id:String):SwlPadTo { var o:Object = kept().lines["i" + id]; if (o == undefined) return undefined; var t:SwlPadTo = new SwlPadTo(b); t.way = o.way; t.who = o.who; t.mark = o.mark; t.lost = o.lost; return t; }
}
