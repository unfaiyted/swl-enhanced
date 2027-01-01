// Our chat window: what the game's chat tabs show, with a history to go through with the controller (screen 15) or the mouse. The lines come from the DLL (src/chat.h).
// The game's own window is hidden meanwhile, but only after a test line has shown that the lines still arrive without it.
import com.GameInterface.DistributedValue;
import com.GameInterface.Game.CharacterBase;
class SwlPadLog {
    static var OFF:String = "chat_group_windows_force_off"; static var PROVEN:String = "SwlPadChatProven"; static var HID:String = "SwlPadChatHid"; static var WAY:String = "SwlPadChatWay"; // for this session of the game: lines arrive without its window; it was hidden when we last ran; how a line can be sent ("hidden", or "shown" if it has to be there)
    static var seq:Number = 0; static var LEFT:Number = 20; static var TOP:Number = 6; static var PATIENCE:Number = 12000; static var CALM:Number = 200; // ms between two drawings because of new lines
    static var HELLO:Array = ["Controller chat is ready.", "The game's own chat window is hidden while you are not writing."];
    static function tone(way:Number):Number { var w:String = SwlPadWrite.WAYS[way][0]; return w == "Command" ? SwlPadArt.TEXT : SwlPadLogLines.kind(w == "Reply" ? "tell" : w)[2]; } // of a way to write
    static var SPOKEN:Number = 0xF4F7FB; static var DIM:Number = 0xA9B7CB;
    var mc:MovieClip; var host:SwlPadBar; var open:Boolean; var all:MovieClip; var hit:MovieClip; var ground:MovieClip; var strip:MovieClip; var thumb:MovieClip; var view:MovieClip; var page:MovieClip; var hover:MovieClip; var probe:TextField; var help:SwlPadHint; var store:SwlPadLogLines; var skin:Number; var onpage:Array; var back_:MovieClip; var words_:MovieClip; var made:Number; var marked:Number; var tabs:Array; var tab:Number; var last:Number; var told:Number; var busy:Boolean;
    var W:Number; var H:Number; var size:Number; var timed:Boolean; var off:Number; var total:Number; var unread:Number; var names:Array; var spots:Array; var pop:MovieClip; var choices:Array; var dragging:Boolean; var grip:Number; var under:String; // store: the lines of all tabs. onpage: the lines that have a clip in words_, painted under this skin; back_: what lies behind them. off: how far above the newest line we are, in pixels
    var phase:Number; var since:Number; var hidden:Boolean; var until:Number; var typing:Boolean; var bar:MovieClip; var entry:TextField; var where:TextField; var rev:Number; var tabbed:Number; var sent:Number; var pages:Number; var before:String; var after:String; var jobs:Array; var way:String; var step:Number; var echoed:Boolean; var ours:Boolean; var checked:Number; var fade:Number; var fresh:Number; var lifted:Boolean; var straight:String; var said:Number; var mine:Number; var around:Boolean; var helped:String;
    var born:Number; var asked:Number; var force:DistributedValue; var undone:Boolean; var burst:Number; var burstAt:Number; var focus:String; var area:String; var writing:String; var line_:String; var goes:SwlPadTo; var lines_:Object; var moaned:Boolean; var under_:MovieClip; var shade:Number; var links:SwlPadLinks; var held:Array; var pick:Number; var due:Boolean; var drawnAt:Number; var drawn:Number; // due: lines have come that are not drawn yet; drawnAt: when the lines were drawn last; drawn: how often, for the tests. held: the lines of this page; pick: the row of the small menu
    function SwlPadLog(m:MovieClip, b:SwlPadBar) {
        mc = m; host = b; open = false; store = new SwlPadLogLines(this); tabs = store.tabs; skin = 0; onpage = []; made = 0; tab = 0; busy = false; phase = 0; since = 0; hidden = lifted = around = false; said = 0; until = 0; typing = false; before = after = ""; lines_ = {}; jobs = []; step = 0; echoed = false; ours = false; checked = 0; fade = 0; fresh = 0; W = H = size = 0; timed = false; off = total = unread = 0; names = []; spots = []; choices = []; dragging = false; grip = 0; born = asked = burstAt = getTimer(); undone = false; burst = 0; moaned = false; mc._visible = false;
        links = new SwlPadLinks(this); held = []; pick = -1; due = false; drawn = 0; all = SwlPadArt.clip(mc, "all"); ground = SwlPadArt.clip(all, "ground"); under_ = SwlPadArt.clip(all, "under"); shade = -1; thumb = SwlPadArt.clip(all, "thumb"); view = SwlPadArt.clip(all, "view"); hover = SwlPadArt.clip(all, "hover"); strip = SwlPadArt.clip(all, "strip"); bar = SwlPadArt.clip(all, "bar"); var self:SwlPadLog = this;
        // One invisible sheet over everything takes the mouse, and we look at the place ourselves. The client gives a click or a turn of the wheel to the world only if no clip with handlers is there.
        hit = SwlPadArt.clip(mc, "hit"); hit.useHandCursor = false; hit.onPress = function() { self.down(self.mc._xmouse, self.mc._ymouse); }; hit.onRelease = hit.onReleaseOutside = function() { self.dragging = false; }; hit._visible = false; mc["onMouseWheel"] = function(d:Number) { self.wheel(d); };
        if (String(DistributedValue.GetDValue(PROVEN, "")) == "yes") phase = 4; force = DistributedValue.Create(OFF); force.SignalChanged.Connect(forced, this);
        if (phase == 4 && String(DistributedValue.GetDValue(HID, "")) == "yes") hide(true); // we were only reloaded, for example by a change of area: not even a glimpse of it
        else if (Boolean(DistributedValue.GetDValue(OFF, false))) DistributedValue.SetDValue(OFF, false); // left over from a crash
    }
    function stop():Void { links.hide(); force.SignalChanged.Disconnect(forced, this); hide(false); say("chatarea", "0 0 0 0"); }
    function wanted():Boolean { return SwlPadCfg.num("Chat.Show") != 0 && last != undefined; }
    static function say(verb:String, s:String):Void { seq++; _global.com.GameInterface.LogBase.Warning("SwlPad", verb + " " + seq + " " + s); } // to the DLL

