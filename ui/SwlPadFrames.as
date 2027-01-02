// Your health and your target's, each above one half of the hotbar, with effects and their time left, and the experience line below it, in place of the game's own three displays.
// The game's signals only leave a mark; whatever is marked is read once in the next frame, and only what differs is drawn. See docs/hud.md.
import com.GameInterface.Game.*; import com.Utils.ID32;
class SwlPadFrames {
    static var W:Number = 290; static var H:Number = 20; static var ICON:Number = 26; static var STEP:Number = 29; static var FIT:Number = 10; static var TITLE:Number = 22; static var LINE:Number = 568;
    static var SCREEN:Number = 75; static var PARTS:Array = ["Health", "Target", "Xp"]; static var CLIPS:Array = ["playerinfo", "targetinfo", "xpbar"]; static var RESCAN:Number = 15; // SCREEN: only the UI knows this number, the DLL goes on with the one it opened. CLIPS: the game's displays, in the order you, target, experience
    static var LIFE:Array = [0x2E9A52, 0xB89A2A, 0xB8372C]; static var LOW:Number = 0xD0402F; static var BARRIER:Number = 0x6E9FD0; static var NAMES:Array = [0x7DE8A8, 0xFFF07B, 0xFF8478, 0x9FC7FF]; static var SHIELDS:Array = [0xFF7AD8, 0x4FE3FF, 0xFF5A4A]; // friend, neutral, enemy, another player
    static var RINGS:Array = [0xD2D2D2, 0xFF5A4C, 0xFFFFFF]; static var XP:Number = 0xE3BE5A;  // rings: helpful, harmful, harmful and yours (white, as gold is the cursor)
    var mc:MovieClip; var host:SwlPadBar; var all:Array; var me:Object; var foe:Object; var line:MovieClip; var fill:MovieClip; var gone:Array; var trying:Boolean; var open:Boolean; var sel:Object; var tip:Object; var tipped:Number; var pill:MovieClip; var name:TextField; var help:SwlPadHint; var pick:MovieClip; var looking:Boolean; var friend:Boolean; var ratio:Number; var used:Array; var sure:SwlPadSure; var reads:Number; var draws:Number; var points:SwlPadPoints; var known:Boolean; var calm:Boolean; var lain:Array; var gauges:SwlPadGauges; // calm: HUD.RestHidden; lain: which of the game's two displays rest; known: the experience could be read
    function SwlPadFrames(m:MovieClip, b:SwlPadBar) {
        mc = m; host = b; gone = [com.GameInterface.DistributedValue.GetDValue("player_info") == true, com.GameInterface.DistributedValue.GetDValue("target_info") == true, false]; /* an earlier one of us may have left them hidden */ used = [false, false, false]; trying = open = friend = false; looking = true; calm = false; lain = [false, false]; ratio = -1; reads = draws = 0; line = SwlPadArt.clip(mc, "line"); line._visible = false;
        SwlPadArt.box(line, -LINE / 2 - 1, -1, LINE + 2, 6, 2, SwlPadArt.GROUND, 75); fill = SwlPadArt.clip(line, "fill"); fill._x = -LINE / 2; SwlPadArt.box(fill, 0, 0, LINE, 4, 0, XP, 100); var cuts:MovieClip = SwlPadArt.clip(line, "cuts"); for (var i:Number = 1; i < 10; i++) SwlPadArt.box(cuts, -LINE / 2 + i * LINE / 10 - .5, 0, 1, 4, 0, SwlPadArt.GROUND, 70);
        points = new SwlPadPoints(mc); known = false; me = make(0); foe = make(1); all = [me, foe]; pill = SwlPadArt.clip(mc, "pill"); pill._visible = false; SwlPadArt.glass(pill, -260, 0, 520, 56, 6, 97); name = SwlPadArt.text(pill, "name", -250, 4, 500, 15, "center", true, SwlPadArt.TEXT); help = new SwlPadHint(pill, "help", -250, 28, 500, 13, "center", false, SwlPadArt.SOFT); sure = new SwlPadSure(pill, "sure", -254, 26, 508);
        pick = SwlPadArt.clip(mc, "pick"); pick._visible = false; SwlPadArt.ring(pick, -3, -3, ICON + 6, ICON + 6, 6, 3, SwlPadArt.GOLD, 100); SwlPadCfg.lib("Character", "SignalClientCharacterAlive").SignalClientCharacterAlive.Connect(alive, this); gauges = new SwlPadGauges(b);
    }
    function stop():Void { gauges.stop(); SwlPadCfg.lib("Character", "SignalClientCharacterAlive").SignalClientCharacterAlive.Disconnect(alive, this); hideTip(); follow(me, undefined, "", undefined); follow(foe, undefined, "", undefined); gone = [false, false, false]; game(true); } // the game's own displays stay as they are: for a scene the client unloads us but only hides those two, so what we show here stands in the picture
    function alive():Void { me.id = foe.id = ""; looking = true; } // the game makes new characters after a zone change or a death
    static function now():Number { var G:Object = _global.com.GameInterface; return G.Utils.GetNormalTime != undefined ? G.Utils.GetNormalTime() : G.UtilsBase.GetNormalTime(); } // what the end of an effect is measured in
    function apply():Void {
        if (SwlPadCfg.values["Health.X"] == undefined) { SwlPadCfg.change("Health.X", SwlPadCfg.def("Health.X")); room("Cast"); room("CastTarget"); host.cast.apply(); } // the first time: cast bars standing where these displays now are make room, others stay where the player put them
        for (var u:Number = 0; u < 3; u++) used[u] = SwlPadCfg.num(PARTS[u] + ".Show") != 0; calm = SwlPadCfg.num("HUD.RestHidden") != 0; var v:Object = Stage["visibleRect"]; for (var i:Number = 0; i < 2; i++) { var f:Object = all[i]; var p:String = PARTS[i]; f.mc._x = v.x + v.width / 2 + SwlPadCfg.at(p + ".X"); f.mc._y = v.y + v.height + SwlPadCfg.at(p + ".Y"); f.mc._xscale = f.mc._yscale = SwlPadCfg.size(p); SwlPadPlaces.inside(f.mc, -W / 2, i ? -TITLE : 0, W, H + (i ? TITLE : 0)); f.fresh = f.turned = true; }
        var k:Number = SwlPadCfg.size("Bar") / 100; var z:Number = SwlPadCfg.whole(); line._x = v.x + v.width / 2 + SwlPadCfg.at("Bar.X"); line._y = v.y + v.height + SwlPadCfg.at("Bar.Y") + (SwlPadBar.TALL / 2 + 6) * k; line._xscale = 100 * k; SwlPadPlaces.inside(line, -SwlPadBar.WIDE / 2, -SwlPadBar.TALL - 6, SwlPadBar.WIDE, SwlPadBar.TALL); /* with the hotbar */ line._visible = used[2] && ratio >= 0; below(); points.due = true; pill._x = v.x + v.width / 2; pill._xscale = pill._yscale = 100 * z; pill._y = Math.min(v.y + v.height - 60 * z, me.mc._y + 30 * z); looking = true; gauges.fit();
    }
    static function room(p:String):Void { if (Math.abs(SwlPadCfg.num(p + ".X")) > 445 || SwlPadCfg.num(p + ".Y") < -330) return; SwlPadCfg.change(p + ".X", SwlPadCfg.def(p + ".X")); SwlPadCfg.change(p + ".Y", SwlPadCfg.def(p + ".Y")); } // half of both displays and of the bar; their effects and one bar above them

