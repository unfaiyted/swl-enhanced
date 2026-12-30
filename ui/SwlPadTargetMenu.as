// The menu for somebody: the target, a member of the group, a friend, a name in the chat. Without anybody the map opens instead.
// For a player it shows what the game's own menu offers at that moment, entry for entry (SwlPadPerson takes them out of it), then the entries of addons, then ours. So the game decides who may invite, kick and so on, and does it.
import com.GameInterface.Game.*; import com.Utils.ID32;
class SwlPadTargetMenu {
    static var W:Number = 250; static var RH:Number = 25; static var TOP:Number = 32; static var ROWS:Number = 12; // about the size of the game's own menu for a person
    var mc:MovieClip; var ground:MovieClip; var host:SwlPadBar; var open:Boolean; var id:ID32; var who:String; var list:SwlPadList; var head:TextField; var help:SwlPadHint; var sure:SwlPadSure; var other:Boolean; var shownAt:Number;
    var next:Object; var aim:Boolean; var spot_:Object; // next: {id, name, items, aim, spot}, whose menu to show, set before the screen comes; items: the game's entries if it has opened its menu itself, spot: where the pointer was. aim: the player was aiming, give that back
    function SwlPadTargetMenu(m:MovieClip, b:SwlPadBar) { mc = m; host = b; open = aim = false; mc._visible = false; }
    var made:Boolean; function make():Void { // the parts of the window: one window a frame soon after the start, see SwlPadLater, or at once when it is opened before that
        made = true; var b:SwlPadBar = host; ground = SwlPadArt.clip(mc, "ground"); head = SwlPadArt.text(mc, "head", 12, 5, W - 24, 14, "left", true, SwlPadArt.TEXT); list = new SwlPadList(mc, "list", b, 5, TOP, W - 10, ROWS, RH, 4); help = new SwlPadHint(mc, "help", 12, 0, W - 24, 13, "left", false, SwlPadArt.SOFT); sure = new SwlPadSure(mc, "sure", 5, 0, W - 10);
    }

    // ---- whose menu ----
    function about(who_:ID32, name:String, aimed:Boolean):Void { next = {id:who_, name:name, aim:aimed}; if (open) turn(); else host.showScreen(12); } // from a window of ours
    function theirs(o:Object):Void { next = o; o.at = getTimer(); o.tries = 1; if (open) turn(); else host.request(12); } // the game has opened its menu, see SwlPadPerson
    function wait(n:Number):Void { if (next == undefined || open || n - next.at < 1500) return; if (next.tries++ < 3) { next.at = n; host.request(12); } else { SwlPadBar.say("person: no screen for the menu"); next = undefined; } } // again if the DLL missed it
    function turn():Void { sure.no(); fill(); } // another one, while it is open
    function show(v:Boolean):Void {
        if (v == open) return; if (!v) { open = false; mc._visible = false; if (aim && !CharacterBase.IsInReticuleMode()) CharacterBase.SetReticuleMode(); aim = false; return; }
        if (next == undefined && !SwlPadTarget.real(host.target.current())) { SwlPadMapWin.start(); return; } fill();
    }
    function fill():Void {
        var o:Object = next; next = undefined; if (o == undefined) o = {id:host.target.current()}; id = o.id; who = o.name == undefined || o.name == "" ? SwlPadTarget.named(id) : o.name; other = !id.Equal(host.target.current()); var me:Boolean = id.Equal(Character.GetClientCharID());
        if (o.items == undefined && id.IsPlayer()) { if (!me && !SwlPadPerson.ours() && SwlPadPerson.ready()) { if (SwlPadPerson.original(id, who, o.aim)) { host.showScreen(17); return; } } o.items = SwlPadPerson.take(id, who); if (o.aim == undefined) o.aim = SwlPadPerson.game()["m_ReticuleMode"]; }
        if (!made) make(); open = true; aim = o.aim == true; spot_ = o.spot; shownAt = getTimer(); sure.no(); SwlPadArt.short(head, who); list.items = []; list.sel = list.top = 0; list.set(entries(o.items, me)); beside(); mc._visible = true; redraw();
    }
    function rows():Number { return Math.min(ROWS, list.items.length); }
    function beside():Void { // where the pointer was, or beside them if they are on the screen, or beside the middle
        var h:Number = TOP + rows() * RH + 54; sure.mc._y = TOP + rows() * RH + 2; var v:Object = Stage["visibleRect"]; var k:Number = SwlPadArt.scale(W, h + 32); mc._xscale = mc._yscale = k * 100; var p:Object = Character.GetCharacter(id).GetScreenPosition(); var x:Number = v.x + v.width / 2 + 70; var y:Number = v.y + v.height * .35;
        if (spot_ != undefined) { x = spot_.x + 4; y = spot_.y + 4; } else if (p.x > 0 && p.y > 0 && !id.Equal(Character.GetClientCharID())) { x = p.x + 50; y = p.y; } mc._x = Math.max(v.x + 8, Math.min(v.x + v.width - W * k - 8, x)); mc._y = Math.max(v.y + 8, Math.min(v.y + v.height - (h + 32) * k - 8, y));
    }

