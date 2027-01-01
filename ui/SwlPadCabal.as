// Cabal and friends: overview, members, ranks, log, friends. Takes the place of the game's two windows when they open; changing ranks, names and messages stays with those.
import com.GameInterface.DistributedValue;
import com.GameInterface.Game.CharacterBase;
class SwlPadCabal {
    static var W:Number = 640; static var H:Number = 470; static var ME:Number = 25; static var L2:Number = 16; static var INFO:Number = 0; static var MEMBERS:Number = 1; static var RANKS:Number = 2; static var LOG:Number = 3; static var FRIENDS:Number = 4; static var PAGES:Array = ["Overview", "Members", "Ranks", "Log", "Friends"];
    static var AT:Array = [17, 206, 346, 498]; static var WIDE:Array = [186, 136, 150, 90]; static var PATIENCE:Number = 4000; // the columns of a list of people; how long an answer of the game may take
    var mc:MovieClip; var body:MovieClip; var parts:Array; var host:SwlPadBar; var open:Boolean; var n:Number; var theirs:Array; var start:Number; var parked:Boolean; var shownAt:Number; var aimed:Boolean; var backAt:Number;
    var page:Number; var tabs:Array; var by:Number; var only:Boolean; var all:Array; var due:Number; var list:SwlPadList; var heads:Array; var line:MovieClip; var name:TextField; var info:SwlPadHint; var count:TextField; var help:SwlPadHint; var said:String; var bad:Boolean; var news:SwlPadHint; var saidAt:Number; var wait:Object; var told:Boolean;
    var title:TextField; var facts:Array; var note:TextField; var paper:MovieClip; var noteBar:MovieClip; var ranks:SwlPadList; var rights:Array; var log:SwlPadList; var kind:Number; var kinds:Array; var full:TextField;
    var veil:MovieClip; var box:MovieClip; var ground:MovieClip; var boxName:TextField; var sure:SwlPadSure; var quit:SwlPadSure; var pick:SwlPadList; var boxHelp:SwlPadHint; var menu:Object; var more:SwlPadPick; // more: Square on the overview

