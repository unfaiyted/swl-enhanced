// What is left of our UI while somebody plays with the game's own controls (Mode=2, docs/native.md): chat commands, the lines of addons, what addons want to know, a small button for the mouse, and the settings it opens.
// With our hotbars for mouse and keyboard, on trial (Mode=1, or Mode=2 with extra ones), it does the same, and loads SwlPadDesk beside itself.
// A clip of its own (SwlPadSmall.swf). It is loaded instead of SwlPadBar, changes nothing of the game, and hides nothing.
import com.GameInterface.DistributedValue;
import com.GameInterface.QuestsBase;
import com.GameInterface.Game.Character;
class SwlPadSmall {
    static var inst:SwlPadSmall; static var left:Boolean; static var hidden:Boolean; static var was:Boolean; /* by a cutscene; and whether we have done what belongs to it */ static var seq:Number = 0;
    static var HELP:Object = {pad:"these settings", padsettings:"these settings", padaddons:"the addons", padmode:"play with the controller", padsetup:"how do you want to play?", padhelp:"this list", padfollow:"follow the friend you have chosen, or the nearest of your group; stop: end it", padhud:"", padtarget:"", padchat:"", padecho:""}; // our own commands; "": does nothing here
    var root:MovieClip; var page:SwlPadSmallPage; var pad:SwlPadSmallPad; var button:SwlPadSmallButton; var setup:SwlPadSmallSetup; var trail:SwlPadSmallFollow; var number:DistributedValue; var tick:Number; var cfg:String; var busy:Number; var line:XML; var told:Number; var waits:Number; var last:Object; var again:Number; var began:Number; var warned:Boolean;
    var values:Object; var addons:Array; var list:Array; // of bar.xml: settings; [{key, title, main, kind, def, low, high, step, runs, about}]; [{name, help}]

    static function main(mc:MovieClip):Void {
        if (mc == undefined) mc = _root; left = false; // the class may be the one of an earlier time: the game keeps them
        mc.onLoad = function() { SwlPadSmall.boot(mc); };
        mc.onUnload = function() { SwlPadSmall.inst.stop(); SwlPadSmall.inst = undefined; }; hidden = was = false; mc.OnModuleDeactivated = function() { SwlPadSmall.hidden = true; }; mc.OnModuleActivated = function() { SwlPadSmall.hidden = false; }; // called by the client, as our large interface does
        mc.onEnterFrame = function() { if (SwlPadSmall.inst == undefined) SwlPadSmall.boot(mc); else SwlPadSmall.inst.frame(); };
    }
    static function boot(mc:MovieClip):Void { if (inst == undefined && !left) { inst = new SwlPadSmall(mc); inst.start(); } }
    static function say(s:String):Void { _global.com.GameInterface.LogBase.Warning("SwlPad", s); }
    static function send(what:String, s:String):Void { seq++; say(what + " " + seq + " " + s); } // the number makes every line a new one
    static function front(v:Number):Void { say("front " + getTimer() + " " + v); } // where the game is, see front.h
    static function print(s:String):Void { _global.com.GameInterface.UtilsBase.PrintChatText(s); }

    function SwlPadSmall(mc:MovieClip) { root = mc; tick = busy = waits = again = 0; cfg = ""; values = {}; addons = []; list = []; last = {}; }
    function start():Void {
        front(0); say("small: started, fonts: " + SwlPadArt.chooseFonts(root)); pad = new SwlPadSmallPad(); button = new SwlPadSmallButton(root.createEmptyMovieClip("button", 5), this); page = new SwlPadSmallPage(root.createEmptyMovieClip("page", 10), this); setup = new SwlPadSmallSetup(root.createEmptyMovieClip("setup", 12), this); trail = new SwlPadSmallFollow(this);
        number = DistributedValue.Create("SwlPadCommand"); if (Number(number.GetValue()) > 0) number.SetValue(0); number.SignalChanged.Connect(typed, this); read();
    }
    function stop():Void { front(3); trail.stop(); number.SignalChanged.Disconnect(typed, this); page.shut(); setup.shut(); button.shut(); }

