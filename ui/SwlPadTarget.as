// Choosing targets with the d-pad: left / right through the enemies and people around, as they stand on the screen, up / down through yourself and
// your group. One press, one step. Logs what the client makes of it, see docs/targeting.md.
import com.GameInterface.*; import com.GameInterface.Game.*; import com.Utils.ID32;
class SwlPadTarget {
    static var RANGE:Number = 40; static var NEAR:Number = 20; // metres: enemies, others
    var host:SwlPadBar; var seen:Object; var asked:Boolean; var due:Number; var picked:ID32;
    function SwlPadTarget(b:SwlPadBar) { host = b; seen = {}; asked = false; due = 0; Nametags.SignalNametagAdded.Connect(add, this); Nametags.SignalNametagAddedToHatelist.Connect(add, this); Nametags.SignalNametagRemoved.Connect(remove, this); Nametags.SignalAllNametagsRemoved.Connect(clear, this); }
    function stop():Void { Nametags.SignalNametagAdded.Disconnect(add, this); Nametags.SignalNametagAddedToHatelist.Disconnect(add, this); Nametags.SignalNametagRemoved.Disconnect(remove, this); Nametags.SignalAllNametagsRemoved.Disconnect(clear, this); }
    static function key(id:ID32):String { return id.GetType() + "_" + id.GetInstance(); }
    function add(id:ID32):Void { seen[key(id)] = id; }
    function remove(id:ID32):Void { delete seen[key(id)]; }
    function clear():Void { seen = {}; }
    static function real(id:ID32):Boolean { return id != undefined && !id.IsNull(); }
    static function named(id:ID32):String { return real(id) ? Character.GetCharacter(id).GetName() : "nobody"; }
    function current():ID32 { // the game keeps an enemy and a friend at the same time; the one chosen last counts
        var me:Character = Character.GetClientCharacter(); var foe:ID32 = me.GetOffensiveTarget(); var friend:ID32 = me.GetDefensiveTarget();
        if (real(picked) && real(friend) && picked.Equal(friend)) return friend; return real(foe) ? foe : friend;
    }
    function use(n:Number):Void { // numbers from mapped() in core.cpp
        if (n == 2 || n == 3) step(n == 2 ? -1 : 1); else if (n == 4) back(); else if (n == 5) host.request(12); else if (n == 6 || n == 7) group(n == 6 ? -1 : 1);
    }
    function around():Array { // left to right
        var o:Array = []; var w:Number = Stage["visibleRect"].width; var h:Number = Stage["visibleRect"].height; var fight:Boolean = Character.GetClientCharacter().IsInCombat() || SwlPadCfg.num("Settings.TargetNpcs") == 0;
        for (var k:String in seen) {
            var c:Object = Character.GetCharacter(seen[k]); if (c == undefined || c.IsDead()) continue; var foe:Boolean = c.IsEnemy(); if (!foe && (fight || !c.IsNPC() || c.IsPet())) continue; var far:Number = c.GetDistanceToPlayer(); if (far > (foe ? RANGE : NEAR)) continue;
            var p:Object = c.GetScreenPosition(); if (p == undefined || !c.IsRendered() || p.x < 0 || p.y < 0 || p.x > w || p.y > h) continue; o.push({id:seen[k], x:p.x, y:p.y, far:far, name:c.GetName(), foe:foe});
        }
        o.sortOn("x", Array.NUMERIC); return o;
    }
    function step(d:Number):Void {
        if (!asked) { asked = true; var none:Boolean = true; for (var k:String in seen) none = false; if (none) Nametags.RefreshNametags(); } // our UI was loaded after they had appeared
        var now:ID32 = current(); var a:Array = around(); var at:Number = -1; var i:Number; var all:Array = [];
        for (i = 0; i < a.length; i++) { if (real(now) && a[i].id.Equal(now)) at = i; all.push(a[i].name + (a[i].foe ? "" : " (no enemy)") + " " + Math.round(a[i].x) + "," + Math.round(a[i].y) + " " + Math.round(a[i].far) + "m"); }
        if (a.length) {
            if (at >= 0) at = (at + d + a.length) % a.length;
            else { var mid:Number = Stage["visibleRect"].width / 2; for (i = 0, at = 0; i < a.length; i++) if (Math.abs(a[i].x - mid) < Math.abs(a[at].x - mid)) at = i; } // none yet: the one ahead
            choose(a[at].id);
        }
        SwlPadBar.say("target: " + (d < 0 ? "left" : "right") + ", aiming " + CharacterBase.IsInReticuleMode() + ", had " + named(now) + ", " + (a.length ? "picked " + a[at].name : "found nobody") + " of " + a.length + ": " + all.join("; ").substr(0, 300));
    }
    function group(d:Number):Void { // yourself first, then the others in the game's order
        var me:ID32 = Character.GetClientCharID(); var a:Array = [me]; var team:Object = TeamInterface.GetClientTeamInfo(); var i:Number; var at:Number = -1; var now:ID32 = current();
        if (team != undefined) for (i = 0; i < 10; i++) { var id:ID32 = team.GetTeamMemberID(i); if (real(id) && !id.Equal(me)) a.push(id); }
        for (i = 0; i < a.length; i++) if (real(now) && a[i].Equal(now)) at = i;
        at = at < 0 ? 0 : (at + d + a.length) % a.length; choose(a[at]); SwlPadBar.say("target: group, " + (at + 1) + " of " + a.length + ", " + named(a[at]) + ", aiming " + CharacterBase.IsInReticuleMode());
    }
    function choose(id:ID32):Void { picked = id; TargetingInterface.SetTarget(id); due = host.tick + 30; }
    function back():Void { if (!real(current())) return; SwlPadBar.say("target: let go of " + named(current())); choose(new ID32(0, 0)); }
    function frame():Void { // did it stick?
        if (due == 0 || host.tick < due) return; due = 0; var now:ID32 = current(); var kept:Boolean = real(picked) ? real(now) && now.Equal(picked) : !real(now);
        SwlPadBar.say("target: a second later it is " + named(now) + (kept ? ", kept" : ", not kept") + ", aiming " + CharacterBase.IsInReticuleMode());
    }
}
