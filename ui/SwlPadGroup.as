// Group finder: choose what to queue for, your roles, join and leave, and what starts over when. Joining and leaving ask first.
import com.GameInterface.DistributedValue; import com.GameInterface.Game.CharacterBase;
class SwlPadGroup {
    static var W:Number = 640; static var H:Number = 510; static var ROWS:Number = 10; static var RH:Number = 27; static var TIMES:Number = 4; static var PW:Number = 222; static var PH:Number = 100; static var VAR:String = "groupFinder_window";
    static var TABS:Array = ["Dungeons", "Raids", "Scenarios", "PvP", "Timers"]; static var ICONS:Array = ["Dungeon", "Raid", "Scenario", "PvP"]; static var OWN:Number = 3; static var GO:Number = 4; // OWN, GO: places at the bottom, after the three roles
    static var LX:Number = 24; static var LY:Number = 105; static var OY:Number = 391; static var GY:Number = 432; // the list, the roles, joining. all: the rows of a page, headings {head} and entries {e, sec}; kept: the entry chosen last on each page; door: a door has opened this window
    var mc:MovieClip; var body:MovieClip; var host:SwlPadBar; var open:Boolean; var tab:Number; var parts:Array; var all:Array; var kept:Array; var chips:Array; var heads:Array; var topAt:Number; var listed:Number; var door:Boolean; var tabs:Array; var list:SwlPadList; var times:SwlPadList; var boxes:Array; var finder:MovieClip; var kinds:MovieClip; var state:TextField; var light:MovieClip; var keys:SwlPadHint;
    var pic:MovieClip; var shown:Number; var loader:MovieClipLoader; var name:TextField; var stop_:TextField; var about:TextField; var opts:Array; var foot:Boolean; var opt:Number; var own:Boolean; var mine:Array; var chosen:Object; var told:SwlPadHint; var help:SwlPadHint; var said:String; var ask_:SwlPadSure; var fine:Boolean; var at:Number;
    var scene:SwlPadGroupGame; var swap:SwlPadSwap; var now:Object; var quiet:Boolean; var tries:Number; var triedAt:Number; var seen:Boolean; var given:Number; var cameAt:Number; var asked:Number; var aimed:Boolean; var backAt:Number; var shownAt:Number; // now: a window of the game that this screen drives instead of showing the finder; seen to shownAt: the game's own finder, which ours replaces

