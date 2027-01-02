// Party list on the HUD, in place of the game's team window: you first, then the others in the order the d-pad goes through them (SwlPadTarget.group).
// It looks at everybody a few times a second and draws only what changed, so a member who comes, goes or loads needs no special case.
import com.GameInterface.Game.*; import com.GameInterface.ProjectUtils; import com.Utils.ID32;
class SwlPadParty {
    static var W:Number = 262; static var H:Number = 40; static var SMALL_W:Number = 200; static var SMALL_H:Number = 23; static var HEAD:Number = 22; static var BIG:Array = [1, 2, 3, 4, 6, 7, 8, 9, 14, 16, 19, 20, 22, 23, 24, 26]; // BIG: screens with a large window
     static var COLUMN:Number = 10; static var ICONS:Number = 8; static var FAR:Number = 40; static var DEAD:Number = 9212298; // the buff the game's own window goes by
    var mc:MovieClip; var host:SwlPadBar; var head:Object; var body:MovieClip; var list:Array; var rows:Array; var was:String; var trying:Boolean; var hid:Boolean; var due:Number; var counted:Number; var fast:Number; var turn:Number; var active:Boolean; var seen:Number; var levels:Object; var roles:Array; var signals:Array; var room:Number;
    function SwlPadParty(m:MovieClip, b:SwlPadBar) {
        mc = m; host = b; list = []; rows = []; was = ""; trying = hid = active = false; seen = 0; due = counted = fast = turn = room = 0; levels = {}; mc._visible = false; head = SwlPadFrames.twice(mc, "head", 2, 0, 200, 13, "left", SwlPadArt.TEXT);
        roles = [undefined, tweak("Tank"), tweak("Healer"), tweak("DamageDealer")]; var T:Object = TeamInterface; signals = [T.SignalClientJoinedTeam, T.SignalClientLeftTeam, T.SignalClientJoinedRaid, T.SignalClientLeftRaid]; for (var i:Number = 0; i < signals.length; i++) signals[i].Connect(changed, this); SwlPadCfg.lib("Character", "SignalClientCharacterAlive").SignalClientCharacterAlive.Connect(alive, this);
    }
    static function tweak(n:String):Number { return ProjectUtils.GetUint32TweakValue("GroupFinder_" + n + "_Buff"); }
    function stop():Void { for (var i:Number = 0; i < signals.length; i++) signals[i].Disconnect(changed, this); SwlPadCfg.lib("Character", "SignalClientCharacterAlive").SignalClientCharacterAlive.Disconnect(alive, this); game(true); if (_root["teamgui"] != undefined) _root["teamgui"]._alpha = 100; }
    function changed():Void { due = counted = 0; }
    function alive():Void { for (var i:Number = 0; i < rows.length; i++) rows[i].who = undefined; changed(); } // the game makes new characters after a zone change or a death
    function wake():Void { due = 0; fast = getTimer() + 600; } // a target was chosen: show it at once
    function shows():Boolean { return SwlPadCfg.num("Party.Show") != 0 && (trying || list.length > 1 || SwlPadCfg.num("Party.Alone") != 0); }
    function preview(v:Boolean):Void { trying = v; changed(); frame(); }
    static function usual():Boolean { return SwlPadCfg.num("Party.Show") != 0 && SwlPadCfg.num("Party.X") == Number(SwlPadCfg.def("Party.X")) && SwlPadCfg.num("Party.Y") == Number(SwlPadCfg.def("Party.Y")); }
    static function foot():Number { return usual() ? SwlPadCfg.num("Party.Y") + 231 * SwlPadCfg.size("Party") / 100 : 0; } // how far down a full group reaches at the usual place; 0: nothing has to make room
    function apply():Void { var v:Object = Stage["visibleRect"]; mc._x = v.x + SwlPadCfg.num("Party.X"); mc._y = v.y + SwlPadCfg.num("Party.Y"); mc._xscale = mc._yscale = SwlPadCfg.size("Party"); SwlPadPlaces.inside(mc, 0, 0, W, HEAD + H); mc._alpha = SwlPadCfg.num("Party.Opacity"); var b:Number = SwlPadCfg.num("Party.Back"); if (b !== ground) { ground = b; was = ""; } due = 0; } // who is in the group is no setting, so the list is not made for it
    var ground:Number; // all that its rows are made for. Each setting that changes, also that the map is open, takes all settings in again, and forty rows made anew for it are ten thousand calls in one step