    // ---- what is in it. e: an entry of the game; a: one of an addon; why: it is there, but not for them ----
    function entries(theirs:Array, me:Boolean):Array {
        var a:Array = []; var asked:Boolean = false; if (me) a.push({id:"bags", name:"Bags"}, {id:"gear", name:"Character and gear"});
        for (var i:Number = 0; i < theirs.length; i++) { var e:Object = theirs[i]; if (e.m_IsSeparator) { if (!asked) addons(a, me); asked = true; } else if (!e.m_IsHeadline && e.m_Label != undefined && e.m_Label != "") a.push({id:"g" + i, name:e.m_Label, e:e, dim:e.IsEnabled() == false}); }
        if (!asked) addons(a, me); if (!id.IsPlayer() && !Character.GetCharacter(id).IsEnemy()) a.push({id:"use", name:"Talk or interact"});
        if (!other) a.push({id:"map", name:"Open the map"}, {id:"clear", name:"Let go of this target"}); return a;
    }
    function addons(a:Array, me:Boolean):Void { // after the game's first group: what one does with a person, before what one does with a group
        if (me || !id.IsPlayer()) return; var L:Array = SwlPadChat.PEOPLE; var mine:Boolean = SwlPadParty.belongs(id); for (var i:Number = 0; i < L.length; i++) if (!L[i].group || mine || L[i].why != "") a.push({id:"a" + L[i].id, name:L[i].name, a:L[i].id, dim:L[i].group && !mine, why:L[i].group && !mine ? L[i].why : undefined});
    }
    static function serious(e:Object):Boolean { return e.e != undefined && SwlPadPerson.serious(e.e.m_Label); }

    // ---- buttons ----
    function press(b:Number):Void {
        if (sure.key != "" && b == SwlPadMenu.SQUARE) { back(); return; } if (list.move(b)) { sure.no(); redraw(); return; } if (b == SwlPadMenu.SQUARE) { SwlPadMapWin.start(); return; } if (b == 7) { original(); return; } if (b != SwlPadMenu.CROSS || getTimer() - shownAt < 300) return; // not the press that opened it
        var e:Object = list.current(); if (e.dim) { SwlPadSound.play("refuse"); return; } if (serious(e) && !sure.yes(e.id)) { redraw(); return; } act(e);
    }
    function original():Void { if (!id.IsPlayer()) return; var was:Boolean = aim; aim = false; if (!SwlPadPerson.original(id, who, was)) { aim = was; return; } if (SwlPadPerson.ready()) host.showScreen(17); else { host.showScreen(0); SwlPadCfg.tap("NONE"); CharacterBase.ExitReticuleMode(); } } // R3: the game's
    function act(e:Object):Void {
        var k:String = e.id; if (k == "map") { SwlPadMapWin.start(); return; } if (k == "bags" || k == "gear") { host.showScreen(k == "bags" ? 2 : 7); return; }
        if (e.e != undefined) { aim = false; if (host.log.hidden && e.name == _global.com.Utils.LDBFormat.LDBGetText("FriendsGUI", "sendAMessageMenuItem")) { host.showScreen(0); SwlPadCfg.whisper(who); return; } e.e.SignalItemClicked.Emit(e.name); } // the game would write a message into its own window, which is hidden
        else if (e.a != undefined) { SwlPadChat.seq++; _global.com.GameInterface.LogBase.Warning("SwlPad", "command " + SwlPadChat.seq + " " + e.a + " " + id.GetType() + " " + id.GetInstance() + " " + (SwlPadParty.belongs(id) ? 1 : 0)); }
        host.showScreen(0); if (k == "clear") host.target.back(); SwlPadCfg.tap(k == "use" ? "F" : "NONE");
    }
    function deep():Boolean { return sure.key != ""; }
    function back():Void { sure.no(); redraw(); }
    function redraw():Void { // the question gets a line of its own, so the menu grows by one
        var q:Boolean = sure.key != ""; var e:Object = list.current(); sure.show("Cross again: " + e.name); help.text = q ? host.helpAsk("do it") : e.why != undefined ? e.why : host.help([e.dim ? "" : "Cross: choose", id.IsPlayer() ? "R3: the game's" : ""]);
        var y:Number = TOP + rows() * RH + (q ? 32 : 2); help.mc._y = y + 5; SwlPadArt.wipe(ground); SwlPadArt.glass(ground, 0, 0, W, y + 32 + (help.rows > 1 ? 20 : 0), 6, SwlPadArt.CLEAR);
    }
    function frame():Void { if (host.tick % 15 == 0 && !other && !SwlPadTarget.real(host.target.current())) { host.showScreen(0); SwlPadCfg.tap("NONE"); } } // it is gone
}