    // ---- settings ----
    function read():Void {
        var x:XML = new XML(); x.ignoreWhite = true; var self:SwlPadSmall = this; x.onLoad = function(ok:Boolean) { if (SwlPadSmall.inst == self && ok) self.load(x); }; x.load("SwlPad/bar.xml");
    }
    function load(x:XML):Void {
        var r:XMLNode = x.firstChild; while (r != null && r.nodeName != "Config") r = r.nextSibling; if (r == null) return; var v:Object = {}; addons = []; list = []; last = {};
        for (var c:XMLNode = r.firstChild; c != null; c = c.nextSibling) { var t:Object = c.attributes;
            if (t.k != undefined) { v[t.k] = String(t.v); if (t.t != undefined) addons.push({key:t.k, title:t.t, main:t.y == undefined, kind:t.y == undefined ? "b" : t.y, def:t.y == undefined ? 0 : Number(t.d), low:Number(t.a), high:Number(t.b), step:Number(t.s), runs:Number(t.r), about:t.i}); } else if (t.n != undefined) list.push({name:t.n, help:t.h}); }
        values = v; if (num("Settings.Mode", 0) != 2 && num("Settings.Mode", 0) != 1) { leave(); return; } bars(hotbarWay() > 0); button.config(); page.config(); setup.config();
        var o:Array = []; for (var i:Number = 0; i < addons.length; i++) if (addons[i].runs == 3 && num(addons[i].key, 0) != 0) o.push(addons[i].title); if (o.length && !warned) { warned = true; print("The game ended early twice in a row, so these addons stay off: " + o.join(", ") + ". /pad turns them on again."); }
    }
    function turnOn(key:String):Void { for (var i:Number = 0; i < addons.length; i++) if (addons[i].key == key) addons[i].runs = 1; change(key, "1"); } // kept off by the DLL, and wanted all the same
    // Our hotbars for mouse and keyboard, on trial (docs/styles.md): a clip of its own beside this one, only there while that style is chosen
    function trial():Boolean { return hotbarWay() == 1; }
    function hotbarWay(to:Number):Number { // the one place that knows and switches the two ways: 1 instead of the game's bar, 2 extra ones beside it, 0 none. As SwlPadDesk.wayOf and go, also in the order: after each line it is one of the ways that were meant
        var m:Number = num("Settings.Mode", 0); var now:Number = num("Settings.HotbarTrial", 0) != 1 ? 0 : m == 1 ? 1 : m == 2 && num("Style1.Extra", 0) == 1 ? 2 : 0; if (to == undefined || (to == now && !(to == 0 && m == 1))) return now;
        if (to == 1) { change("Settings.HotbarTrial", "1"); change("Settings.Mode", "1"); change("Style1.Extra", "0"); } else { if (to == 2) change("Settings.HotbarTrial", "1"); change("Style1.Extra", to == 2 ? "1" : "0"); change("Settings.Mode", "2"); } bars(to > 0); return to;
    }
    function bars(v:Boolean):Void { var now = DistributedValue.GetDValue("SwlPadDesk"); if (v && now == undefined) { if (!unknown) print("The hotbars for mouse and keyboard: restart the game once, as they are new. Until then everything is the game's own."); unknown = true; return; } if (now != undefined && (now == true) != v) DistributedValue.SetDValue("SwlPadDesk", v); } var unknown:Boolean;
    function style(v:Boolean):Void { if (setup.open) setup.shut(); setup.settle(); page.shut(); hotbarWay(v ? 1 : 0); if (!(v && unknown)) print(v ? "Our hotbars for mouse and keyboard, on trial. Their settings: /pad, \"Hotbars and keys\". /padmode game goes back." : "These are the game's own controls again."); }
    function hotbars():Void { page.shut(); DistributedValue.SetDValue("SwlPadDeskDo", "page"); }
    function num(key:String, def:Number):Number { var n:Number = Number(values[key]); return values[key] == undefined || isNaN(n) ? def : n; }
    function change(key:String, v:String):Void { values[key] = v; waits = getTimer() + 1500; send("set", key + "=" + v); if (key == "HUD.MouseButton") button.config(); if (key == "Settings.HotbarTrial" && v == "0" && num("Settings.Mode", 0) == 1) style(false); if (key == "Settings.HotbarTrial" && v == "0" && num("Style1.Extra", 0) == 1) change("Style1.Extra", "0"); if (key == "Style1.Extra" && v == "1" && num("Settings.HotbarTrial", 0) != 1) { if (num("Settings.Mode", 0) == 1) change("Settings.Mode", "2"); /* ended in the file: or it would be the other way */ change("Settings.HotbarTrial", "1"); } if (key == "Style1.Extra") bars(hotbarWay() > 0); page.redraw(); }
    function settings():Array { // the rows of the first page
        var self:SwlPadSmall = this; var o:Array = [{key:"mode", name:"Controls: the game's own", about:"For playing with a controller: our hotbar, windows, chat and quest list, and the buttons of the pad. Your own settings of the game are noted before, and come back when you switch again.", kind:"go", word:"Use a controller", go:function() { self.controller(); }},
            {key:"HUD.MouseButton", name:"The small button on the screen", about:"The quickest way to these settings: a small dark button at the top of the screen. Hold Alt for the pointer. Drag it to another place. Without it: /pad in the chat.", kind:"b", def:1}, {key:"Settings.Notices", name:"Say when something was updated", about:"So that you know when SWL Enhanced has changed: a line at the top of the screen when a part of it or an addon was updated.", kind:"b", def:1}, {key:"Settings.SmoothUI", name:"Less stutter: clean up while standing still", about:"Against hitches while you play. The game regularly cleans up the memory of its windows, and stands still for a moment while it does. This waits until you do nothing.", kind:"b", def:1},
            {key:"Settings.Updates", name:"Look for a newer version at every start", about:(values["About.version"] == undefined ? "" : "You have version " + values["About.version"] + ". ") + "So that you do not miss one. Our panel in the game's launcher asks GitHub and says when there is one. Nothing about you is sent, and it installs nothing.", kind:"b", def:1}, {key:"Settings.AutoUpdate", name:"Install new versions automatically", about:"So that you always have the newest one without doing anything. It is installed while the game's launcher is open, checked like with the button, and the launcher says so. You can start the game at any time; then it is tried the next time. Needs the setting above.", kind:"b", def:0}, {key:"Settings.TestVersions", name:"Test versions too", about:"If you want to try new things early, and do not mind mistakes in them. Also says when there is a version for trying out. The installer goes by this, too.", kind:"b", def:0}, {key:"Settings.LauncherNews", name:"Show Funcom's news in the launcher", about:"The launcher opens with a page of news that is years old. Off, that page is closed and you see only what you need to start. The launcher's button Patch notes still opens it.", kind:"b", def:0},
            {key:"Settings.HotbarTrial", name:"On trial: hotbars for mouse and keyboard", about:"Not finished, and not tried enough yet. One to five hotbars of ours instead of the game's ability bar, each with its own shape, place and keys. This only makes them ready to be chosen; switched off, everything is the game's own again at once.", kind:"b", def:0}];
        if (num("Settings.HotbarTrial", 0) != 0) { var on_:Boolean = trial(); o.push({key:"hotbar", name:on_ ? "Back to the game's own controls" : "Try the hotbars now", about:"Your bags, map, quests and chat stay the game's own. The keys 1 to = are the first hotbar, Alt with them the second. Nothing is changed in the game's list of keys, so without us, or after a crash, everything is as before.", kind:"go", word:on_ ? "End the trial" : "Try them", go:function() { self.style(!self.trial()); }}); } if (!trial()) o.push({key:"Style1.Extra", name:"On trial: extra hotbars, the game's bar stays", about:"One to five hotbars of ours for what the game's bar has no place for: mounts, pets, items, emotes. They begin empty. The game's bar stays as it is, and so do all keys until you give one to a slot of ours. Without a key you click a slot: hold Alt for the pointer.", kind:"b", def:0}); if (hotbarWay() > 0) o.push({key:"hotbars", name:"Hotbars and keys", about:"How many there are, their shape, place, size and keys, and what is in them.", kind:"go", word:"Open", go:function() { self.hotbars(); }});
        return o;
    }
    function entries():Array { var self:SwlPadSmall = this; var o:Array = [{name:"Addons", go:function() { self.page.show("addons"); }}, {name:"Settings", go:function() { self.page.show("settings"); }}, {name:"How do you want to play?", go:function() { self.setup.show(); }}, {name:"Help", go:function() { self.help(); }}]; if (hotbarWay() > 0) o.unshift({name:"Hotbars and keys", go:function() { self.hotbars(); }}); return o; } // of the button's list
    function help():Void { for (var i:Number = 0; i < list.length; i++) { var h:String = HELP[list[i].name] != undefined ? HELP[list[i].name] : list[i].help; if (h != "" && h != undefined) print("/" + list[i].name + "  " + h); } }