    // ---- who ----
    static function belongs(id:ID32):Boolean { var a:Array = order(); for (var i:Number = 0; i < a.length; i++) if (a[i].id.Equal(id)) return true; return false; } // you, your group or raid
    static function order():Array { // {id, el, away, lead, team}. el is what the game keeps about a member, also while they are not around
        var me:ID32 = Character.GetClientCharID(); var o:Array = [{id:me, me:true, away:false, lead:0, team:0}]; var T:Object = TeamInterface; var mine:Object = T.GetClientTeamInfo(); var raid:Object = T.GetClientRaidInfo(); if (mine != undefined) join(o, mine, raid, me, 0);
        if (raid != undefined) { // the leader's team first, then by number, as in the game's window
            var a:Array = []; for (var k:String in raid.m_Teams) { var t:Object = raid.m_Teams[k]; if (t != undefined && !(mine != undefined && t.m_TeamId.Equal(mine.m_TeamId))) a.push({t:t, at:raid.IsRaidLeaderTeam(t.m_TeamId) ? -1 : t.m_TeamId.GetInstance()}); }
            a.sortOn("at", Array.NUMERIC); for (var i:Number = 0; i < a.length; i++) join(o, a[i].t, raid, me, i + 1);
        }
        return o;
    }
    static function join(o:Array, t:Object, raid:Object, me:ID32, n:Number):Void {
        for (var i:Number = 0; i < 10; i++) {
            var id:ID32 = t.GetTeamMemberID(i); if (!SwlPadTarget.real(id)) continue; var el:Object = t.m_TeamMembers[id.toString()]; var lead:Number = raid != undefined && raid.IsRaidLeader(id) ? 2 : t.IsTeamLeader(id) ? 1 : 0;
            if (id.Equal(me)) { o[0].el = el; o[0].lead = lead; o[0].team = n; } else o.push({id:id, me:false, el:el, away:el != undefined && !el.m_OnClient, lead:lead, team:n});
        }
    }
    static function named(id:ID32):String { var a:Array = order(); for (var i:Number = 0; i < a.length; i++) if (a[i].id.Equal(id)) return a[i].el.m_Name; return undefined; }
    var askedIn:Array; var askedA:Number; var askedB:Number; var said:Boolean;
    function has(id:ID32):Boolean { // asked in every step about the same one: gone through again only for another one or when the list was made anew
        var a:Number = id.GetType(); var b:Number = id.GetInstance(); if (list === askedIn && a == askedA && b == askedB) return said; askedIn = list; askedA = a; askedB = b; said = false; for (var i:Number = 0; i < list.length && !said; i++) said = list[i].id.Equal(id); return said;
    }