    // ---- lines ----
    function news(h:Number, w:Number):Void { // from state.xml: the newest line, and whether somebody is writing (1) and whether the DLL knows the game's window is hidden (2)
        if (isNaN(h)) return; typing = (w & 1) == 1; if (typing) fresh = getTimer(); if (ours && (w & 2) == 0) asked = getTimer(); ours = (w & 2) == 2; if (last == undefined) { last = 0; apply(); } if (h >= last) less = undefined; if (h == last || busy || store.rest != undefined) return;
        if (h < last) { if (less == undefined) less = getTimer(); return; } load(last == 0); // state.xml may be a moment older than the lines we have. Only if it stays so has the DLL begun anew: always()
    }
    var file:XML; var all_:Boolean; // one object for all files, as in SwlPadBar.poll: a new one each time is a ring that only the engine's big clean-up frees, and in a fight there are six a second. all_: the large file is being read
    function load(whole:Boolean):Void { busy = true; all_ = whole; if (file == undefined) { var self:SwlPadLog = this; var x:XML = new XML(); x.ignoreWhite = true; x.onLoad = function(ok:Boolean) { self.busy = false; if (ok) self.take(x.firstChild, self.all_); }; file = x; } file.load(whole ? "SwlPad/chatall.xml" : "SwlPad/chat.xml"); }
    function take(r:XMLNode, whole:Boolean):Void {
        var c:XMLNode = r.firstChild; if (last > 0 && !whole) { var gap:Number = Number(r.attributes.a); if (isNaN(gap)) gap = parseInt(c.attributes.n, 10) - 1; if (gap > last) { load(true); return; } } // we have fallen behind: src/history.h
        last = store.take(c, last); if (tabs.length != marked && mc._visible) marks();
    }
    function came(at:Number, l:Object):Void { // a line that the store has taken in, for this tab. On a page nobody looks at it costs no drawing
        if (phase < 4) for (var i:Number = 0; i < HELLO.length; i++) if (l.t.indexOf(HELLO[i]) >= 0) told = i; if (at == tab) { due = true; fresh = getTimer(); if (off > 0 || links.line != undefined) { off += measure(l); unread++; } }
    }
    function note(s:String):Void { // a line of our own, on the page that is being looked at
        if (!wanted()) return; var d:Date = new Date(); var h:Number = d.getHours(); var m:Number = d.getMinutes(); store.add(tabs.length ? tabs[tab] : "Chat", "loot", "", s, (h < 10 ? "0" : "") + h + ":" + (m < 10 ? "0" : "") + m, undefined, (last > 0 ? last : 0) + .5); redraw();
    }
    function compose(l:Object):Void { l.clock = timed && l.at != "" ? l.at + (l.mark == "" ? " " : "   ") : ""; l.lead = l.clock + (l.mark == "" ? "" : l.mark + "  ") + l.pre; l.s = l.lead + l.who + l.text; l.h = undefined; for (var i:Number = 0; i < l.links.length; i++) l.links[i].p = undefined; }

