// The addon "remind" (docs/addons.md): one quiet line, where the game's short messages stand, when something of yours runs out. It only tells. Both UIs have a copy of it, see ui/bare.sh; they call look() while the addon is on, outside of scenes.
// One kind is looked at every 2.5 seconds, in turn, and nothing at all in a fight. So it listens to nothing, and there is nothing to end when it is switched off.
// What was said is kept beside the clips (_global), as the client loads them anew with each teleport: each thing once.
import com.GameInterface.DistributedValue; import com.GameInterface.Game.Character;
class SwlPadRemind {
    static var EVERY:Number = 2500; static var LONG:Number = 600; static var HOUR:Number = 7; static var DAY:Number = 1800; // ms; seconds an effect has to last to be worth a word; the hour (UTC) at which the day starts over, as in the game's own windows; seconds before it
    static var NEAR:Number = .9; static var LESS:Number = .8; // of the limit of a currency: from here on it is said; below this it may be said again
    static var MONEY:Array = ["Cash", "Premium_Token", "Gold_Bullion_Token", "CashShop_Token", "Agent_Bux", "Agent_Intel", "Agent_Supplies", "Agent_Assets", "DLC_Token"];
    static var at:Number = -99999; static var turn:Number = 0; static var caps:Array; // caps: [token, limit] of those whose limit the game tells, asked once
    static function memory():Object { var id:String = String(Character.GetClientCharID().GetInstance()); var m:Object = _global.swlSaid; if (m == undefined || m.who != id) m = _global.swlSaid = {who:id, ends:{}, said:{}, agents:"", day:0}; return m; }
    static function tell(s:String):Void { _global.com.GameInterface.Chat.SignalShowFIFOMessage.Emit(s, 0); }
    static function plain(s:String):String { if (s == undefined) return ""; var a:Number; while ((a = s.indexOf("<")) >= 0) { var b:Number = s.indexOf(">", a); if (b < 0) return s.substring(0, a); s = s.substring(0, a) + s.substr(b + 1); } return s; }
    static function in_(s:Number):String { var m:Number = Math.ceil(s / 60); return m < 2 ? "in a minute" : "in " + m + " minutes"; }
    static function look(minutes:Number, agents:Boolean, money:Boolean, day:Boolean):Void { // minutes: before an effect ends, 0: not wanted
        var n:Number = getTimer(); if (n - at < EVERY) return; at = n; var c:Object = Character.GetClientCharacter(); if (c == undefined || !(c.GetStat(_global.Enums.Stat.e_Level, 2) > 0) || c.IsInCombat() == true || c.IsDead() == true) return; /* without a level: the choice of characters, or still on the way in, where the lists are empty */ turn = (turn + 1) % 4;
        if (turn == 0) { if (minutes > 0) effects(c, minutes * 60); } else if (turn == 1) { if (agents) missions(); } else if (turn == 2) { if (money) purse(c); } else if (day) night();
    }
    static function effects(c:Object, before:Number):Void {
        var m:Object = memory(); var G:Object = _global.com.GameInterface; var now:Number = G.Utils.GetNormalTime != undefined ? G.Utils.GetNormalTime() : G.UtilsBase.GetNormalTime(); var L:Object = c.m_BuffList; var k:String;
        for (k in m.ends) if (L[k] == undefined) delete m.ends[k]; // ended, or ended by hand
        for (k in L) {
            var b:Object = L[k]; if (b.m_Hostile == true || String(b.m_CasterId) != m.who) continue; var end:Number = b.m_TotalTime / 1000; if (!(end > now)) continue;
            if (end - now >= LONG) { if (m.ends[k] !== end) m.ends[k] = end; continue; } // from now on it is a long one. New food: it may be said again
            if (m.ends[k] > 0 && end - now <= before) { m.ends[k] = 0; var s:String = plain(b.m_Name); if (s != "") { tell(s + " ends " + in_(end - now)); return; } } // the next one at the next look
        }
    }
    static function missions():Void {
        var m:Object = memory(); var A:Object = _global.com.GameInterface.AgentSystem; var a:Array = A.GetActiveMissions(); var s:String = ""; var n:Number = 0; if (!(a.length > 0)) return; /* nobody is out, or the list is not there yet after a teleport: then what was said stays said */
        for (var i:Number = 0; i < a.length; i++) { var id:Number = a[i].m_MissionId; if (!(id > 0) || A.IsMissionComplete(id) != true) continue; s += "," + id + ","; if (m.agents.indexOf("," + id + ",") < 0) n++; }
        if (s != m.agents) m.agents = s; if (n > 0) tell(n == 1 ? "An agent is back from a mission" : n + " agents are back from their missions");
    }
    static function purse(c:Object):Void {
        var i:Number; if (caps == undefined) { caps = []; var T:Object = _global.Enums.Token; var U:Object = _global.com.GameInterface.Utils; if (U.GetGameTweak == undefined) U = _global.com.GameInterface.UtilsBase; for (i = 0; i < MONEY.length; i++) { var t:Number = T["e_" + MONEY[i]]; var name:String = t == undefined ? "" : c.GetTokenCapTweakName(t); var cap:Number = name == undefined || name == "" ? 0 : Number(U.GetGameTweak(name)); if (cap > 0) caps.push([t, cap]); } return; }
        var said:Object = memory().said; for (i = 0; i < caps.length; i++) { var k:String = "t" + caps[i][0]; var v:Number = Number(c.GetTokens(caps[i][0])); var of:Number = caps[i][1]; if (said[k]) { if (v < of * LESS) said[k] = false; continue; } if (!(v >= of * NEAR)) continue; said[k] = true; tell(com.Utils.LDBFormat.LDBGetText("Tokens", "Token" + caps[i][0]) + (v >= of ? ": you cannot keep more, spend some" : ": nearly as much as you can keep")); return; }
    }
    static function night():Void {
        if (DistributedValue.GetDValue("ChallengeJournal_Allowed") == false) return; var d:Date = new Date(); var s:Number = Math.floor(d.getTime() / 1000) - HOUR * 3600; var left:Number = 86400 - s % 86400; if (left > DAY) return;
        var m:Object = memory(); var today:Number = Math.floor(s / 86400); if (m.day === today) return; m.day = today; tell("Daily challenges and login rewards start over " + in_(left));
    }
}