    function SwlPadCabal(m:MovieClip, b:SwlPadBar) {
        mc = m; host = b; open = parked = only = told = aimed = bad = false; n = getTimer(); page = INFO; by = 3; all = []; due = saidAt = shownAt = backAt = kind = 0; said = ""; mc._visible = false; SwlPadParty.BIG.push(ME); // the party list makes room for it
        theirs = [{clip:"cabalmanagement", variable:"guild_window", page:INFO, seen:false, given:0, at:0, tries:0}, {clip:"friends", variable:"friends_window", page:FRIENDS, seen:false, given:0, at:0, tries:0}];
        SwlPadRota.add(b, "cabalclock", this, true);
    }
    var made:Boolean; function make():Void { // the parts of the window, when it is opened for the first time: the client goes through all there are, also hidden ones
        made = true; var i:Number; body = SwlPadArt.clip(mc, "body"); SwlPadArt.panel(body, W, H, "Cabal"); count = SwlPadArt.text(body, "count", W - 324, 14, 300, 13, "right", false, SwlPadArt.FAINT); tabs = SwlPadArt.strip(body, "tab", 24, 44, W - 48, 5, PAGES); parts = []; for (i = 0; i < PAGES.length - 1; i++) parts.push(SwlPadArt.clip(body, "part" + i));
        var p:MovieClip = parts[INFO]; title = SwlPadArt.text(p, "title", 22, 80, W - 44, 21, "left", true, SwlPadArt.TEXT); paper = SwlPadArt.clip(p, "paper"); paper._x = 24; paper._y = 142; SwlPadArt.group(paper, 0, 0, 372, 252); SwlPadArt.text(p, "t", 22, 118, 370, 14, "left", false, SwlPadArt.FAINT).text = "Message of the day"; note = SwlPadArt.text(p, "note", 34, 150, 346, 14, "left", false, SwlPadArt.TEXT); note.multiline = note.wordWrap = true; note._height = 238; noteBar = SwlPadArt.scroller(p, "bar", 386, 150, 232);
        facts = []; var F:Array = ["Members", "Your rank", "Government", "Your rank allows"]; for (i = 0; i < F.length; i++) { SwlPadArt.text(p, "f" + i, 412, 118 + i * 50, 206, 14, "left", false, SwlPadArt.FAINT).text = F[i]; var v:TextField = SwlPadArt.text(p, "v" + i, 412, 137 + i * 50, 206, 14, "left", false, SwlPadArt.TEXT); facts.push(v); } facts[3].multiline = facts[3].wordWrap = true; facts[3]._height = 106;
        p = parts[MEMBERS]; heads = []; for (i = 0; i < 4; i++) heads.push(SwlPadArt.text(p, "h" + i, 20 + AT[i], 78, WIDE[i], 13, i == 3 ? "right" : "left", true, SwlPadArt.FAINT)); list = new SwlPadList(p, "list", host, 20, 100, 596, 10, 27, 388, 14);
        for (i = 0; i < list.lines.length; i++) for (var c:Number = 1; c < 3; c++) list.lines[i]["c" + c] = SwlPadArt.text(list.lines[i].mc, "c" + c, AT[c], list.lines[i].name._y, WIDE[c], 14, "left", false, SwlPadArt.TEXT);
        p = parts[RANKS]; ranks = new SwlPadList(p, "ranks", host, 20, 84, 250, 10, 28, 90, 14); rights = []; SwlPadArt.group(p, 292, 84, 324, 300); for (i = 0; i < 12; i++) { var r:MovieClip = SwlPadArt.clip(p, "r" + i); r._x = 304; r._y = 92 + i * 24; SwlPadDaily.tick_(r, "tick", 8, 11, 1.1); r.t_ = SwlPadArt.text(r, "t", 24, 0, 280, 14, "left", false, SwlPadArt.TEXT); rights.push(r); }
        p = parts[LOG]; SwlPadArt.key(p, "k", 26, 78, "Left / Right"); kinds = []; for (i = 0; i < 4; i++) { var t:MovieClip = SwlPadArt.tab(p, "kind" + i, 60 + i * 112, 77, 108, SwlPadCabalData.KINDS[i]); t.t.textColor = SwlPadCabalData.COLOURS[i]; kinds.push(t); } log = new SwlPadList(p, "log", host, 20, 108, 596, 9, 27, 160, 14); full = SwlPadArt.text(p, "full", 22, 380, W - 44, 14, "left", false, SwlPadArt.TEXT); full.multiline = full.wordWrap = true; full._height = 46;
        line = SwlPadArt.clip(body, "line"); SwlPadArt.rule(line, 24, 374, W - 48, 1, 55); name = SwlPadArt.text(body, "name", 22, 378, W - 44, 17, "left", true, SwlPadArt.TEXT); info = new SwlPadHint(body, "info", 24, 404, W - 48, 14, "left", false, SwlPadArt.SOFT); quit = new SwlPadSure(body, "quit", 24, 382, W - 48, 54); help = new SwlPadHint(body, "help", 14, H - 30, W - 28, 13, "center", false, SwlPadArt.SOFT); news = new SwlPadHint(body, "news", 24, 421, W - 48, 13, "left", false, SwlPadArt.GOOD); more = new SwlPadPick(body, "more", host, W - 20, H - 40);
        veil = SwlPadArt.clip(mc, "veil"); SwlPadArt.box(veil, 0, 0, W, H, 6, SwlPadArt.GROUND, 55); veil._visible = false; box = SwlPadArt.clip(mc, "box"); box.modal = true; ground = SwlPadArt.clip(box, "ground"); boxName = SwlPadArt.text(box, "name", 16, 10, 308, 16, "left", true, SwlPadArt.TEXT); pick = new SwlPadList(box, "pick", host, 10, 38, 316, 9, 28, 4, 14); sure = new SwlPadSure(box, "ask", 10, 0, 316, 76); boxHelp = new SwlPadHint(box, "help", 10, 0, 316, 13, "center", false, SwlPadArt.SOFT); box._visible = false;
    }
    function stop():Void { SwlPadRota.end(this); }

