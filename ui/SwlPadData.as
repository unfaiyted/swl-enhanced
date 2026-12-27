// Tells the DLL about the game while at least one addon is on: "data <n> key=value" lines, only for what changed.
import com.GameInterface.*; import com.GameInterface.Game.Character;
class SwlPadData {
    static var last:Object = {}; static var again:Number = 0; static var seq:Number = 0;
    static function wanted():Boolean { for (var i:Number = 0; i < SwlPadCfg.ADDONS.length; i++) if (SwlPadCfg.ADDONS[i][1].substr(0, 7) == "Addons." && SwlPadCfg.num(SwlPadCfg.ADDONS[i][1]) != 0) return true; return false; }
    static function send(k:String, v:Object):Void {
        var s:String = v == undefined || (typeof v == "number" && isNaN(Number(v))) ? "" : String(v).split("\n").join(" ").substr(0, 100);
        if (last[k] === s) return; last[k] = s; seq++; _global.com.GameInterface.LogBase.Warning("SwlPad", "data " + seq + " " + k + "=" + s);
    }
    static function person(p:String, c:Character):Void { // GetStat's 2: with everything that changes it
        var S:Object = _global.Enums.Stat; var any:Boolean = c != undefined; send(p + "name", any ? c.GetName() : ""); send(p + "level", any ? c.GetStat(S.e_Level, 2) : ""); send(p + "health", any ? Math.round(c.GetStat(S.e_Health, 2)) : ""); send(p + "healthmax", any ? Math.round(c.GetStat(S.e_Life, 2)) : "");
    }
    static function frame(host:SwlPadBar):Void {
        if (!wanted()) { last = {}; return; }
        if (getTimer() - again > 20000) { again = getTimer(); last = {}; } // in case the DLL missed some, as it does while the game is in the background
        var c:Character = Character.GetClientCharacter(); if (c == undefined) return; person("", c); send("combat", c.IsInCombat() ? 1 : 0);
        var id = c.GetOffensiveTarget(); person("target", id == undefined || id.IsNull() ? undefined : Character.GetCharacter(id));
        send("zone", _global.com.Utils.LDBFormat.LDBGetText("Playfieldnames", c.GetPlayfieldID()));
        var P:Object = _global.com.GameInterface.ClientServerPerfTracker; if (P.GetLatency != undefined) { var ms:Number = Math.round(P.GetLatency() * 1000 / 5) * 5; if (last.latency == undefined || Math.abs(ms - Number(last.latency)) >= 10) send("latency", ms); }
        var q:Object = QuestsBase.GetQuest(SwlPadQuestData.tracked(), false, false); send("quest", q == undefined ? "" : q.m_MissionName);
    }
}
