// Targets with mouse and keyboard, beside our hotbars (docs/targeting.md): Tab is the next enemy, Shift and Tab the one before, and a click on somebody makes them the target. Nothing here attacks, or turns the view or the character.
// The DLL says when (src/keymap.h, src/mouse.h); who is near comes from the client's own announcements, as in SwlPadTarget, which does this for the controller.
import com.GameInterface.*; import com.GameInterface.Game.*; import com.Utils.ID32;
class SwlPadDeskTarget {
    static var BACK:Number = 1000; static var PREV:Number = 2; static var NEXT:Number = 3; static var CLICK:Number = 12; static var RANGE:Number = 40; static var MEET:Number = 30; static var CROWD:Number = 8; // ms after the pointer has left the interface in which the game may give back the friend you had; the numbers of the DLL, all below those of items; metres, and for people; of these only so many, the nearest, as in SwlPadTarget
    static var TAG:Number = 141; static var SLIM:Number = .3; static var TALL:Number = 60; // the place of the name above a head; half as wide as this share of the height; how tall somebody is on the screen if their feet are not told
    var host:SwlPadDesk; var seen:Object; var refused:Object; var picked:ID32; var got:Boolean; var due:Number; var why:String; var tags:Array; var tagsAt:Number; var askedAt:Number; var foe:String; var friend:String; var changedAt:Number; var had:String; var hadAt:Number; var taken:ID32; var spot:Object; var on_:Boolean; var clicks:Boolean; var classic:Boolean; var keep:Number; var foes:Number; var coverX:Number; var coverY:Number; var coverAt:Number; // had: the friend when the pointer came onto the interface, and when it was last there; cover: where the pointer last lay on something of the interface; spot: a click with the pointer of the game, for which we wait whether the game takes somebody by itself
    function SwlPadDeskTarget(h:SwlPadDesk) { host = h; seen = {}; refused = {}; tags = []; due = tagsAt = changedAt = keep = 0; why = foe = friend = ""; got = on_ = classic = false; VicinitySystem.SignalDynelEnterVicinity.Connect(add, this); VicinitySystem.SignalDynelLeaveVicinity.Connect(remove, this); Nametags.SignalNametagAdded.Connect(add, this); Nametags.SignalNametagAddedToHatelist.Connect(add, this); }
    function stop():Void { VicinitySystem.SignalDynelEnterVicinity.Disconnect(add, this); VicinitySystem.SignalDynelLeaveVicinity.Disconnect(remove, this); Nametags.SignalNametagAdded.Disconnect(add, this); Nametags.SignalNametagAddedToHatelist.Disconnect(add, this); untag(); }