    // ---- the game's two windows ----
    function rests():Boolean { return !open && !(backAt > 0) && !theirs[0].seen && !theirs[1].seen && !(theirs[0].given > 0) && !(theirs[1].given > 0); } // see SwlPadRota
    function tick():Void {
        n = getTimer(); for (var i:Number = 0; i < theirs.length; i++) follow(theirs[i]);
        if (backAt > 0 && n > backAt) { backAt = 0; if (aimed && !CharacterBase.IsInReticuleMode()) CharacterBase.SetReticuleMode(); } // their window ended aiming
    }
    function follow(s:Object):Void {
        if (_root[s.clip] == undefined || !Boolean(DistributedValue.GetDValue(s.variable, false))) { if (Boolean(DistributedValue.GetDValue(s.variable, false)) ? !s.stood && n - s.given > PATIENCE : s.seen || n - s.given > PATIENCE) s.given = 0; /* a scene and the dressing room take the window away for a while: the variable stays, and so does what R3 asked for, if the window has stood there */ s.seen = false; return; }
        var fresh:Boolean = !s.seen; if (fresh) { s.seen = true; s.stood = s.given > 0; s.at = n; s.tries = 0; s.aimed = n - SwlPadRota.aimAt < 1500; } if (s.given > 0 || SwlPadCfg.num("Settings.OurCabal") == 0) return;
        if (open) { var again:Boolean = fresh && n - shownAt > 500; aimed = s.aimed; backAt = n + 250; DistributedValue.SetDValue(s.variable, false); if (again && (s.page == FRIENDS) == (page == FRIENDS)) leave(); else if (s.page != page) turn(s.page); return; } // its key again while ours is up means close
        if (host.shown == 10 || host.shown == 14 || s.tries > 2 || (s.tries > 0 && n - s.at < 3000)) return; s.tries++; s.at = n; start = s.page; host.request(ME); // again if the DLL missed it
    }
    function leave():Void { host.showScreen(0); SwlPadCfg.tap("NONE"); }
    function original():Void { var s:Object = theirs[page == FRIENDS ? 1 : 0]; s.given = n; s.stood = false; host.showScreen(0); DistributedValue.SetDValue(s.variable, true); SwlPadCfg.tap("NONE"); }
    function show(v:Boolean):Void {
        if (v && SwlPadCfg.num("Settings.OurCabal") == 0) { host.showScreen(0); SwlPadCfg.tap("SHIFT+G"); return; } // from the main menu
        if (v == open) return; if (v && !made) make(); open = v; mc._visible = v; menu = undefined; more.hide(); sure.no(); quit.no(); box._visible = veil._visible = false; if (!v) { parked = host.next == 10; return; } // 10: a question of the game, after which we are back
        shownAt = getTimer(); if (start != undefined) parked = false; /* a page that is asked for comes before the one that waited */ var to:Number = parked ? page : start == undefined ? INFO : start; start = undefined; if (!parked) { said = ""; wait = undefined; } parked = false; SwlPadArt.place(mc, W, H); SwlPadCabalData.ask(); turn(to);
    }
    function turn(to:Number):Void { quit.no(); more.hide(); page = to; list.items = []; list.sel = list.top = 0; if (to == LOG) { log.sel = log.top = 0; SwlPadCabalData.askLog(kind); } if (to == INFO) note.scroll = 1; refresh(); if (to == RANKS) { var m:Object = SwlPadCabalData.mine(); for (var i:Number = 0; i < ranks.items.length; i++) if (ranks.items[i].id == m.no) ranks.sel = i; } redraw(); }
    static function mine(to:Number):Boolean { return to == INFO || to == FRIENDS || SwlPadCabalData.member(); } // is there such a page now?

