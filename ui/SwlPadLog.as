// Our chat window: what the game's chat tabs show, with a history the controller can go through (screen 15). The lines come from the DLL (src/chat.h).
// The game's own window is hidden meanwhile, but only after a test line has shown that the lines still arrive without it.
import com.GameInterface.DistributedValue;
class SwlPadLog {
    static var OFF:String = "chat_group_windows_force_off"; static var PROVEN:String = "SwlPadChatProven"; static var WAY:String = "SwlPadChatWay"; static var KEEP:Number = 300; // for this session of the game: lines arrive without its window; how a line can be sent ("hidden", or "shown" if it has to be there)
    static var SHOWN:Number = 120; static var seq:Number = 0;
    static var HELLO:Array = ["Controller chat is ready. The touchpad or /padchat goes through it.", "The game's own chat window is hidden while you are not writing."];
    static var COLOURS:Array = [["combat", 0xFF9A8A], ["damage", 0xFF9A8A], ["tell", 0xFF9BD2], ["whisper", 0xFF9BD2], ["private", 0xFF9BD2], ["raid", 0xFFB070], ["group", 0x9FC7FF], ["team", 0x9FC7FF], ["cabal", 0x8FD18A], ["guild", 0x8FD18A], ["system", 0xFFE08A], ["trade", 0xC6E6A0], ["global", 0xC6E6A0], ["region", 0xC6E6A0], ["shout", 0xFFC98A]];
    var mc:MovieClip; var host:SwlPadBar; var open:Boolean; var back:MovieClip; var strip:MovieClip; var thumb:MovieClip; var body:TextField; var help:SwlPadHint; var lines:Array; var tabs:Array; var tab:Number; var last:Number; var told:Number; var busy:Boolean;
    var W:Number; var H:Number; var size:Number; var phase:Number; var since:Number; var hidden:Boolean; var until:Number; var typing:Boolean; var bar:MovieClip; var entry:TextField; var where:TextField; var rev:Number; var tabbed:Number; var sent:Number; var before:String; var after:String; var jobs:Array; var step:Number; var echoed:Boolean; var ours:Boolean; var checked:Number; var fade:Number; var fresh:Number;
    function SwlPadLog(m:MovieClip, b:SwlPadBar) {
        mc = m; host = b; open = false; lines = []; tabs = []; tab = 0; busy = false; phase = 0; since = 0; hidden = false; until = 0; typing = false; before = after = ""; jobs = []; step = 0; echoed = false; ours = false; checked = 0; fade = 0; fresh = 0; W = H = size = 0; mc._visible = false;
        back = SwlPadArt.clip(mc, "back"); thumb = SwlPadArt.clip(mc, "thumb"); strip = SwlPadArt.clip(mc, "strip"); bar = SwlPadArt.clip(mc, "bar");
        if (String(DistributedValue.GetDValue(PROVEN, "")) == "yes") phase = 4; else if (Boolean(DistributedValue.GetDValue(OFF, false))) DistributedValue.SetDValue(OFF, false); // left over from a crash
    }
    function stop():Void { hide(false); }
    function wanted():Boolean { return SwlPadCfg.num("Chat.Show") != 0 && last != undefined; }