    // ---- settings ----
    function usual(k:String):Number { // what counts while nothing is in the file. As in src/mapper.h, also that the two names of the first trial (FreeClicks, ClickWay) still count
        if (host.way == 2 && (k == "TabKey" || k == "ClickTarget" || k == "KeepTarget" || k == "ViewButton" || k == "NoAttack" || k == "LeftClick" || k == "RightClick" || k == "ClassicMouse")) return 0; /* with extra hotbars all of this stays the game's */ if (k == "TabKey" || k == "ClickTarget" || k == "ClassicClick" || k == "ClassicTurn" || k == "ClassicTap" || k == "ClassicDrop") return 1; if (k == "ClassicMouse") return 0; if (k == "KeepTarget") return host.num("TabKey") != 0 || host.num("ClickTarget") != 0 ? 1 : 0; if (k == "LeftClick" || k == "RightClick") return host.num("NoAttack"); /* the older name, for both */ if (k != "ViewButton" && k != "NoAttack") return undefined; return host.num("FreeClicks") != 0 && (host.num("ClickWay") == 2) == (k == "NoAttack") ? 1 : 0;
    }
    static function rows():Array { // for the window, see SwlPadDeskPage.rows. def: as the mod comes; the same as usual() with an empty file
        return [{k:"TabKey", def:1, name:"Tab is the next enemy", kind:"b", about:"With Shift the one before. It only chooses and never attacks, and only among those on the screen. With the mouse as in The Secret World it goes on to people after the enemies, while you do not fight. Off: Tab does nothing by itself, and can be the key of a slot. The potion is on the first hotbar."},
            {k:"ClickTarget", def:1, name:"A click on somebody makes them your target", kind:"b", about:"While there is a pointer: with Alt, or always if the right button turns the view. It never attacks. If people stand close together, Tab helps."},
            {k:"KeepTarget", def:1, name:"Your enemy stays the target", kind:"e", list:[0, 1, 2], words:["No", "Until another", "Until you change"], about:"Until another: until you aim at somebody else. No: as in the game, which drops the one you chose after half a second."},
            {k:"ViewButton", def:0, name:"The right button turns the view", kind:"b", about:"Not tried in the game yet. The pointer is always there, and the view turns only while you hold the right button. No click attacks, talks or opens; F talks and opens. What the buttons do without this is under \"Keys\"."},
            {k:"ClassicMouse", def:0, name:"The mouse as in The Secret World", kind:"b", about:"On trial. The pointer is always there and your windows stay open while you walk and fight; only what belongs to a place closes when you walk away: a talk, loot, a keypad, a computer. Hold the left button: the camera turns. Hold the right one: you turn with it. Hold both: you run. A click chooses, talks, opens and picks up, and your abilities go to your target without the reticle. Back at any time: here, or /padmode mouse in the chat. The four lines below belong to it, the ones above about clicks do not count then."},
            {k:"ClassicClick", def:1, name:"    Click on people and things in the world", kind:"b", about:"The game itself lets only its game masters click in the world. With this on, our mod skips that check, on your own computer. Your character gets no rights by it, and a click only does what F and the reticle can do as well. Funcom has not approved it. Switch it off if you do not want that: a click then finds nobody, and turning, running, F and Tab stay as they are."},
            {k:"ClassicTurn", def:1, name:"    A and D turn you", kind:"b", about:"As it was in The Secret World: they turn you, and step aside while you hold the right button. Off: they always step aside, as in Secret World Legends."},
            {k:"ClassicTap", def:1, name:"    A right click talks and opens, too", kind:"b", about:"A short click with the right button does what one with the left button does: choose, talk, open, pick up."},
            {k:"ClassicDrop", def:1, name:"    A click on nothing lets your target go", kind:"b", about:"A short click on empty ground. Off: your target stays until you choose another."}];
    }
    function config():Void { on_ = host.num("TabKey") != 0 || host.num("ClickTarget") != 0; clicks = host.num("ClickTarget") != 0; keep = host.num("KeepTarget"); classic = host.num("ClassicMouse") != 0; }