    // ---- the game's own displays: only made invisible, so nothing is saved and they are there again without us ----
    function game(v:Boolean):Void { // every frame, as the client shows them again by itself
        for (var i:Number = 0; i < 3; i++) { var c:MovieClip = _root[CLIPS[i]]; if (c == undefined) continue; if (!v && used[i]) { if (c._visible) { c._visible = false; gone[i] = true; } } else if (gone[i]) { gone[i] = false; c._visible = true; } if (i < 2 && (calm || lain[i])) { var b:Object = c["m_Buffs"]; var still:Boolean = calm && !v && used[i] && c["m_EditModeMask"]._visible != true; if (b._parent != undefined && still != (b.swlrests == true)) lie(c, b, still); lain[i] = still; } }
        var d:MovieClip = _root["teamgui"]["m_DefensiveTargetClip"]; if (d == undefined) return; if (!v && foe.friendly && foe.mc._visible) { if (d._visible) { d._visible = false; friend = true; } } else if (friend) { friend = false; if (v || !host.party.hid || !host.party.has(d["GetID"]())) d._visible = true; } // its small window for a friend you chose
    }

    // Unseen, both go on with their effects: a timer for each that ends, which comes in every step and puts a text together, and with another target all of them anew. While ours stand there instead they are empty (HUD.RestHidden).
    // That is what SetCharacter() of the display's own list does without a character. Another target, a new start after death or the game's setting for effects would fill the list again, so that call is another one of its own meanwhile, which only counts: nothing of ours is left in the client if we go without a word. A list made anew has no mark and is emptied in our next step.
    // Given back it has the effects of whoever the display shows by then, as when the game itself fills it. While the game's displays are being arranged they are as always.
    static function lie(c:MovieClip, b:Object, v:Boolean):Void {
        if (v) { b.SetCharacter(undefined); b.SetCharacter = b.GetBuffCount; b.swlrests = true; return; }
        delete b.SetCharacter; delete b.swlrests; var id:Object = c["m_Dynel"].GetID(); b.SetCharacter(id != undefined && id.GetType() == _global.Enums.TypeID.e_Type_GC_Character ? Character.GetCharacter(ID32(id)) : undefined);
    }