    // ---- how they are ----
    function role(c:Object, e:Object):Number { // 1 tank, 2 healer, 3 damage, 0 unknown. A buff says it in groups of the group finder
        for (var i:Number = 1; i < 4; i++) { var b:Number = roles[i]; if (b > 0 && (c.m_BuffList[b] != undefined || c.m_InvisibleBuffList[b] != undefined || e.el.m_Role == b)) return i; }
        var S:Object = _global.Enums.Stat; var h:Number = c.GetStat(S.e_TriangleHealingRatio, 2); var t:Number = c.GetStat(S.e_TriangleHealthRatio, 2); if (!(h + t > 0)) return e.me && h + t == 0 ? 3 : 0; var d:Number = 100 - h - t; return d >= h && d >= t ? 3 : h > t ? 2 : 1; // else how the combat triangle is set, if the game tells
    }
    static function dead(c:Object):Boolean { return c.IsDead() == true || c.IsGhosting() == true || c.m_BuffList[DEAD] != undefined || c.m_InvisibleBuffList[DEAD] != undefined; }
    function look(r:Object, e:Object):Object {
        if (e.fake) return {name:e.name, lv:"Lv 50", life:e.life, max:9000, hp:thousands(9000 * e.life), extra:e.extra, shield:0, kind:0, charge:e.charge, role:e.role, state:"", dim:false, low:e.life < .3};
        if (!e.away && r.who == undefined) r.who = e.me ? Character.GetClientCharacter() : Character.GetCharacter(e.id); if (e.away) r.who = undefined;
        var c:Object = r.who; var S:Object = _global.Enums.Stat; var k:String = "l" + SwlPadTarget.key(e.id); var n:String = c.GetName(); if (n == undefined || n == "") n = e.el.m_Name; if (n == undefined) n = "???";
        var l:Number = c.GetStat(S.e_Level, 2); if (l > 0) levels[k] = l; else l = levels[k]; var most:Number = c.GetStat(S.e_Life, 2); var o:Object = {name:n, lv:"Lv " + (l > 0 ? l : "??"), max:most, role:r.role, state:e.away ? "Away" : "", dim:e.away || !(most > 0)}; if (e.away) o.role = r.role > 0 ? r.role : role(undefined, e);
        if (!(most > 0)) { o.life = o.extra = o.shield = o.kind = 0; o.charge = -1; o.hp = "???"; o.low = false; return o; }
        var hp:Number = Math.max(0, c.GetStat(S.e_Health, 2)); if (isNaN(hp)) hp = 0; var more:Number = c.GetStat(S.e_BarrierHealthPool, 2); if (!(more > 0)) more = 0; o.life = Math.min(1, hp / most); o.extra = Math.min(1, more / most); o.hp = thousands(hp); o.low = o.life < .3; o.role = role(c, e);
        o.kind = c.GetStat(S.e_PlayerAegisShieldType, 2); var sm:Number = c.GetStat(S.e_PlayerAegisShieldStrengthMax, 2); var s:Number = c.GetStat(S.e_PlayerAegisShieldStrength, 2); o.shield = o.kind > 0 && sm > 0 && s > 0 ? Math.min(1, s / sm) : 0;
        var u:Number = c.GetStat(S.e_AnimaEnergy, 2); if (u > 0) r.charges = true; o.charge = e.me || r.charges ? Math.max(0, Math.min(1, u / 100)) : -1; // of others it may stay unknown
        if (dead(c)) { o.state = "Dead"; o.dim = true; o.low = false; } else if (!e.me) { var far:Number = c.GetDistanceToPlayer(); if (far > FAR) { o.state = Math.round(far) + " m"; o.dim = true; } }
        return o;
    }
    static function thousands(n:Number):String { return SwlPadQuestData.number(n); }
    static var tokens:Object = {}; static function token(id:Number):Boolean { // is this effect only a mark of the game? That is so or not for good, and forty effects are gone through with every new one, so each is asked about once
        var v = tokens[id]; if (v == undefined) v = tokens[id] = SwlPadCfg.lib("Spell", "IsTokenState").IsTokenState(id) == true; return v;
    }
    function buffs(r:Object):Array { // debuffs first; the game's own marks for states and roles are not buffs to a player
        var how:Number = SwlPadCfg.num("Party.Buffs"); if (how == 0 || r.who == undefined || r.small) return []; var B:Object = _global.Enums.BuffType; var bad:Array = []; var good:Array = []; var all:Object = r.who.m_BuffList;
        for (var k:String in all) { var b:Object = all[k]; if (b == undefined || b.m_Icon == undefined || b.m_BuffId == DEAD || b.m_BuffId == roles[1] || b.m_BuffId == roles[2] || b.m_BuffId == roles[3]) continue; var evil:Boolean = b.m_Hostile || (B != undefined && (b.m_BuffType == B.e_BuffType_Debuff || b.m_BuffType == B.e_BuffType_TrueDebuff)); if ((!evil && how != 2) || token(b.m_BuffId)) continue; if (evil) bad.push(b); else good.push(b); }
        bad.sortOn("m_BuffId", Array.NUMERIC); good.sortOn("m_BuffId", Array.NUMERIC); var o:Array = []; var i:Number; for (i = 0; i < bad.length + good.length && i < ICONS; i++) { var x:Object = i < bad.length ? bad[i] : good[i - bad.length]; o.push({icon:SwlPadBar.path(x.m_Icon), bad:i < bad.length, n:x.m_Count > 1 ? x.m_Count : 0}); } return o;
    }