    // ---- the other UI ----
    function controller():Void { print("The controller plays now. /padmode goes back to the game's own controls."); setup.settle(); change("Settings.Mode", "0"); leave(); }
    function leave():Void { // see SwlPadMode. The last line may be the last thing this clip does
        say("small: the large UI takes over"); left = true; stop(); inst = undefined; bars(false); DistributedValue.SetDValue("SwlPadBar", true); DistributedValue.SetDValue("SwlPadSmall", false);
    }

    // ---- chat commands, as in SwlPadChat ----
    static function words():String {
        var all:String = String(DistributedValue.GetDValue("SwlPadArgs", "")); if (all == "none") return ""; var a:Array = all.split(" "); var o:Array = []; for (var i:Number = 0; i < a.length; i++) if (a[i] != "" && a[i].charAt(0) != "%" && a[i] != "undefined") o.push(a[i]); return o.join(" ");
    }
    function typed():Void {
        var n:Number = Number(number.GetValue()); if (!(n > 0) || hidden) return; var w:String = words(); number.SetValue(0); DistributedValue.SetDValue("SwlPadArgs", "none"); say("small: command " + n);
        if (n >= 100) { send("command", n + " " + w); return; } if (n == 8) return; if (n == 1 && w != "") { var a:Object = {settings:2, addons:4, help:6, mode:9, setup:10}; n = a[w.toLowerCase()]; if (n == undefined) n = 3; else w = ""; }
        if (n == 1 || n == 2 || n == 4) { if (page.open) page.shut(); else page.show(n == 4 ? "addons" : "settings"); } else if (n == 9) { w = w.toLowerCase(); if (w == "game" || w == "native") { if (hotbarWay() > 0) style(false); else print("These are the game's own controls."); } else if (w == "hotbar") { if (hotbarWay() > 0) hotbars(); else if (num("Settings.HotbarTrial", 0) != 0) style(true); else print("The hotbars for mouse and keyboard are on trial. To choose them, first switch them on in the settings: /pad"); } else controller(); }
        else if (n == 6) help(); else if (n == 10) { if (setup.open) setup.shut(); else setup.show(); }
        else print("That is only there with the controller. /padmode switches to it.");
    }

