// The group finder as our window needs it, read fresh from the game: what there is to queue for, what stands in the way, the queue itself, and what starts over when.
import com.GameInterface.DistributedValue;
class SwlPadGroupData {
    static var NONE:Number = 0; static var JOINING:Number = 1; static var QUEUED:Number = 2; static var ACTIVE:Number = 3; static var DUNGEONS:Number = 0; static var RAIDS:Number = 1; static var SCENARIOS:Number = 2; static var PVP:Number = 3;
    static var MATCH:Number = 5830; static var ROLES:Array = ["Tank", "Damage", "Heal"]; static var ROLE_NAMES:Array = ["Tank", "Damage", "Healer"]; // MATCH: the only PvP field left, queued for in another system than the rest
    static var DOORS:Object = {p3030:5040, p3040:5140, p3050:5170, p3090:5080, p3100:5150, p3120:5190, p3130:5160, p3140:5000}; // zone and the one dungeon whose door is there, as in the game's Waypoints/PF<zone>.xml
    static var STORY_LOCK:Number = 7961764; static var ELITE_LOCK:Number = 9125207; static var AGARTHA_LOCK:Number = 9455536; // buffs that say a raid's loot has been taken; the game's own windows have the same fixed numbers
    static var pvp:Boolean = false; static var since:Number = 0; static var asked:Number = 0; static var wanted:Object = {}; static var linked:Boolean = false; static var begun:Boolean = false; static var note:String = "";
    static function F():Object { return _global.com.GameInterface.GroupFinder; }
    static function P():Object { return _global.com.GameInterface.PvPMinigame.PvPMinigame; }
    static function T():Object { return _global.com.GameInterface.Game.TeamInterface; }
    static function me():Object { return _global.com.GameInterface.Game.Character.GetClientCharacter(); }
    static function word(c:String, k:String, other:String):String { var s:String = SwlPadQuestData.plain(_global.com.Utils.LDBFormat.LDBGetText(c, k)); return s == "" ? other : s; }

    static var ear:Object = new Object(); // whom the signals belong to. Never the class itself: the game only keeps weak references, cannot keep one to a class, and dies when it then calls our function for nobody
    // ---- the queue ----
    static function link():Void { // once the game's classes are there
        if (linked || F().SignalClientJoinedGroupFinder == undefined) return; linked = true; signals(true); if (P().RequestIsInMatchMaking != undefined) P().RequestIsInMatchMaking();
    }
    static function signals(v:Boolean):Void {
        var D:Object = SwlPadGroupData; var a:Array = [[F().SignalClientJoinedGroupFinder, D.joined], [F().SignalClientLeftGroupFinder, D.left], [F().SignalClientStartedGroupFinderActivity, D.started], [F().SignalNeededRolesUpdated, D.needs], [P().SignalYouAreInMatchMaking, D.matched], [P().SignalNoLongerInMatchMaking, D.unmatched]];
        for (var i:Number = 0; i < a.length; i++) if (a[i][0] != undefined) { if (v) a[i][0].Connect(a[i][1], ear); else a[i][0].Disconnect(a[i][1], ear); }
    }
    static function unlink():Void { if (linked) signals(false); linked = false; }
    static function joined():Void { if (since == 0) since = getTimer(); asked = 0; }
    static function left():Void { if (asked > 0 && F().IsClientActive() != true) note = "The game did not take the sign-up."; if (!pvp) since = 0; asked = 0; }
    static function started():Void { begun = true; left(); } // begun: the choice in our window is over
    static function matched():Void { pvp = true; joined(); }
    static function unmatched():Void { pvp = false; if (F().IsClientSignedUp() != true) since = 0; }
    static function needs(a:Array):Void { for (var i:Number = 0; i + 1 < a.length; i += 2) wanted["q" + a[i]] = a[i + 1]; } // queue, role, queue, role
    static function signed():Boolean { return F().IsClientSignedUp() == true; }
    static function inMatch():Boolean { return me().GetPlayfieldID() == MATCH; }
    static function state():Number { return F().IsClientActive() == true || P().InPvPPlayfield() == true || inMatch() ? ACTIVE : signed() || pvp ? QUEUED : asked > 0 ? JOINING : NONE; }
    static function waited():String { return since > 0 ? SwlPadQuestData.span(Math.floor((getTimer() - since) / 1000)) : ""; } // the game does not say; counted from when we saw it begin
    static function brief():String { if (SwlPadCfg.num("Settings.OurGroups") == 0 || state() != QUEUED) return "Group finder"; var t:String = waited(); return "In the queue" + (t == "" ? "" : "  " + t); } // for the main menu
    static function join(a:Array, own:Boolean):Void { // as the game's button: the PvP field goes one way, everything else another
        var q:Array = []; note = ""; for (var i:Number = 0; i < a.length; i++) { if (a[i] != MATCH) { q.push(a[i]); continue; } var C:Object = _global.Enums.Class; P().SignUpForMinigame(MATCH, C.e_Damage + C.e_Tank + C.e_Heal, false, true); SwlPadSound.game(me(), "PvP_sign_in"); }
        if (q.length) F().SignUp(q, own); asked = getTimer();
    }
    static function leave():Void { F().ClearSignUp(); P().LeaveMatch(); P().RemoveFromMatchMaking(MATCH); asked = 0; }