    // ---- drawing ----
    static function role_(p:MovieClip, n:String, i:Number, on_:Boolean, x:Number, y:Number, h:Number):MovieClip { // the sign of a role as the group finder counts them: 0 tank, 1 damage, 2 healer. on_: in its colour, else grey
        if (p[n] != undefined) p[n].removeMovieClip(); if (SwlPadIcon.put(p, n, "Icon_Role_" + SwlPadGroupData.ROLE_NAMES[i] + (on_ ? "" : "_Off"), x, y, h) > 0) return p[n]; var m:MovieClip = SwlPadArt.clip(p, n); m._x = x; m._y = y; m._xscale = m._yscale = h / 22 * 100; badge(m, [1, 3, 2][i], !on_); return m;
    }
    static function badge(m:MovieClip, r:Number, grey:Boolean):Void { // 22 wide. Shield, cross or blade on the colour such roles usually have
        SwlPadArt.wipe(m); m["pic"].removeMovieClip(); if (r > 0 && SwlPadIcon.put(m, "pic", "Icon_Role_" + ["", "Tank", "Healer", "Damage"][r], 0, 0, 22) > 0) return; // the game's own sign, or ours where it is missing
        SwlPadArt.box(m, 0, 0, 22, 22, 5, grey ? 0x5A5A5A : [0x3A4250, 0x2F5FC0, 0x2F8A4C, 0xA83A36][r], 95); SwlPadArt.ring(m, .5, .5, 21, 21, 5, 1, 0xFFFFFF, 45); m.beginFill(0xFFFFFF, 95);
        if (r == 1) { m.moveTo(11, 4); m.lineTo(17, 6); m.lineTo(17, 11); m.curveTo(16, 16, 11, 18); m.curveTo(6, 16, 5, 11); m.lineTo(5, 6); m.lineTo(11, 4); }
        else if (r == 2) { m.moveTo(9, 5); m.lineTo(13, 5); m.lineTo(13, 9); m.lineTo(17, 9); m.lineTo(17, 13); m.lineTo(13, 13); m.lineTo(13, 17); m.lineTo(9, 17); m.lineTo(9, 13); m.lineTo(5, 13); m.lineTo(5, 9); m.lineTo(9, 9); m.lineTo(9, 5); }
        else if (r == 3) { m.moveTo(17.5, 4.5); m.lineTo(17, 8); m.lineTo(10.5, 14.5); m.lineTo(12, 16); m.lineTo(11, 17); m.lineTo(8.6, 15); m.lineTo(6, 17.6); m.lineTo(4.4, 16); m.lineTo(7, 13.4); m.lineTo(5, 11); m.lineTo(6, 10); m.lineTo(7.5, 11.5); m.lineTo(14, 5); m.lineTo(17.5, 4.5); }
        else { m.moveTo(11, 4.5); m.curveTo(14.5, 4.5, 14.5, 8); m.curveTo(14.5, 11, 11, 11); m.curveTo(7.5, 11, 7.5, 8); m.curveTo(7.5, 4.5, 11, 4.5); m.moveTo(5, 17.5); m.curveTo(5, 12.5, 11, 12.5); m.curveTo(17, 12.5, 17, 17.5); m.lineTo(5, 17.5); } m.endFill();
    }
    static function crown(m:MovieClip, col:Number):Void { SwlPadArt.wipe(m); m.beginFill(col, 100); m.moveTo(0, 1); m.lineTo(3, 4); m.lineTo(5.5, 0); m.lineTo(8, 4); m.lineTo(11, 1); m.lineTo(10, 9); m.lineTo(1, 9); m.lineTo(0, 1); m.endFill(); }
    static function plain(m:MovieClip, n:String, x:Number, y:Number, w:Number, h:Number, col:Number, a:Number):MovieClip { var c:MovieClip = SwlPadArt.clip(m, n); c._x = x; c._y = y; SwlPadArt.box(c, 0, 0, w, h, 0, col, a); return c; }
    static function fit(t:TextField, s:String, w:Number):Void { SwlPadArt.short(t, s, w); }
    function make(i:Number, small:Boolean):Object {
        var m:MovieClip = SwlPadArt.clip(body, "row" + i); var w:Number = small ? SMALL_W : W; var h:Number = small ? SMALL_H : H; var r:Object = {mc:m, small:small, who:undefined, id:"", role:0, charges:false, icons:[], got:{}, bw:small ? w - 44 : 150};
        var back:MovieClip = SwlPadArt.clip(m, "back"); SwlPadArt.box(back, 0, 0, w, h, 5, SwlPadArt.GROUND, 100); back._alpha = SwlPadCfg.num("Party.Back"); host.mouse.take(back); r.hot = SwlPadArt.clip(m, "hot"); SwlPadArt.box(r.hot, 0, 0, w, h, 4, SwlPadArt.LINE, 13); SwlPadArt.ring(r.hot, 0, 0, w, h, 5, 2, SwlPadArt.GOLD, 100); r.soft = SwlPadArt.clip(m, "soft"); SwlPadArt.ring(r.soft, 0, 0, w, h, 5, 1.5, SwlPadArt.LINE, 75); r.hot._visible = r.soft._visible = false;
        var c:MovieClip = r.all = SwlPadArt.clip(m, "all"); r.badge = SwlPadArt.clip(c, "badge"); r.badge._x = small ? 3 : 5; r.badge._y = small ? 4 : 9; r.badge._xscale = r.badge._yscale = small ? 66 : 100; var x:Number = small ? 38 : 33; var no:MovieClip = SwlPadArt.clip(c, "no");
        if (!small) { SwlPadArt.box(no, 32, 4, 17, 16, 3, SwlPadArt.THUMB, 90); SwlPadArt.text(no, "t", 28, 2, 25, 13, "center", true, SwlPadArt.GROUND).text = String(i + 1); r.lv = SwlPadArt.text(c, "lv", 51, 2, 48, 13, "left", false, SwlPadArt.SOFT); } else SwlPadArt.text(no, "t", 15, 0, 26, 13, "center", false, SwlPadArt.SOFT).text = String(i + 1);
        r.nx = small ? 38 : 96; r.name = SwlPadArt.text(c, "name", r.nx, small ? 0 : 1, w - r.nx, small ? 13 : 14, "left", true, SwlPadArt.TEXT); r.crown = SwlPadArt.clip(c, "crown"); r.crown._x = r.nx + 2; r.crown._y = small ? 5 : 7; r.crown._xscale = r.crown._yscale = small ? 85 : 100; r.state = SwlPadArt.text(c, "state", w - 64, small ? 0 : 2, 60, 13, "right", false, SwlPadArt.SOFT);
        var y:Number = small ? 18 : 25; var hh:Number = small ? 3 : 7; plain(c, "under", x - 1, y - 1, r.bw + 2, hh + 2, SwlPadArt.GROUND, 70); r.life = plain(c, "life", x, y, r.bw, hh, 0x6FD890, 100); r.low = plain(c, "low", x, y, r.bw, hh, 0xF0564A, 100); r.low._visible = false; r.extra = plain(c, "extra", x, y, r.bw, hh, 0xE8F4FF, 90); r.shields = []; for (var k:Number = 0; k < 3; k++) { var s:MovieClip = plain(c, "shield" + k, x, y - (small ? 1 : 2), r.bw, small ? 1 : 2, [0xFF7AD8, 0x4FE3FF, 0xFF5A4A][k], 100); s._visible = false; r.shields.push(s); }
        r.under = plain(c, "under2", x, 35, r.bw, 2, SwlPadArt.GROUND, 70); r.charge = plain(c, "charge", x, 35, r.bw, 2, 0xFFB347, 100); r.under._visible = r.charge._visible = false; if (!small) r.hp = SwlPadArt.text(c, "hp", w - 74, 18, 70, 13, "right", true, SwlPadArt.TEXT); return r;
    }
    function build(small:Boolean):Void { // same members: keep the rows. Else new ones, but what was learned about somebody moves along
        var old:Object = {}; var i:Number; for (i = 0; i < rows.length; i++) old[rows[i].id] = rows[i]; body.removeMovieClip(); body = mc.createEmptyMovieClip("body", 9); body._y = HEAD; rows = []; var known:Object = {}; for (i = 0; i < list.length; i++) { var who:String = "l" + key(list[i]); if (levels[who] > 0) known[who] = levels[who]; } levels = known; // nothing is kept about people who have left
        var y:Number = 0; var last:Number = 0;
        for (i = 0; i < list.length; i++) { var r:Object = make(i, small); var col:Number = small ? Math.floor(i / COLUMN) : 0; if (i % COLUMN == 0) y = 0; else if (small && list[i].team != last) y += 4; last = list[i].team; r.mc._x = col * (SMALL_W + 6); r.mc._y = y; y += small ? SMALL_H + 1 : H + 2; r.id = key(list[i]); var o:Object = old[r.id]; if (o != undefined) { r.who = o.who; r.role = o.role; r.charges = o.charges; } rows.push(r); }
    }
    static function key(e:Object):String { return e.fake ? e.name : SwlPadTarget.key(e.id); }
    function draw(r:Object, e:Object):Void {
        var v:Object = look(r, e); var g:Object = r.got; r.role = v.role; if (v.role != g.role) badge(r.badge, v.role); if (e.lead != g.lead) { r.crown._visible = e.lead > 0; if (e.lead > 0) crown(r.crown, e.lead == 2 ? 0xFF9A4A : SwlPadArt.COIN); }
        if (v.name != g.name || v.state != g.state || e.lead != g.lead) { r.state.text = v.state; r.state.textColor = v.state == "Dead" ? SwlPadArt.BAD : SwlPadArt.SOFT; var x:Number = r.nx + (e.lead > 0 ? 14 : 0); r.name._x = x; fit(r.name, v.name, (r.small ? SMALL_W : W) - x - 8 - (v.state == "" ? 0 : r.state.textWidth + 4)); }
        if (v.lv != g.lv && r.lv != undefined) r.lv.text = v.lv; if (v.hp != g.hp && r.hp != undefined) r.hp.text = v.hp; if (v.low != g.low) { r.low._visible = v.low; r.life._visible = !v.low; if (r.hp != undefined) r.hp.textColor = v.low ? SwlPadArt.BAD : SwlPadArt.TEXT; } if (v.dim != g.dim) r.all._alpha = v.dim ? 75 : 100;
        if (v.life != g.life || v.extra != g.extra) { r.life._xscale = r.low._xscale = 100 * v.life; var a:Number = Math.min(v.life, 1 - v.extra); r.extra._visible = v.extra > 0; r.extra._x = r.life._x + r.bw * a; r.extra._xscale = 100 * v.extra; } // a barrier sits at the end of the health, or over it when that is full
        if (v.shield != g.shield || v.kind != g.kind) { var A:Object = _global.Enums.AegisTypes; var at:Number = v.kind == A.e_AegisPink ? 0 : v.kind == A.e_AegisBlue ? 1 : 2; for (var i:Number = 0; i < 3; i++) { r.shields[i]._visible = v.shield > 0 && i == at; r.shields[i]._xscale = 100 * v.shield; } }
        if (v.charge != g.charge && !r.small) { r.under._visible = r.charge._visible = v.charge >= 0; r.charge._xscale = 100 * Math.max(0, v.charge); } v.lead = e.lead; v.sign = g.sign; r.got = v; if (!r.small && host.tick >= (r.next > 0 ? r.next : 0)) { r.next = host.tick + 20; icons(r); }
    }
    function icons(r:Object):Void {
        var a:Array = buffs(r); var s:String = ""; var i:Number; for (i = 0; i < a.length; i++) s += a[i].icon + (a[i].bad ? "!" : "") + a[i].n + "|"; if (s == r.got.sign) return; r.got.sign = s;
        for (i = 0; i < Math.max(a.length, r.icons.length); i++) { var o:Object = r.icons[i]; var b:Object = a[i]; if (o == undefined) { var m:MovieClip = SwlPadArt.clip(r.mc, "buff" + i); m._x = W + 5 + i * 23; m._y = 10; m._xscale = m._yscale = 100 * 21 / SwlPadBar.SIZE; var art:MovieClip = SwlPadArt.clip(m, "art"); var ring:MovieClip = SwlPadArt.clip(m, "ring"); SwlPadArt.ring(ring, 0, 0, SwlPadBar.SIZE, SwlPadBar.SIZE, 3, 4, 0xFF4A3E, 100); o = r.icons[i] = {mc:m, art:art, icon:undefined, path:"", ring:ring, n:new SwlPadEdge(m, "n", 0, 10, 46, 27, "right", true, SwlPadArt.TEXT)}; }
            o.mc._visible = b != undefined; if (b == undefined) continue; host.setIcon(o, b.icon); o.ring._visible = b.bad; o.n.text = b.n > 0 ? String(b.n) : ""; }
    }
    static var SAMPLE:Array = [["The healer", 2, 1, .2, 1], ["The tank", 1, .62, 0, .4], ["Somebody else", 3, .25, 0, .7]]; // while the HUD is being arranged

