// Group finder: choose what to queue for, your roles, join and leave, and what starts over when. Joining and leaving ask first.
import com.GameInterface.DistributedValue; import com.GameInterface.Game.CharacterBase;
class SwlPadGroup {
    static var W:Number = 640; static var H:Number = 482; static var ROWS:Number = 10; static var RH:Number = 27; static var TIMES:Number = 4; static var PW:Number = 222; static var PH:Number = 100; static var VAR:String = "groupFinder_window";
    static var TABS:Array = ["Dungeons", "Raids", "Scenarios", "PvP", "Timers"]; static var ICONS:Array = ["Dungeon", "Raid", "Scenario", "PvP"]; static var OWN:Number = 3; static var GO:Number = 4; // OWN, GO: places in the row at the bottom, after the three roles
    var mc:MovieClip; var body:MovieClip; var host:SwlPadBar; var open:Boolean; var tab:Number; var parts:Array; var part:Array; var tabs:Array; var list:SwlPadList; var times:SwlPadList; var boxes:Array; var finder:MovieClip; var kinds:MovieClip; var kind:SwlPadHint; var state:TextField; var keys:SwlPadHint;
    var pic:MovieClip; var shown:Number; var loader:MovieClipLoader; var name:TextField; var stop_:TextField; var about:TextField; var opts:Array; var foot:Boolean; var opt:Number; var own:Boolean; var mine:Array; var chosen:Object; var told:SwlPadHint; var help:SwlPadHint; var said:String; var ask_:SwlPadSure; var fine:Boolean; var at:Number;
    var scene:SwlPadGroupGame; var swap:SwlPadSwap; var now:Object; var quiet:Boolean; var tries:Number; var triedAt:Number; var seen:Boolean; var given:Number; var cameAt:Number; var asked:Number; var aimed:Boolean; var backAt:Number; var shownAt:Number; // now: a window of the game that this screen drives instead of showing the finder; seen to shownAt: the game's own finder, which ours replaces