    // ---- building ----
    static function twice(p:MovieClip, n:String, x:Number, y:Number, w:Number, size:Number, align:String, col:Number):Object { return new SwlPadEdge(p, n, x, y, w, size, align, true, col); } // readable on any colour without a filter
    static function write(o:Object, s:String):Void { o.text = s; }
    function make(n:Number):Object {
        var m:MovieClip = SwlPadArt.clip(mc, PARTS[n]); var L:Number = -W / 2; var up:Number = n ? TITLE : 0; var f:Object = {n:n, mc:m, id:"", icons:[], list:[], first:0, part:0, ghost:0, fresh:true, turned:true, shown:false}; m._visible = false;
        f.back = SwlPadArt.clip(m, "back"); SwlPadArt.box(f.back, L, -up, W, H + up, 5, SwlPadArt.GROUND, 100); f.back._alpha = 80; f.trail = SwlPadParty.plain(m, "trail", L + 2, 2, W - 4, H - 4, SwlPadArt.LINE, 75); f.life = []; for (var i:Number = 0; i < 4; i++) { var c:MovieClip = SwlPadParty.plain(m, "life" + i, L + 2, 2, W - 4, H - 4, i < 3 ? LIFE[i] : LOW, 100); SwlPadArt.box(c, 0, 0, W - 4, 5, 0, 0xFFFFFF, 14); c._visible = false; f.life.push(c); }
        f.extra = SwlPadParty.plain(m, "extra", L + 2, 2, W - 4, H - 4, BARRIER, 100); f.shield = SwlPadParty.plain(m, "shield", L + 2, 0, W - 4, 3, 0xFFFFFF, 100); f.dots = SwlPadArt.clip(m, "dots"); f.hp = twice(m, "hp", L + 6, 0, 180, 14, "left", 0xFFFFFF); f.more = twice(m, "more", L + W - 136, 0, 130, 14, "right", SwlPadArt.TEXT);
        if (n) { f.sign = SwlPadArt.clip(m, "sign"); f.rank = SwlPadArt.text(m, "rank", 0, -TITLE + 1, 60, 13, "left", false, SwlPadArt.SOFT); f.name = SwlPadArt.text(m, "name", 0, -TITLE, W, 14, "left", true, 0xFFFFFF); f.state = SwlPadArt.text(m, "state", L + W - 104, -TITLE + 1, 100, 13, "right", false, SwlPadArt.SOFT); }
        f.row = SwlPadArt.clip(m, "row"); f.row._x = L; f.row._y = -up - 5 - ICON - 16; f.rest = twice(f.row, "rest", (FIT - 1) * STEP - 2, 4, 34, 14, "left", 0xFFFFFF); return f;
    }

    // ---- whom ----
    function follow(f:Object, c:Object, id:String, key:ID32):Void {
        var o:Object = f.who; if (o != undefined) { o.SignalStatChanged.Disconnect(f.stat, f); o.SignalBuffAdded.Disconnect(f.buff, f); o.SignalBuffUpdated.Disconnect(f.buff, f); o.SignalBuffRemoved.Disconnect(f.buff, f); if (f == me) { o.SignalOffensiveTargetChanged.Disconnect(f.aim, f); o.SignalDefensiveTargetChanged.Disconnect(f.aim, f); } }
        f.who = c; f.id = id; f.key = key; f.snap = f.anew = true; f.from = host.tick; f.first = 0; f.fresh = f.turned = true; if (f == me) points.due = true; if (c == undefined) return; var self:SwlPadFrames = this; if (f.stat == undefined) { f.stat = function(which) { f.fresh = true; if (f.n == 0) self.points.heard(which); }; f.buff = function() { f.turned = true; }; f.aim = function() { self.looking = true; }; }
        c.SignalStatChanged.Connect(f.stat, f); c.SignalBuffAdded.Connect(f.buff, f); c.SignalBuffUpdated.Connect(f.buff, f); c.SignalBuffRemoved.Connect(f.buff, f); if (f == me) { c.SignalOffensiveTargetChanged.Connect(f.aim, f); c.SignalDefensiveTargetChanged.Connect(f.aim, f); }
    }
    function whom():Void {
        looking = false; var mine:ID32 = Character.GetClientCharID(); var k:String = SwlPadTarget.key(mine); if (me.id != k || me.who == undefined) follow(me, Character.GetClientCharacter(), k, mine);
        var id:ID32 = SwlPadTarget.real(host.target.away) ? undefined : host.target.current(); var t:String = SwlPadTarget.real(id) && !id.Equal(mine) ? SwlPadTarget.key(id) : ""; if (foe.id != t || (t != "" && foe.who == undefined)) { var c:Object = t == "" ? undefined : Character.GetCharacter(id); if (foe.id != t || c != undefined) follow(foe, c, t, id); }
    }