    // ---- the game's own window: only its clips are hidden, as switching the module off would also take away invitations and votes. They come back by themselves when we are gone ----
    function game(v:Boolean):Void {
        var g:MovieClip = _root["teamgui"]; if (g == undefined || (v && !hid)) return; hid = !v; var a:Array = [g["m_CurrentTeam"], g["m_CurrentRaid"], g["m_DefensiveTargetClip"]];
        for (var i:Number = 0; i < 3; i++) { var c:MovieClip = a[i]; if (c == undefined) continue; var on_:Boolean = v || (i == 2 && !has(c["GetID"]())); if (c._visible != on_) c._visible = on_; } // a friend outside the group keeps the game's window
    }
    // The game makes a new window for every friend you choose, and a new list for every change of the group, each visible until our next frame. So the layer they are made in is transparent whenever nothing in it is wanted.
    // Not _visible: that one belongs to the client, which hides the layer for scenes. The question why somebody should leave the group is in there, too.
    function veil():Void {
        var g:MovieClip = _root["teamgui"]; if (g == undefined) return; var d:MovieClip = g["m_DefensiveTargetClip"]; var need:Boolean = SwlPadPrompt.up(g["m_VoteKickPrompt"]) || (!hid && (g["m_CurrentTeam"] != undefined || g["m_CurrentRaid"] != undefined)) || (d != undefined && !host.frames.used[1] && !(hid && has(d["GetID"]())));
        var a:Number = need ? 100 : 0; if (Math.round(g._alpha) != a) g._alpha = a;
    }
    function covered():Boolean { // one of our large windows lies over it. On a wide screen there is room for both
        var big:Boolean = false; for (var i:Number = 0; i < BIG.length; i++) if (BIG[i] == host.shown) big = true; if (!big || trying) return false; var w:Object = host.screens[host.shown].mc.getBounds(_root); var p:Object = place(); return p.xMin < w.xMax && p.xMax > w.xMin && p.yMin < w.yMax && p.yMax > w.yMin;
    }
    function place():Object { // the room we take, with the icons beside the rows
        var k:Number = mc._xscale / 100; var small:Boolean = list.length > 5; var wide:Number = small ? Math.ceil(list.length / COLUMN) * (SMALL_W + 6) : W + 5 + ICONS * 23; var high:Number = HEAD + (small ? Math.min(COLUMN, list.length) * (SMALL_H + 3) : list.length * (H + 2)); return {xMin:mc._x, yMin:mc._y, xMax:mc._x + wide * k, yMax:mc._y + high * k};
    }
    var listed:Boolean; // made anew since its rows were last compared with it
    var at:Number; // the step in which the list was made or drawn last
    var next:Array; // the new list, for one step: making it and drawing it are two steps, and so is the look into the bags (SwlPadGains.at). In a raid the three came together now and then, which was the largest step of a fight
    function frame():Void {
        game(!(active && SwlPadCfg.num("Party.HideGame") != 0)); // every frame, as the game shows them again whenever it arranges them
        var turned:Boolean = host.shown != seen; if (turned) { seen = host.shown; due = 0; } else if (host.gains.at == host.tick && !trying) return; var n:Number = getTimer(); if (n < due) return; var i:Number; // a window that opens or shuts is answered at once, and makes no list in the same step
        if (n >= counted && (!turned || trying)) { counted = n + 1000; at = host.tick; next = order(); if (trying && next.length == 1) for (i = 0; i < SAMPLE.length; i++) { var p:Array = SAMPLE[i]; next.push({fake:true, name:p[0], role:p[1], life:p[2], extra:p[3], charge:p[4], lead:i == 0 ? 1 : 0, team:0, id:new ID32(0, 0)}); } if (!trying) { due = 0; return; } }
        due = n + (n < fast ? 60 : 200); if (next != undefined) { list = next; next = undefined; listed = true; }
        active = shows(); var v:Boolean = active && !covered(); if (mc._visible != v) mc._visible = v; var many:Number = active ? list.length : 0; if (many != room) { room = many; host.map.settle(); } if (!v) return; at = host.tick; // an open map makes room
        var small:Boolean = list.length > 5; var sign:String; if (listed || was == "") { listed = false; sign = small ? "s" : ""; for (i = 0; i < list.length; i++) sign += "|" + key(list[i]) + "," + list[i].team; } if (sign != undefined && sign != was) { was = sign; build(small); SwlPadFrames.write(head, small ? "RAID   " + list.length : "PARTY"); turn = -1; }
        var now:ID32 = host.target.current(); var friend:ID32 = Character.GetClientCharacter().GetDefensiveTarget(); var parts:Number = Math.ceil(list.length / COLUMN); if (turn >= 0) turn = (turn + 1) % parts;
        for (i = 0; i < rows.length; i++) { // big raids a part at a time; whom you chose always
            var r:Object = rows[i]; var e:Object = list[i]; var hot:Boolean = !e.fake && SwlPadTarget.real(now) && now.Equal(e.id); var soft:Boolean = !e.fake && !hot && SwlPadTarget.real(friend) && friend.Equal(e.id); if (r.hot._visible != hot) r.hot._visible = hot; if (r.soft._visible != soft) r.soft._visible = soft; if (turn < 0 || i % parts == turn) draw(r, e);
        }
        if (turn < 0) turn = 0;
    }
}