    function SwlPadGroup(m:MovieClip, b:SwlPadBar) {
        mc = m; host = b; open = foot = own = false; tab = 0; part = [0, 0, 0, 0, 0]; parts = []; boxes = []; opts = []; chosen = {}; mine = [false, false, false]; opt = GO; said = ""; at = 0; mc._visible = false; body = SwlPadArt.clip(mc, "body"); SwlPadParty.BIG.push(27); // our party list makes room for it
        var self:SwlPadGroup = this; quiet = seen = aimed = false; tries = triedAt = given = cameAt = asked = backAt = shownAt = 0; scene = new SwlPadGroupGame(mc, b); swap = new SwlPadSwap(mc, b); SwlPadRota.add(b, "groupclock", this, true, "look");
    }
    var made:Boolean; function make():Void { // the parts of the window, when it is opened for the first time: the client goes through all there are, also hidden ones
        made = true; var b:SwlPadBar = host; SwlPadArt.panel(body, W, H, "Group finder"); state = SwlPadArt.text(body, "state", W - 324, 14, 300, 13, "right", false, SwlPadArt.FAINT); tabs = SwlPadArt.strip(body, "tab", 24, 44, W - 48, 5, TABS);
        for (var t:Number = 0; t < ICONS.length; t++) if (SwlPadIcon.put(tabs[t], "pic", "Icon_Mission_" + ICONS[t], 5, 2, 21) > 0) { var l:TextField = tabs[t].t; l._width -= 30; l._x = 26; }
        finder = SwlPadArt.clip(body, "finder"); SwlPadArt.group(finder, 384, 98, PW + 20, 280); kinds = SwlPadArt.clip(finder, "kinds"); SwlPadArt.key(kinds, "k", 24, 77, "Left / Right"); kind = new SwlPadHint(finder, "kind", 52, 78, 330, 14, "left", true, SwlPadArt.TEXT); keys = new SwlPadHint(finder, "keys", 394, 78, PW, 14, "right", false, SwlPadArt.SOFT);
        list = new SwlPadList(finder, "list", b, 44, 104, 322, ROWS, RH, 112, 14); for (var r:Number = 0; r < ROWS; r++) boxes.push(box(finder, "box" + r, 24, 104 + r * RH + 5));
        times = new SwlPadList(body, "times", b, 24, 84, W - 52, ROWS, 30, 240, 15);
        var frame_:MovieClip = SwlPadArt.clip(finder, "frame"); SwlPadArt.box(frame_, 394, 104, PW, PH, 3, SwlPadArt.CELL, 80); pic = SwlPadArt.clip(finder, "pic"); pic._x = 394; pic._y = 104; var self:SwlPadGroup = this; loader = new MovieClipLoader(); loader.addListener({onLoadInit:function(c:MovieClip) { self.fit(c); }});
        name = SwlPadArt.text(finder, "name", 392, 208, PW + 4, 16, "left", true, SwlPadArt.TEXT); stop_ = para("stop", SwlPadArt.BAD); about = para("about", SwlPadArt.SOFT); var line:MovieClip = SwlPadArt.clip(finder, "line"); SwlPadArt.rule(line, 24, 383, W - 48, 1, 55);
        var x:Number = 24; var L:Array = SwlPadGroupData.ROLE_NAMES.concat(["Own group only", ""]); var S:Array = [92, 92, 92, 142, 142]; for (var o:Number = 0; o < 5; o++) { opts.push(option(o, x, S[o], L[o])); x += S[o] + 8; }
        told = new SwlPadHint(body, "told", 24, 426, W - 48, 14, "center", false, SwlPadArt.SOFT); ask_ = new SwlPadSure(body, "ask", 24, 423, W - 48); help = new SwlPadHint(body, "help", 14, H - 30, W - 28, 13, "center", false, SwlPadArt.SOFT);
    }
    function bare():Void { var d:Number = body.getDepth(); body.removeMovieClip(); body = mc.createEmptyMovieClip("body", d); made = false; parts = []; boxes = []; opts = []; shown = undefined; } // see SwlPadIdle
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
        if (host.shown == 10 || host.shown == 14 || host.shown == 21 || asked > 2 || (asked > 0 && n - cameAt < 3000)) return; asked++; cameAt = n; if (asked == 1) SwlPadBar.say("group: the game opened its group finder, ours comes instead"); host.request(27); // again if the DLL missed it
    }
    function take(o:Object):Void { now = o; now.begin(); }
    function para(n:String, col:Number):TextField { var t:TextField = SwlPadArt.text(finder, n, 392, 230, PW + 4, 14, "left", false, col); t.multiline = t.wordWrap = true; return t; }
    static function box(p:MovieClip, n:String, x:Number, y:Number):MovieClip { var m:MovieClip = SwlPadArt.clip(p, n); m._x = x; m._y = y; SwlPadArt.box(m, 0, 0, 15, 15, 3, SwlPadArt.CELL, 100); SwlPadArt.ring(m, 0, 0, 15, 15, 3, 1, SwlPadArt.LINE, 60); SwlPadDaily.tick_(m, "tick", 7, 8, 1); return m; }
    function option(i:Number, x:Number, w:Number, s:String):Object {
        var m:MovieClip = SwlPadArt.button(finder, "opt" + i, x, 390, w, 28, s); if (i < GO) { m.t._x = 24; m.t._width = w - 28; } return {mc:m, t:m.t, box:i < GO ? box(m, "box", 7, 6) : undefined};
    }
    function fit(c:MovieClip):Void { var k:Number = Math.min(PW / c._width, PH / c._height); if (!(k > 0 && k < 100)) return; c._xscale = c._yscale = 100 * k; c._x = (PW - c._width) / 2; c._y = (PH - c._height) / 2; }

    // ---- opening ----
    function show(v:Boolean):Void {
        if (v == open) return; if (v && !made) make(); open = v; mc._visible = v; said = SwlPadGroupData.note; SwlPadGroupData.note = ""; ask_.no(); foot = false; opt = GO;
        if (!v) { if (now != undefined) { now.end(!quiet && host.next == 0); now = undefined; } quiet = false; return; } tries = 0;
        if (!ours()) { host.showScreen(0); SwlPadCfg.tap("SHIFT+V"); return; }
        mc._x = mc._y = 0; mc._xscale = mc._yscale = 100; body._visible = false; if (swap.waits()) { take(swap); return; } if (scene.waits()) { take(scene); return; } body._visible = true;
        shownAt = getTimer(); if (DistributedValue.GetDValue(VAR, false) == true) { backAt = shownAt + 250; DistributedValue.SetDValue(VAR, false); } // it would write its own idea of the roles over ours when it closes
        if (SwlPadGroupData.F() == undefined) SwlPadBar.say("group: the game's group finder is not there"); SwlPadGroupData.link(); mine = SwlPadGroupData.roles(); ask(); if (part[0] == 0 && !SwlPadGroupData.eliteOpen()) part[0] = 1; SwlPadArt.place(mc, W, H); turn(tab);
    }
    static function ask():Void { var F:Object = SwlPadGroupData.F(); if (F.RequestNeededRoles != undefined) F.RequestNeededRoles(); }
    function away():Void { quiet = true; host.showScreen(0); SwlPadCfg.tap("NONE"); }
    function turn(t:Number):Void { tab = t; parts = t == TIMES ? [] : SwlPadGroupData.sections(t); if (part[t] >= parts.length) part[t] = 0; list.items = []; list.sel = list.top = 0; redraw(); }
    function current():Object { return parts[part[tab]].items[list.sel]; }

    // ---- choosing ----
    function on_(e:Object):Boolean { if (!locked()) return chosen["q" + e.id] != undefined; if (e.id == SwlPadGroupData.MATCH) return SwlPadGroupData.pvp || SwlPadGroupData.inMatch(); var a:Array = SwlPadGroupData.F().GetQueuesSignedUp(); for (var i:Number = 0; i < a.length; i++) if (a[i] == e.id) return SwlPadGroupData.signed(); return false; }
    static function locked():Boolean { return SwlPadGroupData.state() != SwlPadGroupData.NONE; }
    function picks():Array { // what can still be joined of what was chosen
        var o:Array = []; for (var k:String in chosen) { var c:Object = chosen[k]; if (SwlPadGroupData.why(c.e, c.tab, own) == "") o.push(c.e); else delete chosen[k]; } o.sortOn("id", Array.NUMERIC); return o;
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
        else if (foot) { if (b == SwlPadMenu.UP) foot = false; else if (side) opt = Math.max(0, Math.min(GO, opt + (b == SwlPadMenu.LEFT ? -1 : 1))); else if (b == SwlPadMenu.CROSS) act(); }
        else if (list.move(b)) {} else if (side) { if (parts.length > 1) { part[tab] = (part[tab] + parts.length + (b == SwlPadMenu.LEFT ? -1 : 1)) % parts.length; list.items = []; list.sel = list.top = 0; } }
        else if (b == SwlPadMenu.CROSS) toggle(current()); if (said != "" && at == 0 && !fine) SwlPadSound.play("refuse"); redraw();
    }
    function toggle(e:Object):Void {
        if (e == undefined) return; if (locked()) { said = closed(); return; } var k:String = "q" + e.id; if (chosen[k] != undefined) { delete chosen[k]; return; }
        var s:String = SwlPadGroupData.blocked(); if (s == "") s = SwlPadGroupData.why(e, tab, own); if (s != "") { said = s; return; } chosen[k] = {e:e, tab:tab};
    }
    function closed():String { var s:Number = SwlPadGroupData.state(); return s == SwlPadGroupData.JOINING ? "The game has not answered yet." : s == SwlPadGroupData.ACTIVE ? "You are in an activity already." : "Leave the queue first to change this."; }
    function asks():String { // what Cross on the last button would do now, as the key of its question: it is void as soon as this changes
        var s:Number = SwlPadGroupData.state(); if (!foot || opt != GO || tab == TIMES || s == SwlPadGroupData.JOINING) return ""; if (s != SwlPadGroupData.NONE) return "leave" + s; var o:Array = ids(); return o.length == 0 ? "" : "join" + o.join(",") + own + mine.join(",");
    }
    function ids():Array { var p:Array = picks(); var o:Array = []; for (var i:Number = 0; i < p.length; i++) o.push(p[i].id); return o; }
    function act():Void { // the row at the bottom
        var D:Object = SwlPadGroupData; var s:Number = D.state(); var k:String; if (opt < GO && s != D.NONE) { said = closed(); return; }
        if (opt < OWN) { mine[opt] = !mine[opt]; if (!D.keepRoles(mine)) SwlPadBar.say("group: the game did not keep the roles"); return; } if (opt == OWN) { own = !own; var had:Number = 0; for (k in chosen) had++; if (picks().length < had) { said = "What does not fit that is no longer chosen."; fine = true; }; return; }
        if (s == D.QUEUED || s == D.ACTIVE) { if (D.blocked() != "" && DistributedValue.GetDValue("groupFinder_readyPrompt", false) == true) { said = D.blocked(); return; } if (!ask_.yes(asks())) return; D.leave(); at = getTimer(); said = s == D.ACTIVE ? "Leaving..." : "Leaving the queue..."; return; }
        if (s == D.JOINING) { said = closed(); return; } var why:String = D.blocked(); if (why != "") { said = why; return; } var p:Array = picks(); if (p.length == 0) { said = "Choose something from the list first."; foot = false; return; }
        var a:Array = ids(); if (!ask_.yes(asks())) return; SwlPadBar.say("group: signing up for " + a.join(", ") + (own ? ", own group only" : "")); D.join(a, own);
    }

    // ---- drawing ----
    function headline():Void {
        var D:Object = SwlPadGroupData; var s:Number = D.state(); var t:String = D.waited(); SwlPadArt.label(state, s == D.ACTIVE ? "In an activity" : s == D.QUEUED ? "In the queue" + (t == "" ? "" : "  " + t) : s == D.JOINING ? "Signing up..." : "Not in a queue"); state.textColor = s == D.QUEUED ? SwlPadArt.GOOD : s == D.NONE ? SwlPadArt.FAINT : SwlPadArt.COIN;
    }
    function redraw():Void {
        if (!open || now != undefined) return; var D:Object = SwlPadGroupData; for (var t:Number = 0; t < tabs.length; t++) SwlPadArt.lit(tabs[t], t == tab); headline(); finder._visible = tab != TIMES; times.mc._visible = tab == TIMES;
        if (ask_.key != "" && !ask_.asks(asks())) ask_.no(); if (tab == TIMES) { times.set(D.timers()); told.text = ""; help.text = host.help(["R3: the game's window"]); return; }
        var now:Object = parts[part[tab]]; var all:Array = now.items; var rows:Array = []; var lock:Object; var s:Number = D.state(); var stop:String = s == D.NONE ? D.blocked() : ""; kinds._visible = parts.length > 1; kind.mc._x = parts.length > 1 ? 52 : 24; kind.text = now.name + (parts.length > 1 ? "  {#AAAAAA}" + (part[tab] + 1) + " of " + parts.length + "{#}" : "");
        for (var i:Number = 0; i < all.length; i++) { var e:Object = all[i]; var no:String = D.why(e, tab, own); lock = D.lock(e.lock); var r:String = D.need(e); rows.push({id:e.id, name:e.name, dim:no != "" || (stop != "" && !on_(e)), value:no != "" ? "not yet" : lock.on_ ? (lock.left > 0 ? "loot in " + SwlPadQuestData.span(lock.left) : "loot taken") : r != "" ? r + " wanted" : "", vcolour:no != "" ? SwlPadArt.OFF : lock.on_ ? SwlPadArt.BAD : SwlPadArt.COIN}); }
        list.cold = foot; list.set(rows); for (var c:Number = 0; c < ROWS; c++) { var x:Object = all[list.top + c]; boxes[c]._visible = x != undefined; if (x == undefined) continue; boxes[c].tick._visible = on_(x); boxes[c]._alpha = rows[list.top + c].dim ? 45 : 100; }
        var k:Object = tab == D.DUNGEONS || tab == D.SCENARIOS ? D.keys(tab == D.DUNGEONS ? "Dungeon" : "Scenario") : undefined; keys.text = k == undefined ? "" : SwlPadIcon.named(k.coin, k.name) + "  {" + (k.have > 0 ? "#9BE3B0" : "#FF8A7A") + "}" + D.keyText(k) + "{#}"; detail(current());
        for (var o:Number = 0; o < opts.length; o++) { var q:Object = opts[o]; SwlPadArt.lit(q.mc, foot && o == opt); if (o < GO) { q.box.tick._visible = o < OWN ? mine[o] == true : own; SwlPadArt.able(q.mc, s == D.NONE); } }
        opts[GO].t.text = s == D.ACTIVE ? "Leave" : s == D.QUEUED ? "Leave the queue" : s == D.JOINING ? "Signing up..." : "Join the queue"; var n:Array = s == D.NONE ? picks() : []; SwlPadArt.able(opts[GO].mc, !(s == D.JOINING || (s == D.NONE && (n.length == 0 || stop != "")))); var names:Array = []; for (var m:Number = 0; m < n.length; m++) names.push(n[m].name);
        ask_.show(s == D.NONE ? "Cross again: join the queue for " + short(names.join(", "), own ? 40 : 56) + (own ? ", own group only" : "") : s == D.ACTIVE ? "Cross again: leave this activity and its group" : "Cross again: leave the queue. You lose your place."); told.visible = ask_.key == ""; told.textColor = said != "" ? (at > 0 ? SwlPadArt.TEXT : fine ? SwlPadArt.GOOD : SwlPadArt.BAD) : stop != "" ? SwlPadArt.BAD : SwlPadArt.SOFT; told.text = said != "" ? said : stop != "" ? stop : foot && opt == OWN ? "Go in with your own group as it is, nobody is added." : foot && opt < OWN ? "What you can play. Several are fine; the game asks once more before you go in." : s == D.JOINING ? "The game may ask for your role now." : names.length ? names.length + " chosen: " + short(names.join(", "), 62) : s == D.QUEUED ? "You can go on playing. The game asks when a group is ready." : "";
        if (ask_.key != "") { help.text = host.helpAsk(s == D.NONE ? "join the queue" : s == D.ACTIVE ? "leave" : "leave the queue"); return; } var can:Boolean = foot ? opts[opt].mc._alpha > 99 : s == D.NONE && current() != undefined; // a greyed button does nothing
        help.text = host.help([!can ? "" : !foot ? "Cross: choose" : "Cross: " + (opt == GO ? opts[GO].t.text.toLowerCase() : "on or off"), foot ? "" : s == D.NONE ? "Square: roles and joining" : "Square: leaving", foot ? "Left / Right: choose" : parts.length > 1 ? "Left / Right: kind" : "", SwlPadScroll.more(about) ? "Right stick: scroll" : "", "R3: the game's window"]);
    }
    static function short(s:String, n:Number):String { return s.length > n ? s.substr(0, n - 2) + "..." : s; }
    function detail(e:Object):Void { // the picture and words the game has for the selected one
        var D:Object = SwlPadGroupData; if (e.image != shown) { shown = e.image; pic.art.removeMovieClip(); if (e != undefined && _global.Enums.RDBID.e_RDB_GUI_Image != undefined) loader.loadClip(SwlPadBar.path(new com.Utils.ID32(_global.Enums.RDBID.e_RDB_GUI_Image, e.image)), pic.createEmptyMovieClip("art", 1)); }
        if (e == undefined) { name.textColor = SwlPadArt.FAINT; SwlPadArt.label(name, "Nothing to join yet"); stop_.text = ""; about._y = 230; about._height = 146; about["of"] = about["whole"] = undefined; SwlPadArt.words(about, D.F() == undefined ? "The game's group finder is not there yet. Open this window again in a moment." : "The game has not listed any. Open this window again in a moment, or look into the game's window."); return; } name.textColor = SwlPadArt.TEXT; list.fit(name, e.name); var no:String = D.why(e, tab, own); var l:Object = D.lock(e.lock); var r:String = D.need(e);
        stop_.textColor = no != "" || l.on_ ? SwlPadArt.BAD : SwlPadArt.COIN; stop_._height = 76; SwlPadArt.words(stop_, no != "" ? no : l.on_ ? "You had its best loot" + (l.left > 0 ? ". Again in " + SwlPadQuestData.span(l.left) : "") + ", you can still join." : r != "" ? word("Need" + (r == "Tank" ? "Tanks" : r == "Healer" ? "Healers" : "Damage"), "Players for this role are in demand: " + r + ".") : e.lock != undefined ? "Its best loot is still open to you." : "");
        stop_._height = Math.min(76, stop_.textHeight + 6); about._y = stop_.text == "" ? 230 : 234 + stop_._height; about._height = 376 - about._y; SwlPadScroll.cut(about, tight(D.about(e)), " ...", about._height - 4);
    }
    function roll(d:Number):Boolean { return about._visible && finder._visible && SwlPadScroll.field(about, d); }
    static function tight(s:String):String { var a:Array = s.split("\r").join("\n").split("\n"); var o:Array = []; for (var i:Number = 0; i < a.length; i++) if (a[i].length > 1) o.push(a[i]); return o.join("\n"); } // the game leaves empty lines, there is no room for them here
    static function word(k:String, other:String):String { return SwlPadGroupData.word("GroupSearchGUI", k, other); }

    // The role, ready and PvP windows of the game come up over ours, and SwlPadPopup answers them once we are gone.
    static function asking():Boolean { var a:Array = SwlPadPrompt.windows(); for (var i:Number = 0; i < a.length; i++) { var w:Object = a[i].w; if (a[i].k == "roles" || a[i].k == "pvp" || (a[i].k == "ready" && !(w.m_AcceptButton.disabled == true && w.m_CancelButton.disabled == true))) return true; } return false; }
    function frame():Void {
        var D:Object = SwlPadGroupData; if (asking()) { away(); return; } if (now != undefined) { now.tick(); return; } if (D.note != "") { said = D.note; fine = false; D.note = ""; redraw(); }
        if (D.asked > 0 && getTimer() - D.asked > 12000) { D.asked = 0; fine = false; said = "The game has not answered. You can try again."; }
        if (at > 0 && (D.state() == D.NONE || getTimer() - at > 8000)) { fine = D.state() == D.NONE; said = fine ? "You are out of it." : "The game has not let you go yet."; at = 0; redraw(); } if (host.tick % 600 == 0) ask(); if (host.tick % 15 == 0) redraw(); else if (host.tick % 5 == 0) headline();
    }
}