    // ---- lines of the DLL ----
    function poll():Void { // one object for all questions, see SwlPadBar.poll
        if (busy > 0 && tick - busy < 90) return; if (line == undefined || busy > 0) { var x:XML = new XML(); var self:SwlPadSmall = this; line = x; x.onLoad = function(ok:Boolean) { if (x != self.line || SwlPadSmall.inst != self) return; self.busy = 0; if (ok) self.heard(x.firstChild.attributes); }; }
        busy = tick; line.load("SwlPad/state.xml");
    }
    function heard(a:Object):Void {
        if (a.k == undefined || a.k.length != 16) return; if (SwlPadHint.pads(a.b)) SwlPadHint.repaint(root); pad.heard(a); if (a.c != cfg && getTimer() > waits) { if (cfg != "") read(); cfg = a.c; } var n:Number = parseInt(a.o, 10); if (isNaN(n) || n == told) return; var from:Number = told; told = n; if (from == undefined || n < from) return;
        var x:XML = new XML(); x.ignoreWhite = true; x.onLoad = function(ok:Boolean) { if (ok) for (var c:XMLNode = x.firstChild.firstChild; c != null; c = c.nextSibling) { var i:Number = parseInt(c.attributes.n, 10); var s:String = c.attributes.t; if (!(i > from && i <= n)) continue; if (c.nodeName == "D") SwlPadSmallDev.run(SwlPadSmall.inst, parseInt(c.attributes.i, 10), String(c.attributes.c)); else if (s.substr(0, 9) == "[follow] ") SwlPadSmall.inst.trail.told(s.substr(9).split(" ")); else SwlPadSmall.print(s); } }; x.load("SwlPad/say.xml");
    }