    // ---- what is there ----
    function refresh():Void {
        due = getTimer() + 1000; var C:Object = SwlPadCabalData; if (!mine(page)) { menu = undefined; turn(INFO); tell("You are no longer in a cabal.", true); return; } 
        all = C.people(page == FRIENDS); settle(); if (said != "" && getTimer() - saidAt > 7000) said = "";
        if (page == MEMBERS || page == FRIENDS) fill(); else if (page == LOG) log.set(C.records(kind)); else if (page == RANKS) { var a:Array = C.ranks(); var m:Object = C.mine(); var o:Array = []; for (var i:Number = 0; i < a.length; i++) { var c:Number = 0; for (var k:Number = 0; k < all.length; k++) if (all[k].rank == a[i].no) c++; o.push({id:a[i].no, name:a[i].name, mark:a[i].no == m.no, value:all.length ? c + (c == 1 ? " member" : " members") : "", vcolour:SwlPadArt.FAINT, access:a[i].access}); } ranks.set(o); }
        if (menu.p != undefined) { var p:Object = find(menu.p.id); if (p == undefined) { menu = undefined; tell("This person is no longer on the list.", true); } else { menu.p = p; entries(); } }
        if (!told && getTimer() - shownAt > 5000 && C.member()) { told = true; var g:Object = C.guild(); var f:Number = page == FRIENDS ? C.people(false).length : all.length; SwlPadBar.say("cabal: " + f + " people from the friends' side, " + g.m_MemberArray.length + " from the cabal's, " + C.ranks().length + " ranks, " + C.rights().length + " rights, own rank " + (C.mine() != undefined) + ", name " + (C.name() != "") + ", the game's object " + (C.own == undefined)); } // no names
    }
    function fill():Void { var f:Boolean = page == FRIENDS; var o:Array = []; for (var i:Number = 0; i < all.length; i++) { var p:Object = all[i]; if (only && !p.online) continue; o.push(p); p.value = SwlPadCabalData.seen(p); p.vcolour = p.online ? SwlPadArt.GOOD : SwlPadArt.FAINT; p.colour = p.online ? SwlPadArt.TEXT : SwlPadArt.FAINT; p.mark = p.me; } SwlPadCabalData.sort(o, by, f); list.set(o); }
    function find(id:String):Object { for (var i:Number = 0; i < all.length; i++) if (all[i].id == id) return all[i]; return undefined; }
    function tell(s:String, no_:Boolean):Void { said = s; bad = no_ == true; saidAt = getTimer(); }
    function no(s:String):Void { tell(s, true); SwlPadSound.play("refuse"); }
    function settle():Void { // what became of the last order. The server decides
        if (wait == undefined) return; if (wait.k == "leave") { if (!SwlPadCabalData.member()) { wait = undefined; tell("You have left the cabal."); return; } } else if (page == FRIENDS) { if (getTimer() - wait.at > PATIENCE) wait = undefined; return; }
        else if (all.length) { var p:Object = find(wait.id); if (wait.k == "remove" ? p == undefined : p != undefined && (wait.k == "promote" ? p.rank > wait.rank : p.rank < wait.rank)) { tell(wait.name + (p == undefined ? " is no longer in the cabal." : " is now " + SwlPadCabalData.rankName(p.rank) + ".")); wait = undefined; return; } }
        if (getTimer() - wait.at > PATIENCE) { wait = undefined; tell("The game did not do it, or has not told us yet.", true); }
    }

