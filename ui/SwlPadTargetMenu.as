// The menu for somebody: the target, a member of the group, a friend, a name in the chat. Without anybody the map opens instead.
// While the player aims it stands beside the game: he goes on walking, looking and fighting (Menu::share in src/settings.h says which buttons are the menu's). Nothing in it is marked until the D-pad is used, and Cross is the game's until then.
// It has the whole pad when a pointer is up, or when it comes from a window of ours that had the pad already.
// For a player it shows what the game's own menu offers at that moment, entry for entry (SwlPadPerson takes them out of it), then the entries of addons, then ours. So the game decides who may invite, kick and so on, and does it.
import com.GameInterface.Game.*; import com.Utils.ID32;
class SwlPadTargetMenu {
    static var W:Number = 250; static var RH:Number = 25; static var TOP:Number = 32; static var ROWS:Number = 12; // about the size of the game's own menu for a person
    var mc:MovieClip; var ground:MovieClip; var host:SwlPadBar; var open:Boolean; var id:ID32; var who:String; var list:SwlPadList; var head:TextField; var help:SwlPadHint; var sure:SwlPadSure; var other:Boolean; var shownAt:Number;
    var next:Object; var aim:Boolean; var near:Boolean; var tied:Boolean; var fought:Boolean; var usedAt:Number; var gave:Number; var news_:Object; var spot_:Object; // next: {id, name, items, aim, spot}, whose menu to show, set before the screen comes; items: the game's entries if it has opened its menu itself, spot: where the pointer was. aim: the player was aiming, give that back
    function SwlPadTargetMenu(m:MovieClip, b:SwlPadBar) { mc = m; host = b; open = aim = near = false; mc._visible = false; }
    var made:Boolean; function make():Void { // the parts of the window: one window a frame soon after the start, see SwlPadLater, or at once when it is opened before that
        made = true; var b:SwlPadBar = host; ground = SwlPadArt.clip(mc, "ground"); head = SwlPadArt.text(mc, "head", 12, 5, W - 24, 14, "left", true, SwlPadArt.TEXT); list = new SwlPadList(mc, "list", b, 5, TOP, W - 10, ROWS, RH, 4); help = new SwlPadHint(mc, "help", 12, 0, W - 24, 12, "left", false, SwlPadArt.SOFT); sure = new SwlPadSure(mc, "sure", 5, 0, W - 10);
    }

