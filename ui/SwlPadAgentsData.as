// The agents and their missions as our window needs them, read from the game. What costs Marks of Favour (hurrying a mission, healing an agent) is left to the game's own window.
import com.GameInterface.AgentSystem;
import com.GameInterface.LoreBase;
class SwlPadAgentsData {
    static var OPEN:Number = 10637; static var PLACES:Array = [10638, 10919, 10918]; static var STARS:Array = [0, 10632, 10633, 10634, 10635, 10636]; static var ABILITIES:Array = [10629, 10630, 10631]; // lore tags that open things, fixed numbers in the game's window too
    static var LEAST:Number = 33; static var URGENT:Number = 170; static var RARE:Number = 169; // the game's window sends nobody with a smaller chance, and neither may we: whether the server checks is not known
    static var DONE:Number = 0; static var GOING:Number = 1; static var FREE:Number = 2; static var MEMBERS:Number = 3; static var LOCKED:Number = 4; static var OFFER:Number = 5; static var SOON:Number = 6; // of a mission or its place
    static var READY:Number = 0; static var TIRED:Number = 1; static var AWAY:Number = 2; // of an agent
    static var COINS:Array = [["Intel", "e_Agent_Intel", 207], ["Supplies", "e_Agent_Supplies", 208], ["Assets", "e_Agent_Assets", 209], ["Shards", "e_Cash", 10]]; // the game's window leaves shards out, though missions have a price in them; ours shows it if there ever is one
    static var STATS:Array = ["Prowess", "Adaptability", "Ingenuity"]; static var mine:Array; static var odds:Object = {}; static var tops:Object = {}; static var counted:Number; static var count:Number = 0;

    static function reset():Void { mine = undefined; odds = {}; tops = {}; counted = undefined; }
    static function locked(tag:Number):Boolean { return tag > 0 && LoreBase.IsLocked(tag) == true; }
    static function open():Boolean { return !locked(OPEN) && !(com.GameInterface.Utils.GetGameTweak("AgentSystemDisable") > 0); }
    static function waiting():Number { // finished missions to collect; the main menu asks often, so remembered for a moment
        if (counted != undefined && getTimer() - counted < 1500) return count; counted = getTimer(); count = 0; if (!open()) return 0; var a:Array = AgentSystem.GetActiveMissions(); for (var i:Number = 0; i < a.length; i++) if (a[i].m_MissionId > 0 && AgentSystem.IsMissionComplete(a[i].m_MissionId) == true) count++; return count;
    }

    // ---- words and pictures ----
    static function ldb(k:String, other:String):String { return SwlPadGear.ldb("MiscGUI", k, other); }
    static function coinName(i:Number):String { var s:String = SwlPadIcon.coinName(COINS[i][2]); return s == "tokens" ? ["Intel", "Supplies", "Assets", "Shards"][i] : s; }
    static function stat(i:Number):String { return ldb("AgentSystem" + STATS[i], STATS[i]); }
    static function statPic(i:Number):String { return SwlPadIcon.ok("Icon_Stat_" + (i + 1)) ? "{Icon_Stat_" + (i + 1) + "}" : STATS[i].substr(0, 3); }
    static function trait(cat:Number):String { var s:String = SwlPadQuestData.plain(AgentSystem.GetTraitCategoryName(cat)); return s == "" ? "Trait " + cat : s; }
    static function traitPic(cat:Number):String { return SwlPadIcon.ok("Icon_Trait_" + cat) ? "{Icon_Trait_" + cat + "}" : trait(cat); }
    static function clock():String { return SwlPadIcon.ok("Icon_Clock") ? "{Icon_Clock} " : ""; }
    static function coins(a:Array):String { var o:Array = []; for (var i:Number = 0; i < COINS.length; i++) if (a[i] > 0) o.push(SwlPadIcon.coin(COINS[i][2]) + " " + SwlPadQuestData.number(a[i])); return o.join("    "); }
    static function have(i:Number):Number { var t:Number = _global.Enums.Token[COINS[i][1]]; var n:Number = SwlPadBar.inst.character.GetTokens(t == undefined ? COINS[i][2] : t); return n > 0 ? n : 0; }
    static function portrait(id:Number):com.Utils.ID32 { var t:Number = _global.Enums.RDBID.e_RDB_Res_AgentPortraits; return t == undefined || !(id > 0) ? undefined : new com.Utils.ID32(t, id); }
    static function items(a:Array):Array { var o:Array = []; for (var i:Number = 0; i < a.length; i++) { var it:Object = SwlPadDailyData.make(a[i]); if (it != undefined) o.push(it); } return o; }