    function SwlPadGroup(m:MovieClip, b:SwlPadBar) {
        mc = m; host = b; open = foot = own = false; tab = 0; door = false; topAt = 0; kept = []; all = []; parts = []; boxes = []; chips = []; heads = []; opts = []; chosen = {}; mine = [false, false, false]; opt = GO; said = ""; at = 0; mc._visible = false; body = SwlPadArt.clip(mc, "body"); SwlPadParty.BIG.push(27); // our party list makes room for it
        var self:SwlPadGroup = this; quiet = seen = aimed = false; tries = triedAt = given = cameAt = asked = backAt = shownAt = 0; scene = new SwlPadGroupGame(mc, b); swap = new SwlPadSwap(mc, b); SwlPadRota.add(b, "groupclock", this, true, "look");
    }
    var made:Boolean; function make():Void { // the parts of the window, when it is opened for the first time: the client goes through all there are, also hidden ones
        made = true; var b:SwlPadBar = host; SwlPadArt.panel(body, W, H, "Group finder"); state = SwlPadArt.text(body, "state", W - 344, 12, 320, 14, "right", false, SwlPadArt.FAINT); light = SwlPadArt.clip(body, "light"); light._y = 23; tabs = SwlPadArt.strip(body, "tab", 24, 44, W - 48, 5, TABS);
        for (var t:Number = 0; t < ICONS.length; t++) if (SwlPadIcon.put(tabs[t], "pic", "Icon_Mission_" + ICONS[t], 5, 2, 21) > 0) { var l:TextField = tabs[t].t; l._width -= 30; l._x = 26; }
        finder = SwlPadArt.clip(body, "finder"); SwlPadArt.group(finder, 384, LY - 1, PW + 20, 274); keys = new SwlPadHint(finder, "keys", W - 224, 78, 200, 14, "right", false, SwlPadArt.SOFT);
        list = new SwlPadList(finder, "list", b, LX + 20, LY, 322, ROWS, RH, 126, 14); for (var r:Number = 0; r < ROWS; r++) { boxes.push(box(finder, "box" + r, LX, LY + r * RH + 5)); var h:MovieClip = SwlPadArt.clip(finder, "head" + r); h._y = LY + r * RH + 1; h.t_ = SwlPadArt.heading(h, "h", LX, 0, 342, ""); h.v_ = SwlPadArt.text(h, "v", LX + 162, 1, 174, 13, "right", false, SwlPadArt.FAINT); heads.push(h); }
        times = new SwlPadList(body, "times", b, 24, 84, W - 52, ROWS, 30, 240, 15);
        var frame_:MovieClip = SwlPadArt.clip(finder, "frame"); SwlPadArt.box(frame_, 394, LY + 5, PW, PH, 3, SwlPadArt.CELL, 80); pic = SwlPadArt.clip(finder, "pic"); pic._x = 394; pic._y = LY + 5; var self:SwlPadGroup = this; loader = new MovieClipLoader(); loader.addListener({onLoadInit:function(c:MovieClip) { self.fit(c); }});
        name = SwlPadArt.text(finder, "name", 392, 213, PW + 4, 16, "left", true, SwlPadArt.TEXT); stop_ = para("stop", SwlPadArt.BAD); about = para("about", SwlPadArt.SOFT); var line:MovieClip = SwlPadArt.clip(finder, "line"); SwlPadArt.rule(line, 24, 384, W - 48, 1, 55);
        for (var o:Number = 0; o < 3; o++) opts.push(role(o, 24 + o * 117)); opts.push(option(OWN, 375, OY, W - 399, 32, "Own group only")); opts.push(option(GO, W - 194, GY, 170, 32, ""));
        told = new SwlPadHint(body, "told", 24, GY, W - 232, 13, "left", false, SwlPadArt.SOFT); ask_ = new SwlPadSure(body, "ask", 24, GY, W - 48, 32); help = new SwlPadHint(body, "help", 14, H - 30, W - 28, 13, "center", false, SwlPadArt.SOFT);
    }
    function bare():Void { var d:Number = body.getDepth(); body.removeMovieClip(); body = mc.createEmptyMovieClip("body", d); made = false; parts = []; all = []; boxes = []; opts = []; chips = []; heads = []; shown = undefined; } // see SwlPadIdle
    function stop():Void { SwlPadRota.end(this); SwlPadGroupData.unlink(); scene.unmark(); swap.stop(); }
    static function ours():Boolean { return SwlPadCfg.num("Settings.OurGroups") != 0; }
    function rests():Boolean { return !open && now == undefined && swap.w == undefined && scene.w == undefined && !seen && !(given > 0) && !(backAt > 0); }
    function look():Void { // see SwlPadRota: has the game opened a window for us?
        SwlPadGroupData.link(); finds(); var trade:Boolean = swap.find(); var setup:Boolean = scene.find(); if (trade) swap.watch_(); if (now != undefined && now.w == undefined) { now.end(false); now = undefined; if (open) away(); return; }
        var want:Object = trade && swap.wants() ? swap : setup && scene.wants() ? scene : undefined; if (want == undefined || !ours()) { tries = 0; return; } if (now != undefined) return;
        if (open) { if (!asking()) { body._visible = false; take(want); } return; } if (host.shown != 0 || asking() || tries > 2 || (tries > 0 && getTimer() - triedAt < 3000)) return; tries++; triedAt = getTimer(); host.request(27);
    }
    function finds():Void { // doors of dungeons and the game's key open its window: ours comes instead
        var n:Number = getTimer(); var there:Boolean = _root["groupfinder"] != undefined && DistributedValue.GetDValue(VAR, false) == true; if (backAt > 0 && n > backAt) { backAt = 0; if (aimed && !CharacterBase.IsInReticuleMode()) CharacterBase.SetReticuleMode(); } // their window ended aiming
        if (!there) { if (!Boolean(DistributedValue.GetDValue(VAR, false)) && (seen || n - given > 4000)) given = 0; /* a scene and the dressing room take the window away for a while; the variable stays, and so does what R3 asked for */ seen = false; return; } var fresh:Boolean = !seen; if (fresh) { seen = true; cameAt = n; asked = 0; aimed = n - SwlPadRota.aimAt < 1500; } if (given > 0 || !ours() || now != undefined) return;
        if (open) { var again:Boolean = fresh && n - shownAt > 500; backAt = n + 250; DistributedValue.SetDValue(VAR, false); if (again) away(); return; } // its key again while ours is up means close
        if (host.shown == 10 || host.shown == 14 || host.shown == 21 || asked > 2 || (asked > 0 && n - cameAt < 3000)) return; asked++; cameAt = n; if (asked == 1) SwlPadBar.say("group: the game opened its group finder, ours comes instead"); door = true; host.request(27); // again if the DLL missed it
    }
    function take(o:Object):Void { now = o; now.begin(); }
    function para(n:String, col:Number):TextField { var t:TextField = SwlPadArt.text(finder, n, 392, 235, PW + 4, 14, "left", false, col); t.multiline = t.wordWrap = true; return t; }
    static function box(p:MovieClip, n:String, x:Number, y:Number):MovieClip { var m:MovieClip = SwlPadArt.clip(p, n); m._x = x; m._y = y; SwlPadArt.box(m, 0, 0, 15, 15, 3, SwlPadArt.CELL, 100); SwlPadArt.ring(m, 0, 0, 15, 15, 3, 1, SwlPadArt.LINE, 60); SwlPadDaily.tick_(m, "tick", 7, 8, 1); return m; }
    function option(i:Number, x:Number, y:Number, w:Number, h:Number, s:String):Object {
        var m:MovieClip = SwlPadArt.button(finder, "opt" + i, x, y, w, h, s); if (i == GO) return {mc:m, t:m.t}; var f:TextFormat = new TextFormat(); f.align = "left"; m.t.setTextFormat(f); m.t.setNewTextFormat(f); m.t._x = 32; m.t._width = w - 36; return {mc:m, t:m.t, box:box(m, "box", 10, h / 2 - 7.5)};
    }
    function role(i:Number, x:Number):Object { // chosen: the game's sign in its colour, a bright frame and a tick. Not chosen: grey and dark, with an empty place for the tick. So it can be told without colours, too
        var m:MovieClip = SwlPadArt.button(finder, "opt" + i, x, OY, 113, 32, ""); var yes:MovieClip = SwlPadArt.clip(m, "yes"); SwlPadArt.ring(yes, 1, 1, 111, 30, 3, 2, SwlPadArt.GOOD, 100); SwlPadParty.role_(yes, "sign", i, true, 6, 5, 22); SwlPadDaily.tick_(yes, "tick", 99, 16, 1); var no:MovieClip = SwlPadArt.clip(m, "no"); SwlPadParty.role_(no, "sign", i, false, 6, 5, 22)._alpha = 55; SwlPadArt.ring(no, 92, 9, 13, 13, 3, 1, SwlPadArt.LINE, 40);
        var t:TextField = SwlPadArt.text(m, "name", 31, 5, 60, 14, "left", false, SwlPadArt.TEXT); SwlPadArt.label(t, SwlPadGroupData.ROLE_NAMES[i]); return {mc:m, t:t, yes:yes, no:no};
    }
    function fit(c:MovieClip):Void { var k:Number = Math.min(PW / c._width, PH / c._height); if (!(k > 0 && k < 100)) return; c._xscale = c._yscale = 100 * k; c._x = (PW - c._width) / 2; c._y = (PH - c._height) / 2; }

