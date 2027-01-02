// The controller before the world (see docs/login.md): marks the choice in the game's own login screen, character list and small dialogs, and presses its buttons. A clip of its own (SwlPadLogin.swf),
// because SwlPadBar is loaded only in the world. Everything without a mark is done with the pointer, which the DLL moves; "front" lines tell it which of the two it is.
// It reads no name, password or text field; only while the director films (SwlPadLoginShoot.as) the names of the characters are replaced by invented ones. A character can be deleted only with the pointer or keyboard in the game's own dialog: here that dialog offers just Cancel, and the DLL sends no Enter.
import com.GameInterface.DialogIF;
import com.GameInterface.DistributedValue;
class SwlPadLogin {
    static var inst:SwlPadLogin; static var LEFT:Number = 2; static var RIGHT:Number = 3; static var OPTIONS:Number = 4; static var CROSS:Number = 12; static var CIRCLE:Number = 13; static var SQUARE:Number = 14;
    static var WINDOWS:Array = ["mainmenu_window", "credits_window", "web_browser", "itemshop_window", "petition_browser", "leaderboards_browser", "facebook_browser"]; // the game's own windows that can lie above these screens
    var root:MovieClip; var busy:Number; var tick:Number; var presses:Number; var link:Number; var told:Number; var toldAt:Number; var tells:Number; var wants:Number; var since:Number;
    var dialogs:Array; var stage:Object; var sel:String; var at:Number; var armed:String; var armedAt:Number; var moved:Number; var mark:MovieClip; var help:MovieClip; var drawn:String; var said:String; var seen:String; var freed:Number; var frees:Number;

    static function main(mc:MovieClip):Void {
        if (mc == undefined) mc = _root;
        mc.onLoad = function() { SwlPadLogin.boot(mc); };
        mc.onUnload = function() { SwlPadLogin.inst.stop(); SwlPadLogin.inst = undefined; };
        mc.onEnterFrame = function() { if (SwlPadLogin.inst == undefined) SwlPadLogin.boot(mc); else SwlPadLogin.inst.frame(); };
    }
    static function boot(mc:MovieClip):Void { if (inst == undefined) { inst = new SwlPadLogin(mc); inst.start(); } }
    static function say(s:String):Void { _global.com.GameInterface.LogBase.Warning("SwlPad", s); }
    function SwlPadLogin(mc:MovieClip) { root = mc; grew = heard = busy = tick = link = tells = since = freed = frees = at = armedAt = moved = 0; told = toldAt = wants = -1; dialogs = []; armed = sel = drawn = said = seen = ""; }
    function start():Void { say("login screens: started, fonts: " + SwlPadArt.chooseFonts(root)); at = getTimer(); DialogIF.SignalShowDialog.Connect(onAsk, this); }
    function stop():Void { DialogIF.SignalShowDialog.Disconnect(onAsk, this); SwlPadLoginShoot.stop(); unwatch(); clear(); SwlPadCreate.leave(); tell(0); }
    function tell(v:Number):Void { told = v; toldAt = getTimer(); say("front " + toldAt + " " + v); } // the time makes every line a new one; the game merges equal ones
    function onAsk(d:DialogIF):Void { dialogs.push(d); if (dialogs.length > 10) dialogs.shift(); }