    // ---- missions ----
    static function changed(o:Object, m:Object, k:String):Number { return o[k] != undefined ? o[k] : m[k]; } // the agent, his gear and membership may change duration, price and rewards
    static function price(m:Object, o:Object):Array { return [changed(o, m, "m_IntelCost"), changed(o, m, "m_SuppliesCost"), changed(o, m, "m_AssetsCost"), changed(o, m, "m_ShardsCost")]; }
    static function pay(m:Object, o:Object):Array { return [changed(o, m, "m_IntelReward"), changed(o, m, "m_SuppliesReward"), changed(o, m, "m_AssetsReward"), changed(o, m, "m_ShardsReward")]; }
    static function needs(m:Object):Array { return [m.m_Stat1Requirement, m.m_Stat2Requirement, m.m_Stat3Requirement]; }
    static function wants(m:Object):Array { var o:Array = []; var a:Array = m.m_BonusTraitCategories; for (var i:Number = 0; i < a.length; i++) if (a[i] > 0) o.push(a[i]); return o; }
    static function override(m:Object, agent:Number):Object { return agent > 0 ? AgentSystem.GetMissionOverride(m.m_MissionId, agent) : undefined; }
    static function total():Number { var n:Number = 1; for (var i:Number = 0; i < PLACES.length; i++) if (!locked(PLACES[i])) n++; return SwlPadQuestData.member() ? n + 1 : n; }
    static function free():Number { var a:Array = AgentSystem.GetActiveMissions(); return Math.max(0, total() - (a.length > 0 ? a.length : 0)); }
    static function entry(m:Object, state:Number):Object { return {id:"m" + m.m_MissionId, no:m.m_MissionId, m:m, name:SwlPadQuestData.plain(m.m_MissionName), state:state, end:0}; }
    static function running():Array { // the places for missions: finished, under way by time left, free, and those that are not open
        var o:Array = []; var a:Array = AgentSystem.GetActiveMissions(); var i:Number;
        for (i = 0; i < a.length; i++) { if (!(a[i].m_MissionId > 0)) continue; var over:Boolean = AgentSystem.IsMissionComplete(a[i].m_MissionId) == true; var e:Object = entry(a[i], over ? DONE : GOING); e.agent = AgentSystem.GetAgentOnMission(e.no); if (!over) e.end = AgentSystem.GetMissionCompleteTime(e.no); e.order = (over ? 0 : 1e12) + (e.end > 0 ? e.end : 0); o.push(e); }
        o.sortOn("order", Array.NUMERIC); var n:Number = total(); for (i = o.length; i < n; i++) o.push({id:"free" + i, state:FREE}); if (!SwlPadQuestData.member() && o.length < 5) o.push({id:"members", state:MEMBERS}); for (i = o.length; i < 5; i++) o.push({id:"locked" + i, state:LOCKED}); return o;
    }
    static function stars():Array { var o:Array = []; for (var i:Number = 0; i < STARS.length; i++) if (!locked(STARS[i])) o.push(i + 1); return o; }
    static function offers(star:Number):Array { var o:Array = []; var a:Array = AgentSystem.GetMissionsByStarRating(star); for (var i:Number = 0; i < a.length; i++) if (a[i].m_MissionId > 0) o.push(entry(a[i], OFFER)); else o.push({id:"soon" + i, state:SOON, end:a[i].m_ActiveDuration}); return o; } // without a number: a new one comes at that moment
    static function urgent(star:Number):Boolean { var a:Array = AgentSystem.GetMissionsByStarRating(star); for (var i:Number = 0; i < a.length; i++) if (a[i].m_Rarity == URGENT && a[i].m_MissionId > 0) return true; return false; }
    static function offered(no:Number, star:Number):Boolean { var a:Array = AgentSystem.GetMissionsByStarRating(star); for (var i:Number = 0; i < a.length; i++) if (a[i].m_MissionId == no) return true; return false; }
    static function report(e:Object):Object { // of a finished mission
        var r:Object = AgentSystem.GetMissionReport(e.no); if (r == undefined) return undefined; var L:Number = r.m_SuccessLevel; var xp:Number = r.m_NewXP - e.agent.m_XP;
        return {name:e.name, agent:e.agent, best:L == 3, good:L >= 2, word:L == 3 ? ldb("AgentSystem_Outstanding", "Outstanding success") : L == 2 ? ldb("AgentSystem_Success", "Success") : ldb("AgentSystem_Complete", "Completed"), text:SwlPadQuestData.plain(r.m_Text), more:SwlPadQuestData.plain(r.m_ConditionalText), xp:xp > 0 ? xp : 0, level:r.m_NewLevel, up:r.m_NewLevel > e.agent.m_Level, items:items(r.m_RewardArray), bonus:items(r.m_BonusRewardArray), coins:[r.m_IntelReward, r.m_SuppliesReward, r.m_AssetsReward, r.m_ShardsReward]};
    }