    // ---- whose menu. near: it is beside the game; tied: for the target, so it goes with it; fought: there was a fight already; gave: when aiming was given back, 0 not yet ----
    static var REST:Number = 10000; static var LOST:Number = 1500; // ms without a press; the time after opening in which the client may have ended aiming because of its own menu
    function ask():Void { // Square, or Cross on somebody chosen. Square again closes it, or turns it to the one who is chosen now
        if (!open || !near) { call(); return; } var c:ID32 = host.target.current(); if (!SwlPadTarget.real(c) || c.Equal(id)) leave("asked for again"); else { gave = 0; turn(); }
    }
    function call():Void {
        var o:Object = next; var who_:ID32 = o == undefined ? host.target.current() : o.id; var aims:Boolean = CharacterBase.IsInReticuleMode() || (o != undefined && o.spot == undefined && (o.aim == true || getTimer() - SwlPadRota.aimAt < LOST));
        if (!aims || o.spot != undefined || (host.shown > 0 && host.opening > 0) || !SwlPadTarget.real(who_) || (who_.IsPlayer() && !SwlPadPerson.ours() && SwlPadPerson.ready())) host.request(12); else { shownAt = usedAt = getTimer(); gave = 0; if (o != undefined) o.beside = true; keep(); SwlPadRota.wake(); SwlPadCfg.askLight(12); } // the last one: the game's own menu needs the pad
    }
    function to(n:Number):Void { if (host.opening > 0) host.showScreen(n); else host.request(n); } // a window needs the whole pad, which is not ours beside the game
    function leave(why:String):Void { if (why != undefined) SwlPadBar.say("person: closed, " + why); host.showScreen(0); SwlPadCfg.tap("NONE"); }
    function about(who_:ID32, name:String, aimed:Boolean):Void { next = {id:who_, name:name, aim:aimed}; if (open) turn(); else host.showScreen(12); } // from a window of ours
    function theirs(o:Object):Void { next = o; o.at = getTimer(); o.tries = 1; if (open) turn(); else call(); } // the game has opened its menu, see SwlPadPerson
    function wait(n:Number):Void { if (next.beside && !open) keep(); if (next == undefined || open || n - next.at < 1500) return; if (next.tries++ < 3) { next.at = n; call(); } else { SwlPadBar.say("person: no screen for the menu"); next = undefined; } } // again if the DLL missed it
    function turn():Void { sure.no(); fill(); } // another one, while it is open
    function show(v:Boolean):Void {
        if (v == open) return; if (!v) { open = false; mc._visible = false; if (aim && !near && !CharacterBase.IsInReticuleMode()) CharacterBase.SetReticuleMode(); aim = false; return; }
        if (next == undefined && !SwlPadTarget.real(host.target.current())) { if (host.opening > 0) SwlPadMapWin.start(); else leave("nobody there any more"); return; } fill();
    }
    function fill():Void {
        var o:Object = next; next = undefined; if (o == undefined) o = {id:host.target.current()}; id = o.id; who = o.name == undefined || o.name == "" ? SwlPadTarget.named(id) : o.name; other = !id.Equal(host.target.current()); var me:Boolean = id.Equal(Character.GetClientCharID());
        if (o.items == undefined && id.IsPlayer()) { if (!me && !SwlPadPerson.ours() && SwlPadPerson.ready()) { if (SwlPadPerson.original(id, who, o.aim)) { to(17); return; } } o.items = SwlPadPerson.take(id, who); if (o.aim == undefined) o.aim = SwlPadPerson.game()["m_ReticuleMode"]; }
        if (!made) make(); open = true; near = host.opening == 0; aim = near || o.aim == true; tied = o.at == undefined && !other; fought = host.character.IsInCombat() == true; usedAt = getTimer(); news_ = host.screens[21].now; spot_ = o.spot; shownAt = getTimer(); sure.no(); SwlPadArt.short(head, who); list.items = []; list.sel = list.top = 0; list.cold = near; list.set(entries(o.items, me)); beside(); mc._visible = true; redraw();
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
        if (!other) a.push({id:"map", name:"Open the map"}, {id:"clear", name:"Let go of this target"}); if (near) { if (other) a.push({id:"map", name:"Open the map"}); if (id.IsPlayer() && SwlPadPerson.game() != undefined) a.push({id:"own", name:"The game's own menu"}); } return a; // beside the game Square and R3 are not ours
    }
    function addons(a:Array, me:Boolean):Void { // after the game's first group: what one does with a person, before what one does with a group
        if (me || !id.IsPlayer()) return; var L:Array = SwlPadChat.PEOPLE; var mine:Boolean = SwlPadParty.belongs(id); for (var i:Number = 0; i < L.length; i++) if (!L[i].group || mine || L[i].why != "") a.push({id:"a" + L[i].id, name:L[i].name, a:L[i].id, dim:L[i].group && !mine, why:L[i].group && !mine ? L[i].why : undefined});
    }
    static function serious(e:Object):Boolean { return e.e != undefined && SwlPadPerson.serious(e.e.m_Label); }