    // ---- what the game shows ----
    static function alive(m:MovieClip):Boolean { return m != undefined && m._parent != undefined; }
    static function shown(m:MovieClip):Boolean { return alive(m) && m._visible; }
    static var found:Object = {}; static var missed:Object = {};
    static function find(name:String, sign:String):MovieClip { // by name, or by a function only that screen has. What was found is kept, and the search through everything is made only now and then
        if (_root[name][sign] != undefined) return _root[name]; var c:MovieClip = found[name]; if (alive(c) && c[sign] != undefined) return c; if (inst.tick - missed[name] < 10) return undefined;
        for (var k:String in _root) if (typeof(_root[k]) == "movieclip" && _root[k][sign] != undefined) { found[name] = _root[k]; return _root[k]; } missed[name] = inst.tick; return undefined;
    }
    // {name, list:[{id, mc, group, sure, half}], first, back, hint}; no list: this is for the pointer
    function look():Object {
        for (var i:Number = 0; i < WINDOWS.length; i++) if (DistributedValue.GetDValue(WINDOWS[i], false)) return {name:"window"};
        for (var d:Number = 0; d < dialogs.length; d++) { var w:MovieClip = dialogs[d].m_Window; if (shown(w)) return question(dialogs[d]); if (w != undefined && !alive(w)) dialogs.splice(d--, 1); }
        var cc:MovieClip = find("charactercreation", "SlotCreateCharacterSucceded"); if (cc != undefined) return SwlPadCreate.look(cc);
        var g:MovieClip = find("logincharacterselection", "LoginStatusChanged"); if (g == undefined) return {name:"nothing"};
        if (alive(g.m_RenameCharacterDialog)) return {name:"rename", hint:"Sticks: pointer     Cross: click     R1: next field     Names need the keyboard"};
        if (shown(g.m_Dialog)) { var ok:Boolean = g.m_Dialog.m_Button.label == com.Utils.LDBFormat.LDBGetText("GenericGUI", "Ok"); // Cancel is on Circle only: a second Cross while the world loads must not stop that
            return {name:ok ? "message" : "wait", list:[{id:"close", mc:g.m_Dialog.m_Button, group:"nav", key:ok ? 2 : 1}], first:"close", back:"close", hint:ok ? "Cross: close" : "Circle: cancel"}; }
        var c:MovieClip = g.m_CharacterSelection; if (shown(c)) {
            if (hold != undefined) return {name:"shaders", list:[{id:"go", mc:room.go, group:"nav"}], first:"go", back:"stay"};
            if (alive(c.m_FacebookPrompt)) return {name:"facebook"};
            if (alive(c.m_DeleteCharacterDialog)) return {name:"delete", list:[{id:"keep", mc:c.m_DeleteCharacterDialog.m_CancelButton, group:"nav", key:1}], first:"keep", back:"keep", hint:"Circle: keep the character     To delete it, use the pointer: right stick"};
            var L:MovieClip = c.m_CharacterList; var s:MovieClip = L.m_CharacterSelectionScrollingList; var o:Array = [{id:"list", mc:s, group:"list"}];
            add(o, "slot", L.m_BuySlotButton, "panel", "buys a character slot with Aurum"); add(o, "rename", L.m_BuyRenameButton, "panel"); add(o, "delete", L.m_DeleteButton, "panel");
            add(o, "next", c.m_NextButton, "nav"); add(o, "account", c.m_AccountButton, "nav"); add(o, "settings", c.m_SettingsButton, "nav"); add(o, "quit", c.m_LogoutButton, "nav", "leaves the game");
            return {name:"characters", list:o, first:"list", screen:c, bar:c.m_NavigationBar, list_:s, faces:[[newRow(s), 3, true], [c.m_NextButton, 2], [c.m_SettingsButton, 4], [c.m_LogoutButton, 1]], hint:(create(s) ? "Cross: create a character" : "Cross: play     Square: new character") + "     Up / Down: character     Options: settings     Right stick: pointer"};
        }
        var l:MovieClip = g.m_LoginWindow; if (shown(l)) { var b:Array = [];
            add(b, "play", l.m_SteamPlayButton, "nav"); add(b, "login", l.m_LoginButton, "nav"); add(b, "settings", l.m_SteamSettingsButton, "nav"); add(b, "settings2", l.m_SettingsButton, "nav"); add(b, "credits", l.m_SteamCreditsButton, "nav"); add(b, "credits2", l.m_CreditsButton, "nav");
            add(b, "link", l.m_SteamLinkButton, "nav"); add(b, "account", l.m_AccountButton, "nav"); add(b, "quit", l.m_SteamQuitButton, "nav", "leaves the game"); add(b, "quit2", l.m_QuitButton, "nav", "leaves the game");
            if (b.length) return {name:"login", list:b, first:b[0].id, screen:l, bar:l.m_NavigationBar, hint:"Cross: choose     Options: settings     Right stick: pointer"}; }
        return {name:"nothing"};
    }
    static function add(o:Array, id:String, m:MovieClip, group:String, sure:String):Void { if (shown(m) && !m.disabled) o.push({id:id, mc:m, group:group, sure:sure}); }
    static function newOne(s:MovieClip):Number { for (var i:Number = 0; i < s.dataProvider.length; i++) if (s.dataProvider[i].m_CreateCharacter == true) return i; return -1; }
    static function newRow(s:MovieClip):MovieClip { var i:Number = newOne(s); return i < 0 || i == s.selectedIndex ? undefined : s.renderers[i - s.scrollPosition]; }
    static function create(s:MovieClip):Boolean { return s.dataProvider[s.selectedIndex].m_CreateCharacter == true; }
    function question(d:Object):Object { // the same window as in the world: one button clip with one or two halves. Two answers start on the safe one
        var b:Object = _global.Enums.StandardButtons; var one:Boolean = d.m_Buttons == b.e_ButtonsOk || d.m_Buttons == b.e_ButtonsCancel; var w:MovieClip = d.m_Window; var o:Array = one ? [{id:"no", mc:w.m_Button, group:"nav"}] : [{id:"yes", mc:w.m_Button, group:"nav", half:0}, {id:"no", mc:w.m_Button, group:"nav", half:1}];
        return {name:"question " + w._name, list:o, first:"no", back:"esc", window:w, hint:"Cross: answer     Circle: close"};
    }