    // ---- agents ----
    static function agents():Array { // yours only, with what their gear adds
        if (mine.length > 0) return mine; mine = []; var a:Array = AgentSystem.GetAgents(); var home:Object = {}; var r:Array = AgentSystem.GetActiveMissions(); var i:Number; for (i = 0; i < r.length; i++) if (r[i].m_MissionId > 0) home["a" + AgentSystem.GetAgentOnMission(r[i].m_MissionId).m_AgentId] = AgentSystem.GetMissionCompleteTime(r[i].m_MissionId);
        for (i = 0; i < a.length; i++) if (AgentSystem.HasAgent(a[i].m_AgentId)) mine.push(person(a[i], home)); return mine;
    }
    static function known():Number { var n:Number = AgentSystem.GetAgents().length; return n > 0 ? n : 0; } // all there are in the game; 0 while its list has not come yet
    static function person(g:Object, home:Object):Object {
        var id:Number = g.m_AgentId; var o:Array = AgentSystem.GetAgentOverride(id); var c:Array = []; var t:Array = [[g.m_Trait1Category, g.m_Trait1], [g.m_Trait2Category, g.m_Trait2], [o[3], o[4]]]; for (var i:Number = 0; i < 3; i++) if (t[i][0] > 0) c.push({cat:t[i][0], no:t[i][1], gear:i == 2});
        var s:Number = AgentSystem.IsAgentOnMission(id) ? AWAY : AgentSystem.IsAgentFatigued(id) ? TIRED : READY; var own:Array = [g.m_Stat1, g.m_Stat2, g.m_Stat3];
        return {id:id, g:g, name:SwlPadQuestData.plain(g.m_Name), level:g.m_Level, stats:[o[0] > 0 ? o[0] : own[0], o[1] > 0 ? o[1] : own[1], o[2] > 0 ? o[2] : own[2]], own:own, traits:c, state:s, end:s == TIRED ? AgentSystem.GetAgentRecoverTime(id) : s == AWAY ? home["a" + id] : 0};
    }
    static function find(id:Number):Object { var a:Array = agents(); for (var i:Number = 0; i < a.length; i++) if (a[i].id == id) return a[i]; return undefined; }
    static function chance(no:Number, agent:Number):Number { var k:String = no + ":" + agent; if (odds[k] == undefined) { var n:Number = AgentSystem.GetSuccessChanceForAgent(agent, no); odds[k] = n > 0 ? n : 0; } return odds[k]; }
    static function bonus(m:Object, p:Object):Boolean { // do his traits earn the extra reward? As the game's window tells it
        var w:Array = wants(m); for (var i:Number = 0; i < w.length; i++) if (!knows(p, w[i])) return false; return w.length > 0;
    }
    static function knows(p:Object, cat:Number):Boolean { for (var j:Number = 0; j < p.traits.length; j++) if (p.traits[j].cat == cat) return true; return false; }
    static function top(no:Number):Number { return tops["m" + no]; } // the best chance among those who could go now; undefined until rate() has been there
    static function rate(no:Number):Void { var a:Array = agents(); var n:Number = 0; for (var i:Number = 0; i < a.length; i++) if (a[i].state == READY) n = Math.max(n, chance(no, a[i].id)); tops["m" + no] = n; } // slow with many agents: one mission at a time
    static function fitting(m:Object):Array { // everybody for this mission, whoever can go first, then by the game's chance
        var a:Array = agents(); var o:Array = []; for (var i:Number = 0; i < a.length; i++) { a[i].chance = chance(m.m_MissionId, a[i].id); a[i].bonus = bonus(m, a[i]); o.push(a[i]); }
        o.sort(function(p:Object, q:Object):Number { return p.state != q.state ? p.state - q.state : p.chance != q.chance ? q.chance - p.chance : p.bonus != q.bonus ? (p.bonus ? -1 : 1) : p.level != q.level ? q.level - p.level : p.id - q.id; }); return o;
    }
    static function sorted(by:Number):Array { // 0 level, 1 name, 2 to 4 one of the three values
        var o:Array = agents().slice(); o.sort(function(p:Object, q:Object):Number { if (by != 1) { var d:Number = by == 0 ? q.level - p.level : q.stats[by - 2] - p.stats[by - 2]; if (d) return d; } return p.name < q.name ? -1 : p.name > q.name ? 1 : p.id - q.id; }); return o;
    }
    static function refusal(e:Object, p:Object, o:Object):String { // why this agent cannot go, "" if he can
        if (AgentSystem.IsMissionActive(e.no) == true) return "This mission is already under way."; if (!offered(e.no, e.m.m_StarRating)) return "This mission is no longer offered.";
        if (AgentSystem.IsAgentOnMission(p.id)) return p.name + " is on another mission."; if (AgentSystem.IsAgentFatigued(p.id)) return p.name + " still has to recover."; if (free() < 1) return "All places are taken. Collect a finished mission first, or wait for one.";
        if (!(chance(e.no, p.id) >= LEAST)) return "The game asks for a chance of at least " + LEAST + "%."; var c:Array = price(e.m, o); for (var i:Number = 0; i < c.length; i++) if (c[i] > have(i)) return "Not enough: it takes " + SwlPadQuestData.number(c[i]) + " " + coinName(i) + ", you have " + SwlPadQuestData.number(have(i)) + "."; return "";
    }