    // ---- controller ----
    function deep():Boolean { return menu != undefined || quit.key != "" || more.open; }
    function back():Void { if (more.open) more.hide(); else if (quit.key != "") quit.no(); else if (sure.key != "") sure.no(); else menu = undefined; redraw(); }
    function press(b:Number):Void {
        n = getTimer(); if (b == SwlPadMenu.CROSS && n - shownAt < 350) return; said = ""; if (deep() && b == SwlPadMenu.SQUARE) { back(); return; } if (menu != undefined) { choose(b); redraw(); return; } // not the press that opened it
        if (more.open) { if (more.press(b) == "leave") { if (!leaves()) no("You lead this cabal, so leaving or closing it is only in the game's window."); else if (!busy()) quit.yes(quits()); } redraw(); return; } // the bar asks, and takes no answer from this press
        if (quit.key != "" && b == SwlPadMenu.CROSS) { if (quit.yes(quits())) act("leave", undefined); redraw(); return; } quit.no();
        if (b == 7) { original(); return; } if (b == SwlPadMenu.L1 || b == SwlPadMenu.R1) { var to:Number = page; do { to = (to + (b == SwlPadMenu.L1 ? PAGES.length - 1 : 1)) % PAGES.length; } while (!mine(to)); turn(to); return; } // the overview always is
        var side:Number = b == SwlPadMenu.LEFT ? 3 : b == SwlPadMenu.RIGHT ? 1 : 0;
        if (page == INFO) { if (b == SwlPadMenu.UP) note.scroll--; else if (b == SwlPadMenu.DOWN) note.scroll++; else if (b == SwlPadMenu.SQUARE && can()) more.show(200, 180, title.text, [{id:"leave", name:"Leave this cabal", dim:!leaves()}]); }
        else if (page == RANKS) ranks.move(b); else if (page == LOG) { if (side) { kind = (kind + side) % 4; log.items = []; log.sel = log.top = 0; SwlPadCabalData.askLog(kind); log.set(SwlPadCabalData.records(kind)); } else log.move(b); }
        else if (side) { do { by = (by + side) % 4; } while (page == FRIENDS && by == 2); list.items = []; list.sel = list.top = 0; fill(); } else if (b == L2) { only = !only; fill(); }
        else if (b == SwlPadMenu.CROSS || b == SwlPadMenu.SQUARE) { var p:Object = list.current(); if (p == undefined) return; if (p.me) no("That is you."); else { menu = {p:p, title:p.name}; pick.sel = 0; pick.items = []; entries(); if (!pick.items.length) { menu = undefined; no("The game allows nothing with this person now."); } } }
        else list.move(b); redraw();
    }
    var slipAt:Number;
    function entries():Void { var was = pick.current().id; var first:Boolean = !pick.items.length; pick.set(SwlPadCabalData.actions(menu.p, page == FRIENDS, host.character.IsInCombat() == true)); if (!first && pick.current().id != was) { sure.no(); slipAt = getTimer(); } } // what the open menu offers right now
    static function can():Boolean { return SwlPadCabalData.member() && SwlPadCabalData.mine() != undefined; } // is there a menu on the overview?
    static function leaves():Boolean { var m:Object = SwlPadCabalData.mine(); return SwlPadCabalData.member() && m != undefined && !SwlPadCabalData.leader(m); } // who leads may lose more than a membership, so that stays in the game's window
    static function quits():String { return leaves() ? "leave" + SwlPadCabalData.mine().no + SwlPadCabalData.name() : ""; }
    static function key(k:String, p:Object):String { return k + p.id + ":" + p.rank; } // what a question is about: it is void as soon as this changes
    function busy():Boolean { if (wait == undefined) return false; menu = undefined; no("One moment, the game is still busy with the last change."); return true; }
    function choose(b:Number):Void {
        if (pick.move(b)) { sure.no(); return; } if (b != SwlPadMenu.CROSS || pick.current() == undefined || getTimer() - slipAt < 350) return; var k:String = pick.current().id; var p:Object = menu.p;
        if (SwlPadCabalData.question(k, p) != "") { if (busy()) return; if (!still(k, p)) { menu = undefined; sure.no(); no("Something has changed in the meantime. Please look again."); return; } if (!sure.yes(key(k, p))) return; }
        menu = undefined; if (k == "tell") { whisper(p.name); return; } if (k == "more") { host.screens[12].about(p.who, p.name, false); return; } act(k, p);
    }
    function act(k:String, p:Object):Void {
        SwlPadCabalData.act(k, p); if (k == "leave" || k == "promote" || k == "demote" || k == "remove") { wait = {k:k, id:p.id, rank:p.rank, name:p.name, at:getTimer()}; tell("Waiting for the game..."); } else { SwlPadSound.play("done"); tell(k == "invite" || k == "join" ? "Invitation sent." : k == "meet" ? "Asked the game to bring you together." : "Done."); } due = Math.min(due, getTimer() + 400);
    }
    function still(k:String, p:Object):Boolean { // the answer is about what was asked: same person, same rank, still allowed
        all = SwlPadCabalData.people(page == FRIENDS); var now:Object = find(p.id); if (now == undefined || now.rank != p.rank) return false;
        var a:Array = SwlPadCabalData.actions(now, page == FRIENDS, false); for (var i:Number = 0; i < a.length; i++) if (a[i].id == k) return true; return false;
    }
    function whisper(who:String):Void { host.showScreen(0); if (host.log.hidden) { SwlPadCfg.whisper(who); return; } _global.com.GameInterface.Chat.SetChatInput("/" + _global.com.Utils.LDBFormat.LDBGetText("ChatCommands", "TellCommand_Name") + " " + who + " "); SwlPadCfg.tap("NONE"); }