    // ---- lines ----
    function news(h:Number, w:Number):Void { // from state.xml: the newest line, and whether somebody is writing (1) and whether the DLL knows the game's window is hidden (2)
        if (isNaN(h)) return; typing = (w & 1) == 1; if (typing) fresh = getTimer(); ours = (w & 2) == 2; if (last == undefined) { last = 0; apply(); } if (h == last || busy) return;
        var all:Boolean = last == 0 || h < last || h - last > 30; if (h < last) { lines = []; last = 0; } busy = true; var self:SwlPadLog = this; var x:XML = new XML(); x.ignoreWhite = true; x.onLoad = function(ok:Boolean) { self.busy = false; if (ok) self.take(x.firstChild); }; x.load(all ? "SwlPad/chatall.xml" : "SwlPad/chat.xml");
    }
    function take(r:XMLNode):Void {
        var some:Boolean = false; for (var c:XMLNode = r.firstChild; c != null; c = c.nextSibling) { var a:Object = c.attributes; var i:Number = parseInt(a.n, 10); if (!(i > last)) continue; last = i; add(a.w == "" ? "Chat" : a.w, a.c, a.f, a.t); some = true; }
        if (some) redraw();
    }
    function add(where:String, channel:String, who:String, text:String):Void {
        var i:Number; for (i = 0; i < HELLO.length; i++) if (text.indexOf(HELLO[i]) >= 0) told = i; var at:Number = -1; for (i = 0; i < tabs.length; i++) if (tabs[i] == where) at = i; if (at < 0) { at = tabs.length; tabs.push(where); }
        var known:Boolean = who == "" || text.indexOf(who) >= 0; lines.push({w:where, text:(known ? "" : who + ": ") + text, col:colour(channel)}); if (lines.length > KEEP) lines.shift(); if (at == tab) fresh = getTimer();
    }
    static function colour(c:String):Number { c = c.toLowerCase(); for (var i:Number = 0; i < COLOURS.length; i++) if (c.indexOf(COLOURS[i][0]) >= 0) return COLOURS[i][1]; return 0xE6EDF7; }

    // ---- the game's own window ----
    function hide(v:Boolean):Void { if (v == hidden && (!v || Boolean(DistributedValue.GetDValue(OFF, false)))) return; // the game may have reset it, when changing areas for example
        hidden = v; DistributedValue.SetDValue(OFF, v); tell(); }
    function tell():Void { checked = getTimer(); seq++; _global.com.GameInterface.LogBase.Warning("SwlPad", "hidden " + seq + " " + (hidden ? 2 : 0)); } // 2: hidden, and we have a typing bar, so Enter and / open that. An older UI says 1 and gets none
    function guard():Void {
        var n:Number = getTimer(); var want:Boolean = wanted() && SwlPadCfg.num("Chat.HideGame") != 0;
        if (!want || phase == 9) { hide(false); if (!want && phase < 4) phase = 0; }
        else if (phase == 0) { told = undefined; phase = 1; since = n; SwlPadChat.print(HELLO[0]); }
        else if (phase == 1) { if (told == 0) { phase = 2; since = n; hide(true); } else if (n - since > 6000) fail("lines printed by the UI do not reach us"); }
        else if (phase == 2) { if (n - since > 700) { phase = 3; since = n; SwlPadChat.print(HELLO[1]); } }
        else if (phase == 3) { if (told == 1) { phase = 4; DistributedValue.SetDValue(PROVEN, "yes"); SwlPadBar.say("chat: works without the game's window"); } else if (n - since > 6000) fail("no lines without the game's window"); }
        else hide(n > until);
        if (phase != 0 && hidden != ours && n - checked > 3000) tell(); // it may have started after us
    }
    function fail(why:String):Void { phase = 9; hide(false); SwlPadBar.say("chat: " + why + ", so the game's window stays"); }
    // ---- writing ----
    // The keyboard's part is in the DLL (src/typing.h), which gives us the text. A finished line goes into the game's own chat input, and one tap of Enter sends it.
    function typed(y:Number):Void {
        if (isNaN(y) || y == rev) return; rev = y; var self:SwlPadLog = this; var x:XML = new XML(); x.onLoad = function(ok:Boolean) { if (ok) self.text(x.firstChild.attributes); }; x.load("SwlPad/typed.xml");
    }
    function text(a:Object):Void {
        if (a.a == undefined) return; var c:Number = parseInt(a.c, 10); var n:Number = parseInt(a.s, 10); before = a.a; after = a.b; typing = a.v == "1";
        if (tabbed != undefined && c > tabbed) { host.write.choose(1); if (SwlPadWrite.WAYS[host.write.way][1] == "") host.write.choose(1); } tabbed = c; // Tab: the next channel
        if (sent != undefined && n > sent) send(host.write.full(String(a.l))); sent = n; draw();
    }
    function send(s:String):Void { jobs.push(s); }
    function echo():Void { echoed = true; }
    static function put(s:String):Void { _global.com.GameInterface.Chat.SetChatInput(s); seq++; _global.com.GameInterface.LogBase.Warning("SwlPad", "enter " + seq + " now"); }
    function work():Void { // one line at a time. The first one finds out whether the game takes it while its window is hidden, with a command of ours that does nothing
        if (jobs.length == 0) return; var n:Number = getTimer(); var way:String = String(DistributedValue.GetDValue(WAY, "")); // empty: not known yet
        if (step == 0) { if (n < since + 400) return; since = n; if (!hidden || way == "hidden") { put(String(jobs.shift())); return; } if (way == "shown") { step = 2; until = n + 1300; hide(false); } else { step = 1; echoed = false; put("/padecho"); } }
        else if (step == 1) { if (echoed || n - since > 1200) { DistributedValue.SetDValue(WAY, echoed ? "hidden" : "shown"); SwlPadBar.say("chat: lines are sent " + (echoed ? "without" : "through") + " the game's window"); step = 0; since = 0; } }
        else if (n - since > 450) { step = 0; since = n + 500; put(String(jobs.shift())); }
    }
    function draw():Void { // the typing bar
        if (entry == undefined) return; var on1:Boolean = typing; var w:Array = SwlPadWrite.WAYS[host.write.way]; var cmd:Boolean = before.charAt(0) == "/"; where.text = cmd ? "Command" : w[0] == "Whisper" ? "To " + host.write.whom() : w[0]; where.textColor = on1 ? 0xFFD98A : 0x8FA3BD; bar._alpha = on1 ? 100 : 55;
        if (!on1) { entry.text = "Press / to write"; entry.textColor = 0x8FA3BD; return; } entry.textColor = 0xFFFFFF; var s:String = before; var t:String = after; entry.text = s + "|" + t; while (entry.textWidth > entry._width - 8 && (s.length > 1 || t.length)) { if (t.length > s.length / 3) t = t.substr(0, t.length - 1); else s = s.substr(1); entry.text = s + "|" + t; }
    }