    // ---- gear and abilities ----
    static function gearOf(id:Number):Object { var it:Object = AgentSystem.GetItemOnAgent(id); return it.m_Name == undefined || it.m_Name == "" ? undefined : it; }
    static function store():Object { var t:Number = _global.Enums.InvType.e_Type_GC_AgentEquipmentInventory; return t == undefined ? undefined : new com.GameInterface.Inventory(new com.Utils.ID32(t, SwlPadBar.inst.me.GetInstance())); } // the agents' own bag
    static function gear():Array { // what could be worn: from the agents' own bag, and from yours
        var o:Array = []; var T:Number = _global.Enums.ItemType.e_Type_GC_Item_TSW_AgentEquipment; var from:Array = [store(), SwlPadBar.inst.bag];
        for (var b:Number = 0; b < 2; b++) { var n:Number = from[b].GetMaxItems(); for (var i:Number = 0; i < n; i++) { var it:Object = from[b].GetItemAt(i); if (it.m_Name == undefined || (b == 1 && (T == undefined || it.m_RealType != T))) continue; o.push({id:b + ":" + i, inv:from[b], at:i, it:it, name:it.m_Name, icon:SwlPadBar.path(it.m_Icon), colour:SwlPadQuests.colour(it), value:b ? "in your bag" : ""}); } } return o;
    }
    static function ability(i:Number):Object { // {open, agent (who lends it)} of one of the three places
        if (locked(ABILITIES[0]) || locked(ABILITIES[i])) return {open:false}; return {open:true, agent:AgentSystem.GetPassiveInSlot(i) > 0 ? AgentSystem.GetAgentForPassiveSlot(i) : undefined};
    }
    static function talent(g:Object):Object { // {name, text}: the ability an agent can lend you
        if (!(g.m_BonusBuffID > 0)) return undefined; var d:Object = _global.com.GameInterface.Tooltip.TooltipDataProvider.GetBuffTooltip(g.m_BonusBuffID, SwlPadBar.inst.me); var n:String = SwlPadQuestData.plain(d.m_Title); return n == "" ? undefined : {name:n, text:SwlPadQuestData.plain(d.m_Descriptions[0]).split("\n").join(" ")};
    }
}
