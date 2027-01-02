// Choosing targets with the d-pad: left / right through the enemies and people around, as they stand on the screen, up / down through yourself and
// your group. One press, one step. Logs what the client makes of it, see docs/targeting.md.
import com.GameInterface.*; import com.GameInterface.Game.*; import com.Utils.ID32;
class SwlPadTarget {
    static var RANGE:Number = 40; static var NEAR:Number = 20; static var MEET:Number = 30; static var REACH:Number = 5; static var CROWD:Number = 8; // metres: enemies, people of the game, players, talking; CROWD: so many players at most, the nearest
    var host:SwlPadBar; var seen:Object; var asked:Boolean; var due:Number; var picked:ID32; var why:String; var cross:Object; var tags:Array; var tagsAt:Number; var refused:Object; var got:Boolean; var aimed:ID32; var goal:ID32; var goalAt:Number; var turn:Object; var away:ID32; var awayAt:Number; var beside:ID32; var strolled:Boolean; var asks:SwlPadGameKeys; // strolled: the target was chosen with left / right; away: a member of the group who is not around, so the game cannot target them; only marked in our party list
    // Who is near: the game announces everybody who comes close, name tag or not. Name tags of others are off by default, but the fight list and the aim use the other two.
    function SwlPadTarget(b:SwlPadBar) { host = b; asks = new SwlPadGameKeys(b); seen = {}; asked = strolled = false; due = 0; tags = []; tagsAt = 0; why = ""; refused = {}; goalAt = 0; VicinitySystem.SignalDynelEnterVicinity.Connect(add, this); VicinitySystem.SignalDynelLeaveVicinity.Connect(remove, this); Nametags.SignalNametagAdded.Connect(add, this); Nametags.SignalNametagAddedToHatelist.Connect(add, this); }
    function stop():Void { asks.stop(); VicinitySystem.SignalDynelEnterVicinity.Disconnect(add, this); VicinitySystem.SignalDynelLeaveVicinity.Disconnect(remove, this); Nametags.SignalNametagAdded.Disconnect(add, this); Nametags.SignalNametagAddedToHatelist.Disconnect(add, this); cross.Disconnect(aim, this); untag(); }
    static function key(id:ID32):String { return id.GetType() + "_" + id.GetInstance(); }
    function add(id:ID32):Void { if (real(id) && id.GetType() == _global.Enums.TypeID.e_Type_GC_Character) seen[key(id)] = id; }
    function remove(id:ID32):Void { delete seen[key(id)]; delete refused[key(id)]; }
    function aim(id:ID32):Void { aimed = id; add(id); }
    function ask():Void { // our UI was reloaded after they had come near: name tags for a moment, to hear of them again
        asked = true; var a:Array = ["ShowVicinityNPCNametags"]; if (players()) a.push("ShowVicinityPlayerNametags"); for (var i:Number = 0; i < a.length; i++) if (!DistributedValue.GetDValue(a[i], false)) { DistributedValue.SetDValue(a[i], true); tags.push(a[i]); tagsAt = host.tick; } Nametags.RefreshNametags();
    }
    function untag():Void { while (tags.length) DistributedValue.SetDValue(String(tags.pop()), false); }
    static function real(id:ID32):Boolean { return id != undefined && !id.IsNull(); }
    static function named(id:ID32):String { if (!real(id)) return "nobody"; var n:String = Character.GetCharacter(id).GetName(); return n == undefined || n == "" ? SwlPadParty.named(id) : n; }
    static function said(id:ID32):String { return real(id) && id.IsPlayer() ? "a player" : named(id); } // for the log, which other people may get to read
    function current():ID32 { // the game keeps an enemy and a friend at the same time; the one chosen last counts
        if (real(away)) return away; var me:Character = Character.GetClientCharacter(); var foe:ID32 = me.GetOffensiveTarget(); var friend:ID32 = me.GetDefensiveTarget();
        if (real(picked) && real(friend) && picked.Equal(friend)) return friend; return real(foe) ? foe : friend;
    }
    function use(n:Number):Void { // numbers from mapped() in core.cpp. 13 to 18: an ability that the game has no key for, as a click on the game's own bar
        if (n > 12) { Shortcut.UseShortcut(host.acts.spellBase + n - 13); return; } if (n == 2 || n == 3) step(n == 2 ? -1 : 1); else if (n == 4) back(); else if (n == 5) host.screens[12].ask(); else if (n == 6 || n == 7) group(n == 6 ? -1 : 1); else if (n == 8) act(); else if (n == 10 || n == 11) step(n == 10 ? -1 : 1, true);
    }
    static function players(always:Boolean):Boolean { var P:Object = _global.com.GameInterface.PvPMinigame.PvPMinigame; return (always || SwlPadCfg.num("Settings.TargetPlayers") != 0) && P.InPvPPlayfield() != true && P.InMatchPlayfield() != true; } // in PvP nothing is added to what there was
    function around(only:Boolean):Array { // left to right. only: players, and nobody else
        var o:Array = []; var w:Number = Stage["visibleRect"].width; var h:Number = Stage["visibleRect"].height; var fight:Boolean = Character.GetClientCharacter().IsInCombat(); var npcs:Boolean = !fight && !only && SwlPadCfg.num("Settings.TargetNpcs") != 0; var folk:Boolean = !fight && players(only); var foes:Number = 0; var met:Array = [];
        var no:Object = {gone:0, dead:0, other:0, far:0, hidden:0, outside:0, refused:0, crowd:0}; var n:Number = 0; var gone:Array = [];
        for (var k:String in seen) {
            n++; if (getTimer() - refused[k] < 10000) { no.refused++; continue; } var c:Object = Character.GetCharacter(seen[k]); if (c == undefined) { no.gone++; gone.push(k); continue; } if (c.IsClientChar()) continue; if (c.IsDead()) { no.dead++; continue; } var foe:Boolean = c.IsEnemy(); var man:Boolean = !foe && seen[k].IsPlayer(); if (foe ? only : man ? !folk : !npcs || !c.IsNPC() || c.IsPet()) { no.other++; continue; } var far:Number = c.GetDistanceToPlayer(); if (far > (foe ? RANGE : man ? MEET : NEAR)) { no.far++; continue; }
            if (!c.IsRendered()) { no.hidden++; continue; } var p:Object = c.GetScreenPosition(); if (p == undefined || p.x < 0 || p.y < -h / 4 || p.x > w || p.y > h) { no.outside++; if (no.outside == 1) no.at = p.x + "/" + p.y + " of " + w + "/" + h; continue; } if (foe) foes++; (man ? met : o).push({id:seen[k], x:p.x, y:p.y, far:far, foe:foe, man:man});
        }
        if (foes > 0 && !only && SwlPadCfg.num("Settings.TargetPlayers") == 2) { no.other += met.length; met = []; } met.sortOn("far", Array.NUMERIC); var now:ID32 = current(); // in a full place the nearest are enough, or nobody gets past them to an enemy. Who is the target already counts, or the next press would begin anew
        for (var m:Number = 0; m < met.length; m++) if (m < CROWD || (real(now) && met[m].id.Equal(now))) o.push(met[m]); else no.crowd++;
        while (gone.length) delete seen[gone.pop()]; why = n + " near"; for (var r:String in no) if (no[r] != 0) why += ", " + r + " " + no[r];
        o.sortOn("x", Array.NUMERIC); return o;
    }
    function step(d:Number, only:Boolean):Void {
        var now:ID32 = current(); var a:Array = around(only);
        if (!a.length && !asked) { ask(); a = around(only); }
        var at:Number = -1; var i:Number; var all:Array = [];
        for (i = 0; i < a.length; i++) { if (real(now) && a[i].id.Equal(now)) at = i; all.push(said(a[i].id) + (a[i].foe ? "" : " (no enemy)") + " " + Math.round(a[i].x) + "," + Math.round(a[i].y) + " " + Math.round(a[i].far) + "m"); }
        if (a.length) {
            if (at >= 0) at = (at + d + a.length) % a.length;
            else { var mid:Number = Stage["visibleRect"].width / 2; var least:Number; for (i = 0; i < a.length; i++) { var s:Number = Math.abs(a[i].x - mid) / mid + a[i].far / RANGE / 2; if (at < 0 || s < least) { at = i; least = s; } } } // none yet: the one ahead, rather a near one; players count like all others
            choose(a[at].id); strolled = true;
        }
        SwlPadBar.say("target: " + (d < 0 ? "left" : "right") + ", aiming " + CharacterBase.IsInReticuleMode() + ", had " + said(now) + ", " + (a.length ? "picked " + said(a[at].id) : "found nobody") + " of " + a.length + ": " + all.join("; ").substr(0, 300) + " (" + why + ")");
    }
    function group(d:Number):Void { // yourself first, then the others in the game's order
        var all:Array = SwlPadParty.order(); var a:Array = []; var i:Number; var at:Number = -1; var now:ID32 = current(); for (i = 0; i < all.length; i++) if (!all[i].away || host.party.shows()) a.push(all[i]);
        for (i = 0; i < a.length; i++) if (real(now) && a[i].id.Equal(now)) at = i;
        at = at < 0 ? 0 : (at + d + a.length) % a.length; if (a[at].away) { away = a[at].id; awayAt = getTimer(); beside = Character.GetClientCharacter().GetDefensiveTarget(); due = 0; } else choose(a[at].id); host.party.wake();
        SwlPadBar.say("target: group, " + (at + 1) + " of " + a.length + ", " + said(a[at].id) + (a[at].away ? " (away)" : "") + ", aiming " + CharacterBase.IsInReticuleMode());
    }
    function choose(id:ID32):Void { away = undefined; got = strolled = false; picked = id; goal = undefined; turn = undefined; TargetingInterface.SetTarget(id); due = host.tick + 30; }
    function back():Void { if (host.keys.dismiss()) return; if (host.map.open && host.shown == 0) { host.map.close(); return; } if (real(away)) { away = undefined; host.party.wake(); return; } if (!real(current())) return; SwlPadBar.say("target: let go of " + said(current())); choose(new ID32(0, 0)); }