    // ---- opening ----
    function show(v:Boolean):Void {
        if (v == open) return; if (v && !made) make(); open = v; mc._visible = v; said = SwlPadGroupData.note; SwlPadGroupData.note = ""; ask_.no(); foot = false; opt = GO;
        if (!v) { if (now != undefined) { now.end(!quiet && host.next == 0); now = undefined; } quiet = false; return; } tries = 0;
        if (!ours()) { door = false; host.showScreen(0); SwlPadCfg.tap("SHIFT+V"); return; }
        mc._x = mc._y = 0; mc._xscale = mc._yscale = 100; body._visible = false; if (swap.waits()) { take(swap); return; } if (scene.waits()) { take(scene); return; } body._visible = true;
        shownAt = getTimer(); if (DistributedValue.GetDValue(VAR, false) == true) { backAt = shownAt + 250; DistributedValue.SetDValue(VAR, false); } // it would write its own idea of the roles over ours when it closes
        if (SwlPadGroupData.begun || SwlPadGroupData.state() == SwlPadGroupData.ACTIVE) { SwlPadGroupData.begun = false; chosen = {}; own = false; } /* the game's window closes when an activity begins, and forgets */ if (SwlPadGroupData.F() == undefined) SwlPadBar.say("group: the game's group finder is not there"); SwlPadGroupData.link(); mine = SwlPadGroupData.roles(); ask(); SwlPadArt.place(mc, W, H); var here:Number = door && !locked() ? SwlPadGroupData.DOORS["p" + host.character.GetPlayfieldID()] : undefined; door = false;
        if (here != undefined) { var a:Array = SwlPadGroupData.story(); for (var i:Number = 0; i < a.length; i++) if (a[i].place == here) { tab = SwlPadGroupData.DUNGEONS; kept[tab] = a[i].id; } } turn(tab); // at a door: on the dungeon behind it
    }
    static function ask():Void { var F:Object = SwlPadGroupData.F(); if (F.RequestNeededRoles != undefined) F.RequestNeededRoles(); }
    function away():Void { quiet = true; host.showScreen(0); SwlPadCfg.tap("NONE"); }
    function turn(t:Number):Void { // a page: all its kinds in one list, each below its heading
        tab = t; parts = t == TIMES ? [] : SwlPadGroupData.sections(t); listed = SwlPadGroupData.F().m_DungeonPlayfields.length; all = []; var sel:Number; for (var k:Number = 0; k < parts.length; k++) { parts[k].at = all.length; all.push({head:parts[k]}); for (var i:Number = 0; i < parts[k].items.length; i++) { var e:Object = parts[k].items[i]; if (e.id === kept[t]) sel = all.length; all.push({e:e, sec:k}); } }
        if (sel == undefined) sel = first(0); list.items = []; list.sel = sel; list.top = 0; chips_(); redraw();
    }
    function chips_():Void { // the row of kinds: all of them at once, with the way through them. One kind needs none, its heading says it
        kinds.removeMovieClip(); kinds = SwlPadArt.clip(finder, "kinds"); chips = []; if (parts.length < 2) return; SwlPadArt.key(kinds, "k", LX, 76, "Left / Right"); var x:Number = LX + 32; var of:String; var P:Array = parts;
        for (var i:Number = 0; i < P.length; i++) { if (P[i].of != undefined && P[i].of != of) { of = P[i].of; if (i > 0) x += 6; var l:TextField = SwlPadArt.text(kinds, "of" + i, x, 77, 140, 13, "left", false, SwlPadArt.SOFT); SwlPadArt.short(l, of, 126); x += l.textWidth + 9; } var what:String = P[i].brief == undefined ? P[i].name : P[i].brief; var w:Number = P[i].brief == undefined ? Math.max(104, Math.min(160, 20 + what.length * 6.5)) : 46; var c:MovieClip = SwlPadArt.tab(kinds, "chip" + i, x, 75, w, ""); SwlPadArt.short(c.t, what); chips.push(c); x += w + 4; }
    }
    function current():Object { return all[list.sel].e; }
    function sec():Number { var n:Number = all[list.sel].sec; return n == undefined ? 0 : n; }
    function first(i:Number):Number { while (i < all.length - 1 && all[i].head != undefined) i++; return i; } // the first entry from here on: a kind may be empty, and a heading is nothing to stand on
    function goKind(k:Number):Void { foot = false; list.sel = first(parts[k].at); list.top = parts[k].at; } // the heading comes to the top
    function side_(d:Number):Void { var n:Number = parts.length; var k:Number = sec(); for (var i:Number = 0; i < n; i++) { k = (k + n + d) % n; if (parts[k].items.length) { if (n > 1) goKind(k); return; } } } // the next kind that has something
    function step(b:Number):Boolean { if (!list.move(b)) return false; for (var i:Number = 0; i < 3 && all[list.sel].head != undefined; i++) list.move(b); if (all[list.sel - 1].head != undefined && list.top == list.sel) list.top--; return true; }