    // ---- what addons want to know, as in SwlPadData ----
    function wanted():Boolean { for (var i:Number = 0; i < addons.length; i++) { var k:String = addons[i].key; if (addons[i].main && k != "Addons.stage" && k != "Addons.rumble" && num(k, 0) != 0) return true; } return false; }
    function data(k:String, v:Object):Void { var s:String = v == undefined || (typeof v == "number" && isNaN(Number(v))) ? "" : String(v).split("\n").join(" ").substr(0, 100); if (last[k] === s) return; last[k] = s; send("data", k + "=" + s); }
    function person(p:String, c:Character):Void { var S:Object = _global.Enums.Stat; var any:Boolean = c != undefined; data(p + "name", any ? c.GetName() : ""); data(p + "level", any ? c.GetStat(S.e_Level, 2) : ""); data(p + "health", any ? Math.round(c.GetStat(S.e_Health, 2)) : ""); data(p + "healthmax", any ? Math.round(c.GetStat(S.e_Life, 2)) : ""); }
    var place:Number; var zone:String; var asked:Number; var from:Number; var mission:String; var due:Number; // names that were asked for, and when
    function tell():Void {
        var all:Boolean = wanted(); var dev:Boolean = num("Addons.stage", 0) != 0 && num("Addon.stage.Commands", 0) != 0; if (!all && !dev) { last = {}; return; } var n:Number = getTimer(); if (n - again > 20000) { again = n; last = {}; }
        if (dev) { var w:String = SwlPadTheirs.open(); data("window", w == "" ? "none" : w); }
        var c:Character = Character.GetClientCharacter(); var lv:Number = _global.Enums.Stat.e_Level; if (c == undefined || (lv != undefined && !(c.GetStat(lv, 2) > 0))) return; // between two servers it is gone, see SwlPadBar.gone
        data("combat", c.IsInCombat() ? 1 : 0); if (all) { person("", c); if (trail.ready()) data("fallen", trail.fallen()); var id = c.GetOffensiveTarget(); person("target", id == undefined || id.IsNull() ? undefined : Character.GetCharacter(id));
        if (began == undefined) { var now:Date = new Date(); began = now.getTime(); } data("uistart", began); } var pf:Number = c.GetPlayfieldID(); data("zoneid", pf); if (pf != place || ((zone == "" || zone == undefined) && n - asked > 3000)) { place = pf; asked = n; zone = _global.com.Utils.LDBFormat.LDBGetText("Playfieldnames", pf); } data("zone", zone); // both names cost the client much more than all the rest here, see U1 in docs/client/uicode.md
        if (!all) return; /* for tools/dev, see SwlPadData.few */
        var P:Object = _global.com.GameInterface.ClientServerPerfTracker; if (P.GetLatency != undefined) { var ms:Number = Math.round(P.GetLatency() * 1000 / 5) * 5; if (last.latency == undefined || Math.abs(ms - Number(last.latency)) >= 10) data("latency", ms); }
        var id_:Number = Number(DistributedValue.GetDValue("ActiveQuestID", 0)); if (id_ != from || n >= due) { from = id_; var q:Object = QuestsBase.GetQuest(id_, false, false); mission = q == undefined || q.m_MissionName == undefined ? "" : q.m_MissionName; due = n + (id_ > 0 && mission == "" ? 1000 : 5000); } data("quest", mission);
    }
    function frame():Void {
        if (SwlPadArt.fades.length > 0) SwlPadArt.fade_();
        if (hidden != was) { was = hidden; if (was) rest(); else { front(0); if (Number(number.GetValue()) > 0) number.SetValue(0); busy = 0; line = undefined; told = undefined; last = {}; button.config(); } }
        if (was) return; tick++; if (tick % 12 == 1 || (pad.win != undefined && tick % 2 == 0)) poll(); if (tick % 8 == 3 && cfg != "") tell(); trail.frame(tick); if (page.open) page.frame(); setup.frame(); pad.frame(tick); button.frame(); if (page.open || setup.open) shutAt = getTimer(); else if ((page.made || setup.made) && getTimer() - shutAt > LONG && tick % 60 == 0 && !Character.GetClientCharacter().IsInCombat()) idle();
    }
    static var LONG:Number = 60000; var shutAt:Number; function idle():Void { // windows closed for a minute go with all their parts, as in the large UI: the client goes through everything there is, also what is hidden
        if (page.made) { page.mc.removeMovieClip(); page = new SwlPadSmallPage(root.createEmptyMovieClip("page", 10), this); } if (setup.made) { setup.mc.removeMovieClip(); setup = new SwlPadSmallSetup(root.createEmptyMovieClip("setup", 12), this); }
    }
    function rest():Void { page.shut(); button.shut(); setup.rest(); front(3); } // a cutscene: nothing of ours stays open, so the mouse, Escape and a controller are the game's
}
