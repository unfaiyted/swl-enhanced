// What can be done with the current target (Square). Without one it opens the map instead. The game decides who may invite, kick and so on.
import com.GameInterface.*; import com.GameInterface.Game.*; import com.Utils.ID32;
class SwlPadTargetMenu {
    static var W:Number = 250; static var RH:Number = 25; static var TOP:Number = 32; // about the size of the game's own menu for a person
    var mc:MovieClip; var ground:MovieClip; var host:SwlPadBar; var open:Boolean; var id:ID32; var who:String; var list:SwlPadList; var head:TextField; var help:SwlPadHint; var sure:SwlPadSure; var whom:ID32; var other:Boolean; // whom: somebody other than the target, set before the screen is shown
    function SwlPadTargetMenu(m:MovieClip, b:SwlPadBar) {
        mc = m; host = b; open = false; mc._visible = false;
    }
    var made:Boolean; function make():Void { // the parts of the window: one window a frame soon after the start, see SwlPadLater, or at once when it is opened before that
        made = true; var b:SwlPadBar = host; ground = SwlPadArt.clip(mc, "ground"); head = SwlPadArt.text(mc, "head", 12, 5, W - 24, 14, "left", true, SwlPadArt.TEXT); list = new SwlPadList(mc, "list", b, 5, TOP, W - 10, 12, RH, 4); help = new SwlPadHint(mc, "help", 12, 0, W - 24, 13, "left", false, SwlPadArt.SOFT); sure = new SwlPadSure(mc, "sure", 5, 0, W - 10);
    }
    function show(v:Boolean):Void {
        if (v == open) return; if (!v) { open = false; mc._visible = false; return; }
        other = whom != undefined; id = other ? whom : host.target.current(); whom = undefined; if (!SwlPadTarget.real(id)) { SwlPadMapWin.start(); return; }
        if (id.IsPlayer() && !id.Equal(Character.GetClientCharID()) && SwlPadPerson.ready()) { _global.com.Utils.GlobalSignal.SignalShowFriendlyMenu.Emit(id, SwlPadTarget.named(id), false); if (SwlPadPerson.menu() != undefined) { host.showScreen(17); return; } } // the game's own menu, see SwlPadPerson
        if (!made) make(); open = true; sure.no(); who = SwlPadTarget.named(id); SwlPadArt.short(head, who); list.sel = 0; list.set(entries()); beside(); mc._visible = true; redraw();
    }
    function beside():Void { // beside the target if it is on the screen, else beside the middle
        var h:Number = TOP + list.items.length * RH + 34; sure.mc._y = h - 32; var v:Object = Stage["visibleRect"]; var k:Number = SwlPadArt.scale(W, h + 32); mc._xscale = mc._yscale = k * 100; var p:Object = Character.GetCharacter(id).GetScreenPosition(); var x:Number = v.x + v.width / 2 + 70; var y:Number = v.y + v.height * .35;
        if (p.x > 0 && p.y > 0 && !id.Equal(Character.GetClientCharID())) { x = p.x + 50; y = p.y; } mc._x = Math.max(v.x + 8, Math.min(v.x + v.width - W * k - 8, x)); mc._y = Math.max(v.y + 8, Math.min(v.y + v.height - (h + 32) * k - 8, y));
    }
    function entries():Array {
        var a:Array = []; var T:Object = TeamInterface; var F:Object = Friends; var mine:Boolean = id.Equal(Character.GetClientCharID()); var c:Object = Character.GetCharacter(id);
        var add = function(k:String, n:String, ok:Boolean) { if (ok) a.push({id:k, name:n}); };
        if (mine) { add("bags", "Bags", true); add("gear", "Character and gear", true); add("leave", "Leave the group", T.IsInTeam(id) && T.CanLeaveTeam()); }
        else if (!id.IsPlayer()) add("use", "Talk or interact", !c.IsEnemy());
        else {
            add("tell", "Whisper", true); add("inspect", "Inspect", true); add("trade", "Trade", true); add("meet", "Meet up", true); add("follow", "Follow", SwlPadFollow.may(id)); add("invite", "Invite to your group", F.CanInviteToGroup(id)); add("lead", "Make group leader", T.IsInClientTeam(id) && T.IsClientTeamLeader());
            add("kick", "Remove from the group", F.CanKickFromGroup(id)); add("friend", "Add as a friend", F.CanAddFriend(id)); add("unfriend", "Remove from your friends", F.CanRemoveFriend(id)); add("ignore", "Ignore", F.CanIgnore(who));
        }
        add("map", "Open the map", true); add("clear", "Let go of this target", !other); return a;
    }
    static function serious(k:String):Boolean { return k == "leave" || k == "lead" || k == "kick" || k == "unfriend" || k == "ignore"; }
    function press(b:Number):Void {
        if (sure.key != "" && b == SwlPadMenu.SQUARE) { back(); return; } if (list.move(b)) { sure.no(); redraw(); return; } if (b == SwlPadMenu.SQUARE) { SwlPadMapWin.start(); return; } if (b != SwlPadMenu.CROSS) return;
        var k:String = list.current().id; if (serious(k) && !sure.yes(k)) { redraw(); return; }
        act(k);
    }
    function act(k:String):Void {
        if (k == "map") { SwlPadMapWin.start(); return; } if (k == "bags" || k == "gear") { host.showScreen(k == "bags" ? 2 : 7); return; }
        var T:Object = TeamInterface; var F:Object = Friends; var G:Object = _global.com.GameInterface; host.showScreen(0);
        if (k == "leave") T.LeaveTeam(); else if (k == "inspect") _global.com.Utils.GlobalSignal.SignalShowInspectWindow.Emit(id, who); else if (k == "trade") G.Utils.StartTrade(id); else if (k == "meet") F.MeetUp(id); else if (k == "follow") host.trail.start(id);
        else if (k == "tell" && host.log.hidden) { SwlPadCfg.whisper(who); return; } else if (k == "tell") G.Chat.SetChatInput("/" + _global.com.Utils.LDBFormat.LDBGetText("ChatCommands", "TellCommand_Name") + " " + who + " ");
        else if (k == "invite") F.InviteToGroup(id); else if (k == "lead") T.PromoteToLeader(id); else if (k == "kick") F.KickFromGroup(id); else if (k == "friend") F.AddFriend(who); else if (k == "unfriend") F.RemoveFriend(who); else if (k == "ignore") F.Ignore(who);
        else if (k == "clear") host.target.back();
        SwlPadCfg.tap(k == "use" ? "F" : "NONE");
    }
    function deep():Boolean { return sure.key != ""; }
    function back():Void { sure.no(); redraw(); }
    function redraw():Void { // the question gets its own line, so the menu grows by one
        var q:Boolean = sure.key != ""; var h:Number = TOP + list.items.length * RH + (q ? 66 : 34); SwlPadArt.wipe(ground); SwlPadArt.glass(ground, 0, 0, W, h, 6, SwlPadArt.CLEAR); help.mc._y = h - 27; sure.show("Cross again: " + list.current().name.toLowerCase()); help.text = q ? host.helpAsk("do it") : host.help(["Cross: choose"]);
    }
    function frame():Void { if (host.tick % 15 == 0 && !other && !SwlPadTarget.real(host.target.current())) { host.showScreen(0); SwlPadCfg.tap("NONE"); } } // it is gone
}
