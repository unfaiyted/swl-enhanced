// Following a member of your group, with the game's own /follow. Here: whom, sending the line, and the sign with the button that ends it. The addon "follow" (docs/follow.md) watches over it, ends it, and tells us in lines meant for the chat; without it nothing in here does anything.
import com.GameInterface.Game.*; import com.Utils.ID32;
class SwlPadFollow {
    static var REACH:Number = 25; // metres: the game gives up beyond that
    var host:SwlPadBar; var mc:MovieClip; var going:Boolean; var id:ID32; var wish:ID32; var at:Number; var step:Number; var until:Number; var said:String; var hint:SwlPadHint; var wide:Number; // step of a start: 1 waits for the target, 2 sent, waits for the game
    function SwlPadFollow(m:MovieClip, b:SwlPadBar) { mc = m; host = b; going = mc._visible = false; step = until = 0; said = ""; }
    static function ready():Boolean { return SwlPadCfg.num("Addons.follow") != 0; }
    static function may(who:ID32):Boolean { // the game lets you follow only members of your group or raid
        if (!ready() || !SwlPadTarget.real(who) || !who.IsPlayer() || who.Equal(Character.GetClientCharID())) return false; return SwlPadParty.belongs(who);
    }
    function no(why:String):Void { step = 0; SwlPadTarget.message(why); SwlPadBar.say("follow: no, " + why.toLowerCase()); }
    function start(who:ID32):Void { // who: from a menu, otherwise the one chosen
        if (!ready()) { no("Switch on the addon Follow first"); return; } if (going || step > 0) return; var me:Character = Character.GetClientCharacter(); if (who == undefined) who = me.GetDefensiveTarget();
        if (!SwlPadTarget.real(who) || !who.IsPlayer() || who.Equal(Character.GetClientCharID())) { no("Choose somebody of your group first"); return; } if (!may(who)) { no("You can only follow members of your group"); return; }
        if (me.IsInCombat()) { no("You cannot follow in a fight"); return; } var c:Object = Character.GetCharacter(who); if (c == undefined || c.GetDistanceToPlayer() > REACH) { no("They are too far away to follow"); return; } if (me.IsDead() || c.IsDead()) { no("Not now"); return; }
        wish = who; step = 1; at = getTimer(); if (SwlPadTarget.real(me.GetOffensiveTarget())) host.target.choose(new ID32(0, 0)); if (!chosen()) host.target.choose(who); // the game's command takes an enemy first, if there is one
    }
    function near():Void { // the slot "Follow: on / off": the friend you have chosen if they may be followed, otherwise whoever of your group is nearest
        var who:ID32 = Character.GetClientCharacter().GetDefensiveTarget(); if (ready() && !may(who)) { who = undefined; var a:Array = SwlPadParty.order(); var d:Number = REACH; for (var i:Number = 0; i < a.length; i++) { var c:Object = a[i].me ? undefined : Character.GetCharacter(a[i].id); var m:Number = c == undefined || c.IsDead() ? NaN : Number(c.GetDistanceToPlayer()); if (m <= d) { d = m; who = a[i].id; } } if (who == undefined) { no("Nobody of your group is near enough to follow"); return; } } start(who);
    }
    function chosen():Boolean { var me:Character = Character.GetClientCharacter(); var f:ID32 = me.GetDefensiveTarget(); return !SwlPadTarget.real(me.GetOffensiveTarget()) && SwlPadTarget.real(f) && f.Equal(wish); }
    static function heard(s:String):Boolean { if (s.substr(0, 9) != "[follow] ") return false; SwlPadBar.inst.trail.told(s.substr(9).split(" ")); return true; } // a line of the addon, not for the chat
    function told(a:Array):Void {
        if (a[0] == "start") { start(a[2] > 0 ? new ID32(Number(a[1]), Number(a[2])) : undefined); return; } // /padfollow, or "Follow" in the menu for a player
        step = 0; if (a[0] == "1") { going = true; id = new ID32(Number(a[1]), Number(a[2])); until = 0; words("Following " + name() + "     Circle: stop"); return; }
        if (!going) return; going = false; var why:String = a.slice(1).join(" "); if (why == "") { until = 0; mc._visible = false; } else { until = getTimer() + 4000; words("No longer following: " + why); }
    }
    function name():String { var s:String = SwlPadTarget.named(id); return s == undefined || s == "" ? "somebody" : s.length > 22 ? s.substr(0, 20) + "..." : s; }
    function words(s:String):Void { // looks like the sign for abilities that wait for their place on the ground, SwlPadPlace
        if (s != said || hint == undefined) { said = s; if (hint == undefined) hint = new SwlPadHint(mc.createEmptyMovieClip("over", 2), "hint", -300, -12, 600, 15, "center", true, 0xFFFFFF); hint.text = s; var w:Number = 0; for (var i:Number = 0; i < hint.count; i++) w = Math.max(w, hint.mc["p" + i]._x + hint.mc["p" + i].wide - 300);
            var g:MovieClip = mc.createEmptyMovieClip("ground", 1); SwlPadArt.box(g, -w - 16, -17, w * 2 + 32, 34, 17, 0x101318, 92); SwlPadArt.ring(g, -w - 16, -17, w * 2 + 32, 34, 17, 1, 0xFFFFFF, 35); }
        look();
    }
    function look():Void { mc._visible = (going || until > 0) && host.shown == 0 && !host.placing.up; var b:MovieClip = host.bar; mc._x = b._x; mc._xscale = mc._yscale = Math.max(90, b._yscale); mc._y = b._y - (SwlPadBar.TALL / 2 + 124) * b._yscale / 100; } // above the health of yours and theirs
    function fallen():Number { var me:Object = Character.GetClientCharacter(); if (me.IsDead()) return 1; var c:Object = going ? Character.GetCharacter(id) : undefined; return c != undefined && c.IsDead() ? 2 : 0; }
    function frame():Void {
        if (going && !ready()) going = false; if (until > 0 && getTimer() > until) until = 0; if (going || until > 0 || mc._visible) look();
        if (step == 1) { if (chosen()) { var w:String = SwlPadWrite.word("FollowCommand_Name"); if (w == undefined) { no("The game does not know how to follow"); return; } step = 2; at = getTimer(); host.log.post.send("/" + w, undefined, undefined, SwlPadSend.OURS); SwlPadBar.say("follow: asked the game"); } else if (getTimer() - at > 1500) no("Look away from the enemy, then try again"); }
        else if (step == 2 && getTimer() - at > 6000) no("The game did not begin to follow");
    }
}