    // ---- the game's own window ----
    function hide(v:Boolean):Void { if (v != hidden) { hidden = v; lifted = false; if (v) asked = getTimer(); tell(); } cover(); }
    function lift(v:Boolean):Void { if (v || lifted) { lifted = v; tell(); } cover(); } // The window has to be there for a moment while a line is sent. The DLL is told first, and keeps it unseen (src/veil.h)
    function cover():Void { // Hidden only as long as the DLL confirms that Enter and / open our bar. Without that the game's chat line would be written into unseen
        var v:Boolean = hidden && !lifted && (ours || getTimer() - asked < PATIENCE); if (Boolean(DistributedValue.GetDValue(OFF, false)) != v) DistributedValue.SetDValue(OFF, v);
        if (hidden && !v && !lifted && !moaned) { moaned = true; SwlPadBar.say("chat: the typing bar does not answer, so the game's window is back"); } if (v && ours) moaned = false;
    }
    function forced():Void { if (hidden && !lifted && !Boolean(DistributedValue.GetDValue(OFF, false))) undone = true; } // the game itself brings it back at times: put right on the next frame, not inside its own call
    function tell():Void { checked = getTimer(); say("hidden", !hidden ? "0" : lifted ? "3" : "2"); focus = area = undefined; } // 2: hidden, and we have a typing bar, so Enter and / open that. 3: it is open for sending, which nobody should see. An older UI says 1 and gets none
    function guard():Void {
        var n:Number = getTimer(); var want:Boolean = wanted() && SwlPadCfg.num("Chat.HideGame") != 0; if (phase == 4 || phase == 9) { var h:String = want && phase == 4 ? "yes" : "no"; if (String(DistributedValue.GetDValue(HID, "")) != h) DistributedValue.SetDValue(HID, h); }
        if (!want || phase == 9) { hide(false); if (!want && phase < 4) phase = 0; }
        else if (phase == 0) { told = undefined; phase = 1; since = n; SwlPadChat.print(HELLO[0] + SwlPadHint.words(" Go through it with {Touchpad} or /padchat.")); }
        else if (phase == 1) { if (told == 0) { phase = 2; since = n; hide(true); } else if (n - since > 6000) fail("lines printed by the UI do not reach us"); }
        else if (phase == 2) { if (n - since > 700) { phase = 3; since = n; SwlPadChat.print(HELLO[1]); } }
        else if (phase == 3) { if (told == 1) { phase = 4; DistributedValue.SetDValue(PROVEN, "yes"); SwlPadBar.say("chat: works without the game's window"); } else if (n - since > 6000) fail("no lines without the game's window"); }
        else { hide(true); if (lifted && n > until) lift(false); }
        if (phase != 0 && hidden != ours && n - checked > 3000) tell(); // it may have started after us
    }
    function fail(why:String):Void { phase = 9; hide(false); SwlPadBar.say("chat: " + why + ", so the game's window stays"); }
    // ---- writing ----
    // The keyboard's part is in the DLL (src/typing.h), which gives us the text. A finished line goes into the game's own chat input, and one tap of Enter sends it.
    function typed(y:Number):Void {
        if (isNaN(y) || y == rev) return; rev = y; var self:SwlPadLog = this; var x:XML = new XML(); x.onLoad = function(ok:Boolean) { if (ok) self.text(x.firstChild); }; x.load("SwlPad/typed.xml");
    }
    function text(r:XMLNode):Void { // <T> has the line that is being written (i: its number, o: r or t if a key for answering or whispering began it) and d, the number of one left unfinished. Each <S> is a finished line the DLL keeps until we say what became of it
        var a:Object = r.attributes; if (a.a == undefined) return; SwlPadLinks.given(a.k, a.m); var c:Number = parseInt(a.c, 10); var n:Number = parseInt(a.s, 10); var now:Boolean = a.v == "1"; var first:Boolean = tabbed == undefined; if (first || c < tabbed) tabbed = c; if (sent == undefined || n < sent) sent = 0;
        for (var e:XMLNode = r.firstChild; e != null; e = e.nextSibling) { var s:Object = e.attributes; var q:Number = parseInt(s.n, 10); if (!(q > sent)) continue; sent = q; var d:SwlPadTo = line(s.i, s.h, first); pressed(d, s.i, parseInt(s.e, 10)); if (first) { answer(s.i, "again"); note("Your last line may not have been sent. It waits in the typing bar."); } else if (String(s.l).charAt(0) == "/") send(s.l, undefined, s.i); else if (d.check()) send(s.l, d.copy(), s.i); else refuse({raw:s.l, d:d, id:s.i}); }
        sent = n; before = a.a; after = a.b; typing = now; line_ = now ? a.i : a.d; if (line_ == undefined) goes = undefined; else { goes = line(line_, now ? a.o : "", first && (!now || before + after != "")); if (now && a.o == "t" && writing != line_ && goes.who == undefined) say("type", "/" + SwlPadTo.command(SwlPadTo.WHISPER) + " "); } if (now) pressed(goes, line_, c); writing = now ? line_ : undefined; // without a target they write the name themselves
        var p:Number = parseInt(a.r, 10); if (pages != undefined && !isNaN(p) && p != pages) scroll((p - pages) * (high() - 20)); if (!isNaN(p)) pages = p; draw();
    }
    function line(id:String, how:String, old:Boolean):SwlPadTo { // where this line goes: settled when we first see it. old: it is from before us, and if nobody has kept its way only the player knows it
        var d:SwlPadTo = lines_["i" + id]; if (d != undefined) return d; d = SwlPadTo.known(host, id); if (d == undefined) { d = old ? new SwlPadTo(host) : SwlPadTo.fresh(host); if (old) d.lost = SwlPadTo.BEFORE; else if (how == "r" || how == "t") { d.who = undefined; d.only(how == "r" ? SwlPadTo.REPLY : SwlPadTo.WHISPER); } d.keep(id); } lines_["i" + id] = d; return d;
    }
    function pressed(d:SwlPadTo, id:String, c:Number):Void { if (c - tabbed > 24) tabbed = c - 24; for (; tabbed < c; tabbed++) channel(d, id); } // each press of Tab belongs to the line in which it was pressed, also if we look late
    function channel(d:SwlPadTo, id:String):Void { d.choose(1); if (d.way == SwlPadTo.COMMAND) d.choose(1); d.keep(id); }
    static function answer(id:String, what:String):Void { if (id != undefined) say("chatline", id + " " + what); } // done: the DLL forgets the line. again: it waits in the typing bar
    function refuse(j:Object):Void { answer(j.id, "again"); if (j.id == undefined) host.write.again(j.raw, j.d); else { lines_["i" + j.id] = j.d; j.d.keep(j.id); } SwlPadBar.say("chat: a line was not sent, its receiver is gone"); note("Not sent. " + j.d.lost + " Your line waits, choose where it goes."); }
    function send(s:String, d:SwlPadTo, id:String):Void { jobs.push({raw:s, s:SwlPadLinks.expand(d == undefined ? s : d.full(s)), d:d, id:id}); } // d: undefined for a command
    function fits():Boolean { var j:Object = jobs[0]; if (j.d == undefined || j.d.check()) return true; jobs.shift(); step = 0; refuse(j); return false; } // the last look before it goes: it may have waited
    function over():Void { answer(jobs.shift().id, "done"); }
    function echo():Void { echoed = true; }
    static function put(s:String):Void { _global.com.GameInterface.Chat.SetChatInput(s); seq++; _global.com.GameInterface.LogBase.Warning("SwlPad", "enter " + seq + " now"); }
    // The direct way (src/direct.h, DirectChat in swlpad.ini): the DLL takes the marked line before the game's chat input sees it. said: from state.xml, the number of its last line times ten, plus 0 off, 1 ready, 2 sent, 3 not taken
    function heard(q:Number):Void { said = isNaN(q) ? 0 : q; if (said % 10 == 0 && step < 10) straight = undefined; } // switched on again, it is tried again
    function hand(s:String):Void { mine = Math.floor(said / 10) % 99998 + 1; put("/swlpaddirect " + mine + " " + s); }
    function direct(n:Number):Void { // waits for what became of it. A line is only sent again, the other way, if the DLL says that it was not sent
        var r:Number = Math.floor(said / 10) == mine ? said % 10 : 0;
        if (step == 10) { if (echoed || n - since > 2500) { straight = echoed ? "yes" : "no"; SwlPadBar.say("chat: lines go " + (echoed ? "straight to the game, without its window" : "through the game's window, the direct way does not answer")); step = 0; since = 0; } return; }
        if (r == 2) over(); else if (r == 3) around = true; else if (n - since > 3000) { over(); straight = "no"; SwlPadBar.say("chat: no word about a line, so it is not sent again; the next ones go through the game's window"); SwlPadChat.print("Your last line may not have been sent."); } else return; step = 0; since = n;
    }
    function waits():Boolean { var s:Number = host.shown; return host.opening > 0 && (s == 10 || s == 21 || s == 24 || s == 28); } // Enter could answer a question, close a trade or go to a computer in the world. Menu::asks() in settings.h says the same
    function work():Void { // one line at a time. The first one finds out whether the game takes it while its window is hidden, with a command of ours that does nothing
        if (jobs.length == 0 || typing || waits() || SwlPadStage.live) return; var n:Number = getTimer(); if (way == undefined) { var w:String = String(DistributedValue.GetDValue(WAY, "")); if (w == "hidden" || w == "shown") way = w; } // the game keeps this over a reload only if CharPrefs.xml has declared it, so we never rely on it
        if (step >= 10) { direct(n); return; }
        if (step == 0) { if (n < since + 400 || !fits()) return; since = n; if (hidden && said % 10 > 0 && straight != "no" && !around && jobs[0].s.charAt(0) == "/") { echoed = false; step = straight == "yes" ? 11 : 10; hand(step == 10 ? "/padecho" : jobs[0].s); return; } if (!hidden || way == "hidden") { around = false; put(jobs[0].s); over(); return; } if (way == "shown") { step = 2; until = n + 1300; lift(true); } else { step = 1; echoed = false; put("/padecho"); } }
        else if (step == 1) { if (echoed || n - since > 1200) { way = echoed ? "hidden" : "shown"; DistributedValue.SetDValue(WAY, way); SwlPadBar.say("chat: lines are sent " + (echoed ? "without" : "through") + " the game's window"); step = 0; since = 0; } }
        else if (n - since > 450) { if (!fits()) return; step = 0; since = n + 500; around = false; put(jobs[0].s); over(); }
    }
    function draw():Void { // the typing bar
        if (entry == undefined) return; if (goes == undefined) goes = SwlPadTo.fresh(host); var cmd:Boolean = before.charAt(0) == "/"; var lost:Boolean = (typing || line_ != undefined) && !cmd && !goes.check(); where.text = cmd ? "Command" : lost && typing ? "Tab: choose" : goes.label(); where.textColor = lost ? SwlPadTo.WARN : !typing ? DIM : cmd ? SwlPadArt.TEXT : tone(goes.way); bar._alpha = typing ? 100 : 80; entry._x = 14 + where.textWidth + 14; entry._width = W - 14 - entry._x;
        if (!typing) { entry.text = lost ? goes.lost + " Press Enter to choose" : line_ != undefined ? "Press Enter to go on with your line" : "Press Enter to write, or click here"; entry.textColor = lost ? SwlPadTo.WARN : DIM; return; } entry.textColor = SwlPadArt.TEXT; var s:String = before; var t:String = after; entry.text = s + "|" + t; while (entry.textWidth > entry._width - 8 && (s.length > 1 || t.length)) { if (t.length > s.length / 3) t = t.substr(0, t.length - 1); else s = s.substr(1); entry.text = s + "|" + t; }
    }

