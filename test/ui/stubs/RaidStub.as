// A fight as it is, for the scenes raid and raiddesk: a group of any size, and the signals of the client at the rate of a fight, in the steps themselves, so that no step waits for the test. How often each comes is a guess, except for the hits and the numbers of a fight of one (docs/client/uicode.md).
import com.GameInterface.Game.*; import com.GameInterface.*; import com.Utils.*;
class RaidStub {
  static var people:Number = 10; static var counts:Boolean = true; static var owed:Object; static var n:Number = 0; static var large:Boolean = true; static var PLACES:Array = [100, 101, 102, 103, 104, 105, 1000]; static var fighting:Boolean = false; static var last:Number = 2;
  // A second of it: cooldowns begun, "enough energy" and "near enough" told for a slot (mostly as it was), abilities used; the health of the enemy and yours; effects of the enemy and yours; another target; health of the others; something on cooldown in the bags
  static function rates():Object { var big:Boolean = people > 10; return {cool:6, ena:14, range:10, used:3, foe:60, me:6, effect:big ? 45 : 15, mine:3, aim:1, others:big ? 40 : 15, bag:.5, cast:.5}; }
  static function fire(a:Array):Void { var k:String = a[1];
    if (k == "start") { people = Number(a[2]); counts = a[3] != "plain"; large = SwlPadBar.inst != undefined; if (large) group(); if (a[3] != "plain") wrap(); }
    else if (k == "go") { owed = {}; n = 0; fighting = true; var m:MovieClip = _root.createEmptyMovieClip("raidbeat", 5995); m.onEnterFrame = step; }
    else if (k == "stop") { fighting = false; _root.raidbeat.removeMovieClip(); }
    else if (k == "friend") { PartyStub.start(["focus", a[2]]); }
    else if (k == "pointer") CharacterBase.aiming = a[2] != "1";
    else if (k == "map") { if (a[2] == "1") SwlPadBar.inst.map.appear(); else SwlPadBar.inst.map.close(); }
    else if (k == "quick") { for (var i:Number = 0; i < 3; i++) { var s:ShortcutData = new ShortcutData(); s.m_InventoryId = new ID32(2, 0); s.m_InventoryPos = i; Shortcut.m_ShortcutList[200 + i] = s; } } // the three quick items are filled
    else if (k == "effects") for (var e:Number = 0; e < Number(a[2]); e++) effect("2", 300 + e);
    else if (k == "cool") one("cool", Utils["GetGameTime"]());
    else if (k == "wear") { var I = com.GameInterface.Inventory; var it:Object = I.extra.pop(); var w:Object = SwlPadBar.inst.gadgets; var real:Function = w.GetItemAt; w.GetItemAt = function(p) { return p == 7 ? it : real.call(this, p); }; } // from the bag onto you, and no signal says so
    else if (k == "boxes") { var h:SwlPadBar = SwlPadBar.inst; var V:Object = Stage["visibleRect"]; var o:Array = []; var box:Function = function(n:String, m:MovieClip) { var q:Object = m.getBounds(_root); o.push(n + "=" + [q.xMin - V.x, q.yMin - V.y, q.xMax - V.x, q.yMax - V.y, m._parent._x - V.x, m._parent._y - V.y].join(",")); }; // where each part of the HUD stands
      var z:Number = h.bar._xscale / 100; o.push("bar=" + [h.bar._x - 284 * z - V.x, h.bar._y - 44 * z - V.y, h.bar._x + 284 * z - V.x, h.bar._y + 44 * z - V.y, h.bar._x - V.x, h.bar._y - V.y].join(",")); box("cast", h.cast.bars[0].back); box("casttarget", h.cast.bars[1].back); box("dodge", h.dodge.back); box("me", h.frames.me.back); box("foe", h.frames.foe.back); box("loot", h.gains.back); box("party", h.party.head.t); box("chat", h.log.ground); var t:Object = h.tracker.mc; var tz:Number = t._xscale / 100; o.push("quests=" + [t._x - 308 * tz - V.x, t._y - V.y, t._x - V.x, t._y + 60 * tz - V.y, t._x - V.x, t._y - V.y].join(",")); GameWindows.log("BOXES " + o.join(" ")); }
    else if (k == "move") { var L:Object = SwlPadBar.inst.screens[13]; for (var pi:Number = 0; pi < SwlPadLayout.PARTS.length; pi++) { var pp:Array = SwlPadLayout.PARTS[pi]; if (pp[2] != a[2]) continue; var mc:MovieClip = L.clip(pp); var x0:Number = mc._x; var y0:Number = mc._y; L.move(pp, Number(a[3]), Number(a[4])); GameWindows.log("STEPPED " + [mc._x - x0, mc._y - y0].join(",")); } } // as the D-pad and the mouse in the HUD layout
    else if (k == "pocketed") { var A:Object = SwlPadBar.inst.acts; var me:Number = A.me.GetInstance(); var T:Object = _global.Enums.InvType; GameWindows.log("POCKETS " + [A.pocket(new ID32(T.e_Type_GC_BackpackContainer, me)) === A.bag, A.pocket(new ID32(T.e_Type_GC_QuestContainer, me)) === A.quest, A.pocket(new ID32(T.e_Type_GC_BackpackContainer, me + 1)) !== A.bag].join(",")); }
    else if (k == "late") { // the client knows the name of a new target only three steps after it was chosen; a[3]: with a hit in every step. How many steps later do we show it?
      var who:FramesStub = FramesStub.of(a[2]); var P:SwlPadFrames = SwlPadBar.inst.frames; var hits:Boolean = a[3] == "1"; var name:String = who.d.name; who.d.name = ""; TargetingInterface.foe = new ID32(50000, Number(a[2])); FramesStub.of("77").SignalOffensiveTargetChanged.Emit(TargetingInterface.foe); var st:Number = 0; var w:MovieClip = _root.createEmptyMovieClip("latewatch", 5992);
      w.onEnterFrame = function() { st++; if (st == 4) who.d.name = name; if (hits) who.SignalStatChanged.Emit(1, 1); if (st > 4 && P.foe.called == name || st > 90) { GameWindows.log("LATE " + (st - 4)); delete this.onEnterFrame; } }; }
    else if (k == "wheels") { var M:Object = _global.Mouse; var add:Function = M.addListener; var less:Function = M.removeListener; wheels = 0; M.addListener = function(l) { if (l.onMouseWheel != undefined) RaidStub.wheels++; return add.call(M, l); }; M.removeListener = function(l) { var r = less.call(M, l); if (r && l.onMouseWheel != undefined) RaidStub.wheels--; return r; }; }
    else if (k == "wheeled") GameWindows.log("WHEELS " + wheels);
    else if (k == "keypad") { if (_root.keypad_1_ == undefined) _root.createEmptyMovieClip("keypad_1_", 5994); _root.keypad_1_._visible = a[2] == "1"; }
    else if (k == "walks") { var C:Object = SwlPadDeskGame; GameWindows.log("WALKS " + walks + "|" + SwlPadDesk.inst.focus); walks = 0; var seen:Object = C.walked; var c:MovieClip = _root.createEmptyMovieClip("walkcount", 5993); c.onEnterFrame = function() { if (C.walked != seen) { seen = C.walked; RaidStub.walks++; } }; }
    else if (k == "tell") { var F:Object = SwlPadBar.inst.frames.foe; GameWindows.log("RAID " + [F.name.text, F.kind, F.state.text, F.hp.t.text, F.list.length, SwlPadBar.inst.party.rows.length].join("|")); }
  }
  static var wheels:Number = 0; static var walks:Number = 0;
  static function group():Void {
    var T:Object = TeamInterface; var teams:Object = {}; var no:Number = 21; for (var t:Number = 0; t < people / 5; t++) { var m:Array = []; for (var i:Number = 0; i < 5; i++) m.push(t == 0 && i == 0 ? 77 : no++); teams["t" + t] = PartyStub.team(t + 1, m, m[0]); if (t == 0) T.team = teams.t0; if (counts) { Cost.ask(teams["t" + t], "GetTeamMemberID", "team.GetTeamMemberID"); Cost.ask(teams["t" + t], "IsTeamLeader", "team.IsTeamLeader"); } }
    for (var q:Number = 21; q < no; q++) { var c:Object = PartyStub.made["c" + q]; c.d.name = "Mate" + q; c.d.el.m_Name = c.d.name; }
    T.raid = {m_Teams:teams, IsRaidLeader:function(x) { return x.b == 77; }, IsRaidLeaderTeam:function(x) { return x.b == 1; }}; if (counts) { Cost.ask(T.raid, "IsRaidLeader", "raid.IsRaidLeader"); Cost.ask(T.raid, "IsRaidLeaderTeam", "raid.IsRaidLeaderTeam"); } T.SignalClientJoinedRaid.Emit(T.raid); PartyStub.windows();
  }
  static function wrap():Void { // whatever we ask the client, each way in once; what the stand-ins ask each other does not count
    var G:Object = _global.com.GameInterface; var L:Array = [[FramesStub.prototype, "Character"], [PartyStub.prototype, "Character"], [G.Game.Character.prototype, "Character"], [G.Game.Character, "Character"], [G.Game.CharacterBase, "Character"], [G.Game.TeamInterface, "TeamInterface"], [G.Inventory.prototype, "Inventory"], [G.DistributedValue, "DistributedValue"], [G.Nametags, "Nametags"], [G.Spell, "Spell"], [G.Utils, "Utils"], [G.ProjectUtils, "ProjectUtils"], [G.QuestsBase, "QuestsBase"], [_global.com.Utils.LDBFormat, "LDBFormat"]]; // not ID32: in the client that is ActionScript, too
    var skip:Object = {constructor:1, __constructor__:1, prototype:1, begin:1, of:1, clips:1, tell:1, start:1, windows:1, who:1, team:1, casting:1, SetDValue:1, log:1, lost:1, make:1, setup:1, CreateACGItemFromTemplate:1, toString:1};
    for (var i:Number = 0; i < L.length; i++) { var o:Object = L[i][0]; if (o == undefined) continue; _global.ASSetPropFlags(o, null, 0, 1); var K:Array = []; for (var k:String in o) if (typeof(o[k]) == "function" && skip[k] == undefined && o.hasOwnProperty(k) && k.substr(0, 2) != "__") K.push(k); for (var j:Number = 0; j < K.length; j++) Cost.ask(o, K[j], L[i][1] + "." + K[j]); }
  }
  static function effect(who:String, id:Number):Void { FramesStub.begin(["buff", who, String(id), id % 3 ? "1" : "0", String(1 + n % 4), String(8 + id % 9), id % 4 ? "21" : "77"]); }
  static function step():Void { // as many of each as are due
    n++; var R:Object = rates(); var t:Number = Utils["GetGameTime"](); for (var k:String in R) { owed[k] = (owed[k] == undefined ? 0 : owed[k]) + R[k] / 30; while (owed[k] >= 1) { owed[k]--; one(k, t); } }
  }
  static var turn:Object = {}; static function one(k:String, t:Number):Void {
    var i:Number = turn[k] = turn[k] == undefined ? 0 : turn[k] + 1; var p:Number = PLACES[i % PLACES.length]; var d:Object;
    if (k == "cool") Shortcut.SignalCooldownTime.Emit(p, t, t + 1 + i % 6, 1); else if (k == "ena") Shortcut.SignalShortcutEnabled.Emit(p, i % 10 > 1); else if (k == "range") Shortcut.SignalShortcutRangeEnabled.Emit(p, i % 20 > 2); else if (k == "used") Shortcut.SignalShortcutUsed.Emit(p);
    else if (k == "bag") { d = large ? SwlPadBar.inst.acts.bag : SwlPadDesk.inst.acts.bag; d.SignalItemCooldown.Emit(new ID32(2, 77), i % 3, 4); }
    else if (k == "aim") { if (i % 4 == 3) { last = last == 2 ? 1 : 2; TargetingInterface.foe = new ID32(50000, last); if (large) FramesStub.of("77").SignalOffensiveTargetChanged.Emit(TargetingInterface.foe); } } // every fourth time another one: a raid has one enemy and some small ones
    else if (!large) return;
    else if (k == "foe") { var f:FramesStub = FramesStub.of(String(last)); f.d.hp = f.d.hp > 500 ? f.d.hp - 37 : 24000; f.SignalStatChanged.Emit(_global.Enums.Stat.e_Health, 2); }
    else if (k == "me") { var y:FramesStub = FramesStub.of("77"); y.d.hp = 5000 + (i * 331) % 4000; y.SignalStatChanged.Emit(_global.Enums.Stat.e_Health, 2); }
    else if (k == "effect") effect(String(last), 300 + (i * 7) % 40); else if (k == "mine") effect("77", 200 + i % 6);
    else if (k == "others") { d = PartyStub.made["c" + (21 + (i * 7) % (people - 1))].d; d.hp = 2000 + (i * 577) % 7000; }
    else if (k == "cast") { var c:FramesStub = FramesStub.of(String(last)); if (i % 2) c.SignalCommandEnded.Emit(); else c.SignalCommandStarted.Emit("Something large", 0, true); Character.progress = (i % 10) / 10; }
  }
}