    // ---- how they are ----
    function read(f:Object):Void {
        f.fresh = false; reads++; var c:Object = f.who; var S:Object = _global.Enums.Stat; var most:Number = c.GetStat(S.e_Life, 2); var some:Boolean = c != undefined && (most > 0 || f.n == 1); if (trying && !some) { sample(f); return; } f.fake = false; f.shown = some; if (!some) return;
        if (f.n && (f.anew || host.tick % RESCAN == 12 || host.tick - f.titled >= RESCAN || host.tick < f.titled)) { f.titled = host.tick; title(f, c); f.anew = f.called == "???" && host.tick - f.from < RESCAN; } /* the slow look always, and while the client has no name yet whatever it says in the first moment */ if (!(most > 0)) { life(f, -1, 0, 0, false); shields(f, 0, 0, 0); return; } // somebody without health, such as a shopkeeper
        var hp:Number = Math.max(0, c.GetStat(S.e_Health, 2)); if (isNaN(hp)) hp = 0; var more:Number = c.GetStat(S.e_BarrierHealthPool, 2); if (!(more > 0)) more = 0; life(f, hp, most, more, f.n ? c.IsDead() == true : SwlPadParty.dead(c));
        if (f.n == 0 || f.id.length && f.key.IsPlayer()) { var kind:Number = c.GetStat(S.e_PlayerAegisShieldType, 2); var A:Object = _global.Enums.AegisTypes; var top:Number = c.GetStat(S.e_PlayerAegisShieldStrengthMax, 2); var left:Number = c.GetStat(S.e_PlayerAegisShieldStrength, 2); shields(f, kind > 0 && top > 0 && left > 0 ? Math.min(1, left / top) : 0, kind == A.e_AegisPink ? 1 : kind == A.e_AegisBlue ? 2 : 4, 0); return; }
        var on1:Number = c.GetStat(S.e_CurrentPinkShield, 2); var on2:Number = c.GetStat(S.e_CurrentBlueShield, 2); var on3:Number = c.GetStat(S.e_CurrentRedShield, 2); if (!(on1 > 0 || on2 > 0 || on3 > 0)) { shields(f, 0, 0, 0); return; } // an enemy may carry three, one after the other
        var full:Number; var cur:Number; var which:Number; if (on1 > 0) { which = 1; cur = on1; full = c.GetStat(S.e_AbsolutePinkShield, 2) + most * c.GetStat(S.e_PercentPinkShield, 2); } else if (on2 > 0) { which = 2; cur = on2; full = c.GetStat(S.e_AbsoluteBlueShield, 2) + most * c.GetStat(S.e_PercentBlueShield, 2); } else { which = 4; cur = on3; full = c.GetStat(S.e_AbsoluteRedShield, 2) + most * c.GetStat(S.e_PercentRedShield, 2); }
        shields(f, full > 0 ? Math.min(1, cur / full) : 1, which, (which < 2 && on2 > 0 ? 2 : 0) + (which < 4 && on3 > 0 ? 4 : 0));
    }
    function life(f:Object, hp:Number, most:Number, more:Number, dead:Boolean):Void { // hp -1: has none
        if (dead) hp = more = 0; var part:Number = most > 0 ? Math.min(1, hp / most) : 0; var kind:Number = f.n ? f.kind : 0; var show:Number = part <= 0 ? -1 : f.n == 0 && part < .3 ? 3 : kind > 2 ? 0 : kind; if (show != f.show) { f.show = show; for (var i:Number = 0; i < 4; i++) f.life[i]._visible = i == show; }
        if (hp == f.was && most == f.most && more == f.plus && dead == f.dead && !f.snap) return; draws++; f.was = hp; f.most = most; f.plus = more; f.dead = dead; if (show >= 0) for (var j:Number = 0; j < 4; j++) f.life[j]._xscale = 100 * part;
        if (f.snap || part >= f.ghost) { f.ghost = part; f.trail._xscale = 100 * part; } f.part = part; f.snap = false; var e:Number = most > 0 ? Math.min(1, more / most) : 0; f.extra._visible = e > 0; if (e > 0) { f.extra._xscale = 100 * e; f.extra._x = -W / 2 + 2 + (W - 4) * Math.min(part, 1 - e); } // a barrier follows the health, or covers its end when that is full
        write(f.hp, hp < 0 ? "" : dead ? "Dead" : SwlPadParty.thousands(hp) + (f.n || !(most > 0) ? "" : " / " + SwlPadParty.thousands(most))); var plus:String = more > 0 ? "+" + SwlPadParty.thousands(more) : ""; if (f.n && hp >= 0 && !dead) plus += (plus == "" ? "" : "   ") + (part > 0 ? Math.max(1, Math.floor(100 * part)) : 0) + "%"; write(f.more, plus);
    }
    function shields(f:Object, part:Number, which:Number, next:Number):Void { // bits: 1 pink, 2 blue, 4 red
        if (part == f.sPart && which == f.sWhich && next == f.sNext) return; draws++; f.sPart = part; f.shield._visible = part > 0; f.shield._xscale = 100 * part; if (which != f.sWhich && part > 0) dye(f.shield, SHIELDS[which >> 1]); f.sWhich = which;
        if (next != f.sNext) { SwlPadArt.wipe(f.dots); var x:Number = W / 2 - 9; for (var i:Number = 2; i > 0; i--) if (next & (1 << i)) { SwlPadArt.box(f.dots, x, -4, 7, 7, 1.5, SwlPadArt.GROUND, 100); SwlPadArt.box(f.dots, x + 1, -3, 5, 5, 1, SHIELDS[i], 100); x -= 9; } } f.sNext = next;
    }
    function title(f:Object, c:Object):Void { // name, rank and sign as the game gives them: some twenty questions, so for somebody new at once, and then with the slow look, not with every hit
        var player:Boolean = f.key.IsPlayer() == true; var N:Object = _global.com.GameInterface.Nametags; var T:Object = _global.Enums.Standing; var way:Number = N.GetAggroStanding(f.key); var kind:Number = c.IsEnemy() == true ? (T != undefined && way != undefined && way == T.e_StandingNeutral ? 1 : 2) : player ? 3 : 0; f.friendly = kind == 0 || kind == 3;
        var S:Object = _global.Enums.Stat; var npc:Boolean = c.IsNPC() == true; var rank:Number = npc ? (f.friendly ? 0 : c.GetStat(S.e_Band)) : c.GetStat(S.e_Level, 2); if (!(rank > 0)) rank = 0; var sign:String = ""; var size:Number = 0; var tint:Number = NAMES[kind]; if (npc && !f.friendly) {
            var grade:Number = c.GetStat(S.e_GradeType); sign = c.IsBoss() == true ? (c.IsRare() == true ? "MT_RareBoss" : "MT_Boss") : c.IsQuestTarget() == true ? "MT_Lieutenant" : grade == 2 ? "MT_Elite" : grade == 1 ? "MT_Swarm" : ""; var E:Object = _global.Enums.EncounterType; var e:Number = c.GetStat(S.e_EncounterType); size = E == undefined ? 0 : e == E.e_EncounterType_SmallGroup ? 1 : e == E.e_EncounterType_Group ? 2 : e == E.e_EncounterType_Raid ? 3 : 0; tint = danger(rank - me.who.GetStat(S.e_PowerRank)); }
        var lock:ID32 = c.GetLockedTo(); var taken:Boolean = SwlPadTarget.real(lock) && !lock.Equal(me.key) && !lock.Equal(TeamInterface["GetClientTeamID"]()) && !lock.Equal(TeamInterface["GetClientRaidID"]()); name_(f, c.GetName(), kind, rank, sign, size, tint, taken, c.GetStat(S.e_IsANightmareMob) > 0);
    }
    static function dye(m:MovieClip, col:Number):Void { var c:Color = new Color(m); c.setRGB(col); }
    static function danger(d:Number):Number { return d <= -9 ? 0x2CC22F : d <= -5 ? 0x07CCDF : d <= 8 && d > 4 ? 0xEFE02D : d <= 12 && d > 8 ? 0xDFAA07 : d > 12 ? 0xFF5A4C : 0xFFFFFF; } // much weaker than you to much stronger, in the game's colours
    function name_(f:Object, who:String, kind:Number, rank:Number, sign:String, size:Number, tint:Number, taken:Boolean, night:Boolean):Void {
        if (who == undefined || who == "") who = "???"; if (who == f.called && kind == f.kind && rank == f.ranked && sign == f.signed && size == f.sized && tint == f.tint && taken == f.taken && night == f.night) return; draws++; f.called = who; f.kind = kind; f.ranked = rank; f.sized = size; f.taken = taken; f.night = night;
        var x:Number = -W / 2 + 6; if (sign != f.signed || tint != f.tint) { f.signed = sign; f.tint = tint; f.wide = SwlPadIcon.put(f.sign, "p", sign, 0, 0, 16); if (f.wide > 0) dye(f.sign.p, tint); } if (f.wide > 0) { var g:MovieClip = f.sign.p.i.m_GroupSize; g.m_Top._visible = (size & 1) > 0; g.m_Bottom._visible = (size & 2) > 0; f.sign._x = x; f.sign._y = -TITLE + 4; x += f.wide + 4; }
        f.rank.text = rank > 0 ? String(rank) : ""; f.rank._x = x - 2; if (rank > 0) x += f.rank.textWidth + 6; f.state.text = night ? "Nightmare" : taken ? "Taken" : ""; f.state.textColor = night ? 0xD9A8FF : SwlPadArt.SOFT; f.name._x = x - 2; f.name.textColor = NAMES[kind]; SwlPadParty.fit(f.name, who, W / 2 - 6 - x - (f.state.text == "" ? 0 : f.state.textWidth + 8));
    }
    function sample(f:Object):Void { f.fake = f.shown = f.anew = true; if (f.n) { name_(f, "Your target", 2, 50, "MT_Elite", 0, 0xFFFFFF, false, false); life(f, 6200, 10000, 0, false); } else life(f, 8000, 9000, 1200, false); shields(f, 0, 0, 0); }
    function preview(v:Boolean):Void { trying = v; me.fresh = foe.fresh = me.snap = foe.snap = true; frame_(); }