    // ---- pressing ----
    function target():Object { for (var i:Number = 0; i < stage.list.length; i++) if (stage.list[i].id == sel) return stage.list[i]; return undefined; }
    function press(b:Number):Void {
        var n:Number = getTimer(); if (stage.list == undefined || told != wants || n - at < 400) return; // the press that brought this up must not answer it
        if (stage.page != undefined) { SwlPadCreate.press(b, n - moved < 300); if (b < 4) moved = n; return; }
        if (b < 4) { armed = ""; var quick:Boolean = n - moved < 300; moved = n; go(b == RIGHT ? 1 : b == LEFT ? -1 : 0, b == 1 ? 1 : b == 0 ? -1 : 0, quick); return; }
        if (b == OPTIONS && stage.screen != undefined) { armed = ""; DistributedValue.SetDValue("mainmenu_window", true); return; }
        if (b == SQUARE && stage.list_ != undefined) { var i:Number = newOne(stage.list_); armed = ""; if (i < 0) return; sel = "list"; if (stage.list_.selectedIndex != i) { stage.list_.selectedIndex = i; stage.screen.UpdateSelectedCharacter(i); } act("list"); return; } // as choosing that row and then the game's button
        if (b == CIRCLE && stage.list_ != undefined && armed == "" && sel == "list" && pick("quit")) { armed = "quit"; armedAt = n; return; }
        if (b == CIRCLE) { armed = ""; if (stage.back != undefined) act(stage.back); else sel = stage.first; return; }
        var t:Object = target(); if (b != CROSS || t == undefined || t.key == 1) return; // key 1: Circle does it
        if (t.sure != undefined && (armed != t.id || n - armedAt > 4000)) { armed = t.id; armedAt = n; return; }
        if (t.sure != undefined && n - armedAt < 300) return; armed = ""; act(t.id);
    }
    function act(id:String):Void { // what a click on it does
        var g:MovieClip = find("logincharacterselection", "LoginStatusChanged"); var c:MovieClip = g.m_CharacterSelection; var t:Object = target(); at = getTimer();
        if (id == "go") release(true); else if (id == "stay") drop(); /* back to the list; to play they press again */
        else if (stage.window != undefined) { var e:Object = _global.Enums.StandardButtonID; if (id == "esc") stage.window.SlotESCPressed(); else stage.window.SlotButtonSelected(id == "yes" ? e.e_ButtonIDYes : e.e_ButtonIDNo); }
        else if (id == "close") g.m_Dialog.SlotCancel(); else if (id == "keep") c.m_DeleteCharacterDialog.SlotCancelDelete();
        else if (id == "list") c.SlotButtonSelected(c.m_NextButton); else if (t.group == "panel") t.mc.onRelease(); else stage.screen.SlotButtonSelected(t.mc);
    }
    function go(dx:Number, dy:Number, quick:Boolean):Void {
        var t:Object = target(); if (t == undefined) { sel = stage.first; return; }
        if (t.group == "list") {
            var i:Number = t.mc.selectedIndex + dy; if (dy != 0 && i >= 0 && i < t.mc.dataProvider.length) { t.mc.selectedIndex = i; stage.screen.UpdateSelectedCharacter(i); return; }
            if (dy < 0 || (dy > 0 && quick)) return; // holding it down stops at the last one
            if (dy > 0) pick("next"); else if (pick("slot") || pick("rename")) return; return;
        }
        var from:Object = middle(t); var best:Object; var score:Number = 1e9;
        for (var k:Number = 0; k < stage.list.length; k++) { var o:Object = stage.list[k]; if (o == t || o.group != t.group) continue; var m:Object = middle(o); var a:Number = (m.x - from.x) * dx + (m.y - from.y) * dy; var off:Number = Math.abs((m.x - from.x) * dy) + Math.abs((m.y - from.y) * dx); if (a > 5 && off <= a && a + off * 2 < score) { score = a + off * 2; best = o; } }
        if (best != undefined) sel = best.id; else if (dy < 0) pick("list"); else if (dy > 0 && t.group == "panel" && !quick) pick("next");
    }
    function pick(id:String):Boolean { for (var i:Number = 0; i < stage.list.length; i++) if (stage.list[i].id == id) { sel = id; return true; } return false; }