    // ---- who is there ----
    static function real(id:ID32):Boolean { return id != undefined && !id.IsNull(); }
    static function key(id:ID32):String { return real(id) ? id.GetType() + "_" + id.GetInstance() : ""; }
    static function said(id:ID32):String { return !real(id) ? "nobody" : id.IsPlayer() ? "a player" : String(Character.GetCharacter(id).GetName()); } // for the log, which other people may get to read
    function add(id:ID32):Void { if (real(id) && id.GetType() == _global.Enums.TypeID.e_Type_GC_Character) seen[key(id)] = id; }
    function remove(id:ID32):Void { delete seen[key(id)]; delete refused[key(id)]; }
    function ask():Void { // we were loaded after they had come near: name tags for a moment, to hear of them again
        askedAt = getTimer(); var P:Object = _global.com.GameInterface.PvPMinigame.PvPMinigame; var a:Array = ["ShowVicinityNPCNametags"]; if (P.InPvPPlayfield() != true && P.InMatchPlayfield() != true) a.push("ShowVicinityPlayerNametags"); for (var i:Number = 0; i < a.length; i++) if (!DistributedValue.GetDValue(a[i], false)) { DistributedValue.SetDValue(a[i], true); tags.push(a[i]); tagsAt = host.tick; } Nametags.RefreshNametags();
    }
    function untag():Void { while (tags.length) DistributedValue.SetDValue(String(tags.pop()), false); }
    static function good(p:Object):Boolean { return p != undefined && !isNaN(p.x) && !isNaN(p.y) && p.x > -9000; } // -90000: behind the camera
    function people():Boolean { // does Tab reach them, too? Only with the mouse as in The Secret World, where the pointer chooses friend and enemy alike, and never in a fight or in PvP
        if (host.num("ClassicMouse") == 0 || Character.GetClientCharacter().IsInCombat()) return false; var P:Object = _global.com.GameInterface.PvPMinigame.PvPMinigame; return P.InPvPPlayfield() != true && P.InMatchPlayfield() != true;
    }
    function current():ID32 { // the game keeps an enemy and a friend at the same time; the one chosen last counts
        var me:Character = Character.GetClientCharacter(); var a:ID32 = me.GetOffensiveTarget(); if (!people()) return a; var b:ID32 = me.GetDefensiveTarget(); return real(b) && (!real(a) || b.Equal(picked)) ? b : a;
    }
    function around():Array { // those on the screen: the enemies from left to right, and after them people, if they count
        var o:Array = []; var v:Object = Stage["visibleRect"]; var gone:Array = []; var no:Object = {dead:0, other:0, far:0, hidden:0, outside:0, refused:0, crowd:0}; var folk:Boolean = people(); var met:Array = []; var n:Number = 0; for (var k:String in seen) {
            n++; var c:Object = Character.GetCharacter(seen[k]); if (c == undefined) { gone.push(k); continue; } if (getTimer() - refused[k] < 10000) { no.refused++; continue; } if (c.IsClientChar()) { no.other++; continue; } var foe:Boolean = c.IsEnemy(); if (!foe && (!folk || (!seen[k].IsPlayer() && (!c.IsNPC() || c.IsPet())))) { no.other++; continue; } if (c.IsDead()) { no.dead++; continue; } var far:Number = c.GetDistanceToPlayer(); if (far > (foe ? RANGE : MEET)) { no.far++; continue; } if (!c.IsRendered()) { no.hidden++; continue; }
            var p:Object = c.GetScreenPosition(); if (!good(p) || p.x < 0 || p.y < -v.height / 4 || p.x > v.width || p.y > v.height) { no.outside++; continue; } (foe ? o : met).push({id:seen[k], x:p.x, far:far}); }
        while (gone.length) delete seen[gone.pop()]; var now:ID32 = met.length > CROWD ? current() : undefined; if (met.length > CROWD) { met.sortOn("far", Array.NUMERIC); var few:Array = []; for (var m:Number = 0; m < met.length; m++) if (m < CROWD || (real(now) && met[m].id.Equal(now))) few.push(met[m]); else no.crowd++; met = few; } // who is the target already stays in, or the next press would begin anew
        why = n + " near"; for (var r:String in no) if (no[r] != 0) why += ", " + r + " " + no[r]; o.sortOn("x", Array.NUMERIC); met.sortOn("x", Array.NUMERIC); foes = o.length; if (met.length) why += ", people " + met.length; return o.concat(met);
    }
    function under(px:Number, py:Number):ID32 { // whoever stands at this place of the screen: from the name above the head down to the feet. The client itself can only tell what is under the reticle
        var v:Object = Stage["visibleRect"]; px -= v.x; py -= v.y; var best:ID32; var least:Number; for (var k:String in seen) {
            var c:Object = Character.GetCharacter(seen[k]); if (c == undefined || c.IsClientChar() || c.IsDead() || !c.IsRendered()) continue; if (c.IsPet() && !c.IsEnemy()) continue; var far:Number = c.GetDistanceToPlayer(); if (far > RANGE) continue; var top:Object = c.GetScreenPosition(TAG); if (!good(top)) continue;
            var feet:Object = c.GetScreenPosition(_global.Enums.AttractorPlace.e_Ground); var h:Number = good(feet) ? feet.y - top.y : 0; var x:Number = h < 8 ? top.x : (top.x + feet.x) / 2; if (h < 8) h = TALL; var half:Number = Math.max(14, h * SLIM); var off:Number = Math.abs(px - x); if (off > half + 6 || py < top.y - 14 || py > top.y + h + 8) continue;
            var s:Number = off / half + far / RANGE; if (best == undefined || s < least) { best = seen[k]; least = s; } }
        return best;
    }