    // ---- choosing ----
    function on_(e:Object):Boolean { if (!locked()) return chosen["q" + e.id] != undefined; if (e.id == SwlPadGroupData.MATCH) return SwlPadGroupData.pvp || SwlPadGroupData.inMatch(); var a:Array = SwlPadGroupData.F().GetQueuesSignedUp(); for (var i:Number = 0; i < a.length; i++) if (a[i] == e.id) return SwlPadGroupData.signed(); return false; }
    static function locked():Boolean { return SwlPadGroupData.state() != SwlPadGroupData.NONE; }
    function picks():Array { // what can still be joined of what was chosen
        var o:Array = []; for (var k:String in chosen) { var c:Object = chosen[k]; if (SwlPadGroupData.why(c.e, c.tab, own) == "") o.push(c.e); else delete chosen[k]; } o.sortOn("id", Array.NUMERIC); return o;
    }
    function offers(e:Object):Boolean { // closed only because of "Own group only": may be changed with a second press
        return e != undefined && !foot && !locked() && SwlPadGroupData.blocked() == "" && SwlPadGroupData.facts(e, tab, own).turn;
    }
    function deep():Boolean { return now != undefined ? now.deep() == true : ask_.key != "" || foot; } // also for the window this screen drives
    function back():Void { if (now != undefined) { now.back(); return; } said = ""; if (ask_.key != "") ask_.no(); else foot = false; redraw(); }
    function press(b:Number):Void {
        if (now != undefined) { now.press(b); return; } said = ""; fine = false; if (b == SwlPadMenu.SQUARE && ask_.key != "") { back(); return; }
        if (b != SwlPadMenu.CROSS) ask_.no(); var side:Boolean = b == SwlPadMenu.LEFT || b == SwlPadMenu.RIGHT;
        if (b == 7) { if (tab != TIMES) given = getTimer(); host.showScreen(0); DistributedValue.SetDValue(tab == TIMES ? "lockoutTimers_window" : VAR, true); SwlPadCfg.tap("NONE"); return; }
        if (b == SwlPadMenu.L1 || b == SwlPadMenu.R1) { foot = false; turn((tab + (b == SwlPadMenu.L1 ? TABS.length - 1 : 1)) % TABS.length); return; }
        if (tab == TIMES) { times.move(b); return; }
        if (b == SwlPadMenu.SQUARE) { foot = !foot; opt = GO; }
        else if (foot) { if (b == SwlPadMenu.UP) { if (opt == GO) opt = 0; else foot = false; } else if (b == SwlPadMenu.DOWN) opt = GO; else if (side) opt = Math.max(0, Math.min(GO, opt + (b == SwlPadMenu.LEFT ? -1 : 1))); else if (b == SwlPadMenu.CROSS) act(); }
        else if (step(b)) {} else if (side) { side_(b == SwlPadMenu.LEFT ? -1 : 1); }
        else if (b == SwlPadMenu.CROSS && !(ask_.key == "" && (list.sel < list.top || list.sel >= list.top + ROWS))) toggle(current()); /* the wheel has moved the cursor out of sight: this only brings it back */ if (said != "" && at == 0 && !fine) SwlPadSound.play("refuse"); redraw();
    }
    function count():Number { var n:Number = 0; for (var k:String in chosen) n++; return n; }
    function toggle(e:Object):Void {
        if (e == undefined) return; if (locked()) { said = closed(); return; } var k:String = "q" + e.id; if (chosen[k] != undefined) { delete chosen[k]; return; }
        var s:String = SwlPadGroupData.blocked(); if (s == "") s = SwlPadGroupData.why(e, tab, own); if (s != "" && offers(e)) { if (!ask_.yes(asks())) return; own = !own; s = SwlPadGroupData.why(e, tab, own); if (s == "") { chosen[k] = {e:e, tab:tab}; var had:Number = count(); picks(); fine = true; said = (own ? "\"Own group only\" is on." : "\"Own group only\" is off, others can join you.") + (count() < had ? " What does not fit that is no longer chosen." : ""); return; } }
        if (s != "") { said = s; return; } chosen[k] = {e:e, tab:tab};
    }
    function closed():String { var s:Number = SwlPadGroupData.state(); return s == SwlPadGroupData.JOINING ? "The game has not answered yet." : s == SwlPadGroupData.ACTIVE ? "You are in an activity already." : "Leave the queue first to change this."; }
    function asks():String { // what Cross on the last button would do now, as the key of its question: it is void as soon as this changes
        var s:Number = SwlPadGroupData.state(); if (tab != TIMES && offers(current()) && chosen["q" + current().id] == undefined) return "own" + current().id; if (!foot || opt != GO || tab == TIMES || s == SwlPadGroupData.JOINING) return ""; if (s != SwlPadGroupData.NONE) return "leave" + s; var o:Array = ids(); return o.length == 0 ? "" : "join" + o.join(",") + own + mine.join(",");
    }
    function alone(n:Array):String { // PvP goes another way and knows no "own group only"
        if (!own || !n.length) return ""; for (var i:Number = 0; i < n.length; i++) if (n[i].id == SwlPadGroupData.MATCH) return n.length == 1 ? "" : ", own group only (not PvP)"; return ", own group only";
    }
    static function many(n:Number):String { return n > 1 ? n + ": " : ""; } // how many, as not all names fit
    function ids():Array { var p:Array = picks(); var o:Array = []; for (var i:Number = 0; i < p.length; i++) o.push(p[i].id); return o; }
    function act():Void { // the row at the bottom
        var D:Object = SwlPadGroupData; var s:Number = D.state(); var k:String; if (opt < GO && s != D.NONE) { said = closed(); return; }
        if (opt < OWN) { mine[opt] = !mine[opt]; if (!D.keepRoles(mine)) SwlPadBar.say("group: the game did not keep the roles"); return; } if (opt == OWN) { own = !own; var had:Number = count(); if (picks().length < had) { said = "What does not fit that is no longer chosen."; fine = true; }; return; }
        if (s == D.QUEUED || s == D.ACTIVE) { if (D.blocked() != "" && DistributedValue.GetDValue("groupFinder_readyPrompt", false) == true) { said = D.blocked(); return; } if (!ask_.yes(asks())) return; D.leave(); at = getTimer(); said = s == D.ACTIVE ? "Leaving..." : "Leaving the queue..."; return; }
        if (s == D.JOINING) { said = closed(); return; } var why:String = D.blocked(); if (why != "") { said = why; return; } var p:Array = picks(); if (p.length == 0) { said = "Choose something from the list first."; foot = false; return; }
        var a:Array = ids(); if (!ask_.yes(asks())) return; SwlPadBar.say("group: signing up for " + a.join(", ") + (own ? ", own group only" : "")); D.keepRoles(mine); D.join(a, own); // the game's button keeps the roles too; ours may show those of the last sign-up
    }

