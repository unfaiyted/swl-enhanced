// Following a member of your group while you play with the game's own controls: "Follow" in the game's own menu for a player, and /padfollow. The large UI has a class of its own for it; the addon "follow" (docs/follow.md) watches over it and ends it, as there.
// Whom: from the menu, otherwise the friend you have chosen, otherwise the nearest of your group. The game's command only knows your target, so they become it.
import com.GameInterface.Game.*; import com.Utils.ID32;
class SwlPadSmallFollow {
    static var REACH:Number = 25; // metres: the game gives up beyond that
    var host:SwlPadSmall; var going:Boolean; var id:ID32; var wish:ID32; var at:Number; var step:Number; var hears:Object; // step of a start: 1 waits for the target, 2 sent, waits for the game. hears: the game's signal that it shows its menu
    function SwlPadSmallFollow(b:SwlPadSmall) { host = b; going = false; step = at = 0; }
    function ready():Boolean { return host.num("Addons.follow", 0) != 0; }
    static function real(i:ID32):Boolean { return i != undefined && !i.IsNull(); }
    static function message(s:String):Void { _global.com.GameInterface.Chat.SignalShowFIFOMessage.Emit(s, 0); }

    // ---- who ----
    static function group():Array { // the others of your group or raid
        var T:Object = TeamInterface; var o:Array = []; join(o, T.GetClientTeamInfo()); var raid:Object = T.GetClientRaidInfo(); if (raid != undefined) for (var k:String in raid.m_Teams) join(o, raid.m_Teams[k]); return o;
    }
    static function join(o:Array, t:Object):Void { if (t == undefined) return; var me:ID32 = Character.GetClientCharID(); for (var i:Number = 0; i < 10; i++) { var m:ID32 = t.GetTeamMemberID(i); if (real(m) && !m.Equal(me)) o.push(m); } }
    static function belongs(who:ID32):Boolean { if (!real(who)) return false; var a:Array = group(); for (var i:Number = 0; i < a.length; i++) if (a[i].Equal(who)) return true; return false; }
    static function far(who:ID32):Number { var c:Object = Character.GetCharacter(who); var d:Number = c == undefined ? undefined : Number(c.GetDistanceToPlayer()); return d == undefined || isNaN(d) ? 1e6 : d; }
    static function nearest():ID32 { var a:Array = group(); var best:ID32; var d:Number = REACH; for (var i:Number = 0; i < a.length; i++) { var f:Number = far(a[i]); if (f <= d && !Character.GetCharacter(a[i]).IsDead()) { d = f; best = a[i]; } } return best; }

    // ---- beginning ----
    function no(why:String):Void { step = 0; message(why); SwlPadSmall.say("follow: no, " + why.toLowerCase()); }
    function start(who:ID32):Void {
        if (!ready() || going || step > 0) return; var me:Character = Character.GetClientCharacter(); if (group().length == 0) { no("You can only follow members of your group, and you are in none"); return; }
        if (!real(who)) { who = me.GetDefensiveTarget(); if (!belongs(who)) who = nearest(); if (!real(who)) { no("Nobody of your group is near enough to follow"); return; } }
        if (!belongs(who)) { no("You can only follow members of your group"); return; } if (me.IsInCombat()) { no("You cannot follow in a fight"); return; }
        if (far(who) > REACH) { no("They are too far away to follow"); return; } if (me.IsDead() || Character.GetCharacter(who).IsDead()) { no("Not now"); return; }
        wish = who; step = 1; at = getTimer(); if (real(me.GetOffensiveTarget())) aim(new ID32(0, 0)); if (!chosen()) aim(who); // the game's command takes an enemy first, if there is one
    }
    function slot(near:Boolean):Void { // from our hotbars. near: the nearest of the group if nobody fitting is chosen; otherwise only your target
        if (!ready()) { no("Switch on the addon Follow first"); return; } var who:ID32 = Character.GetClientCharacter().GetDefensiveTarget(); if (near) start(); else if (real(who)) start(who); else no("Choose somebody of your group first");
    }
    static function aim(who:ID32):Void { TargetingInterface.SetTarget(who); }
    function chosen():Boolean { var me:Character = Character.GetClientCharacter(); var f:ID32 = me.GetDefensiveTarget(); return !real(me.GetOffensiveTarget()) && real(f) && f.Equal(wish); }
    function ask():Void { // the game's own command, in the language of the client
        var w = _global.com.Utils.LDBFormat.LDBGetText("ChatCommands", "FollowCommand_Name"); if (w == undefined || w == "" || String(w).indexOf(" ") >= 0) { no("The game does not know how to follow"); return; }
        step = 2; at = getTimer(); _global.com.GameInterface.Chat.SetChatInput("/" + w); SwlPadSmall.send("follow", "now"); SwlPadSmall.say("follow: asked the game"); // the DLL presses Enter once
    }
    function told(a:Array):Void { // the addon's lines
        if (a[0] == "start") { start(a[2] > 0 ? new ID32(Number(a[1]), Number(a[2])) : undefined); return; }
        step = 0; if (a[0] == "1") { going = true; id = new ID32(Number(a[1]), Number(a[2])); var n:String = Character.GetCharacter(id).GetName(); message("Following " + (n == undefined || n == "" ? "somebody" : n) + ". Any key ends it"); return; }
        if (!going) return; going = false; var why:String = a.slice(1).join(" "); message(why == "" ? "No longer following" : "No longer following: " + why);
    }
    function fallen():Number { var me:Object = Character.GetClientCharacter(); if (me.IsDead()) return 1; var c:Object = going ? Character.GetCharacter(id) : undefined; return c != undefined && c.IsDead() ? 2 : 0; }

    // ---- "Follow" in the game's own menu for a player ----
    static function game():MovieClip { return _root["friendlymenu"]; }
    function hear(v:Boolean):Void { var s:Object = v ? _global.com.Utils.GlobalSignal.SignalShowFriendlyMenu : undefined; if (s === hears) return; if (hears != undefined) hears.Disconnect(shown, this); hears = s; if (s != undefined) s.Connect(shown, this); }
    function shown(who:ID32):Void { // the game has just built it, as it heard of this before us
        var m:MovieClip = game()["m_RightClickMenu"]; var a:Array = m["m_DataProvider"]; if (!ready() || m == undefined || m._parent == undefined || !(a.length > 0) || !belongs(who)) return;
        var C:Function = a[0].constructor; for (var i:Number = 0; i < a.length; i++) if (a[i].m_Label == "Follow") return; var e:Object = new C("Follow", false, "left"); if (e.SignalItemClicked.Connect == undefined) return; // not the menu we know
        var self:SwlPadSmallFollow = this; var o:Object = {go:function() { self.picked(who); }}; e.SignalItemClicked.Connect(o.go, o); var b:Array = a.slice(0); b.splice(first(b), 0, e); m["dataProvider"] = b; // set anew, it draws itself
    }
    static function first(a:Array):Number { for (var i:Number = 0; i < a.length; i++) if (a[i].m_IsSeparator) return i; return a.length; } // with what concerns this one player, before the entries for the group
    function picked(who:ID32):Void { if (game()["m_ReticuleMode"]) CharacterBase.SetReticuleMode(); start(who); } // back to aiming, as the game does after its own entries

    function stop():Void { hear(false); }
    function frame(tick:Number):Void {
        if (tick % 30 == 0) hear(ready()); if (step == 0) return;
        if (step == 1) { if (chosen()) ask(); else if (getTimer() - at > 1500) no("Look away from the enemy, then try again"); } else if (getTimer() - at > 6000) no("The game did not begin to follow");
    }
}