    // ---- choosing ----
    function use(n:Number):Void { // from the DLL: one press, one step
        if (host.arranging || host.page.asks) return; if (n == PREV || n == NEXT) step(n == PREV ? -1 : 1); else if (n == CLICK && host.num("ClickTarget") != 0 && !host.circle && !host.held && !CharacterBase.IsInReticuleMode() && open(_root._xmouse, _root._ymouse) && !covered(_root._xmouse, _root._ymouse)) { look(); spot = {x:_root._xmouse, y:_root._ymouse, at:getTimer()}; }
    }
    static function open(x:Number, y:Number):Boolean { var M:Object = _global.Mouse; return M.getTopMostEntity == undefined || M.getTopMostEntity(x, y, false) == undefined; } // nothing of the interface is there: the client asks the same before it gives a click to the world
    function covered(x:Number, y:Number):Boolean { return getTimer() - coverAt < 700 && Math.abs(x - coverX) < 6 && Math.abs(y - coverY) < 6; } // we hear of a click after it: a window it has closed is gone by then, and whoever stands behind was not meant
    function click(x:Number, y:Number):Void { // while the game aims and the pointer is ours. The game hears nothing of this click
        if (host.num("ClickTarget") == 0 || !open(x, y)) return; var id:ID32 = under(x, y); if (id != undefined) choose(id, "a click");
    }
    function step(d:Number):Void {
        look(); var now:ID32 = current(); var a:Array = around(); if (!a.length && !(getTimer() - askedAt < 10000)) { ask(); a = around(); } if (!a.length) { SwlPadDesk.say("target: Tab found nobody (" + why + ")"); return; }
        var at:Number = -1; var i:Number; for (i = 0; i < a.length; i++) if (real(now) && a[i].id.Equal(now)) at = i;
        if (at >= 0) at = (at + d + a.length) % a.length; else { var mid:Number = Stage["visibleRect"].width / 2; var least:Number; var most:Number = foes > 0 ? foes : a.length; for (i = 0; i < most; i++) { var s:Number = Math.abs(a[i].x - mid) / mid + a[i].far / RANGE / 2; if (at < 0 || s < least) { at = i; least = s; } } } // none yet: the one ahead, rather a near one, and an enemy before anybody else
        choose(a[at].id, "Tab, " + (at + 1) + " of " + a.length + " (" + why + ")");
    }
    function choose(id:ID32, how:String):Void { got = false; picked = id; spot = undefined; due = host.tick + 30; TargetingInterface.SetTarget(id); SwlPadDesk.say("target: " + said(id) + ", by " + how); }
    function look():Void { var me:Character = Character.GetClientCharacter(); var a:String = key(me.GetOffensiveTarget()); var b:String = key(me.GetDefensiveTarget()); var free:Boolean = !classic || open(_root._xmouse, _root._ymouse); if (!free) { if (had == undefined) had = friend; hadAt = getTimer(); } else if (had != undefined && getTimer() - hadAt > BACK) had = undefined; if (a == foe && b == friend) return; var mine:String = key(picked); if (a != foe && a != "" && a != mine) { changedAt = getTimer(); taken = me.GetOffensiveTarget(); if (classic) picked = taken; } else if (b != friend && b != "" && b != mine) { changedAt = getTimer(); taken = undefined; if (classic && free && b != had) picked = me.GetDefensiveTarget(); } /* as in The Secret World the DLL chooses who was clicked: that is the player's choice like one with Tab. Not if the pointer lies on the list of the group, and not if the game gives back the friend from before that (PointHeal) */ foe = a; friend = b; } // has the game taken somebody? taken: an enemy
    function settle():Void { // a click with the pointer of the game: it may have taken somebody by itself, and knows better who was there. Choosing the same one again only marks them as yours (src/keep.h)
        look(); var s:Object = spot; spot = undefined; if (changedAt > s.at - 400) { if (taken != undefined) choose(taken, "the game's click"); return; }
        var id:ID32 = under(s.x, s.y); if (id != undefined) choose(id, "a click with the game's pointer");
    }
    function lost():Void { // the reticle cannot take a kept target away, so let go of one that is of no more use
        var f:ID32 = Character.GetClientCharacter().GetOffensiveTarget(); if (!real(f) || (keep != 1 && !f.Equal(picked))) return; var c:Object = Character.GetCharacter(f); if (c == undefined) return; var far:Number = c.GetDistanceToPlayer(); if (!c.IsDead() && far <= RANGE + 5) return;
        SwlPadDesk.say("target: let go of " + said(f) + ", " + (c.IsDead() ? "dead" : Math.round(far) + "m away")); picked = undefined; due = 0; TargetingInterface.SetTarget(new ID32(0, 0));
    }
    function frame(tick:Number):Void {
        if (clicks && tick % 4 == 1 && !host.live && !CharacterBase.IsInReticuleMode() && !open(_root._xmouse, _root._ymouse)) { coverX = _root._xmouse; coverY = _root._ymouse; coverAt = getTimer(); }
        if (tags.length && tick - tagsAt > 15) untag(); if (on_ && askedAt == undefined && tick > 60) ask(); if (spot != undefined && getTimer() - spot.at > 120) settle(); if (tick % 6 == 3) { if (on_) look(); if (keep != 0) lost(); }
        if (due == 0) return; var me:Character = Character.GetClientCharacter(); var a:ID32 = me.GetOffensiveTarget(); var b:ID32 = me.GetDefensiveTarget(); if ((real(a) && a.Equal(picked)) || (real(b) && b.Equal(picked))) got = true; if (tick < due) return; due = 0; if (!got) { refused[key(picked)] = getTimer(); SwlPadDesk.say("target: " + said(picked) + " never became the target"); } // some cannot be targets: Tab leaves them out for a while
    }
}
