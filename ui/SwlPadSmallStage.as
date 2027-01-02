// The director's part in the small UI (docs/showcase.md), for pictures and films with mouse and keyboard. Nothing of it runs while nobody films. The DLL says in state.xml what goes on (e): 2 the tool opens our windows to show them, 3 the player plays.
// In both, names of people are replaced in our windows, and the chat and the game's displays with names are hidden. A window of the game is not covered by that, so nothing is filmed while one is open. All of it is put back afterwards, the switch of the chat also after a crash.
// The orders (src/stage.h has the list) open a window of ours and mark something in it. None chooses, changes, moves or presses anything.
import com.GameInterface.DistributedValue; import com.GameInterface.Game.Character;
class SwlPadSmallStage {
    static var OFF:String = "chat_group_windows_force_off"; static var GAME:Array = ["NametagController", "Fifo", "TeamGUI", "TargetInfo", "FriendlyMenu"]; static var LOOK:Array = ["PlayerInfo", "MissionTracker", "MainMenuWindow"]; // the game's own switch for its chat; its displays with names, hidden; and those that might show the player's own, which is replaced there
    static var live:Number = 0; static var last:Number = 0; static var good:Boolean = false; static var said:String = ""; static var ended:Boolean = false; static var ready:Boolean = false; static var gone:Array = []; static var ours:Boolean = false; static var waits:Number; static var theirs:String = ""; static var sizes:SwlPadSizeAsk; // last, good: the number of the last order and whether it was done; ours: we have opened something; waits: the order to move things, whose clip is still being loaded; theirs: the window of the game that is open; sizes: the question about a small screen, only to look at

    // ---- beginning and end ----
    static function told(host:SwlPadSmall, e:Number):Void {
        if (isNaN(e)) return; e = e == 2 || e == 3 ? e : 0; if (e == live) return; var was:Number = live; live = e; if (was) { close(host); uncover(); } if (live) { ended = good = ready = false; last = 0; said = ""; theirs = ""; SwlPadNames.begin(); }
    }
    static function uncover():Void { SwlPadNames.end(); for (var i:Number = 0; i < gone.length; i++) if (gone[i]._parent != undefined) gone[i]._visible = true; gone = []; chat(false); ready = false; }
    static function chat(off:Boolean):Void { // what was there is noted before, in the variable the game saves with it
        if (off) { if (DistributedValue.GetDValue(OFF) == false && SwlPadKept.read() != undefined) SwlPadKept.put(OFF, true); return; }
        var o:Object = SwlPadKept.read(); var e:Object = o.list[OFF]; if (e == undefined) return; delete o.list[OFF]; SwlPadKept.write(o); if (DistributedValue.GetDValue(OFF) == true) DistributedValue.SetDValue(OFF, SwlPadKept.value(e.own));
    }
    static function begin():Void { live = 0; waits = undefined; ours = false; gone = []; chat(false); } // the small UI starts: a game that ended in the middle of a scene has left the chat hidden
    static function line(s:String):Void { SwlPadSmall.send("stage", s); }
    static function finish(why:String):Void { if (!ended) line("stop " + word(why)); ended = true; } // the DLL ends it
    static function word(s:String):String { var o:String = ""; var l:String = s.toLowerCase(); for (var i:Number = 0; i < l.length && i < 30; i++) { var c:Number = l.charCodeAt(i); if ((c > 96 && c < 123) || (c > 47 && c < 58) || c == 32) o += l.charAt(i); } return o; }