    // ---- effects ----
    function gather(f:Object):Void {
        f.turned = false; reads++; var how:Number = SwlPadCfg.num(PARTS[f.n] + ".Buffs"); var B:Object = _global.Enums.BuffType; var o:Array = []; var mine:Number = me.key.GetInstance(); var R:Array = host.party.roles; var effects:Object = f.who.m_BuffList; if (how != 0) for (var k:String in effects) {
            var b:Object = effects[k]; var id:Number = b.m_BuffId; if (b == undefined || b.m_Icon == undefined || id == SwlPadParty.DEAD || id == R[1] || id == R[2] || id == R[3]) continue;
            var bad:Boolean = b.m_Hostile == true || (B != undefined && (b.m_BuffType == B.e_BuffType_Debuff || b.m_BuffType == B.e_BuffType_TrueDebuff)); var own:Boolean = b.m_CasterId == mine; if ((how == 1 && (f.n ? !own : !bad)) || SwlPadParty.token(id)) continue; /* marks for states and roles are no effects to a player */ var end:Number = b.m_TotalTime / 1000; if (!(end > 0)) end = 0;
            o.push({b:b, id:id, end:end, tone:bad ? (f.n && own ? 2 : 1) : 0, order:(f.n && bad && own ? 0 : bad ? 1 : end > 0 ? 2 : 3) * 1e9 + id}); }
        o.sortOn("order", Array.NUMERIC); f.list = o; if (open && sel.f == f) hold(); lay(f); times(f);
    }
    function lay(f:Object):Void { // only as many as fit; when there are more, the last place counts them
        var n:Number = f.list.length; var fit:Number = n > FIT ? FIT - 1 : FIT; if (f.first > n - fit) f.first = Math.max(0, n - fit); write(f.rest, n > FIT ? "+" + (n - fit) : ""); for (var i:Number = 0; i < Math.max(Math.min(n, FIT), f.icons.length); i++) {
            var e:Object = i < fit ? f.list[f.first + i] : undefined; var o:Object = f.icons[i]; if (o == undefined) { if (e == undefined) continue; o = f.icons[i] = place(f, i); } if (o.lit != (e != undefined)) { o.lit = e != undefined; o.mc._visible = o.lit; } if (e == undefined) { o.id = -1; continue; }
            if (o.id != e.id) { o.id = e.id; draws++; host.setIcon(o, SwlPadBar.path(e.b.m_Icon)); } if (o.tone != e.tone) { o.tone = e.tone; SwlPadArt.wipe(o.ring); SwlPadArt.ring(o.ring, 0, 0, SwlPadBar.SIZE, SwlPadBar.SIZE, 4, e.tone ? 5 : 2.5, RINGS[e.tone], e.tone ? 100 : 70); } var c:Number = e.b.m_Count > 1 ? e.b.m_Count : 0; if (o.many != c) { o.many = c; write(o.n, c ? String(c) : ""); } }
    }
    function place(f:Object, i:Number):Object { var m:MovieClip = SwlPadArt.clip(f.row, "e" + i); m._x = i * STEP; var p:MovieClip = SwlPadArt.clip(m, "p"); p._xscale = p._yscale = 100 * ICON / SwlPadBar.SIZE; SwlPadArt.box(p, 0, 0, SwlPadBar.SIZE, SwlPadBar.SIZE, 4, SwlPadArt.CELL, 80); var art:MovieClip = SwlPadArt.clip(p, "art"); return {mc:m, art:art, icon:undefined, path:"", ring:SwlPadArt.clip(p, "ring"), id:-1, tone:-1, many:0, lit:true, left:-1, n:twice(m, "n", -8, 10, ICON + 11, 13, "right", 0xFFFFFF), time:twice(m, "time", -10, ICON - 1, ICON + 20, 13, "center", 0xFFFFFF)}; }
    function times(f:Object):Void {
        var t:Number = now(); for (var i:Number = 0; i < f.icons.length; i++) { var o:Object = f.icons[i]; if (!o.lit) continue; var end:Number = f.list[f.first + i].end; var s:Number = end > 0 ? Math.ceil(end - t) : 0; if (!(s > 0)) s = 0; if (s > 59) s = s >= 3600 ? 3600 * Math.floor(s / 3600) : 60 * Math.floor(s / 60); if (s == o.left) continue; o.left = s; write(o.time, short(s)); var hurry:Boolean = s > 0 && s <= 5; if (hurry != o.hurry) { o.hurry = hurry; o.time.t.textColor = hurry ? 0xFFB05C : SwlPadArt.TEXT; } }
    }
    static function short(s:Number):String { return s <= 0 ? "" : s >= 3600 ? s / 3600 + "h" : s >= 60 ? s / 60 + "m" : String(s); }