    // ---- buttons ----
    function press(b:Number):Void {
        usedAt = getTimer(); if (near) { if (b == SwlPadMenu.SQUARE || b == 7) return; if (list.cold) { if (b != SwlPadMenu.UP && b != SwlPadMenu.DOWN) return; warm(b == SwlPadMenu.UP ? list.items.length - 1 : 0); return; } }
        if (sure.key != "" && b == SwlPadMenu.SQUARE) { back(); return; } if (list.move(b)) { sure.no(); redraw(); return; } if (b == SwlPadMenu.SQUARE) { SwlPadMapWin.start(); return; } if (b == 7) { original(); return; } if (b != SwlPadMenu.CROSS || getTimer() - shownAt < 300) return; // not the press that opened it
        var e:Object = list.current(); if (e.dim) { SwlPadSound.play("refuse"); return; } if (serious(e) && !sure.yes(e.id)) { redraw(); return; } act(e);
    }
    function original():Void { if (!id.IsPlayer()) return; var was:Boolean = aim; aim = false; if (!SwlPadPerson.original(id, who, was)) { aim = was; return; } if (SwlPadPerson.ready()) to(17); else { host.showScreen(0); SwlPadCfg.tap("NONE"); CharacterBase.ExitReticuleMode(); } } // R3: the game's
    function act(e:Object):Void {
        var k:String = e.id; if (k == "map") { SwlPadMapWin.start(); return; } if (k == "bags" || k == "gear") { to(k == "bags" ? 2 : 7); return; } if (k == "own") { original(); return; }
        if (e.e != undefined) { aim = false; if (host.log.hidden && e.name == _global.com.Utils.LDBFormat.LDBGetText("FriendsGUI", "sendAMessageMenuItem")) { host.showScreen(0); SwlPadCfg.whisper(who); return; } e.e.SignalItemClicked.Emit(e.name); } // the game would write a message into its own window, which is hidden
        else if (e.a != undefined) { SwlPadChat.seq++; _global.com.GameInterface.LogBase.Warning("SwlPad", "command " + SwlPadChat.seq + " " + e.a + " " + id.GetType() + " " + id.GetInstance() + " " + (SwlPadParty.belongs(id) ? 1 : 0)); }
        host.showScreen(0); if (k == "clear") host.target.back(); SwlPadCfg.tap(k == "use" ? "F" : "NONE");
    }
    function warm(i:Number):Void { if (!list.cold) return; list.cold = false; list.sel = i; list.draw(); redraw(); } // from now on a row is marked
    function deep():Boolean { return sure.key != ""; }
    function back():Void { sure.no(); redraw(); }
    function redraw():Void { // the question gets a line of its own, so the menu grows by one
        var q:Boolean = sure.key != ""; var e:Object = list.current(); sure.show("Cross again: " + e.name); help.text = q ? near ? host.help(["Cross: do it"]) : host.helpAsk("do it") : list.cold ? host.help(["D-pad: choose"]) : e.why != undefined ? e.why : host.help([e.dim ? "" : "Cross: choose", id.IsPlayer() && !near ? "R3: original" : ""]);
        var y:Number = TOP + rows() * RH + (q ? 32 : 2); help.mc._y = y + 5; SwlPadArt.wipe(ground); SwlPadArt.glass(ground, 0, 0, W, y + 32 + (help.rows > 1 ? 20 : 0), 6, SwlPadArt.CLEAR);
    }
    function keep():Void { // the client may end aiming when it opens its own menu, though only the entries were wanted: give it back at once. If it refuses, ours takes the whole pad, as then nobody can walk with it anyway
        if (!(usedAt > 0) || CharacterBase.IsInReticuleMode()) return; var n:Number = getTimer(); if (gave == 0) { if (n - shownAt < LOST) { gave = n; SwlPadBar.say("person: aiming again"); CharacterBase.SetReticuleMode(); } return; } if (gave > 0 && n - gave > 500) { if (n - shownAt < LOST) { SwlPadBar.say("person: no aiming, so it takes the pad"); SwlPadCfg.ask(12); } gave = -1; }
    }
    function still():Boolean { var c:Character = Character.GetClientCharacter(); return id.Equal(c.GetOffensiveTarget()) || id.Equal(c.GetDefensiveTarget()) || id.Equal(host.target.current()); }
    function over():String { // what ends it beside the game: the player has gone on with something else. Using the hotbar and walking on after a choice do too, see Menu::share
        if (getTimer() - usedAt > REST) return "not used"; if (!fought && host.character.IsInCombat() == true) return "a fight"; if (tied && !still()) return "another target"; var p:Object = host.screens[21].now; if (p != undefined && p != news_) return "something else came"; news_ = p; return undefined;
    }
    function frame():Void {
        if (near) { if (host.opening > 0) { near = false; warm(0); redraw(); } else { keep(); if (host.tick % 6 == 0) { var s:String = over(); if (s != undefined) leave(s); } return; } }
        if (host.tick % 15 == 0 && !other && !SwlPadTarget.real(host.target.current())) { host.showScreen(0); SwlPadCfg.tap("NONE"); } // it is gone
    }
}