    // ---- drawing ----
    function headline():Void {
        var D:Object = SwlPadGroupData; var s:Number = D.state(); var t:String = D.waited(); SwlPadArt.label(state, s == D.ACTIVE ? "In an activity" : s == D.QUEUED ? "In the queue" + (t == "" ? "" : "  " + t) : s == D.JOINING ? "Signing up..." : "Not in a queue"); state.textColor = s == D.QUEUED ? SwlPadArt.GOOD : s == D.NONE ? SwlPadArt.FAINT : SwlPadArt.COIN;
        light._x = state._x + state._width - state.textWidth - 14; if (light.was !== s) { light.was = s; SwlPadArt.wipe(light); if (s == D.NONE) SwlPadArt.ring(light, -4, -4, 8, 8, 4, 1, SwlPadArt.FAINT, 90); else SwlPadArt.box(light, -4.5, -4.5, 9, 9, 4.5, state.textColor, 100); }
    }
    function rows_(from:Number):Array { // only what can be seen, and a little beside it, is looked up in the game: scenarios have 68 entries
        var D:Object = SwlPadGroupData; var o:Array = []; var stop:Boolean = D.state() == D.NONE && D.blocked() != "";
        for (var i:Number = 0; i < all.length; i++) {
            var e:Object = all[i].e; if (e == undefined) { o.push({id:"h" + i, head:true, name:""}); continue; } if (i < from - 3 || i > from + ROWS + 2) { o.push({id:e.id, name:e.name}); continue; }
            var f:Object = D.facts(e, tab, own); var l:Object = D.lock(e.lock); var r:String = D.need(e); var in_:Boolean = on_(e); var c:Object = {id:e.id, name:e.name, on_:in_, shut:f.no != "" && !in_, turn:f.turn, dim:f.no != "" && !f.turn && !in_ || (stop && !in_), colour:in_ ? SwlPadArt.GOOD : f.turn ? SwlPadArt.SOFT : SwlPadArt.TEXT}; o.push(c);
            if (c.shut) { c.value = f.turn ? (own ? "not in own group" : "own group only") : "closed"; c.vcolour = f.turn ? SwlPadArt.COIN : SwlPadArt.OFF; } else if (l.on_) { c.value = l.left > 0 ? "loot in " + SwlPadQuestData.span(l.left) : "loot taken"; c.vcolour = SwlPadArt.BAD; } else if (r != "") c.coins = (SwlPadIcon.ok("Icon_Role_" + r) ? "{Icon_Role_" + r + "} " : r + " ") + "wanted"; }
        return o;
    }
    function lines_(rows:Array):Void { // what stands beside the names: headings, ticks, and a lock where it is closed
        topAt = list.top; for (var c:Number = 0; c < ROWS; c++) {
            var i:Number = topAt + c; var x:Object = rows[i]; var h:Object = all[i].head; heads[c]._visible = h != undefined; if (h != undefined) { SwlPadArt.short(heads[c].t_, h.name); SwlPadArt.label(heads[c].v_, h.items.length == 0 ? "nothing listed" : h.items[0].elite && !SwlPadGroupData.eliteOpen() ? "not open to you yet" : ""); }
            var b:MovieClip = boxes[c]; b._visible = x != undefined && h == undefined; if (!b._visible) continue; b.tick._visible = x.on_ == true; if (b.shut !== x.shut) { b.shut = x.shut; b.lock.removeMovieClip(); if (x.shut) SwlPadIcon.put(b, "lock", "Icon_Modifier_Lock", 1, 0, 15); } b._alpha = x.dim ? 50 : 100;
        }
    }
    function redraw():Void {
        if (!open || now != undefined) return; var D:Object = SwlPadGroupData; for (var t:Number = 0; t < tabs.length; t++) SwlPadArt.lit(tabs[t], t == tab); headline(); finder._visible = tab != TIMES; times.mc._visible = tab == TIMES;
        if (ask_.key != "" && !ask_.asks(asks())) ask_.no(); if (tab == TIMES) { times.set(D.timers()); told.text = ""; help.text = host.help(["R3: the game's window"]); return; }
        var s:Number = D.state(); var stop:String = s == D.NONE ? D.blocked() : ""; list.cold = foot; var rows:Array = rows_(list.top); var top:Number = list.top; list.set(rows); if (list.sel == 1 && list.top == 1) { list.top = 0; list.draw(); } if (Math.abs(list.top - top) > 2) { rows = rows_(list.top); list.set(rows); } lines_(rows);
        kept[tab] = current().id; for (var q_:Number = 0; q_ < chips.length; q_++) SwlPadArt.lit(chips[q_], q_ == sec()); var k:Object = tab == D.DUNGEONS || tab == D.SCENARIOS ? D.keys(tab == D.DUNGEONS ? "Dungeon" : "Scenario") : undefined; keys.text = k == undefined ? "" : (chips.length > 2 ? (SwlPadIcon.ok("T" + k.coin) ? SwlPadIcon.coin(k.coin) : "keys") : SwlPadIcon.named(k.coin, k.name)) + "  {" + (k.have > 0 ? "#9BE3B0" : "#FF8A7A") + "}" + D.keyText(k) + "{#}"; detail(current());
        for (var o:Number = 0; o < opts.length; o++) { var q:Object = opts[o]; SwlPadArt.lit(q.mc, foot && o == opt); if (o == GO) break; var yes:Boolean = o < OWN ? mine[o] == true : own; if (o == OWN) q.box.tick._visible = yes; else { q.yes._visible = yes; q.no._visible = !yes; } q.t.textColor = yes || (foot && o == opt) ? SwlPadArt.TEXT : SwlPadArt.SOFT; q.t._alpha = 100; SwlPadArt.able(q.mc, s == D.NONE); }
        opts[GO].t.text = s == D.ACTIVE ? "Leave" : s == D.QUEUED ? "Leave the queue" : s == D.JOINING ? "Signing up..." : "Join the queue"; var n:Array = s == D.NONE ? picks() : []; SwlPadArt.able(opts[GO].mc, !(s == D.JOINING || (s == D.NONE && (n.length == 0 || stop != "")))); var names:Array = []; for (var m:Number = 0; m < n.length; m++) names.push(n[m].name);
        var turns:Boolean = ask_.key.substr(0, 3) == "own"; ask_.show(turns ? "Cross again: turn " + (own ? "off" : "on") + " \"Own group only\" and choose " + short(current().name, 24) : s == D.NONE ? "Cross again: join the queue for " + many(n.length) + short(names.join(", "), alone(n) != "" ? 34 : 52) + alone(n) : s == D.ACTIVE ? "Cross again: leave this activity and its group" : "Cross again: leave the queue. You lose your place.");
        opts[GO].mc._visible = told.visible = ask_.key == ""; var none:Boolean = !mine[0] && !mine[1] && !mine[2]; told.textColor = said != "" ? (at > 0 ? SwlPadArt.TEXT : fine ? SwlPadArt.GOOD : SwlPadArt.BAD) : stop != "" ? SwlPadArt.BAD : SwlPadArt.SOFT;
        var chosen_:String = names.length ? "{#9BE3B0}" + names.length + " chosen:{#} {#FFFFFF}" + short(names.join(", "), 46) + "{#}" + alone(n) : ""; told.text = said != "" ? said + (fine && s == D.NONE && names.length && said.length < 60 ? "\n" + chosen_ : "") : stop != "" ? stop : foot && opt == OWN ? "Only your group, or you alone. Also where your level is too high." : foot && opt < OWN ? "What you can play. Several are fine; the game asks once more before you go in." : s == D.JOINING ? "The game may ask for your role now." : s == D.QUEUED ? "Waiting for" + (D.waits().length > 1 ? " " + D.waits().length : "") + ": {#FFFFFF}" + short(D.waits().join(", "), 44) + "{#}\nYou can go on playing. The game asks when a group is ready." : s != D.NONE ? "" : (names.length ? chosen_ : "Nothing chosen yet.") + (none ? "\n{#FFD98A}No role chosen yet:{#} what can you play?" : "");
        told.mc._y = GY + Math.max(0, (34 - told.high) / 2);
        if (ask_.key != "") { help.text = host.helpAsk(turns ? "turn it " + (own ? "off" : "on") : s == D.NONE ? "join the queue" : s == D.ACTIVE ? "leave" : "leave the queue"); return; } var can:Boolean = foot ? opts[opt].mc._alpha > 99 : s == D.NONE && current() != undefined; // a greyed button does nothing
        help.text = host.help([!can ? "" : !foot ? "Cross: " + (chosen["q" + current().id] != undefined ? "take back" : "choose") : "Cross: " + (opt == GO ? opts[GO].t.text.toLowerCase() : "on or off"), foot ? "Square: the list" : s == D.NONE ? "Square: roles and joining" : "Square: leaving", foot ? "" : parts.length > 1 ? "Left / Right: kind" : "", SwlPadScroll.more(about) ? "Right stick: scroll" : "", "R3: the game's window"]);
    }
    static function short(s:String, n:Number):String { return s.length > n ? s.substr(0, n - 2) + "..." : s; }
    function detail(e:Object):Void { // the picture and words the game has for the selected one
        var D:Object = SwlPadGroupData; if (e.image != shown) { shown = e.image; pic.art.removeMovieClip(); if (e != undefined && _global.Enums.RDBID.e_RDB_GUI_Image != undefined) loader.loadClip(SwlPadBar.path(new com.Utils.ID32(_global.Enums.RDBID.e_RDB_GUI_Image, e.image)), pic.createEmptyMovieClip("art", 1)); }
        if (e == undefined) { name.textColor = SwlPadArt.FAINT; SwlPadArt.label(name, "Nothing to join yet"); stop_.text = ""; pic.sign.removeMovieClip(); about._y = 235; about._height = 140; about["of"] = about["whole"] = undefined; SwlPadArt.words(about, D.F() == undefined ? "The game's group finder is not there yet. Open this window again in a moment." : "The game has not listed any. Open this window again in a moment, or look into the game's window."); return; } name.textColor = SwlPadArt.TEXT; list.fit(name, e.name); var f:Object = D.facts(e, tab, own); var no:String = f.no; var l:Object = D.lock(e.lock); var r:String = D.need(e); if (pic.of !== r) { pic.of = r; pic.sign.removeMovieClip(); for (var i:Number = 0; i < 3; i++) if (D.ROLE_NAMES[i] == r) SwlPadParty.role_(pic, "sign", i, true, PW - 32, PH - 32, 26); } // who is wanted, in the corner of the picture as in the game
        stop_.textColor = f.turn ? SwlPadArt.COIN : no != "" || l.on_ ? SwlPadArt.BAD : SwlPadArt.COIN; stop_._height = 76; SwlPadArt.words(stop_, f.turn ? (own ? "Open to you without \"Own group only\". " + no : "Open to you with \"Own group only\": just your group, or you alone. " + no) : no != "" ? no : l.on_ ? "You had its best loot" + (l.left > 0 ? ". Again in " + SwlPadQuestData.span(l.left) : "") + ", you can still join." : r != "" ? word("Need" + (r == "Tank" ? "Tanks" : r == "Healer" ? "Healers" : "Damage"), "Players for this role are in demand: " + r + ".") : e.lock != undefined ? "Its best loot is still open to you." : "");
        stop_._height = Math.min(76, stop_.textHeight + 6); about._y = stop_.text == "" ? 235 : 239 + stop_._height; about._height = 375 - about._y; SwlPadScroll.cut(about, tight(D.about(e)), " ...", about._height - 4);
    }
    function roll(d:Number):Boolean { return about._visible && finder._visible && SwlPadScroll.field(about, d); }
    static function tight(s:String):String { var a:Array = s.split("\r").join("\n").split("\n"); var o:Array = []; for (var i:Number = 0; i < a.length; i++) if (a[i].length > 1) o.push(a[i]); return o.join("\n"); } // the game leaves empty lines, there is no room for them here
    static function word(k:String, other:String):String { return SwlPadGroupData.word("GroupSearchGUI", k, other); }