    // ---- going through the effects, a stop of the touchpad ----
    function has():Boolean { return (me.shown && me.list.length > 0) || (foe.shown && foe.list.length > 0); }
    function show(v:Boolean):Void { if (v == open) return; open = v; pill._visible = v; sure.no(); if (v) { sel = {f:me.shown && me.list.length ? me : foe, i:0, id:-1}; choose(0); } else { pick._visible = false; hideTip(); me.first = foe.first = 0; lay(me); lay(foe); me.turned = foe.turned = true; } }
    function choose(i:Number):Void { sel.i = i; var e:Object = sel.f.list[i]; sel.id = e == undefined ? -1 : e.id; sure.no(); var f:Object = sel.f; var n:Number = f.list.length; var fit:Number = n > FIT ? FIT - 1 : FIT; if (i < f.first) f.first = i; else if (i >= f.first + fit) f.first = i - fit + 1; lay(f); times(f); mark(); }
    function hold():Void { var a:Array = sel.f.list; for (var i:Number = 0; i < a.length; i++) if (a[i].id == sel.id) { sel.i = i; var fit:Number = a.length > FIT ? FIT - 1 : FIT; if (i < sel.f.first) sel.f.first = i; else if (i >= sel.f.first + fit) sel.f.first = i - fit + 1; mark(); return; } hideTip(); choose(Math.max(0, Math.min(sel.i, a.length - 1))); } // the list changed: stay with the effect, or with its place if it has ended
    function mark():Void {
        var f:Object = sel.f; var e:Object = f.list[sel.i]; pick._visible = e != undefined && f.shown; var k:Number = f.mc._xscale / 100; pick._xscale = pick._yscale = 100 * k; pick._x = f.mc._x + (f.row._x + (sel.i - f.first) * STEP) * k; pick._y = f.mc._y + f.row._y * k; var both:Boolean = f == me ? foe.shown && foe.list.length > 0 : me.shown && me.list.length > 0;
        name.text = e == undefined ? "No effects now" : SwlPadQuestData.plain(e.b.m_Name); var can:Boolean = e != undefined && f == me && !e.tone && e.b.m_Cancelable == true; if (!can) sure.no(); sure.show("Cross again: end this effect     Circle: no"); help.visible = sure.key == ""; help.text = host.help([can ? "Cross: end it" : "", f.list.length > 1 ? "Left / Right: effect" : "", both ? "Up / Down: you or your target" : ""]);
        if (e == undefined) hideTip(); else if (tip == undefined || tipped != e.id) showTip(f, e);
    }
    function deep():Boolean { return sure.key != ""; }
    function back():Void { sure.no(); mark(); }
    function press(b:Number):Void {
        var n:Number = sel.f.list.length; if (b == SwlPadMenu.LEFT || b == SwlPadMenu.RIGHT) { if (n) choose((sel.i + (b == SwlPadMenu.LEFT ? n - 1 : 1)) % n); return; } if (b == SwlPadMenu.UP || b == SwlPadMenu.DOWN) { var o:Object = sel.f == me ? foe : me; if (o.shown && o.list.length) { sel.f = o; choose(0); } return; } if (b != SwlPadMenu.CROSS) return;
        var e:Object = sel.f.list[sel.i]; if (e == undefined || sel.f != me || e.tone || e.b.m_Cancelable != true) return; if (!sure.yes(String(e.id))) { mark(); return; } SwlPadCfg.lib("Spell", "CancelBuff").CancelBuff(e.id, e.b.m_CasterId); mark();
    }
    function frame():Void { if (sure.key != "" && getTimer() - sure.at > 4000) { sure.no(); mark(); } if (!sel.f.shown || (!sel.f.list.length && has())) { var o:Object = sel.f == me ? foe : me; if (o.shown && o.list.length) { hideTip(); sel.f = o; choose(0); } else if (!sel.f.shown && pick._visible) { hideTip(); pick._visible = false; name.text = "No effects now"; } } }
    function showTip(f:Object, e:Object):Void { hideTip(); tipped = e.id; var T:Object = _global.com.GameInterface.Tooltip; var d:Object = T.TooltipManager == undefined ? undefined : T.TooltipDataProvider.GetBuffTooltip(e.id, f.key); if (d != undefined) tip = SwlPadLinks.stay(T.TooltipManager.GetInstance().ShowTooltip(f.icons[sel.i - f.first].mc, T.TooltipInterface.e_OrientationHorizontal, 0, SwlPadGuide.item(d))); } // the game's own
    function hideTip():Void { if (tip != undefined) tip.Close(); tip = undefined; tipped = -1; }