    // ---- shaders that are still being made, and clothes, weapons and figures that are still being fetched (src/ahead.h) ----
    // The player presses play while Perf still makes shaders: the press waits here, with the progress, until they are done or the player goes on without. The game's button, Enter and a double click all end in one function of
    // its screen, so that one is taken, on this one screen only, and given back when we go. The press goes through later as the game would have done it; nobody is let in who has not pressed. Shaders: no numbers from the DLL, or none that move, and it goes on by itself. Files: only when all are there, else by the button, which is always there.
    static var FEW:Number = 20; static var STUCK:Number = 20000; static var DONE:Number = 3; static var SILENT:Number = 5; static var SAID:Number = 1500 /* ms for "All there" to be read */; static var DEAF:Number = 5000; static var LONG:Number = 300000; static var CALM:Number = 400; // the numbers also vanish when the connection goes: CALM ms with none left, on this screen, and nothing of the game above it
    static var PW:Number = 500; static var UNDER:Number = 64; // how wide the window is, and what lies below its text: the button, the keys and the edge. How high it is, its text says
    var gate:MovieClip; var enters:Function; var hold:Object; var room:MovieClip; var under:MovieClip; var made:Array; var grew:Number; var files:Array; var heard:Number; var kind:Number; // files: {MB here, MB in all, minutes left and 1, how it goes, files here, files in all}; how: 1 they come, 2 nothing comes, 3 all there, 4 no more will come, 5 only a few are left. heard: when the DLL last said anything. kind: what the panel shows, 1 shaders, 2 files, 3 both
    var keys:SwlPadHint;
    function shaders(s:String):Void { heard = getTimer(); if (s == undefined || s == "") { made = files = undefined; return; } var a:Array = s.split(" "); fetched(a.length == 9 ? a.splice(3, 6) : undefined); for (var i:Number = 0; i < 3; i++) { a[i] = parseInt(a[i], 10); if (isNaN(a[i])) { made = undefined; return; } } if (made == undefined || made[0] != a[0] || made[1] != a[1]) grew = getTimer(); made = a[1] > 0 ? a : undefined; }
    function fetched(a:Array):Void { if (a == undefined) { files = undefined; return; } for (var i:Number = 0; i < 6; i++) { a[i] = parseInt(a[i], 10); if (isNaN(a[i])) { files = undefined; return; } } files = a; }
    function open():Number { return made == undefined || getTimer() - grew > STUCK ? 0 : Math.max(0, made[1] - made[0]); }
    function watch():Void {
        var c:MovieClip = find("logincharacterselection", "LoginStatusChanged").m_CharacterSelection; if (alive(c) && c.swlpadgate == undefined && typeof(c.NextButtonEventHandler) == "function") { drop(); var self:SwlPadLogin = this; gate = c; enters = c.NextButtonEventHandler; c.swlpadgate = true; c.NextButtonEventHandler = function() { self.enter(); }; }
        if (hold == undefined) return; if (!shown(gate) || gate.m_SelectedCharacterId != hold.who) { drop(); return; } if (!Key.isDown(Key.ENTER)) hold.up = true;
        if (files != undefined) hold.files = true; var f:String = face(); if (f != hold.face) panel(f); progress(); if (stage.name != "shaders") { hold.none = undefined; return; }
        if (f.charAt(0) != "0" && hold.phase != DONE) hold.none = undefined; else if (hold.none == undefined) hold.none = getTimer(); else if (getTimer() - hold.none >= (hold.files ? SAID : CALM)) release(false);
    }
    // What the window says: which bars, how the files stand, and whether it offers more plainly to play now. By itself it lets the press through only when all files are there; whatever else happens to them, the button decides
    function face():String { var n:Number = open() > 0 ? 1 : 0; hold.phase = 0; if (hold.files) { var p:Number = files == undefined || getTimer() - heard > DEAF ? SILENT : files[3] == 5 ? 1 : files[3]; if (p != DONE) n += 2; else if (n == 0) hold.phase = DONE; if (p != DONE) hold.phase = p; } var t:Number = files[2] - 1; if (getTimer() - hold.at >= LONG || (hold.phase == 1 && t > 10)) hold.plain = true; return n + " " + hold.phase + " " + (hold.plain == true); }
    function unwatch():Void { drop(); if (gate.swlpadgate) { delete gate.NextButtonEventHandler; delete gate.swlpadgate; } gate = undefined; }
    function enter():Void { // the game's own way in, whoever pressed
        if (hold != undefined) { if (hold.up && getTimer() - hold.at >= 400) release(true); return; } var s:MovieClip = gate.m_CharacterList.m_CharacterSelectionScrollingList; // Enter a second time: without waiting. Not while it is still held down from the first
        var more:Boolean = files[3] == 1 || files[3] == 2; if (_global.swlpadgo || (open() < FEW && !more) || create(s) || !(gate.m_SelectedCharacterId != 0)) { enters.call(gate); return; }
        hold = {who:gate.m_SelectedCharacterId, at:getTimer(), files:more}; say("data " + hold.at + " shaderwait=1"); say("login screens: waits for shaders, " + open() + " left" + (more ? ", and files, " + (files[5] - files[4]) + " left" : "")); panel(face()); progress();
    }
    function release(skip:Boolean):Void { if (hold == undefined) return; say("login screens: goes on, " + (skip ? "without waiting" : "all done") + ", after " + Math.round((getTimer() - hold.at) / 1000) + " s"); drop(); if (skip) _global.swlpadgo = true; enters.call(gate); } // who has skipped it once is not asked again
    function drop():Void { if (hold == undefined) return; hold = undefined; room.removeMovieClip(); under.removeMovieClip(); room = under = undefined; say("data " + getTimer() + " shaderwait=0"); }
    static function thousands(n:Number):String { var s:String = String(n); return s.length > 3 ? s.substr(0, s.length - 3) + "," + s.substr(-3) : s; }
    static function about(n:Number):String { return !(n > 0) ? "" : n < 90 ? "about " + Math.ceil(n / 5) * 5 + " s" : "about " + Math.ceil(n / 60) + " min"; }
    function panel(f:String):Void {
        if (hold.phase != hold.was && hold.files) say("login screens: the files " + ["are there", "come", "stand still", "are all there", "end here", "say nothing"][hold.phase]); hold.was = hold.phase; hold.face = f; under.removeMovieClip(); room.removeMovieClip(); kind = Number(f.charAt(0)); var two:Boolean = kind == 3; var p:Number = hold.phase;
        var self:SwlPadLogin = this; var v:Object = Stage["visibleRect"]; under = root.createEmptyMovieClip("swlpadunder", 11); SwlPadArt.box(under, v.x, v.y, v.width, v.height, 0, SwlPadArt.GROUND, 45); under.useHandCursor = false; under.onPress = function() {}; // the game's buttons beneath get no clicks
        var name:String = p == 2 ? "Connection lost" : p == 4 ? "No more files come now" : p == SILENT ? "No news of the files" : p == DONE ? "All there, here we go" : kind == 1 ? "Preparing shaders" : two ? "Preparing the game" : "Fetching clothes, weapons and figures";
        var y:Number = two ? 135 : 93; var after:String = "The files that are still missing come the next time you are here.";
        var s:String = p == 2 ? "Play now, or wait until it is back: then it goes on from here. You do not enter the world by yourself before all is there. " + after : p == 4 ? "Play now: you do not enter the world by yourself this time. " + after : p == SILENT ? "How far they are cannot be seen at the moment. Play now, or wait a little. " + after : p == DONE ? "You enter the world now."
            : kind == 1 ? "Your press on play waits here. When it is done you enter the world by yourself. If you go on now, the picture can stop for a moment now and then, until all are made."
            : hold.plain ? "This takes a while, and you can just as well play now. " + after + " If you wait, you enter the world by yourself when all is there." : "Your press on play waits here. When all is there you enter the world by yourself. If you go on now, the picture can stop for a moment now and then. " + after;
        room = root.createEmptyMovieClip("swlpadroom", 12); SwlPadArt.fit(room, PW, 260); var w:TextField = why(y, s, 900); var tall:Number = Math.ceil(w.textHeight); w.removeTextField(); // measured at the size it is seen at: the game's letters stand in other lines at another one
        var h:Number = y + tall + 12 + (p == DONE ? 8 : UNDER); SwlPadArt.fit(room, PW, h); SwlPadArt.panel(room, PW, h, name); if (kind == 1 || two) row("", 50); if (kind > 1 || p == DONE) row("f", two ? 92 : 50); why(y, s)._height = tall + 14; /* the game leaves out a line that has not all its room */ y += tall + 12;
        if (p == DONE) { keys = undefined; return; } var now:Boolean = p > 1 || hold.plain; var g:MovieClip = SwlPadArt.button(room, "go", (PW - 250) / 2, y, 250, 28, now ? "Play now" : "Go on without waiting"); g.onRollOver = function() { this.hot._visible = true; }; g.onRollOut = g.onReleaseOutside = function() { this.hot._visible = false; }; g.onRelease = function() { self.release(true); }; if (now) SwlPadArt.ring(g, 0, 0, 250, 28, 3, 2, SwlPadArt.GOLD, 100);
        keys = SwlPadHint.line(room, "keys", 22, y + 34, PW - 44, 13, "center", false, SwlPadArt.SOFT, "");
    }
    function why(y:Number, s:String, depth:Number):TextField { var w:TextField = SwlPadArt.text(room, "why", 22, y, PW - 44, 13, "left", false, SwlPadArt.SOFT, depth); w.multiline = w.wordWrap = true; w._height = 400; w.text = s; return w; }
    function row(k:String, y:Number):Void { SwlPadArt.text(room, "n" + k, 22, y, 316, 15, "left", true, SwlPadArt.TEXT); SwlPadArt.text(room, "t" + k, PW - 162, y, 140, 15, "right", false, SwlPadArt.SOFT); SwlPadArt.box(room, 22, y + 28, PW - 44, 6, 3, SwlPadArt.TRACK, 100); var b:MovieClip = SwlPadArt.clip(room, "bar" + k); b._x = 22; b._y = y + 28; SwlPadArt.box(b, 0, 0, PW - 44, 6, 0, SwlPadArt.TEXT, 100); b._xscale = 0; }
    function told_(k:String, s:String, t:String, part:Number):Void { if (room["n" + k].text != s) SwlPadArt.label(room["n" + k], s); if (room["t" + k].text != t) SwlPadArt.label(room["t" + k], t); room["bar" + k]._xscale = 100 * part; }
    function progress():Void {
        if (kind != 2 && made != undefined) { var t:String = about(made[2]); told_("", (kind == 3 ? "Shaders: " : "") + thousands(made[0]) + " of " + thousands(made[1]), t == "" ? "" : t + " left", made[0] / made[1]); }
        if (kind != 1 && files != undefined) { var m:Number = files[2] - 1; told_("f", kind == 3 ? "Clothes and weapons: " + thousands(files[0]) + " of " + thousands(files[1]) + " MB" : thousands(files[4]) + " of " + thousands(files[5]) + " files, " + thousands(files[0]) + " of " + thousands(files[1]) + " MB", hold.phase > 1 || m < 0 ? "" : m == 0 ? "under a minute left" : "about " + m + " min left", hold.phase == DONE ? 1 : files[0] / files[1]); }
        var what:String = hold.phase > 1 || hold.plain ? "play now" : "go on without waiting"; if (keys != undefined) keys.text = link == 0 ? "Enter: " + what : "Cross: " + what + "     Circle: back to the characters";
    }