    // ---- the mouse ----
    // Only while the game shows a pointer. The client then hands clicks and the wheel to the clip under it and to nothing else, so the camera stays still over our window.
    static function pointer():Boolean { return !CharacterBase.IsInReticuleMode(); }
    var stripped:String; var slid:Number; /* what the tabs and the bar on the left were last drawn for */ var less:Number; var near_:Boolean; // less: since when the DLL has said a lower number than ours. near_: the mouse may be used here: by the game's pointer, or as the DLL tells it
    function wheel(d:Number):Void { if (hit._visible) scroll((d > 0 ? 3 : -3) * step1()); }
    static function within(r:Object, x:Number, y:Number):Boolean { return x >= r.x && x < r.x + r.w && y >= r.y && y < r.y + r.h; }
    function down(x:Number, y:Number):Void {
        var i:Number; if (pop != undefined) { for (i = 0; i < choices.length; i++) if (within(choices[i], x, y)) { var c:Object = choices[i]; shut(); act(c); return; } shut(); return; }
        if (y >= H - 29) { if (!typing) say("chatfocus", "open"); else if (x < entry._x && before.charAt(0) != "/") { channel(goes, line_); draw(); } return; }
        for (i = 0; i < spots.length; i++) if (within(spots[i], x, y)) { if (spots[i].tab < 0) newest(); else turn(spots[i].tab); return; }
        if (x < LEFT - 6 && total > high()) { var t:Object = grab(); dragging = true; grip = y >= t.y && y < t.y + t.h ? y - t.y : t.h / 2; drag(); return; }
        if (links.press(x, y)) return; for (i = 0; i < names.length; i++) if (within(names[i], x, y)) { offer(names[i].who, x, y); return; }
    }
    function drag():Void { var t:Object = grab(); var room:Number = high() - t.h; if (room <= 0) return; var at:Number = Math.max(0, Math.min(1, (host.mouse.at(mc).y - grip - TOP) / room)); var to:Number = Math.round((1 - at) * (total - high())); if (to != off) { off = to; if (off == 0) unread = 0; rows(); } }
    function offer(who:String, x:Number, y:Number):Void { // what to do with a person whose name was clicked
        var id = near(who); var a:Array = [{label:"Whisper to " + who, who:who}]; if (id != undefined) a.push({label:"Player menu", who:who, id:id}); a.push({label:"Cancel"}); ask(a, x, y);
    }
    function ask(a:Array, x:Number, y:Number):Void { // a small menu at this place
        shut(); choices = a; pick = -1; pop = SwlPadArt.clip(all, "pop"); keys(); var n:Number = choices.length; var w:Number = 120; var i:Number; var f:Array = []; for (i = 0; i < n; i++) { f.push(SwlPadArt.text(pop, "t" + i, 12, 6 + i * 24, 300, 13, "left", true, SwlPadArt.TEXT)); f[i].text = choices[i].label; w = Math.max(w, f[i].textWidth + 30); }
        var h:Number = n * 24 + 8; pop._x = Math.max(4, Math.min(W - w - 4, x - 10)); pop._y = Math.max(2, Math.min(H - h - 2, y + 6)); var b:MovieClip = pop.createEmptyMovieClip("b", -100); SwlPadArt.glass(b, 0, 0, w, h, 6, 97); var on1:MovieClip = pop.createEmptyMovieClip("on1", -50); SwlPadArt.chosen(on1, 4, 0, w - 8, 24, 100); on1._visible = false;
        for (i = 0; i < n; i++) { choices[i].x = pop._x; choices[i].w = w; choices[i].y = pop._y + 4 + i * 24; choices[i].h = 24; }
    }
    function deep():Boolean { return pop != undefined || links.line != undefined; }
    function back():Void { if (pop != undefined) shut(); else links.back(); }
    function shut():Void { if (pop == undefined) return; pop.removeMovieClip(); pop = undefined; keys(); }
    function near(who:String) { var a:Object = host.target.seen; for (var k:String in a) if (a[k].IsPlayer() && SwlPadTarget.named(a[k]) == who) return a[k]; return undefined; } // the game's menu needs more than a name, and that we know of people around us only
    function act(c:Object):Void { if (c.build != undefined) SwlPadLinks.keep(c.build); if (c.who == undefined) return; if (c.id == undefined) SwlPadCfg.whisper(c.who); else if (host.mouse.live || !pointer()) host.mouse.person(c.id); else _global.com.Utils.GlobalSignal.SignalShowFriendlyMenu.Emit(c.id, c.who, false); }
    function point():Void { // every frame while the pointer may be here: what it is on
        var p:Object = host.mouse.at(mc); var x:Number = p.x; var y:Number = p.y; var i:Number; if (dragging) drag(); if (pop != undefined) { var c:Number = -1; for (i = 0; i < choices.length; i++) if (within(choices[i], x, y)) c = i; if (c >= 0 || !open) light(c); }
        var now:String = ""; var r:Object; if (pop == undefined && !dragging && y < H - 56) for (i = 0; i < names.length; i++) if (within(names[i], x, y)) { r = names[i]; now = r.x + "," + r.y; } var z:Object = pop == undefined && !dragging && y < H - 56 ? links.under(x, y) : undefined; links.hover(z); if (z != undefined) now = "k" + z.i + "," + z.l.s; if (now == under) return; under = now; SwlPadArt.wipe(hover); for (i = 0; z != undefined && i < links.places.length; i++) { var q:Object = links.places[i]; if (q.l == z.l && q.i == z.i && q.y + q.h < H - 58) SwlPadArt.box(hover, q.x, q.y + q.h - 1, q.w, 1.5, 0, SwlPadLinks.tone(q.l.links[q.i]), 100); } if (r != undefined && r.y + r.h - 3 < H - 58) SwlPadArt.box(hover, r.x, r.y + r.h - 3, r.w, 1.5, 0, SwlPadArt.TEXT, 90);
    }
    function light(i:Number):Void { pick = i; var o:MovieClip = pop["on1"]; o._visible = i >= 0; if (i >= 0) o._y = choices[i].y - pop._y; }
    static function field():Boolean { var p:String = Selection.getFocus(); if (p == undefined || p == null || p == "") return false; var t = eval(p); if (t == undefined || t["type"] != "input") return false; for (; t != undefined; t = t._parent) if (t._visible == false) return false; return true; } // a text field of the game has the keyboard. One in a closed window does not count
    function report():Void { // tells the DLL whose keyboard it is and where our window is
        var f:Boolean = field(); var s:String = String((f ? 1 : 0) + (SwlPadCfg.num("Chat.ReplyKeys") != 0 ? 2 : 0)); if (s != focus) { focus = s; say("chatfocus", s); if (f && typing) say("chatfocus", "leave"); }
        var v:Object = Stage["visibleRect"]; var k:Number = mc._xscale / 100; s = "0 0 0 0"; if (mc._visible && W > 0) { var a:Array = [(mc._x - v.x) / v.width, (mc._y - v.y) / v.height, (mc._x - v.x + W * k) / v.width, (mc._y - v.y + H * k) / v.height]; for (var i:Number = 0; i < 4; i++) a[i] = Math.max(0, Math.min(10000, Math.round(a[i] * 10000))); s = a.join(" "); } if (s != area) { area = s; say("chatarea", s); }
    }