    // ---- drawing ----
    function redraw():Void {
        if (!open) return; var C:Object = SwlPadCabalData; var i:Number; var some:Boolean = page == MEMBERS || page == FRIENDS; for (i = 0; i < tabs.length; i++) { SwlPadArt.lit(tabs[i], i == page); if (!mine(i)) tabs[i]._alpha = 35; else tabs[i]._alpha = 100; } for (i = 0; i < parts.length; i++) parts[i]._visible = i == page || (i == MEMBERS && some);
        line._visible = some; name.text = info.text = ""; var on_:Number = 0; for (i = 0; i < all.length; i++) if (all[i].online) on_++; SwlPadArt.label(count, page == LOG || !all.length || (page == INFO && !C.member()) ? "" : on_ + " of " + all.length + " online"); name.textColor = SwlPadArt.TEXT; body.head.text = page == FRIENDS ? "Friends" : "Cabal";
        var h:Array = page == INFO ? overview(on_) : some ? people() : page == RANKS ? allowed() : history(); if (quit.key != "" && !quit.asks(quits())) quit.no(); help.text = menu != undefined || more.open ? "" : quit.key != "" ? host.helpAsk("leave the cabal") : host.help(h.concat(["R3: " + (page == INFO && !C.member() ? "found a cabal" : "the game's window")]));
        quit.show("Cross again: leave " + (C.name() == "" ? "your cabal" : C.name()) + ". You lose its chat and its bank, and need a new invitation to come back.");
        news.text = quit.key != "" ? "" : said; news.textColor = bad ? SwlPadArt.BAD : wait != undefined ? SwlPadArt.SOFT : SwlPadArt.GOOD; ask();
    }
    function roll(d:Number):Boolean { if (page != INFO || !SwlPadScroll.field(note, d)) return false; SwlPadArt.slide(noteBar, note.scroll - 1, 14, note.maxscroll + 13); return true; }
    function overview(on_:Number):Array {
        var C:Object = SwlPadCabalData; var p:MovieClip = parts[INFO]; var in_:Boolean = C.member(); var i:Number; for (i = 0; i < 4; i++) p["f" + i]._visible = in_; var g:Object = C.guild(); var m:Object = C.mine(); title.textColor = SwlPadArt.TEXT; p.t._visible = in_;
        var s:String; if (!in_) { SwlPadArt.label(title, "You are not in a cabal"); s = DistributedValue.GetDValue("Cabal_Allowed", true) == false ? "The game does not open cabals to you yet." : "A cabal is a lasting group of players with its own chat and bank.\n\nTo join one, somebody in it has to invite you. The invitation comes up by itself.\n\nTo found your own, use the game's window. It asks for a name and says what is needed."; for (i = 0; i < 4; i++) facts[i].text = ""; }
        else { SwlPadArt.label(title, C.name() == "" ? "Your cabal" : C.name()); s = C.message(); if (s == "") s = g.m_MessageOfTheDay == undefined ? "Waiting for the game..." : "There is no message today."; var c:Number = all.length ? all.length : g.m_NumMembers; SwlPadArt.label(facts[0], c > 0 ? c + (all.length ? ", " + on_ + " online" : "") : "..."); SwlPadArt.label(facts[1], m == undefined ? "..." : m.name + "  (" + m.no + " of " + C.ranks()[0].no + ")"); SwlPadArt.label(facts[2], C.government() == "" ? "..." : C.government());
            var a:Array = C.rights(); var o:Array = []; for (i = 0; i < a.length; i++) if (m != undefined && (m.access & a[i].id) != 0) o.push(a[i].name); SwlPadArt.words(facts[3], !a.length || m == undefined ? "..." : o.length == a.length ? "Everything" : o.length > 5 ? o.slice(0, 4).join("\n") + "\nand " + (o.length - 4) + " more, see Ranks" : o.length ? o.join("\n") : "Nothing beyond being a member"); }
        paper._xscale = in_ ? 100 : 159; note._width = in_ ? 346 : 566; if (note.text != s && note.text != s.split("\n").join("\r")) { note.text = s; note.scroll = 1; } var most:Number = note.maxscroll; SwlPadArt.slide(noteBar, note.scroll - 1, 14, most + 13);
        return [can() ? "Square: more" : "", most > 1 ? "Right stick: scroll" : ""];
    }
    function people():Array {
        var f:Boolean = page == FRIENDS; var N:Array = f ? ["Name", "Society", "", "Last seen"] : ["Name", "Rank", "Place", "Last seen"]; for (var h:Number = 0; h < 4; h++) { heads[h].text = N[h]; heads[h].textColor = h == by ? SwlPadArt.TEXT : SwlPadArt.FAINT; }
        list.draw(); for (var r:Number = 0; r < list.rows; r++) { var l:Object = list.lines[r]; var e:Object = list.items[list.top + r]; if (e == undefined) continue; list.fit(l.c1, f ? e.society : SwlPadCabalData.rankName(e.rank)); list.fit(l.c2, e.online ? e.place : ""); l.c1.textColor = l.c2.textColor = e.online || list.top + r == list.sel ? SwlPadArt.TEXT : SwlPadArt.FAINT; }
        var p:Object = list.items.length ? list.current() : undefined; var early:Boolean = getTimer() - shownAt < PATIENCE; var o:Array = ["Left / Right: sort", "L2: " + (only ? "show all" : "only online")];
        if (p == undefined) { name.textColor = SwlPadArt.FAINT; SwlPadArt.label(name, all.length ? "Nobody is online" : early ? "Waiting for the game..." : f ? "Your friends list is empty" : "The game has not sent the members yet"); if (!all.length && f && !early) info.text = "Add friends on the Members page, or in the menu of any player."; return all.length ? o : []; }
        SwlPadArt.label(name, p.name + (p.me ? "  (you)" : "")); var a:Array = []; if (p.society != "") a.push(p.society); if (p.rank > 0) a.push(SwlPadCabalData.rankName(p.rank)); if (p.role != "" && p.role != SwlPadCabalData.rankName(p.rank)) a.push(p.role); if (p.online && p.place != "") a.push(p.place); a.push(p.online ? "online" : p.time > 0 ? "last seen: " + p.value.toLowerCase() : "offline"); info.text = a.join(",  "); return p.me ? o : ["Cross: choose"].concat(o);
    }
    function allowed():Array {
        var C:Object = SwlPadCabalData; ranks.draw(); var a:Array = C.rights(); var r:Object = ranks.items.length ? ranks.current() : undefined; for (var i:Number = 0; i < rights.length; i++) { var on_:Boolean = r != undefined && (r.access & a[i].id) != 0; rights[i]._visible = a[i] != undefined && r != undefined; rights[i].tick._visible = on_; rights[i].t.text = a[i] == undefined ? "" : a[i].name; rights[i].t.textColor = on_ ? SwlPadArt.TEXT : SwlPadArt.OFF; }
        info.text = r == undefined || !a.length ? "Waiting for the game..." : C.guild().m_CanChangeGoverningform == true ? "You may change ranks and their rights. The game's window does that." : "The gold dot marks your own rank."; return [];
    }
    function history():Array {
        for (var i:Number = 0; i < 4; i++) { SwlPadArt.lit(kinds[i], i == kind); kinds[i].t.textColor = i == kind ? SwlPadArt.TEXT : SwlPadCabalData.COLOURS[i]; } log.draw(); var e:Object = log.items.length ? log.current() : undefined; full.textColor = e == undefined ? SwlPadArt.FAINT : SwlPadArt.TEXT; SwlPadArt.words(full, e == undefined ? (getTimer() - SwlPadCabalData.asked < PATIENCE ? "Waiting for the game..." : "Nothing of this kind in the log.") : e.value + "  " + e.type + ":  " + e.name); while (full.maxscroll > 1 && full.text.length > 8) full.text = full.text.substr(0, full.text.length - 8) + "..."; return ["Left / Right: kind"];
    }
    function ask():Void { // the small window on top: what to do with somebody, or a question about it
        box._visible = veil._visible = menu != undefined; if (menu == undefined) { sure.no(); return; } var k:String = pick.current().id; if (sure.key != "" && !sure.asks(key(k, menu.p))) sure.no(); var q:Boolean = sure.key != ""; SwlPadArt.short(boxName, menu.title); pick.draw(); var y:Number = 42 + pick.items.length * pick.rh;
        sure.mc._y = y; sure.show(SwlPadCabalData.question(k, menu.p)); boxHelp.text = q ? host.helpAsk(pick.current().name.toLowerCase()) : host.help(["Cross: choose"]); var h:Number = y + (q ? 84 : 0) + 32; boxHelp.mc._y = h - 28; SwlPadArt.wipe(ground); SwlPadArt.glass(ground, 0, 0, 336, h, 6, 97); box._x = (W - 336) / 2; box._y = Math.max(40, (H - h) / 2);
    }
    function frame():Void { if (getTimer() >= due) { refresh(); redraw(); } }
}
