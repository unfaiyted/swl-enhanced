// What can be done with the current target (Square). Without one it opens the map instead. The game decides who may invite, kick and so on.
import com.GameInterface.*; import com.GameInterface.Game.*; import com.Utils.ID32;
class SwlPadTargetMenu {
    static var W:Number = 360; static var H:Number = 382;
    var mc:MovieClip; var host:SwlPadBar; var open:Boolean; var id:ID32; var who:String; var list:SwlPadList; var head:TextField; var help:TextField; var sure:String; var at:Number;
    function SwlPadTargetMenu(m:MovieClip, b:SwlPadBar) {
        mc = m; host = b; open = false; mc._visible = false; SwlPadArt.panel(mc, W, H, ""); head = mc["head"]; list = new SwlPadList(mc, "list", b, 20, 48, W - 44, 10, 28, 10); help = SwlPadArt.text(mc, "help", 14, H - 32, W - 28, 13, "center", false, 0x9FB2CC);
    }
    function show(v:Boolean):Void {
        if (v == open) return; if (!v) { open = false; mc._visible = false; return; }
        id = host.target.current(); if (!SwlPadTarget.real(id)) { host.showScreen(0); SwlPadCfg.tap("M"); return; }
        open = true; sure = ""; who = SwlPadTarget.named(id); head.text = who; list.sel = 0; list.set(entries()); SwlPadArt.place(mc, W, H); mc._visible = true; redraw();
    }
    function entries():Array {
        var a:Array = []; var T:Object = TeamInterface; var F:Object = Friends; var mine:Boolean = id.Equal(Character.GetClientCharID()); var c:Object = Character.GetCharacter(id);
        var add = function(k:String, n:String, ok:Boolean) { if (ok) a.push({id:k, name:n}); };
        if (mine) { add("bags", "Bags", true); add("gear", "Character and gear", true); add("leave", "Leave the group", T.IsInTeam(id) && T.CanLeaveTeam()); }
        else if (!id.IsPlayer()) add("use", "Talk or interact (as Cross does)", !c.IsEnemy());
        else {
            add("tell", "Whisper", true); add("inspect", "Inspect", true); add("trade", "Trade", true); add("meet", "Meet up", true); add("invite", "Invite to your group", F.CanInviteToGroup(id)); add("lead", "Make group leader", T.IsInClientTeam(id) && T.IsClientTeamLeader());
            add("kick", "Remove from the group", F.CanKickFromGroup(id)); add("friend", "Add as a friend", F.CanAddFriend(id)); add("unfriend", "Remove from your friends", F.CanRemoveFriend(id)); add("ignore", "Ignore", F.CanIgnore(who));
        }
        add("map", "Open the map", true); add("clear", "Let go of this target", true); return a;
    }
    static function serious(k:String):Boolean { return k == "leave" || k == "lead" || k == "kick" || k == "unfriend" || k == "ignore"; }
    function press(b:Number):Void {
        if (list.move(b)) { sure = ""; redraw(); return; } if (b != SwlPadMenu.CROSS) return;
        var k:String = list.current().id; if (serious(k) && sure != k) { sure = k; at = getTimer(); redraw(); return; } if (serious(k) && getTimer() - at < 500) return; // a double press is no answer
        act(k);
    }
    function act(k:String):Void {
        if (k == "bags" || k == "gear") { host.showScreen(k == "bags" ? 2 : 7); return; }
        var T:Object = TeamInterface; var F:Object = Friends; var G:Object = _global.com.GameInterface; host.showScreen(0);
        if (k == "leave") T.LeaveTeam(); else if (k == "inspect") _global.com.Utils.GlobalSignal.SignalShowInspectWindow.Emit(id, who); else if (k == "trade") G.Utils.StartTrade(id); else if (k == "meet") F.MeetUp(id);
        else if (k == "tell") G.Chat.SetChatInput("/" + _global.com.Utils.LDBFormat.LDBGetText("ChatCommands", "TellCommand_Name") + " " + who + " ");
        else if (k == "invite") F.InviteToGroup(id); else if (k == "lead") T.PromoteToLeader(id); else if (k == "kick") F.KickFromGroup(id); else if (k == "friend") F.AddFriend(who); else if (k == "unfriend") F.RemoveFriend(who); else if (k == "ignore") F.Ignore(who);
        else if (k == "clear") host.target.back();
        SwlPadCfg.tap(k == "map" ? "M" : k == "use" ? "F" : "NONE");
    }
    function redraw():Void { help.text = sure != "" ? "Cross again: yes, " + list.current().name.toLowerCase() : "Cross: choose     Circle: back"; help.textColor = sure != "" ? 0xFFD98A : 0x9FB2CC; }
    function frame():Void { if (host.tick % 15 == 0 && !SwlPadTarget.real(host.target.current())) { host.showScreen(0); SwlPadCfg.tap("NONE"); } } // it is gone
}
