// Tells the DLL about the game while at least one addon is on (the stage, the rumble, the sprint and the reminder want none, and names should not be in the log because of it): "data <n> key=value" lines, only for what changed.
import com.GameInterface.*; import com.GameInterface.Game.Character;
class SwlPadData {
    static var last:Object = {}; static var again:Number = 0; static var seq:Number = 0; static var began:Number;
    static var place:Number; static var zone:String = ""; static var mission:String = ""; static var from:Number = -1; static var due:Number = 0; static var asked:Number = 0; // names of the zone and of the tracked quest, kept: asking for that one name costs the client half a millisecond
    static function wanted():Boolean { for (var i:Number = 0; i < SwlPadCfg.ADDONS.length; i++) if (SwlPadCfg.ADDONS[i][1].substr(0, 7) == "Addons." && SwlPadCfg.ADDONS[i][1] != "Addons.stage" && SwlPadCfg.ADDONS[i][1] != "Addons.rumble" && SwlPadCfg.ADDONS[i][1] != "Addons.sprint" && SwlPadCfg.ADDONS[i][1] != "Addons.remind" && SwlPadCfg.num(SwlPadCfg.ADDONS[i][1]) != 0) return true; return false; }
    static function few():Boolean { return SwlPadCfg.num("Addons.stage") != 0 && SwlPadCfg.num("Addon.stage.Commands") != 0; } // tools/dev has to know of a fight and the zone, and of nobody's name
    static function where(c:Character):Void {
        send("combat", c.IsInCombat() ? 1 : 0); var pf:Number = c.GetPlayfieldID(); send("zoneid", pf);
        if (pf != place || ((zone == "" || zone == undefined) && getTimer() - asked > 3000)) { place = pf; asked = getTimer(); zone = _global.com.Utils.LDBFormat.LDBGetText("Playfieldnames", pf); } send("zone", zone);
    }
    static var raw:Object = {}; // what was handed in last: most is as it was, and then no text is made of it
    static function send(k:String, v:Object):Void {
        if (raw[k] === v && last[k] != undefined) return; raw[k] = v;
        var s:String = v == undefined || (typeof v == "number" && isNaN(Number(v))) ? "" : String(v).split("\n").join(" ").substr(0, 100);
        if (last[k] === s) return; last[k] = s; seq++; _global.com.GameInterface.LogBase.Warning("SwlPad", "data " + seq + " " + k + "=" + s);
    }
    // For the "watch" addon, which writes a debug log: which screens and which of the game's windows come and go.
    static var made:Number; static var many:Number; static var calm:Number = 0; static var there:Object; static var screen:Number = 0; static var marks:Number = 0;
    static function follow(host:SwlPadBar):Void {
        if (SwlPadCfg.num("Addons.watch") == 0) { there = undefined; return; } if (screen != host.shown) { screen = host.shown; SwlPadBar.say("watch: our screen " + screen); }
        var S:Object = _global.GUIFramework.SFClipLoader; var a:Number = S.m_NextClipID; var b:Number = S.s_TopLevelClips.length; if (there != undefined && a > 0 && a === made && b === many && ++calm % 8 != 0) return; made = a; many = b; // the client has opened and closed nothing; once a second we look all the same
        var now:Object = {}; var n:Number = 0; var plus:Array = []; var minus:Array = []; for (var k:String in _root) if (typeof(_root[k]) == "movieclip" && _root[k]._parent == _root) { now[k] = true; n++; if (there[k] == undefined) plus.push(k); }
        for (var o:String in there) if (now[o] == undefined) minus.push(o); there = now;
        while (plus.length) SwlPadBar.say("watch: loaded " + plus.splice(0, 12).join(" ") + ", " + n + " in all"); if (minus.length) SwlPadBar.say("watch: unloaded " + minus.join(" ").substr(0, 300) + ", " + n + " left");
    }
    static function works():Boolean { return SwlPadCfg.num("Addons.watch") != 0; }
    static function mark(host:SwlPadBar):String { if (works()) SwlPadBar.say("watch: MARK " + (++marks) + " by the player"); var s:String = works() ? "Marked in the debug log." : "The debug log is off. Switch on \"Watch\" first: main menu, Addons."; _global.com.GameInterface.UtilsBase.PrintChatText(s); return s; }
    static function person(p:String, c:Character):Void { // GetStat's 2: with everything that changes it
        var S:Object = _global.Enums.Stat; var any:Boolean = c != undefined; send(p + "name", any ? c.GetName() : ""); send(p + "level", any ? c.GetStat(S.e_Level, 2) : ""); send(p + "health", any ? Math.round(c.GetStat(S.e_Health, 2)) : ""); send(p + "healthmax", any ? Math.round(c.GetStat(S.e_Life, 2)) : "");
    }
    static function quest():Void { // its name: when another one is tracked, once more a second later (the game's own list may follow), and now and then. Not at every goal, as asking for a quest is dear and its name stays
        var id:Number = SwlPadQuestData.tracked(); var now:Number = getTimer(); var news:Boolean = id != from; if (!news && now < due) return; from = id;
        var q:Object = QuestsBase.GetQuest(id, false, false); mission = q == undefined || q.m_MissionName == undefined ? "" : q.m_MissionName; due = now + (news || (id > 0 && mission == "") ? 1000 : 15000);
    }
    static function frame(host:SwlPadBar):Void {
        follow(host); var all:Boolean = wanted(); if (!all && !few()) { last = {}; return; }
        if (getTimer() - again > 20000) { again = getTimer(); last = {}; } // in case the DLL missed some, as it does while the game is in the background
        if (few()) { var w:String = SwlPadTheirs.open(); send("window", w == "" ? "none" : w); }
        var c:Character = Character.GetClientCharacter(); if (c == undefined) return; if (!all) { where(c); return; } person("", c); where(c); if (SwlPadFollow.ready()) send("fallen", host.trail.fallen());
        var id = c.GetOffensiveTarget(); person("target", id == undefined || id.IsNull() ? undefined : Character.GetCharacter(id));
        if (began == undefined) { var now:Date = new Date(); began = now.getTime(); } send("uistart", began);
        var P:Object = _global.com.GameInterface.ClientServerPerfTracker; if (P.GetLatency != undefined) { var ms:Number = Math.round(P.GetLatency() * 1000 / 5) * 5; if (last.latency == undefined || Math.abs(ms - Number(last.latency)) >= 10) send("latency", ms); }
        quest(); send("quest", mission);
    }
}