    function lost():Void { // the reticle cannot take a kept target away (src/keep.h), so let go of one that is of no more use
        var foe:ID32 = Character.GetClientCharacter().GetOffensiveTarget(); if (!real(foe) || (SwlPadCfg.num("Settings.KeepTarget") != 1 && !foe.Equal(picked))) return; var c:Object = Character.GetCharacter(foe); if (c == undefined) return; var far:Number = c.GetDistanceToPlayer();
        if (!c.IsDead() && far <= RANGE + 5) return; SwlPadBar.say("target: let go of " + said(foe) + ", " + (c.IsDead() ? "dead" : Math.round(far) + "m away")); picked = undefined; due = 0; TargetingInterface.SetTarget(new ID32(0, 0));
    }

    // ---- using the chosen one. The game's own key only knows whoever is under the reticle ----
    function act():Void { goal = undefined; turn = undefined; if (real(aimed) && aimed.GetType() == _global.Enums.TypeID.e_Type_GC_LootBag) return; // loot under the reticle: the game's key has it
        var id:ID32 = current(); if (!real(id) || (real(aimed) && aimed.Equal(id)) || host.shown > 0) return; if (id.IsPlayer()) { if (strolled && id.Equal(picked) && !real(aimed) && !id.Equal(Character.GetClientCharID()) && !Character.GetClientCharacter().IsInCombat() && !Character.GetCharacter(id).IsEnemy()) { goal = id; goalAt = getTimer(); } return; } // their menu. Not for somebody chosen in the group list: healers have one chosen all the time
        var c:Object = Character.GetCharacter(id); if (c == undefined || c.IsEnemy() || c.IsDead()) return; goal = id; goalAt = getTimer(); }
    static function message(s:String):Void { _global.com.GameInterface.Chat.SignalShowFIFOMessage.Emit(s, 0); }
    function follow():Void {
        if (turn != undefined) { face(); return; } if (goal == undefined || getTimer() - goalAt < 150) return; // that key may have opened something meanwhile
        var id:ID32 = goal; var CB:Object = CharacterBase; var w:MovieClip = SwlPadTalk.gameWin(id); if (host.shown > 0 || (goalAt > 0 && !CB.IsInReticuleMode())) { goal = undefined; return; }
        if (id.IsPlayer()) { goal = undefined; host.screens[12].ask(); return; } var c:Object = Character.GetCharacter(id); var far:Number = c.GetDistanceToPlayer(); goal = undefined; if (far > REACH) { message("Too far away"); return; }
        if (w != undefined && w["m_ShowWindow"] != false) { SwlPadBar.say("target: talking to the chosen one, " + Math.round(far * 10) / 10 + "m"); CB.ExitReticuleMode(); turn = {id:id, talk:true, at:getTimer(), n:0}; return; } // the way the game's key does it
        var kind:Number = kindOf(id); if (!(kind > 0)) return; turn = {id:id, talk:false, at:0, n:0, gx:.5, gy:.5};
    }
    static function kindOf(id:ID32):Number { var G:Object = _global.com.GameInterface; var n:Number = G.ProjectUtilsBase.GetInteractionType(id); return n == undefined ? G.ProjectUtils.GetInteractionType(id) : n; }
    static function look(s:String):Void { SwlPadLog.seq++; _global.com.GameInterface.LogBase.Warning("SwlPad", "look " + SwlPadLog.seq + " " + s); }
    function face():Void { // shops and the like open only through the game's key: turn the view there first, then have it pressed once
        var t:Object = turn; var n:Number = getTimer(); var CB:Object = CharacterBase;
        if (t.talk) { if (!CB.IsInReticuleMode()) { turn = undefined; QuestsBase.SignalOpenMissionWindow.Emit(t.id); } else if (n - t.at > 1000) turn = undefined; return; }
        if (host.shown > 0 || !CB.IsInReticuleMode()) { turn = undefined; return; } if (real(aimed) && aimed.Equal(t.id)) { turn = undefined; look("use"); SwlPadBar.say("target: turned to the chosen one in " + t.n + " steps"); return; }
        if (n - t.at < 110) return; var v:Object = Stage["visibleRect"]; var c:Object = Character.GetCharacter(t.id); var mx:Number = v.width / 2; var my:Number = v.height / 2; if (t.spot == undefined) t.spot = 0; var p:Object = spot(c, t.spot);
        if (t.n > 0 && good(p)) { t.gx = learn(t.gx, t.dx, t.x - p.x); t.gy = learn(t.gy, t.dy, t.y - p.y); } // how far the last step turned the view, whatever the mouse settings are
        if (t.n > 0 && good(p) && Math.abs(p.x - mx) < 4 && Math.abs(p.y - my) < 4) p = spot(c, ++t.spot); // there, and yet the reticle does not find them: something is in front, so another part of the body
        if (t.n >= 28 || t.spot > 3 || !good(p) || p.x < 0 || p.y < 0 || p.x > v.width || p.y > v.height) { turn = undefined; message("Step closer or zoom in, then try again"); SwlPadBar.say("target: could not turn to the chosen one, " + t.n + " steps, place " + t.spot + ", " + Math.round(c.GetDistanceToPlayer() * 10) / 10 + "m, camera " + Math.round(c.GetCameraDistance() * 10) / 10 + "m"); return; }
        t.at = n; t.n++; t.x = p.x; t.y = p.y; t.dx = step1((p.x - mx) * t.gx); t.dy = step1((p.y - my) * t.gy); look(t.dx + " " + t.dy);
    }
    static function good(p:Object):Boolean { return p != undefined && !isNaN(p.x) && !isNaN(p.y) && p.x > -9000; } // -90000: behind the camera
    static function spot(c:Object, i:Number):Object { // where to look: first what the client itself aims cameras at, then other heights between the feet and the name tag. The tag (141) hangs above the head, where the reticle finds nobody
        var A:Object = _global.Enums.AttractorPlace; var top:Object = c.GetScreenPosition(141); var feet:Object = A.e_Ground == undefined ? undefined : c.GetScreenPosition(A.e_Ground); var mid:Object = i > 0 || A.e_CameraAim == undefined ? undefined : c.GetScreenPosition(A.e_CameraAim);
        if (good(mid)) return mid; if (!good(feet) || !good(top) || feet.y - top.y < 4) return top; var k:Number = [.5, .4, .65, .25][i]; if (k == undefined) k = .5; return {x:top.x + (feet.x - top.x) * k, y:top.y + (feet.y - top.y) * k};
    }
    static function step1(d:Number):Number { return Math.round(Math.max(-250, Math.min(250, d * .8))); }
    static function learn(g:Number, sent:Number, moved:Number):Number { if (Math.abs(sent) < 4 || Math.abs(moved) < 3) return g; var r:Number = sent / moved; return Math.max(-4, Math.min(4, r)); }
    static function tabs():Boolean { return SwlPadCfg.num("Settings.TabTarget") != 0 && !SwlPadMode.wanted(); } // only the controller: with mouse and keyboard the line may stand there and means nothing, as in the core
    function frame():Void { // did it stick?
        if (asks.due > 0 || host.tick % 600 == 0) asks.frame(); if (turn != undefined || goal != undefined) follow(); if (host.tick % 6 == 0 && SwlPadCfg.num("Settings.KeepTarget") != 0 && tabs()) lost();
        if (away != undefined && real(away) && host.shown == 0) { var f:ID32 = Character.GetClientCharacter().GetDefensiveTarget(); if (getTimer() - awayAt > 10000 || (real(f) ? !(real(beside) && f.Equal(beside)) : real(beside))) away = undefined; } // the game has moved on
        if (cross == undefined) { cross = _global.com.Utils.GlobalSignal.SignalCrosshairTargetUpdated; cross.Connect(aim, this); } if (!asked && host.tick > 60 && tabs()) ask(); if (tags.length && host.tick - tagsAt > 15) untag();
        if (due == 0) return; var now:ID32 = current(); var kept:Boolean = real(picked) ? real(now) && now.Equal(picked) : !real(now); if (kept) got = true; if (host.tick < due) return; due = 0; if (!got && real(picked)) refused[key(picked)] = getTimer(); // some cannot be targets: leave them out for a while. Not one that was, and that the reticle dropped again
        SwlPadBar.say("target: a second later it is " + said(now) + (kept ? ", kept" : ", not kept") + ", aiming " + CharacterBase.IsInReticuleMode());
    }
}