    // ---- what the tool may open ----
    static function slots():Object { return _global.SwlPadDesk.inst.page; } // the window of our hotbars, in a clip of its own
    static function close(host:SwlPadSmall):Void { waits = undefined; if (!ours) return; ours = SwlPadSmallDev.ours = false; if (sizes != undefined) { var z:SwlPadSizeAsk = sizes; sizes = undefined; z.done = true; z.mc.removeMovieClip(); } if (host.move != undefined) host.move.shut(); else host.unwish(); host.page.shut(); host.setup.shut(); slots().shut(); }
    static function order(host:SwlPadSmall, id:Number, s:String):Void { // "stage page open perf"
        if (live != 2 || ended) return; var no:String = Character.GetClientCharacter().IsInCombat() ? "combat" : does(host, s.split(" ").slice(1), id); if (no == undefined) return; done(id, no);
    }
    static function done(id:Number, no:String):Void { last = id; good = no == ""; if (!good) line("no " + id + " " + word(no)); }
    static function does(host:SwlPadSmall, w:Array, id:Number):String { // "", why not, or undefined: later
        if (w[0] != "page") return "not known here"; if (w[1] == "close") { close(host); return ""; } var k:Number = Number(w[2]) - 1; var S:Object = slots(); var M:Object = host.move;
        if (w[1] == "open") {
            var other:Boolean = w[2] == "setup" || w[2] == "slots" || w[2] == "move" || w[2] == "sizes"; if (other || !host.page.open) close(host); ours = true; if (w[2] == "setup") { host.setup.show(true); return host.setup.open ? "" : "it does not open"; }
            if (w[2] == "slots") { if (!host.desk() || S == undefined) return "no hotbars of ours"; S.show(); return S.open ? "" : "the hotbars are not ready"; }
            if (w[2] == "move") { host.moving(""); if (host.wants == undefined) return "the game has to be started anew once"; waits = id; return undefined; }
            if (w[2] == "sizes") { if (host.sizeAsk != undefined) return "it is being asked"; sizes = new SwlPadSizeAsk(host.root.createEmptyMovieClip("sizesshown", 16), 2, host.num("HUD.MenuSize", 100), host.num("HUD.TextSize", 100), function(n:Number) {}); return ""; } // whatever is answered goes nowhere
            return SwlPadSmallDev.does(host, w);
        }
        if (w[1] == "card") { if (!host.setup.open || !(k >= 0 && k < 3)) return "no such card"; host.setup.choice = k; host.setup.redraw(); return ""; }
        if (w[1] == "part") { for (var i:Number = 0; i < M.parts.length; i++) { var t:Object = M.parts[i]; if (t.seen && (t.p[1].toLowerCase() == w[2] || t.kind + (t.n == undefined ? "" : t.n + 1) == w[2])) { M.choose(t); return ""; } } return "not on the screen"; }
        if (S.open) { if (w[1] == "tab") { if (!(k >= 0 && k < 5)) return "no such tab"; S.go(_global.SwlPadDeskPage.ORDER[k]); return ""; } if (w[1] == "row" && S.tab != 0) { S.tell(k); return ""; } return "not known here"; }
        return SwlPadSmallDev.does(host, w);
    }

    // ---- every frame, the last thing in it ----
    static function frame(host:SwlPadSmall):Void {
        if (!ready || host.tick % 10 == 0) collect(); var i:Number; for (i = 0; i < GAME.length; i++) away(part(GAME[i])); if (host.tick % 4 == 0) theirs = SwlPadTheirs.open(); var busy:Boolean = theirs != "" || SwlPadSmallPick.typing();
        if (busy && live == 3) chat(false); else chat(true); // who writes sees what, and no picture is taken
        SwlPadNames.walk(host.root); SwlPadNames.walk(_global.SwlPadDesk.inst.root); for (i = 0; i < LOOK.length; i++) { var m:MovieClip = part(LOOK[i]); if (m._visible) SwlPadNames.walk(m); }
        var tidy:Number = ready && !busy && DistributedValue.GetDValue(OFF) == true ? 1 : 0; var fight:Boolean = Character.GetClientCharacter().IsInCombat() == true; var s:String;
        if (live == 3) s = "play " + tidy + " " + (fight ? 1 : 0) + " 0";
        else { if (fight) finish("combat"); else if (theirs != "") finish("window " + theirs); if (waits != undefined) { if (host.move != undefined) { done(waits, ""); waits = undefined; } else if (host.wants == undefined) { done(waits, "it does not open"); waits = undefined; } } s = (host.pad.win != undefined || slots().open || sizes != undefined ? 33 : 0) + " 0 " + tidy + " " + last + " " + (good ? 1 : 0); }
        if (s != said || host.tick % 30 == 0) { said = s; line(s); }
    }
    static function part(n:String):MovieClip { var c:MovieClip = _root[n.toLowerCase()]; return c == undefined ? _root[n] : c; }
    static function away(c:MovieClip):Void { if (c._parent == undefined || !c._visible) return; c._visible = false; for (var i:Number = 0; i < gone.length; i++) if (gone[i] == c) return; gone.push(c); }
    static function collect():Void {
        var c:Object = Character.GetClientCharacter(); SwlPadNames.me(c); SwlPadNames.friends(); var L:Array = SwlPadSmallFollow.group(); L.push(c.GetOffensiveTarget(), c.GetDefensiveTarget()); for (var i:Number = 0; i < L.length; i++) if (SwlPadSmallFollow.real(L[i])) { var o:Object = Character.GetCharacter(L[i]); if (o.IsPlayer == undefined || o.IsPlayer() || i < L.length - 2) SwlPadNames.person(o.GetName()); } ready = true;
    }
}