    // ---- roles, kept where the game's own window keeps them ----
    static function module():Object { return _global.com.GameInterface.GUIModuleIF.FindModuleIF("GroupFinder"); }
    static function config():Object { var a:Object = module().LoadConfig(); if (a != undefined) return a; var A:Function = _global.com.Utils.Archive; return A == undefined ? undefined : new A(); }
    static function roleId(i:Number):Number { return _global.Enums.LFGRoles["e_Role" + ROLES[i]]; }
    static function roles():Array { // which of the three are chosen
        var a:Array = signed() ? F().GetRolesSignedUp() : config().FindEntryArray("SelectedRoles"); var o:Array = [false, false, false]; for (var i:Number = 0; i < a.length; i++) for (var k:Number = 0; k < 3; k++) if (a[i] == roleId(k)) o[k] = true; return o;
    }
    static function keepRoles(r:Array):Boolean { // where that window was stays in there too
        var a:Object = config(); var m:Object = module(); if (a == undefined || m == undefined) return false; a.DeleteEntry("SelectedRoles"); for (var i:Number = 0; i < 3; i++) if (r[i]) a.AddEntry("SelectedRoles", roleId(i)); m.StoreConfig(a); var b:Array = roles(); return b[0] == r[0] && b[1] == r[1] && b[2] == r[2];
    }

    // ---- what there is ----
    static function range(o:Array, key:String, from:Number, to:Number, image:Number, lock:Number):Array {
        var Q:Object = _global.Enums.LFGQueues; for (var i:Number = from; i <= to; i++) { var id:Number = Q[key + i]; if (id != undefined) o.push(entry(id, word("GroupSearchGUI", "QueueName_" + id, "Number " + i), image, true, lock)); } return o;
    }
    static function entry(id:Number, name:String, image:Number, elite:Boolean, lock:Number):Object { return {id:id, name:name, image:image, elite:elite, lock:lock}; }
    static function eliteOpen():Boolean { return _global.com.GameInterface.LookingForGroup.CanCharacterJoinEliteDungeons() != false; }
    static function story():Array {
        var o:Array = []; var a:Array = F().m_DungeonPlayfields; var d:Number = _global.Enums.LFGDifficulty.e_Mode_Normal; for (var i:Number = 0; i < a.length; i++) { var p:Object = a[i]; if (p.HasDifficultyMode(d) != true || p.m_Queues[d] == undefined) continue; var n:String = word("Playfieldnames", p.m_InstanceId, ""); var e:Object = entry(p.m_Queues[d], n != "" ? n : p.m_Name, p.m_Image, false); e.place = p.m_InstanceId; o.push(e); } return o;
    }
    static function sections(tab:Number):Array { // [{name, items}], the same lists as in the game's window. of and brief: a long name in two parts, for the row of kinds
        var Q:Object = _global.Enums.LFGQueues; if (tab == DUNGEONS) return [{name:word("GroupSearchGUI", "normalDifficulty", "Story"), items:story()}, {name:word("GroupSearchGUI", "eliteHeader", "Elite"), items:range([], "e_EliteRandomDungeon", 1, 7, 9136837)}];
        if (tab == RAIDS) { var o:Array = []; var a:Array = ["Story", "Elite1", "Elite5", "Elite10", "Elite17"]; for (var i:Number = 0; i < a.length; i++) { var id:Number = Q["e_NYRaid" + a[i]]; if (id != undefined) o.push(entry(id, word("GroupSearchGUI", "QueueName_" + id, "New York, " + a[i]), 9334501, true, i == 0 ? STORY_LOCK : i < 4 ? ELITE_LOCK : undefined)); } return [{name:word("GroupSearchGUI", "NYR", "New York"), items:o}]; }
        if (tab == PVP) return [{name:"PvP", items:[entry(MATCH, word("Playfieldnames", String(MATCH), "Shambala"), 9300216, false)]}];
        var s:String = word("GroupSearchGUI", "SeekAndPreserve", "Seek and Preserve"); var d_:String = word("GroupSearchGUI", "OccultDefence", "Occult Defence"); var G:Number = 9306829;
        return [{name:s + ", alone", of:s, brief:"alone", items:range([], "e_ScenarioSoloElite", 1, 17, G)}, {name:s + ", two players", of:s, brief:"two", items:range([], "e_ScenarioDuoElite", 1, 17, G)}, {name:d_ + ", alone", of:d_, brief:"alone", items:range([], "e_ScenarioOccultDefenceSolo", 1, 17, G)}, {name:d_ + ", group", of:d_, brief:"group", items:range([], "e_ScenarioOccultDefenceGroup", 1, 17, G)}];
    }
    static function waits():Array { // what we are queued for
        var a:Array = signed() ? F().GetQueuesSignedUp() : []; var o:Array = pvp ? [word("Playfieldnames", String(MATCH), "Shambala")] : []; var s:Array = story(); for (var i:Number = 0; i < a.length; i++) { var n:String = word("GroupSearchGUI", "QueueName_" + a[i], ""); for (var k:Number = 0; k < s.length; k++) if (s[k].id == a[i]) n = s[k].name; if (n != "") o.push(n); } return o;
    }
    static function about(e:Object):String { return e.id == MATCH ? word("GroupSearchGUI", "QueueDescription_" + MATCH, "Two sides fight for the field.") : word("GroupSearchGUI", "QueueDescription_" + e.id, ""); }