    // ---- experience ----
    function xp():Void { // over the current level. At the highest one it is full, or the lines of the two points take its place, or it shows the way to the next ability point if nothing of the points is shown
        var c:Object = me.who; var S:Object = _global.Enums.Stat; var r:Number = -1; points.due = false; var want:Boolean = c != undefined && used[2]; var level:Number = c.GetStat(S.e_Level, 2); var how:Number = want ? SwlPadCfg.num("Xp.Points") : 0; var was:Number = points.how; var next:Number = 0; var last:Number = 0; var x:Number = 0;
        if (want) { x = c.GetStat(S.e_XP, 2); if (x < 0) x += 4294967296; else { var big:Number = c.GetStat(S.e_XP_Billions); if (big > 0) x += 1000000000 * big; } next = c.GetStat(S.e_NextXP, 2); last = c.GetStat(S.e_LastXP, 2); if (!(last > 0)) last = 0;
            if (!(next > last) && (next > 0 || !(x > 0))) { known = false; return; } } // not all of it is there yet: right after login, or in the middle of a new level. That is not the highest one; what is shown stays, and we look again soon
        if (want && !(next > last) && !SwlPadCfg.num("Xp.Top")) { want = false; how = 0; } // the highest level, and the line is not wanted there
        var some:Boolean = points.read(how, level, x, last, next);
        if (want) { if (next > last) r = (x - last) / (next - last); else if (how == SwlPadPoints.MARKS) r = 1; else if (how == SwlPadPoints.SMALL) r = points.two[0].left > 0 || points.two[1].left > 0 ? 0 : 1; else { var C:Object = CharacterBase; var per:Number = C.GetXPPerAP(level); var to:Number = C.GetXPToNextAP(); r = per > 0 && to > 0 && to <= per ? 1 - to / per : 1; } r = isNaN(r) ? -1 : Math.max(0, Math.min(1, r)); }
        known = r >= 0 || !want && last >= 0 && x > 0; if (some && !(next > last)) r = -1;
        if (r == ratio) { if (was != how) below(); return; } draws++; ratio = r; line._visible = r >= 0; if (r >= 0) fill._xscale = 100 * r; below();
    }
    function below():Void { points.seat(line._x, line._y + (points.how != SwlPadPoints.LINES ? 0 : ratio >= 0 ? SwlPadPoints.DOWN : -1), line._xscale / 100); }