    // ---- drawing, above the game's screen ----
    function onto():MovieClip { return stage.window != undefined ? stage.window : root; } // the game's questions lie above every other clip, so their mark goes into their window
    function area(t:Object):Object {
        var m:MovieClip = t.mc; if (t.id == "list") { var r:MovieClip = m.renderers[m.selectedIndex - m.scrollPosition]; if (shown(r)) m = r; } else if (m.m_Background != undefined) m = m.m_Background;
        var b:Object = m.getBounds(onto()); if (b == undefined || !(b.xMax - b.xMin > 4) || b.xMin > 100000) return undefined; var w:Number = b.xMax - b.xMin; if (t.half != undefined) { w /= 2; b.xMin += t.half * w; } return {x:b.xMin, y:b.yMin, w:w, h:b.yMax - b.yMin};
    }
    function middle(t:Object):Object { var a:Object = area(t); return {x:a.x + a.w / 2, y:a.y + a.h / 2}; }
    function clear():Void { mark.removeMovieClip(); mark = undefined; help.removeMovieClip(); help = undefined; drawn = said = ""; }
    function redraw():Void {
        if (stage.page != undefined) { if (mark != undefined || help != undefined) clear(); SwlPadCreate.draw(told == 5 ? link : 0); return; } SwlPadCreate.leave();
        var t:Object = link == 2 && told == 1 ? target() : undefined; var a:Object = t == undefined ? undefined : area(t); var s:String = a == undefined ? "" : [Math.round(a.x), Math.round(a.y), Math.round(a.w), Math.round(a.h), t.key, armed, stage.name, stage.faces[0][0]._y, stage.faces[0][0] == undefined].join(" ");
        if (s != drawn || (s != "" && !alive(mark))) { drawn = s; mark.removeMovieClip(); mark = undefined; if (s != "") { var p:MovieClip = onto(); mark = p.createEmptyMovieClip("swlpadmark", p == root ? 14 : p.getNextHighestDepth()); mark._x = a.x; mark._y = a.y; if (t.id != "list") { SwlPadArt.box(mark, 2, 2, a.w - 4, a.h - 4, 4, armed == t.id ? SwlPadArt.GOLD : SwlPadArt.LINE, armed == t.id ? 28 : 14); SwlPadArt.ring(mark, 2, 2, a.w - 4, a.h - 4, 4, 4, SwlPadArt.GROUND, 45); SwlPadArt.ring(mark, 2, 2, a.w - 4, a.h - 4, 4, 2, SwlPadArt.GOLD, 100); } // the same as in the world; the game lights the chosen character itself
            var g:MovieClip = mark.createEmptyMovieClip("g", 1); g._x = t.id == "list" ? a.w - 18 : a.w < 130 ? 2 : 18; g._y = a.h / 2; SwlPadArt.box(g, -9, -9, 18, 18, 9, SwlPadArt.GROUND, 92); SwlPadArt.glyph(SwlPadArt.clip(g, "x"), true, t.key == 1 ? 1 : 2, 1.2);
            for (var f:Number = 0; f < stage.faces.length; f++) { var F:Array = stage.faces[f]; if (!shown(F[0]) || F[0].disabled) continue; var q:Object = area({mc:F[0]}); if (q == undefined || (t.id != "list" && F[0] == t.mc) || (F[1] == 2 && t.id != "list")) continue; var c:MovieClip = SwlPadArt.clip(mark, "k" + f); c._x = (F[2] ? q.x + q.w - 18 : q.x + 16) - a.x; c._y = q.y + q.h / 2 - a.y; // on the game's own buttons, which button presses them
                SwlPadArt.box(c, -9, -9, 18, 18, 9, SwlPadArt.GROUND, 92); if (F[1] == 4) SwlPadHint.line(c, "o", -9, -11, 20, 13, "center", false, SwlPadArt.TEXT, "Options"); else SwlPadArt.glyph(SwlPadArt.clip(c, "g"), true, F[1], 1.2); } } }
        var way:String = stage.list != undefined && link == 1 ? "Cross: click     Circle: back     D-pad: choose without the pointer" : stage.hint; var h:String = link == 0 || stage.hint == undefined || (stage.list == undefined && getTimer() - at > 15000) ? "" : armed != "" && t != undefined ? "Cross again: " + t.sure + "     Circle: no" : way; var v:Object = Stage["visibleRect"];
        var b:Object = stage.bar == undefined || !shown(stage.bar) ? undefined : stage.bar.getBounds(root); var y:Number = stage.list == undefined ? v.y + 8 : (b == undefined || !(b.yMin > v.y + v.height / 2 && b.yMin < v.y + v.height) ? v.y + v.height - 60 : b.yMin) - 36; if (stage.list == undefined && h != "") h += " ";
        if (h + Math.round(y) == said) return; said = h + Math.round(y); help.removeMovieClip(); help = undefined; if (h == "") return;
        help = root.createEmptyMovieClip("help", 46); var W:Number = Math.min(860, v.width - 40); help._x = v.x + (v.width - W) / 2; help._y = y; SwlPadArt.glass(help, 0, 0, W, 28, 6, SwlPadArt.CLEAR); if (armed != "") { var gold:MovieClip = SwlPadArt.fade(help, 0, 0, W, 28, false, [SwlPadArt.GOLD, SwlPadArt.GOLD], [46, 14], [0, 255]); SwlPadArt.path(gold, 0, 0, W, 28, 6); gold.endFill(); } SwlPadHint.line(help, "t", 10, 2, W - 20, 14, "center", false, SwlPadArt.TEXT, h);
    }

