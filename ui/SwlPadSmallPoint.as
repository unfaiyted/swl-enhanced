// Healing by pointing at somebody in the game's list of the group ([Style1] PointHeal, docs/targeting.md). The game has this itself (GUI/Team/TeamGUI.as, TeamMember.as): while the pointer is on a member, that one is your friendly target; 2 means that the one you had before comes back when it leaves. Funcom only took the option out of the menu.
// So nothing of ours looks, chooses or runs while you play: one value of the game is set, and given back when the setting, this way of playing or our mod goes. Somebody who has set it without us keeps it.
import com.GameInterface.DistributedValue;
class SwlPadSmallPoint {
    static var NAME:String = "MouseOverTargeting"; static var BACK:Number = 2; static var told:Boolean = false;
    static function want(v:Boolean):Void {
        var now:Object = DistributedValue.GetDValue(NAME); if (now == undefined) return; // not the game we know
        var o:Object = SwlPadKept.read(); var e:Object = o.list[NAME];
        if (v) { if (Number(now) != 0) return; /* ours already, or the player's own */ if (o == undefined) { if (!told) { told = true; SwlPadSmall.print("Healing by pointing: restart the game once, then it works."); } return; } /* only noted may it be changed */ SwlPadKept.put(NAME, BACK); SwlPadSmall.say("pointing at the group: on"); return; }
        if (e == undefined) return; delete o.list[NAME]; SwlPadKept.write(o); if (SwlPadKept.code(now) != e.set) return; /* changed since, so it is the player's own */ DistributedValue.SetDValue(NAME, SwlPadKept.value(e.own)); SwlPadSmall.say("pointing at the group: as it was");
    }
}
