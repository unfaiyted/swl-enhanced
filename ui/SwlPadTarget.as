// Chooses the enemy to the left or right of the current target, as they stand on the screen. One press, one step.
// An experiment so far: it logs what the client makes of it, see docs/targeting.md.
import com.GameInterface.*; import com.GameInterface.Game.*; import com.Utils.ID32;
class SwlPadTarget {
    static var RANGE:Number = 40;
    var host:SwlPadBar; var seen:Object; var asked:Boolean; var due:Number; var picked:ID32;
    function SwlPadTarget(b:SwlPadBar) { host = b; seen = {}; asked = false; due = 0; Nametags.SignalNametagAdded.Connect(add, this); Nametags.SignalNametagAddedToHatelist.Connect(add, this); Nametags.SignalNametagRemoved.Connect(remove, this); Nametags.SignalAllNametagsRemoved.Connect(clear, this); }
    function stop():Void { Nametags.SignalNametagAdded.Disconnect(add, this); Nametags.SignalNametagAddedToHatelist.Disconnect(add, this); Nametags.SignalNametagRemoved.Disconnect(remove, this); Nametags.SignalAllNametagsRemoved.Disconnect(clear, this); }
    static function key(id:ID32):String { return id.GetType() + "_" + id.GetInstance(); }
    function add(id:ID32):Void { seen[key(id)] = id; }
    function remove(id:ID32):Void { delete seen[key(id)]; }
    function clear():Void { seen = {}; }
    static function real(id:ID32):Boolean { return id != undefined && !id.IsNull(); }
    static function named(id:ID32):String { return real(id) ? Character.GetCharacter(id).GetName() : "nobody"; }
    function enemies():Array { // left to right
        var o:Array = []; var w:Number = Stage["visibleRect"].width; var h:Number = Stage["visibleRect"].height;
        for (var k:String in seen) {
            var c:Character = Character.GetCharacter(seen[k]); if (c == undefined || c.IsDead() || !c.IsEnemy()) continue; var far:Number = c.GetDistanceToPlayer(); if (far > RANGE) continue;
            var p:Object = c.GetScreenPosition(); if (p == undefined || !c.IsRendered() || p.x < 0 || p.y < 0 || p.x > w || p.y > h) continue; o.push({id:seen[k], x:p.x, y:p.y, far:far, name:c.GetName()});
        }
        o.sortOn("x", Array.NUMERIC); return o;
    }
    function step(d:Number):Void {
        if (!asked) { asked = true; var none:Boolean = true; for (var k:String in seen) none = false; if (none) Nametags.RefreshNametags(); } // our UI was loaded after they had appeared
        var now:ID32 = Character.GetClientCharacter().GetOffensiveTarget(); var a:Array = enemies(); var at:Number = -1; var i:Number; var all:Array = [];
        for (i = 0; i < a.length; i++) { if (real(now) && a[i].id.Equal(now)) at = i; all.push(a[i].name + " " + Math.round(a[i].x) + "," + Math.round(a[i].y) + " " + Math.round(a[i].far) + "m"); }
        if (a.length) {
            if (at >= 0) at = (at + d + a.length) % a.length;
            else { var mid:Number = Stage["visibleRect"].width / 2; for (i = 0, at = 0; i < a.length; i++) if (Math.abs(a[i].x - mid) < Math.abs(a[at].x - mid)) at = i; } // none yet: the one ahead
            picked = a[at].id; TargetingInterface.SetTarget(picked); due = host.tick + 30;
        }
        SwlPadBar.say("target: " + (d < 0 ? "left" : "right") + ", aiming " + CharacterBase.IsInReticuleMode() + ", had " + named(now) + ", " + (a.length ? "picked " + a[at].name : "found nobody") + " of " + a.length + ": " + all.join("; ").substr(0, 300));
    }
    function frame():Void { // did it stick?
        if (due == 0 || host.tick < due) return; due = 0; var now:ID32 = Character.GetClientCharacter().GetOffensiveTarget();
        SwlPadBar.say("target: a second later it is " + named(now) + (real(now) && now.Equal(picked) ? ", kept" : ", not kept") + ", aiming " + CharacterBase.IsInReticuleMode());
    }
}