    // ---- drawing ----
    function place(k:Number):Object { // Left alone in its corner the window makes room for the cross hotbar: narrower, or above it where that leaves too little
        var v:Object = Stage["visibleRect"]; var x:Number = SwlPadCfg.num("Chat.X"); var y:Number = SwlPadCfg.num("Chat.Y"); var w:Number = SwlPadCfg.num("Chat.Width"); if (x > 40 || y < -60 || SwlPadCfg.num("Bar.Show") == 0) return {x:x, y:y, w:w};
        var b:Number = SwlPadCfg.size("Bar") / 100; var edge:Number = v.width / 2 + SwlPadCfg.at("Bar.X") - 330 * b; var top:Number = SwlPadCfg.at("Bar.Y") - 100 * b; if (x + w * k <= edge) return {x:x, y:y, w:w}; if (edge - x >= 380 * k) return {x:x, y:y, w:Math.floor((edge - x) / k)};
        if (SwlPadSizes.on_) w = Math.min(w, (edge - x) / k); else y = Math.min(y, top); /* on a small screen there is no room above the hotbar beside a full group: in the corner, as wide as the hotbar and the health display leave it */ for (var i:Number = 0; i < 2; i++) { var p:String = i ? "CastTarget" : "Cast"; if (SwlPadCfg.num(p + ".Show") != 0) w = Math.min(w, (v.width / 2 + SwlPadCfg.at(p + ".X") - 165 * SwlPadCfg.size(p) / 100 - x) / k); } return {x:x, y:y, w:Math.max(260, Math.floor(w))};
    }
    function apply():Void {
        var v:Object = Stage["visibleRect"]; var k:Number = SwlPadCfg.size("Chat") / 100; var p:Object = place(k); var w:Number = p.w; var h:Number = Math.max(100, Math.min(SwlPadCfg.num("Chat.Height"), Math.floor((v.height + p.y - 10) / k))); var s:Number = SwlPadCfg.num("Chat.Text"); var t:Boolean = SwlPadCfg.num("Chat.Time") != 0; mc._xscale = mc._yscale = k * 100; mc._x = v.x + p.x; mc._y = v.y + v.height + p.y - h * k; SwlPadPlaces.inside(mc, 0, 0, w, h); mc._visible = wanted() || open;
        if (w == W && h == H && s == size && t == timed) { redraw(); return; } var i:Number; W = w; H = h; size = s; timed = t; shut(); shade = -1; SwlPadArt.wipe(ground); SwlPadArt.box(ground, 0, 0, W, H, 6, SwlPadArt.GROUND, 100); SwlPadArt.wipe(hit); SwlPadArt.box(hit, 0, 0, W, H, 6, 0, 0); help.mc.removeMovieClip(); SwlPadArt.wipe(bar); SwlPadArt.box(bar, 8, H - 27, W - 16, 21, 3, SwlPadArt.GROUND, 60); SwlPadArt.ring(bar, 8.5, H - 26.5, W - 17, 20, 3, 1, SwlPadArt.LINE, 26); where.removeTextField(); entry.removeTextField(); where = SwlPadArt.text(bar, "where", 14, H - 26, 220, 13, "left", true, DIM); entry = SwlPadArt.text(bar, "entry", 104, H - 26, W - 120, 13, "left", false, SwlPadArt.TEXT);
        var m:MovieClip = view["mask"]; if (m == undefined) m = SwlPadArt.clip(view, "mask"); SwlPadArt.wipe(m); SwlPadArt.box(m, 0, TOP, W, high(), 0, SwlPadArt.LINE, 100); probe.removeTextField(); probe = SwlPadArt.text(view, "probe", 0, 0, W - LEFT - 10, size, "left", false, SPOKEN); probe.multiline = probe.wordWrap = true; probe._visible = false; links.flat.removeTextField(); links.flat = undefined; store.anew(); skin++; off = 0; slid = undefined;
        help = new SwlPadHint(all, "help", 10, -28, 1000, 13, "left", false, SwlPadArt.SOFT); helped = undefined; keys(); draw(); redraw();
    }
    function keys():Void { // only what cannot be seen anyway: L1 and R1 stand beside the tabs. No wider than the window if that is possible
        var a:Array = pop != undefined ? ["Cross: choose"] : links.line != undefined ? links.help() : ["Cross: write", off > 0 ? "Square: newest" : "", "Triangle: keyboard", "Up / Down: choose a line"]; var s:String = !open ? "" : host.help(a); if (s == helped) return; helped = s; SwlPadArt.wipe(under_); help.text = s; if (!open) return;
        for (var i:Number = a.length - 1; i > 1 && help.wide() + 24 > W; i--) { a[i] = ""; help.text = host.help(a); } SwlPadArt.glass(under_, 0, -32, help.wide() + 24, 28, 6, SwlPadArt.CLEAR); // as wide as its words
    }
    function high():Number { return H - 64; } // of the part with the lines
    function step1():Number { return Math.round(size * 1.35); }
    function paint(t:TextField, l:Object, shadow:Boolean):Void { t.text = l.s; form(t, l, shadow, 0, l.s.length); }
    function dress(t:TextField, l:Object, a:Number, b:Number, more:String):Void { t.text = l.s.substring(a, b) + more; form(t, l, false, a, b); } // a part of it, to measure
    function form(t:TextField, l:Object, shadow:Boolean, a:Number, b:Number):Void { // mark and time small, the mark in the colour of its channel, the name heavy in one of its own, the words nearly white, links in the colour of what they are
        var n:Number = l.lead.length; var e:Number = n + l.who.length; var c:Number = l.clock.length; var p:Number = n - l.pre.length; var all_:Number = l.s.length; var small:Number = Math.max(13, size - 1);
        part(t, a, b, 0, c, shadow ? SwlPadArt.GROUND : DIM, small, false); part(t, a, b, c, p, shadow ? SwlPadArt.GROUND : l.col, small, false); part(t, a, b, p, n, shadow ? SwlPadArt.GROUND : l.words, size, false); part(t, a, b, n, e, shadow ? SwlPadArt.GROUND : l.tint, size, SwlPadArt.heavy[1] == SwlPadArt.regular[1]); part(t, a, b, e, all_, shadow ? SwlPadArt.GROUND : l.words, size, false);
        for (var j:Number = 0; j < l.links.length; j++) { var k:Object = l.links[j]; part(t, a, b, all_ - k.back, all_ - k.back + k.n, shadow ? SwlPadArt.GROUND : SwlPadLinks.tone(k), size, false); }
    }
    static var format_:TextFormat; static var strong_:TextFormat; // two for all, as a field only copies them: a new one for each piece of each line was most of what a drawing left to be cleaned up
    static function part(t:TextField, a:Number, b:Number, from:Number, to:Number, col:Number, big:Number, strong:Boolean):Void { // what of it lies between a and b
        if (from < a) from = a; if (to > b) to = b; if (to <= from) return; if (format_ == undefined) { format_ = new TextFormat(); strong_ = new TextFormat(); } var f:TextFormat = strong ? strong_ : format_; if (strong) { f.font = SwlPadArt.heavy[0]; f.bold = SwlPadArt.heavy[2]; } f.color = col; f.size = big; t.setTextFormat(from - a, to - a, f);
    }
    function span(lead:String, clock:String, pre:String):Number { paint(probe, {s:lead + ".", lead:lead, who:"", clock:clock, pre:pre, col:0, words:0}, false); var w:Number = probe.textWidth; probe.text = "."; return w - probe.textWidth; }
    function measure(l:Object):Number {
        if (l.h != undefined) return l.h; if (probe == undefined) return 0; if (l.s == undefined) { if (l.text == undefined) SwlPadLogLines.ready(l); compose(l); } if (l.say) { l.nx = l.lead == "" ? 0 : span(l.lead, l.clock, l.pre); l.cx = l.clock == "" ? 0 : span(l.clock, l.clock, ""); l.cw = l.mark == "" ? 0 : span(l.clock + l.mark, l.clock, "") - l.cx; paint(probe, {s:l.who, lead:"", who:l.who, clock:"", pre:"", col:0, words:0}, false); l.nw = probe.textWidth; }
        paint(probe, l, false); l.h = Math.ceil(probe.textHeight) + (l.say ? 5 : 3); return l.h;
    }
    function redraw():Void { due = false; if (!mc._visible || probe == undefined) return; if (tab >= tabs.length) tab = 0; rows(); marks(); }
    function rows():Void { // only the lines in sight are ever drawn or measured, and each is painted once: when others come it only moves
        due = false; drawnAt = getTimer(); drawn++; var a:Array = store.kept[tab]; if (a == undefined) a = []; held = a; var i:Number; var l:Object; var h:Number = high(); var most:Number; var sum:Number;
        for (var twice:Number = 0; twice < 2; twice++) { sum = 0; for (i = a.length; i > 0 && sum < h + off; ) sum += measure(a[--i]); total = sum; if (i > 0) { var each:Number = sum / (a.length - i); for (var j:Number = 0; j < i; j++) total += a[j].h == undefined ? each : a[j].h; } most = Math.max(0, total - h); if (off < 0) off = 0; if (off <= most) break; off = most; } // above what is seen the size is only guessed, for the bar on the left
        if (off == 0) unread = 0; if (words_ == undefined || made > 20000) { page.removeMovieClip(); page = SwlPadArt.clip(view, "page"); page.setMask(view["mask"]); back_ = SwlPadArt.clip(page, "back"); words_ = SwlPadArt.clip(page, "words"); made = 0; skin++; }
        back_["sel"].removeMovieClip(); back_["mark"].removeMovieClip(); names = []; under = undefined; SwlPadArt.wipe(hover); links.begin(); var now:Array = [];
        for (var y:Number = TOP + h - sum + off; i < a.length && y < TOP + h; i++) { l = a[i]; if (y + l.h > TOP) { links.drawn(l, y, back_); if (l.mc._parent != words_ || l.skin != skin) put_(l); l.mc._y = y; l.seen = drawn; now.push(l); if (l.say) names.push({x:LEFT + l.nx, y:y, w:l.nw, h:size * 1.45, who:l.who, l:l}); } y += l.h; }
        for (i = 0; i < onpage.length; i++) { l = onpage[i]; if (l.seen != drawn) { l.mc.removeMovieClip(); l.mc = undefined; } } onpage = now;
        links.end(); slide(); if ((off > 0) != (strip["newest"] != undefined) || unread != strip["count"]) marks();
    }
    function put_(l:Object):Void { // paints a line, at 0
        l.mc.removeMovieClip(); var m:MovieClip = SwlPadArt.clip(words_, "l" + (made++)); l.mc = m; l.skin = skin; if (l.cw > 0) { SwlPadArt.box(m, LEFT + l.cx - 3, 2, l.cw + 6, size * 1.3, 3, SwlPadArt.GROUND, 55); SwlPadArt.ring(m, LEFT + l.cx - 3, 2, l.cw + 6, size * 1.3, 3, 1, l.col, 60); } if (l.say) SwlPadArt.box(m, LEFT - 8, 2, 2, l.h - 5, 1, l.col, 90);
        for (var d:Number = 1; d >= 0; d--) { var t:TextField = SwlPadArt.text(m, "t" + d, LEFT + d - 2, d - 2, W - LEFT - 10, size, "left", false, SPOKEN); t.multiline = t.wordWrap = true; t._height = l.h + 8; paint(t, l, d == 1); }
    }
    function again():Void { skin++; rows(); } // a colour has changed
    function marks():Void { // the tabs, and the way back to the newest line
        keys(); var is:String = [W, H, skin, open, tab, off > 0, unread, tabs.length].join(); if (is == stripped && marked == tabs.length) return; stripped = is; for (var c:String in strip) if (typeof(strip[c]) == "movieclip") strip[c].removeMovieClip(); spots = []; marked = tabs.length; var x:Number = 12; var two:Boolean = open && tabs.length > 1; var right:Number = W - 12; strip["count"] = unread;
        if (off > 0) { var b:MovieClip = SwlPadArt.clip(strip, "newest"); var t:TextField = SwlPadArt.text(b, "t", 10, 1, 160, 13, "left", true, SwlPadArt.TEXT); t.text = unread > 0 ? "Newest (" + unread + ")" : "Newest"; var w:Number = t.textWidth + 24; right -= w; b._x = right; b._y = H - 54; var g:MovieClip = b.createEmptyMovieClip("g", -10); SwlPadArt.plate(g, 0, 0, w, 22, 3, 100); spots.push({x:right, y:H - 56, w:w, h:26, tab:-1}); right -= 8; }
        if (two) { SwlPadArt.key(strip, "from", x, H - 54, "L1"); x += 38; right -= 34; } for (var i:Number = 0; i < tabs.length; i++) { var m:MovieClip = SwlPadArt.clip(strip, "tab" + i); var l:TextField = SwlPadArt.text(m, "t", 0, 1, 200, 13, "left", true, i == tab ? SwlPadArt.TEXT : DIM); l.text = tabs[i]; if (x + l.textWidth + 4 > right) { m.removeMovieClip(); break; } m._x = x; m._y = H - 53; if (i == tab) SwlPadArt.box(m, 0, 20, l.textWidth + 4, 2, 0, SwlPadArt.TEXT, 100); spots.push({x:x - 8, y:H - 56, w:l.textWidth + 20, h:26, tab:i}); x += l.textWidth + 20; } if (two) SwlPadArt.key(strip, "to", x - 8, H - 54, "R1");
    }
    function grab():Object { var h:Number = high(); var t:Number = Math.max(20, h * h / Math.max(h, total)); return {y:TOP + (h - t) * (1 - off / Math.max(1, total - h)), h:t}; }
    function slide():Void { var t:Object = grab(); var is:Number = total <= high() ? -1 : Math.round(t.y * 2) * 10000 + Math.round(t.h * 2); if (is == slid) return; slid = is; SwlPadArt.wipe(thumb); if (is < 0) return; SwlPadArt.box(thumb, 6, TOP, 4, high(), 2, SwlPadArt.TRACK, 80); SwlPadArt.box(thumb, 6, t.y, 4, t.h, 2, SwlPadArt.THUMB, 100); } // the bar on the left
    function roll(d:Number):Boolean { if (!open) return false; var was:Number = off; scroll(-d * step1()); return off != was; } // the right stick
    function scroll(d:Number):Void { shut(); var was:Number = off; off += d; if (off < 0) off = 0; rows(); if (off != was) fresh = getTimer(); }
    function newest():Void { links.drop(); off = 0; unread = 0; rows(); }
    function turn(i:Number):Void { links.drop(); tab = i; off = 0; unread = 0; shut(); redraw(); }
    function show(v:Boolean):Void { if (v == open) return; open = v; mc._visible = wanted() || v; if (!v) { shut(); links.drop(); } keys(); if (!v) { off = 0; unread = 0; } redraw(); }
    function press(b:Number):Void {
        var c:Number = tabs.length; if (pop != undefined) { var n:Number = choices.length; if (b == SwlPadMenu.UP) light(pick < 1 ? n - 1 : pick - 1); else if (b == SwlPadMenu.DOWN) light((pick + 1) % n); else { var d:Object = b == SwlPadMenu.CROSS ? choices[pick] : undefined; shut(); if (d != undefined) act(d); } return; }
        if (b == SwlPadMenu.UP) links.step(-1); else if (b == SwlPadMenu.DOWN) links.step(1); else if (b == SwlPadMenu.SQUARE) newest(); else if ((b == SwlPadMenu.LEFT || b == SwlPadMenu.RIGHT) && links.line != undefined) links.side(b == SwlPadMenu.LEFT ? -1 : 1);
        else if ((b == SwlPadMenu.LEFT || b == SwlPadMenu.L1 || b == SwlPadMenu.RIGHT || b == SwlPadMenu.R1) && c > 0) turn((tab + (b == SwlPadMenu.LEFT || b == SwlPadMenu.L1 ? c - 1 : 1)) % c);
        else if (b == SwlPadMenu.CROSS && links.at != -1) links.act();
        else if (b == SwlPadMenu.CROSS) { host.showScreen(0); SwlPadCfg.tap("WRITE"); } else if (b == SwlPadMenu.TRIANGLE) host.showScreen(14);
    }
    function frame():Void {}
    function always():Void { // every frame, open or not
        var n:Number = getTimer(); if (less != undefined && n - less > 2000 && !busy) { less = undefined; store.clear(); last = 0; load(true); } if (store.rest != undefined) store.more(); if (store.wait.length) { store.catchUp(); if (tabs.length != marked && mc._visible) marks(); } if (due && !(n - drawnAt < CALM)) redraw(); if (undone) { undone = false; if (n - burstAt > 1000) { burstAt = n; burst = 0; } if (++burst < 10) { cover(); if (burst == 1) SwlPadBar.say("chat: the game brought its window back, hidden again"); } }
        work(); if (last == undefined) { if (hidden && n - born > 6000) hide(false); return; } if (host.tick % 10 == 4) { guard(); cover(); report(); if (typing && goes.lost == undefined && !goes.check()) draw(); }
        var up_:Boolean = mc._visible && pointer(); if (up_ != hit._visible) hit._visible = up_; var free:Boolean = up_ || (mc._visible && (host.mouse.live || pop != undefined)); if (free != near_) { near_ = free; if (free) redraw(); else { dragging = false; shut(); links.hover(undefined); SwlPadArt.wipe(hover); under = undefined; } } if (!mc._visible) { links.want(undefined); return; } links.always(); var over:Boolean = false; if (free) { var p:Object = host.mouse.at(mc); over = p.x >= 0 && p.x < W && p.y >= 0 && p.y < H; } if (free && (over || dragging || under != "")) point();
        var lively:Boolean = open || typing || over || off > 0 || n - fresh < 12000; var to:Number = lively ? 100 : SwlPadCfg.num("Chat.Idle"); if (fade != to) fade = Math.abs(to - fade) < 1 ? to : fade + (to - fade) * .15;
        var now:Number = fade + (open ? 1000 : over || off > 0 ? 2000 : 0); if (now == shade) return; shade = now; view._alpha = strip._alpha = fade; thumb._alpha = shade >= 1000 ? 100 : 40; ground._alpha = open ? Math.max(75, SwlPadCfg.num("Chat.Back")) : SwlPadCfg.num("Chat.Back") * fade / 100; // only while it changes
    }
}