    // ---- the DLL ----
    var line:XML;
    function poll():Void {
        if (busy > 0 && tick - busy < 60) return; if (line == undefined || busy > 0) { var x:XML = new XML(); var self:SwlPadLogin = this; line = x; x.onLoad = function(ok:Boolean) { if (x != self.line) return; self.busy = 0; if (ok) self.onState(x.firstChild.attributes); }; } // one object for all, see SwlPadBar.poll
        busy = tick; line.load("SwlPad/state.xml");
    }
    var letters:Boolean; // what is drawn now, see SwlPadHint
    function onState(a:Object):Void { // see SwlPadBar.onState: old presses are never replayed
        if (a.k == undefined || a.k.length != 16) return; SwlPadHint.pads(a.b); if (letters != SwlPadHint.xbox) { letters = SwlPadHint.xbox; clear(); SwlPadCreate.clear(); SwlPadHint.repaint(root); } shaders(a.x); var l:Number = parseInt(a.l, 10); link = isNaN(l) ? 0 : l; if (link > 0) tells = 0; SwlPadCreate.stick(a.z, link == 2 && told == 5); SwlPadLoginShoot.told(parseInt(a.e, 10));
        var n:Number = parseInt(a.n, 10); if (presses != undefined && n > presses) { var c:Number = Math.min(8, n - presses); for (var i:Number = 8 - c; i < 8; i++) { var k:Number = parseInt(a.k.substr(i * 2, 2), 10); if (k >= SwlPadLoginShoot.MARK) SwlPadLoginShoot.order(this, k, n - 7 + i); else if (link > 0) press(k); } } presses = n;
    }
    // Character creation counts as being in play, and the client may begin to aim there: no pointer, nothing can be clicked, not even Back. The game's own barber shop leaves the aim the same way.
    function free():Void {
        var CB:Object = com.GameInterface.Game.CharacterBase; var n:Number = getTimer(); if (n - freed < 300 || find("charactercreation", "SlotCreateCharacterSucceded") == undefined || CB.IsInReticuleMode() != true) return;
        freed = n; frees++; CB.ExitReticuleMode(); if (frees < 8) say("login screens: the game was aiming in character creation, pointer asked for" + (CB.IsInReticuleMode() == true ? ", still aiming" : ""));
    }
    function frame():Void {
        if (SwlPadArt.fades.length > 0) SwlPadArt.fade_();
        tick++; watch(); var s:Object = look(); var n:Number = getTimer(); if (stage == undefined || s.name != stage.name) { stage = s; at = n; armed = ""; sel = s.first == undefined ? "" : s.first; } else { stage = s; if (s.list != undefined && target() == undefined) { sel = s.first; armed = ""; } }
        if (armed != "" && n - armedAt > 4000) armed = "";
        var what:String = s.window == undefined ? s.name : "question"; if (what != seen) { seen = what; say("login screens: sees " + what); }
        var w:Number = what == "nothing" ? 4 : s.list == undefined ? 2 : s.page != undefined ? 5 : 1; if (w != wants) { wants = w; since = tick; } // for two frames, as the game swaps its windows
        if ((w != told && tick - since >= 2) || (link == 0 && tells < 5 && n - toldAt > 3000)) { if (w == told) tells++; tell(w); } // the DLL may have started after us
        if (s.page != undefined) SwlPadCreate.frame(); free(); poll(); redraw(); SwlPadLoginShoot.frame(this);
    }
}