    // ---- drawing ----
    function apply():Void {
        var v:Object = Stage["visibleRect"]; var k:Number = SwlPadCfg.num("Chat.Scale") / 100; var w:Number = SwlPadCfg.num("Chat.Width"); var h:Number = SwlPadCfg.num("Chat.Height"); var s:Number = SwlPadCfg.num("Chat.Text"); mc._xscale = mc._yscale = k * 100; mc._x = v.x + SwlPadCfg.num("Chat.X"); mc._y = v.y + v.height + SwlPadCfg.num("Chat.Y") - h * k; mc._visible = wanted() || open;
        if (w == W && h == H && s == size) { redraw(); return; } W = w; H = h; size = s; back.clear(); SwlPadArt.box(back, 0, 0, W, H, 8, 0x05070B, 100); body.removeTextField(); help.mc.removeMovieClip(); bar.clear(); SwlPadArt.box(bar, 8, H - 27, W - 16, 21, 5, 0x000000, 60); where.removeTextField(); entry.removeTextField(); where = SwlPadArt.text(bar, "where", 14, H - 25, 88, 12, "left", true, 0x8FA3BD); entry = SwlPadArt.text(bar, "entry", 104, H - 25, W - 120, 12, "left", false, 0xFFFFFF); draw();
        body = SwlPadArt.text(mc, "bodytext", 16, 5, W - 24, size, "left", false, 0xE6EDF7); body.multiline = true; body.wordWrap = true; body._height = H - 62; help = new SwlPadHint(mc, "help", 8, -20, W - 8, 12, "left", false, 0xDDE6F2); redraw();
    }
    function redraw():Void {
        if (!mc._visible || body == undefined) return; if (tab >= tabs.length) tab = 0; var end:Boolean = !open || body.maxscroll <= 1 || body.scroll >= body.maxscroll; var was:Number = body.scroll; var all:Array = []; var i:Number; for (i = 0; i < lines.length; i++) if (lines[i].w == tabs[tab]) all.push(lines[i]); if (all.length > SHOWN) all = all.slice(all.length - SHOWN);
        var t:String = ""; var at:Array = []; for (i = 0; i < all.length; i++) { at.push(t.length); t += all[i].text + (i + 1 < all.length ? "\n" : ""); } at.push(t.length); body.text = t; for (i = 0; i < all.length; i++) if (at[i + 1] > at[i]) { var f:TextFormat = new TextFormat(); f.color = all[i].col; body.setTextFormat(at[i], at[i + 1], f); }
        body.scroll = end ? body.maxscroll : was;
        for (var c:String in strip) if (typeof(strip[c]) == "movieclip") strip[c].removeMovieClip(); var x:Number = 12; var two:Boolean = open && tabs.length > 1; if (two) { SwlPadArt.key(strip, "from", x, H - 54, "L1"); x += 38; } for (i = 0; i < tabs.length && x < W - (two ? 70 : 40); i++) { var m:MovieClip = SwlPadArt.clip(strip, "tab" + i); m._x = x; m._y = H - 52; var l:TextField = SwlPadArt.text(m, "t", 0, 2, 200, 12, "left", true, i == tab ? 0xFFFFFF : 0x8FA3BD); l.text = tabs[i]; if (i == tab) SwlPadArt.box(m, 0, 20, l.textWidth + 4, 2, 0, 0x5CC8FF, 100); x += l.textWidth + 20; } if (two) SwlPadArt.key(strip, "to", x - 8, H - 54, "R1");
        slide();
    }
    function slide():Void { // the thin bar on the left
        thumb.clear(); if (body.maxscroll <= 1) return; var h:Number = H - 66; var see:Number = Math.max(1, Math.floor(body._height / (size * 1.35))); var t:Number = Math.max(16, h * see / (body.maxscroll + see - 1)); SwlPadArt.box(thumb, 7, 8, 3, h, 1, 0xFFFFFF, 12); SwlPadArt.box(thumb, 7, 8 + (h - t) * (body.scroll - 1) / (body.maxscroll - 1), 3, t, 1, 0xDDE6F2, 85);
    }
    function show(v:Boolean):Void { if (v == open) return; open = v; mc._visible = wanted() || v; help.text = v ? "Up / Down: scroll   Cross: write   Triangle: on-screen keyboard   Circle: done" : ""; if (!v) body.scroll = body.maxscroll; redraw(); }
    function press(b:Number):Void {
        var c:Number = tabs.length; if (b == SwlPadMenu.UP) body.scroll -= 3; else if (b == SwlPadMenu.DOWN) body.scroll += 3; else if (b == SwlPadMenu.SQUARE) body.scroll = body.maxscroll;
        else if ((b == SwlPadMenu.LEFT || b == SwlPadMenu.L1 || b == SwlPadMenu.RIGHT || b == SwlPadMenu.R1) && c > 0) { tab = (tab + (b == SwlPadMenu.LEFT || b == SwlPadMenu.L1 ? c - 1 : 1)) % c; body.scroll = body.maxscroll; body.text = ""; redraw(); }
        else if (b == SwlPadMenu.CROSS) { host.showScreen(0); SwlPadCfg.tap("WRITE"); return; } else if (b == SwlPadMenu.TRIANGLE) { host.showScreen(14); return; } slide();
    }
    function frame():Void {}
    function always():Void { // every frame, open or not
        work(); if (last == undefined) return; if (host.tick % 10 == 4) guard(); if (!mc._visible) return; var lively:Boolean = open || typing || getTimer() - fresh < 12000;
        fade += ((lively ? 100 : SwlPadCfg.num("Chat.Idle")) - fade) * .15; body._alpha = strip._alpha = fade; thumb._alpha = open ? 100 : 40; back._alpha = open ? Math.max(75, SwlPadCfg.num("Chat.Back")) : SwlPadCfg.num("Chat.Back") * fade / 100;
    }
}