    // ---- what stands in the way. "" if nothing does; the words are the game's where it has some ----
    static function why(e:Object, tab:Number, own:Boolean):String {
        if (tab != RAIDS && T().GetClientRaidInfo() != undefined) return word("GroupSearchGUI", "ErrorInRaid", "Not while you are in a raid.");
        if (e.elite && !eliteOpen()) return word("GroupSearchGUI", "ErrorEliteLocked", "Elite is not open to you yet.");
        if (e.id == MATCH) return P().CanSignUpForMinigame(MATCH) == true ? "" : word("GroupSearchGUI", "PvPLocked", "PvP is not open to you yet.");
        return SwlPadQuestData.plain(F().CheckQueueRequirements(e.id, own));
    }
    static function facts(e:Object, tab:Number, own:Boolean):Object { // {no, turn}: turn: only "Own group only" stands in the way, the other way round it is open
        var no:String = why(e, tab, own); return {no:no, turn:no != "" && e.id != MATCH && why(e, tab, !own) == ""};
    }
    static function leads():Boolean { return !(T().GetClientRaidInfo() != undefined && T().IsClientRaidLeader() != true) && !(T().GetClientTeamInfo() != undefined && T().IsClientTeamLeader() != true); }
    static function blocked():String { // nothing at all can be joined now
        if (DistributedValue.GetDValue("groupFinder_readyPrompt", false) == true) return "The game is asking whether you are ready."; if (!leads()) return word("GroupSearchGUI", "ErrorNotLeader", "Only the leader of your group can do this.");
        if (me().IsDead() == true || me().IsGhosting() == true) return "Not while you are dead."; return "";
    }
    static function need(e:Object):String { for (var i:Number = 0; i < 3; i++) if (wanted["q" + e.id] != undefined && wanted["q" + e.id] == roleId(i)) return ROLE_NAMES[i]; return ""; }

    // ---- keys and lockouts ----
    static function lock(buff:Number):Object { // {on_, left}: left in seconds, 0 if the game gives no time
        var b:Object = me().m_InvisibleBuffList[buff]; if (buff == undefined || b == undefined) return {on_:false, left:0}; var s:Number = b.m_TotalTime / 1000 - SwlPadCfg.lib("Utils", "GetNormalTime").GetNormalTime(); return {on_:true, left:s > 0 ? s : 0};
    }
    static function keys(kind:String):Object { // {name, have, most, coin}
        var id:Number = _global.Enums.Token["e_" + kind + "_Key"]; if (id == undefined) return undefined; var U:Object = SwlPadCfg.lib("Utils", "GetGameTweak"); var most:Number = Number(U.GetGameTweak("Max" + kind + "Keys")); if (SwlPadQuestData.member()) most += Number(U.GetGameTweak("SubscriberBonus" + kind + "Keys"));
        return {name:word("Tokens", "Token" + id, kind + " keys"), have:Number(me().GetTokens(id)), most:most > 0 ? most : 0, coin:id};
    }
    static function keyText(k:Object):String { return k.have + (k.most > 0 ? " of " + k.most : ""); }
    static function timers():Array { // rows for a list
        var o:Array = []; var day:String = SwlPadQuestData.span(SwlPadDailyData.left()); var i:Number;
        var K:Array = ["Dungeon", "Scenario", "Lair"]; for (i = 0; i < 3; i++) { var k:Object = keys(K[i]); if (k != undefined) o.push({id:K[i], name:k.name, value:keyText(k) + " left", vcolour:k.have > 0 ? SwlPadArt.GOOD : SwlPadArt.BAD}); }
        o.push({id:"keys", name:word("MiscGUI", "LockoutTimers_KeyReset", "New keys"), value:"in " + day}); 
        var B:Array = [[STORY_LOCK, "New York raid, story"], [ELITE_LOCK, "New York raid, elite"], [AGARTHA_LOCK, "Dark Agartha"]]; for (i = 0; i < 3; i++) { var l:Object = lock(B[i][0]); var n:String = SwlPadQuestData.plain(_global.com.GameInterface.SpellBase.GetBuffData(B[i][0]).m_Name); o.push({id:"b" + i, name:n == "" ? B[i][1] : n, value:!l.on_ ? "available" : l.left > 0 ? "again in " + SwlPadQuestData.span(l.left) : "taken", vcolour:l.on_ ? SwlPadArt.BAD : SwlPadArt.GOOD}); }
        o.push({id:"daily", name:word("MiscGUI", "LockoutTimers_ChallengeReset", "New challenges"), value:"in " + day}, {id:"login", name:word("MiscGUI", "LockoutTimers_LoginRewards", "Next login reward"), value:"in " + day}); return o;
    }
}