    function always():Void { // every frame
        game(false); if (looking || host.tick % 6 == 1) whom(); var t:Number = host.tick; if (t % RESCAN == 4) me.fresh = true; else if (t % RESCAN == 12) foe.fresh = true; /* never both in one step */ if (points.due || (!known && used[2] && host.tick % RESCAN == 4)) xp(); if (t % 60 == 9) me.turned = true; else if (t % 60 == 39) foe.turned = true; frame_(); // the slow looks are for whatever the game does not announce
        if (host.tick % 6 == 3) { if (me.mc._visible) times(me); if (foe.mc._visible) times(foe); }
    }
    function under(f:Object):Boolean { // one of our windows lies over it: it would shine through
        if (trying || open || !SwlPadTrack.covered(host.shown)) return false; var w:Object = host.screens[host.shown].mc.getBounds(_root); var x:Number = f.mc._x; var y:Number = f.mc._y; var h:Number = W / 2 * f.mc._xscale / 100; return x - h < w.xMax && x + h > w.xMin && y < w.yMax && y + H * f.mc._yscale / 100 > w.yMin;
    }
    function frame_():Void {
        for (var i:Number = 0; i < 2; i++) { var f:Object = all[i]; if (!used[i]) { if (f.mc._visible) f.mc._visible = false; f.shown = false; continue; } if (f.fresh) read(f); if (f.turned) gather(f); var see:Boolean = f.shown && (host.shown == 0 || !under(f)); if (f.mc._visible != see) f.mc._visible = see; if (f.ghost > f.part) { f.ghost = Math.max(f.part, f.ghost - Math.max(.004, (f.ghost - f.part) * .1)); f.trail._xscale = 100 * f.ghost; } } // what was just lost fades away
    }
}