    // The role, ready and PvP windows of the game come up over ours, and SwlPadPopup answers them once we are gone.
    static function asking():Boolean { var a:Array = SwlPadPrompt.windows(); for (var i:Number = 0; i < a.length; i++) { var w:Object = a[i].w; if (a[i].k == "roles" || a[i].k == "pvp" || (a[i].k == "ready" && !(w.m_AcceptButton.disabled == true && w.m_CancelButton.disabled == true))) return true; } return false; }
    function frame():Void {
        var D:Object = SwlPadGroupData; if (asking()) { away(); return; } if (now != undefined) { now.tick(); return; } if (tab != TIMES && list.top != topAt) redraw(); if (D.note != "") { said = D.note; fine = false; D.note = ""; redraw(); }
        if (D.asked > 0 && getTimer() - D.asked > 12000) { D.asked = 0; fine = false; said = "The game has not answered. You can try again."; }
        if (at > 0 && (D.state() == D.NONE || getTimer() - at > 8000)) { fine = D.state() == D.NONE; said = fine ? "You are out of it." : "The game has not let you go yet."; at = 0; redraw(); } if (host.tick % 600 == 0) ask(); if (host.tick % 15 == 0) { if (tab == D.DUNGEONS && D.F().m_DungeonPlayfields.length !== listed) turn(tab); else redraw(); } else if (host.tick % 5 == 0) headline();
    }
}
