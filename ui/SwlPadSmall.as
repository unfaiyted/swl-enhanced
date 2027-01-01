// What is left of our UI while somebody plays with the game's own controls (Mode=2, docs/native.md): chat commands, the lines of addons, what addons want to know, a small button for the mouse, and the settings it opens.
// With our hotbars for mouse and keyboard, on trial (Mode=1), it does the same, and loads SwlPadDesk beside itself.
// A clip of its own (SwlPadSmall.swf). It is loaded instead of SwlPadBar, changes nothing of the game, and hides nothing.
import com.GameInterface.DistributedValue;
import com.GameInterface.QuestsBase;
import com.GameInterface.Game.Character;
class SwlPadSmall {
    static var inst:SwlPadSmall; static var left:Boolean; static var hidden:Boolean; static var was:Boolean; /* by a cutscene; and whether we have done what belongs to it */ static var seq:Number = 0;
    static var HELP:Object = {pad:"these settings", padsettings:"these settings", padaddons:"the addons", padmode:"play with the controller; with a word behind it: hotbar, extra, game, or mouse for the mouse of The Secret World", padsetup:"how do you want to play?", padhelp:"this list", padfollow:"follow the friend you have chosen, or the nearest of your group; stop: end it", padsprint:"sprint by itself outside fights: on or off", padhud:"move things on the screen", padtarget:"", padchat:"", padecho:"", padreport:"report a problem; behind it, if you like, what happened. Makes a file and sends nothing"}; // our own commands; "": does nothing here
    var root:MovieClip; var page:SwlPadSmallPage; var pad:SwlPadSmallPad; var button:SwlPadSmallButton; var setup:SwlPadSmallSetup; var trail:SwlPadSmallFollow; var pick:SwlPadSmallPick; var dodge:SwlPadSmallDodge; var sprint:SwlPadSprint; var move:Object; var wants:String; var late:Number; var number:DistributedValue; var tick:Number; var cfg:String; var busy:Number; var line:XML; var told:Number; var waits:Number; var last:Object; var again:Number; var began:Number; var warned:Boolean;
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
        SwlPadSmallStage.begin(); front(0); say("small: started, fonts: " + SwlPadArt.chooseFonts(root)); pad = new SwlPadSmallPad(); button = new SwlPadSmallButton(root.createEmptyMovieClip("button", 5), this); page = new SwlPadSmallPage(root.createEmptyMovieClip("page", 10), this); setup = new SwlPadSmallSetup(root.createEmptyMovieClip("setup", 12), this); trail = new SwlPadSmallFollow(this); pick = new SwlPadSmallPick(this);
        number = DistributedValue.Create("SwlPadCommand"); if (Number(number.GetValue()) > 0) number.SetValue(0); number.SignalChanged.Connect(typed, this); read();
    }
    function stop():Void { SwlPadSmallPoint.want(false); SwlPadSmallStage.told(this, 0); SwlPadFinds.want(false); SwlPadRecord.stop(); front(3); sprint.rest(); sprint = undefined; trail.stop(); pick.rest(); unwish(); move.shut(); dodge.remove(); dodge = undefined; number.SignalChanged.Disconnect(typed, this); page.shut(); setup.shut(); button.shut(); }

    // ---- settings ----
    function read():Void {
        var x:XML = new XML(); x.ignoreWhite = true; var self:SwlPadSmall = this; x.onLoad = function(ok:Boolean) { if (SwlPadSmall.inst == self && ok) self.load(x); }; x.load("SwlPad/bar.xml");
    }
    function load(x:XML):Void {
        var r:XMLNode = x.firstChild; while (r != null && r.nodeName != "Config") r = r.nextSibling; if (r == null) return; var v:Object = {}; addons = []; list = []; last = {};
        for (var c:XMLNode = r.firstChild; c != null; c = c.nextSibling) { var t:Object = c.attributes;
            if (t.k != undefined) { v[t.k] = String(t.v); if (t.t != undefined) addons.push({key:t.k, title:t.t, main:t.y == undefined, kind:t.y == undefined ? "b" : t.y, def:t.y == undefined ? 0 : Number(t.d), low:Number(t.a), high:Number(t.b), step:Number(t.s), runs:Number(t.r), about:t.i}); } else if (t.n != undefined) list.push({name:t.n, help:t.h}); }
        values = v; SwlPadFinds.want(num("Addons.perf", 0) != 0 && num("Addon.perf.Notices", 0) != 0); if (num("Settings.Mode", 0) != 2 && num("Settings.Mode", 0) != 1) { leave(); return; } bars(desk()); button.config(); page.config(); setup.config(); dodging(); SwlPadSmallPoint.want(num("Style1.PointHeal", 0) != 0);
        var o:Array = []; for (var i:Number = 0; i < addons.length; i++) if (addons[i].runs == 3 && num(addons[i].key, 0) != 0) o.push(addons[i].title); if (o.length && !warned) { warned = true; print("The game ended early twice in a row, so these addons stay off: " + o.join(", ") + ". /pad turns them on again."); }
    }
    function turnOn(key:String):Void { for (var i:Number = 0; i < addons.length; i++) if (addons[i].key == key) addons[i].runs = 1; change(key, "1"); } // kept off by the DLL, and wanted all the same
    // How somebody plays (docs/styles.md), as Settings.Mode has it: 0 controller, 1 our hotbars instead of the game's bar, 2 the game's own; and there [Style1] Extra: hotbars beside the game's bar. Both are on trial, so they also need Settings.HotbarTrial, which is set when they are chosen.
    // The hotbars are a clip of their own beside this one, SwlPadDesk, only there while they are wanted
    function trial():Boolean { return num("Settings.Mode", 0) == 1 && num("Settings.HotbarTrial", 0) == 1; }
    function extra():Boolean { return num("Settings.Mode", 0) == 2 && num("Settings.HotbarTrial", 0) == 1 && num("Style1.Extra", 0) != 0; }
    function desk():Boolean { return trial() || extra(); }
    function playing():String { return trial() ? "with our hotbars" : extra() ? "as the game has it, with extra hotbars" : "as the game has it"; }
    function bars(v:Boolean):Void { var now = DistributedValue.GetDValue("SwlPadDesk"); if (v && now == undefined) { if (!unknown) print("The hotbars for mouse and keyboard: restart the game once, as they are new. Until then everything is the game's own."); unknown = true; return; } if (now != undefined && (now == true) != v) DistributedValue.SetDValue("SwlPadDesk", v); } var unknown:Boolean;
    function put(key:String, v:String):Void { if (values[key] != v) change(key, v); }
    function style(to:Number, more:Boolean):Void { // 1 or 2, and more: the extra hotbars. Only what differs is written
        move.shut(); settle(); if (to == 1 || more) put("Settings.HotbarTrial", "1"); if (to == 2 && (values["Style1.Extra"] != undefined || more)) put("Style1.Extra", more ? "1" : "0"); if (to == 1 ? !trial() : num("Settings.Mode", 0) != 2) put("Settings.Mode", String(to)); bars(desk()); button.config(); page.redraw(); dodging(); if (desk() && unknown) return;
        print(to == 1 ? "Our hotbars for mouse and keyboard, on trial. What is in them and their keys: /pad > Hotbars." : more ? "The game's own bar stays, and your extra hotbars come beside it, on trial. What is in them: /pad > Hotbars." : "The game's own controls. The small button at the top of the screen, or /pad, opens the addons and settings.");
    }
    function mouse(yes:Boolean, quiet:Boolean):Void { // as in The Secret World (docs/classic.md), only with our hotbars instead of the game's
        put("Style1.ClassicMouse", yes ? "1" : "0"); page.redraw(); if (!quiet) print(yes ? "The mouse is as in The Secret World now: left button turns the camera, right button the camera and you, both run, a click chooses a target. /padmode mouse switches back at any time." + (num("Style1.ClassicClick", 1) != 0 ? " Clicks in the world skip a check of the game: what that means, and the switch for it, is in /pad, \"Hotbars and keys\", \"Mouse, on trial\"." : "") : "The mouse is as in Secret World Legends again: walk one step, or press Alt, and you aim.");
    }
    function settle():Void { setup.settle(); if (num("Settings.Before", 0) != 0) put("Settings.Before", "0"); } // chosen, so nothing goes back by itself
    function hotbars():Void { page.shut(); DistributedValue.SetDValue("SwlPadDeskDo", "page"); }
    function num(key:String, def:Number):Number { var n:Number = Number(values[key]); return values[key] == undefined || isNaN(n) ? def : n; }
    function change(key:String, v:String):Void { values[key] = v; waits = getTimer() + 1500; send("set", key + "=" + v); if (key == "HUD.MouseButton") button.config(); if (key.substr(6, 6) == ".Dodge") dodging(); if (key == "Style1.PointHeal") SwlPadSmallPoint.want(Number(v) != 0); page.redraw(); }
    // The bar of the dodge (SwlPadSmallDodge): there while it is wanted, or while things are moved
    function dodgeKey(k:String):String { return SwlPadSmallDodge.key(this, k); }
    function dodgeOn():Boolean { return SwlPadSmallDodge.on_(this) != 0; }
    function dodging():Void { if (!dodgeOn() && move == undefined) { dodge.remove(); dodge = undefined; } else if (dodge == undefined) dodge = new SwlPadSmallDodge(this); else dodge.config(); }
    // Sprint by itself (SwlPadSprint): there while the addon is on. In all ways to play with mouse and keyboard
    function sprinting():Boolean { return num("Addons.sprint", 0) != 0; }
    function sprints(v:Boolean):Boolean { // switched with a slot, and the DLL has written it down; false: there is no such addon
        if (values["Addons.sprint"] == undefined) { SwlPadSmallFollow.message("The addon Sprint is not installed"); return false; } values["Addons.sprint"] = v ? "1" : "0"; page.redraw(); sprintLook(); if (v) sprint.press(); SwlPadSmallFollow.message("Sprint by itself: " + (v ? "on" : "off")); return true;
    }
    function sprintTyped(w:String):Void { // /padsprint
        if (values["Addons.sprint"] == undefined) { print("The addon Sprint is not installed."); return; } w = w.toLowerCase(); if (w != "" && w != "on" && w != "off") { print("/padsprint switches it on or off; also /padsprint on and /padsprint off"); return; }
        var v:Boolean = w == "" ? !sprinting() : w == "on"; if (v != sprinting()) change("Addons.sprint", v ? "1" : "0"); sprints(v);
    }
    function remind():Void { SwlPadRemind.look(num("Addon.remind.Effects", 1) != 0 ? num("Addon.remind.Minutes", 2) : 0, num("Addon.remind.Agents", 1) != 0, num("Addon.remind.Money", 1) != 0, num("Addon.remind.Day", 1) != 0); } // see SwlPadRemind
    function sprintLook():Void { if (values["Addons.remind"] > 0) remind(); if (!sprinting()) { if (sprint != undefined) { sprint.rest(); sprint = undefined; } return; } if (sprint == undefined) sprint = new SwlPadSprint(); sprint.look(num("Addon.sprint.After", 2), false, trail.going); }
    // Moving things on the screen: a clip of its own (SwlPadMove), only there while somebody does it. late: when it should have come; from: where to go back to with "Done", "" for nowhere
    function moving(from:String):Void {
        if (move != undefined) { move.shut(); return; } if (hidden) return; if (DistributedValue.GetDValue("SwlPadMove") == undefined) { print("Moving things on the screen: restart the game once, as it is new."); return; }
        page.shut(); setup.shut(); button.shut(); wants = from; late = getTimer() + 5000; DistributedValue.SetDValue("SwlPadMove", false); DistributedValue.SetDValue("SwlPadMove", true);
    }
    function unwish():Void { if (wants == undefined || move != undefined) return; wants = undefined; DistributedValue.SetDValue("SwlPadMove", false); } // it has not come yet, and shall not any more
    function moved(done:Boolean):Void { var from:String = wants; move = wants = undefined; dodging(); if (done && from == "hotbars") hotbars(); else if (done && from == "settings") page.show("settings"); } // it is over

    function settings():Array { // the rows of the first page
        var self:SwlPadSmall = this; var o:Array = [{key:"mode", name:"How do you want to play?", about:"Now: " + playing() + ".\n\nThree ways: with a controller, with mouse and keyboard and our hotbars, or as the game has it, there also with extra hotbars. Nothing of yours is lost: each way keeps its own settings, and what we change in the game is put back when you leave it.", kind:"go", word:"Choose", go:function() { self.setup.show(true); }},
            {key:"move", name:"Move things on the screen", about:"So that everything stands where you want it: health, target, cast bars, compass, minimap, missions and the rest of the game's displays, and what is ours. Drag it, turn the wheel for its size, right click to put it back. Nothing changes until you move something.", kind:"go", word:"Move", go:function() { self.moving("settings"); }},
            {key:"HUD.MouseButton", name:"The small button on the screen", about:"The quickest way to these settings: a small dark button at the top of the screen. Hold Alt for the pointer. Drag it to another place. Without it: /pad in the chat.", kind:"b", def:1}, {key:"Settings.PickUp", name:"When you pick up a controller", about:"So that you can change to the controller by pressing one of its buttons. That press does nothing else. \"Ask me\" shows a small question first. In a fight, or while you write, it waits until that is over. When the controller is gone for 10 seconds, it goes back in the same way.", kind:"e", def:1, names:["Nothing happens", "Ask me", "Change at once"]}, {key:"Settings.Notices", name:"Say when something was updated", about:"So that you know when SWL Enhanced has changed: a line at the top of the screen when a part of it or an addon was updated.", kind:"b", def:1}, {key:"Settings.SmoothUI", name:"Less stutter: clean up while standing still", about:"Against hitches while you play. The game regularly cleans up the memory of its windows, and stands still for a moment while it does. This waits until you do nothing.", kind:"b", def:1},
            {key:"Settings.Updates", name:"Look for a newer version at every start", about:(values["About.version"] == undefined ? "" : "You have version " + values["About.version"] + ". ") + "So that you do not miss one. Our panel in the game's launcher asks GitHub and says when there is one. Nothing about you is sent, and it installs nothing.", kind:"b", def:1}, {key:"Settings.AutoUpdate", name:"Install new versions automatically", about:"So that you always have the newest one without doing anything. It is installed while the game's launcher is open, checked like with the button, and the launcher says so. You can start the game at any time; then it is tried the next time. Needs the setting above.", kind:"b", def:0}, {key:"Settings.TestVersions", name:"Test versions too", about:"If you want to try new things early, and do not mind mistakes in them. Also says when there is a version for trying out. The installer goes by this, too.", kind:"b", def:0}, {key:"Settings.LauncherNews", name:"Show Funcom's news in the launcher", about:"The launcher opens with a page of news that is years old. Off, that page is closed and you see only what you need to start. The launcher's button Patch notes still opens it.", kind:"b", def:0}, {key:"Settings.AutoStart", name:"Start the game by itself from the launcher", about:"Your game starts without a press. As soon as the launcher is ready it counts down from 3 and starts. To stay there this time, hold Shift, or L1 on the controller, for two seconds. It never answers a question or the licence, and does not start again right after a game that ended within a minute.", kind:"b", def:0},
            {head:"If something is wrong"}, {key:"report", name:"Report a problem", about:"When something broke, stood still or looked wrong. It makes a file on your computer with what helps to find the fault, and sends nothing. No names, no chat and nothing of your account is in it. You can look at it and give it to us, or not.\n\nThe chat says where it is. To say what happened in your own words: /padreport and the words, in the chat.", kind:"go", word:"Make it", go:function() { self.report(false); }}, {key:"usual", name:"Back to the usual settings", about:"When you have changed things and something is odd since then. Puts everything on this page and on \"Hotbars\" back to its default. You are asked before anything changes.\n\nWhat is in your hotbars, how you play, the addons and the places of things on the screen stay. An addon has \"Use the recommended settings\" on its own page.", kind:"go", word:"Put back", go:function() { self.usual(); }},
            {key:"where", name:"Help on the internet", about:"What often goes wrong, and what to do:\n" + WHERE + "\n\nThe button writes the address into the chat.", kind:"go", word:"Into the chat", go:function() { SwlPadSmall.print(SwlPadSmall.WHERE); }}, {key:"Settings.AskReport", name:"Ask for a report after a bad end", about:"After a game that crashed or did not close properly, our panel in the game's launcher asks once whether to make a report. Off, it never asks.", kind:"b", def:1}];
        return o;
    }
    function hotbarRows():Array { // the page "Hotbars"
        var self:SwlPadSmall = this; if (!desk()) return [
            {key:"extra", name:"Extra hotbars, the game's bar stays", about:"On trial.\n\nFor pets, mounts, items and emotes: hotbars of your own beside the game's ability bar. They begin empty. The game's bar and its keys stay as they are.", kind:"go", word:"Add them", go:function() { self.style(2, true); }},
            {key:"instead", name:"Our hotbars instead of the game's bar", about:"On trial.\n\nOne to five hotbars, each with its own shape, place and keys. Your abilities are on the keys 1 to =. Bags, map, quests and chat stay the game's own. Nothing is changed in the game's list of keys, so without us, or after a crash, everything is as before.", kind:"go", word:"Use them", go:function() { self.style(1, false); }}].concat(dodgeRows());
        var o:Array = [{key:"hotbars", name:"What is in them, and their keys", about:"A window of its own: how many hotbars there are, their shape, place and size, what is on each slot, and its key.", kind:"go", word:"Open", go:function() { self.hotbars(); }}, {key:"move", name:"Move them, and everything else", about:"The hotbars, your dodge, and the game's own displays: drag them, turn the wheel for their size, right click to put them back.", kind:"go", word:"Move", go:function() { self.moving("settings"); }}, {key:"Style1.Lock", name:"Locked: nothing is moved by mistake", about:"So that a slip of the mouse in a fight moves nothing. Hold Shift to move something all the same. While the window above is open you can always move things.", kind:"b", def:1}, {key:"Style1.Names", name:"Show the key on each slot", about:"The small name of the key in the corner of a slot.", kind:"b", def:1}];
        if (trial()) o.push({key:"Style1.Hide", name:"Hide the game's own bar", about:"So that you do not see your abilities twice. It is hidden on the screen only, and comes back when you stop using our hotbars.", kind:"b", def:1});
        if (trial()) o = o.concat(theirs("Mouse and targets", _global.SwlPadDeskTarget.rows())); // the settings of the targets: the one line that puts them in
        o = o.concat(dodgeRows()).concat([{head:"If something does not work"}]).concat(keysRow()); o.push({key:"own", name:trial() ? "Back to the game's own bar" : "Without the extra hotbars", about:"Everything is as the game has it again, at once. What was in your hotbars is kept for the next time.", kind:"go", word:"Stop using them", go:function() { self.style(2, false); }}); return o;
    }
    function keysRow():Array { return [{key:"Settings.DirectCommands", name:"The slots need no keys of the game", about:"What is on a slot works whatever keys you have set in the game, or none. Off: a slot presses the game's key, as before. Try that if something comes late or not at all in a fight. It counts at once.", kind:"b", def:1}]; }
    function dodgeRows():Array { // with every way of playing with mouse and keyboard
        var on_:Boolean = trial(); return [{head:"Your dodge"}, {key:dodgeKey(""), name:"Show your dodge", about:"A thin bar that fills up while your dodge recharges, and lights up when it is back. The game shows that only on its own ability bar" + (on_ ? ", which is hidden now." : "."), kind:"e", def:on_ ? 1 : 0, names:["No", "Always", "In a fight, and while it recharges"]}, {key:dodgeKey("Name"), name:"The word Dodge", about:"Beside the bar, so that you know what it is.", kind:"b", def:0}, {key:dodgeKey("Time"), name:"Time left of the dodge", about:"Beside the bar.", kind:"e", def:0, names:["Hidden", "Seconds", "Seconds, then Ready"]}, {head:"Your group"}, {key:"Style1.PointHeal", name:"Point at somebody of your group to heal them", about:"While the pointer is on somebody in the game's list of your group, they are your friendly target, and your heal goes to them. When the pointer leaves, the one you had before is back. Your enemy stays your enemy all the time. You press every heal yourself.\n\nThe game has this itself; it only took the option out of its menu. We switch it on there, and back when you switch this off.", kind:"b", def:0}];
    }
    function theirs(head:String, L:Array):Array { // rows as the clip of the hotbars has them ({k, name, kind, about, list, words}, def, all in [Style1]), for our page. All clips share one space for class names, so they can be asked for; without that class there are none
        if (!L.length) return []; var o:Array = [{head:head}]; for (var i:Number = 0; i < L.length; i++) { var e:Object = L[i]; var v:Number = _global.SwlPadDesk.inst.num(e.k); /* also what counts while the file says nothing */ o.push({key:"Style1." + e.k, name:e.name, about:e.about, kind:e.kind, names:e.words, def:e.def, now:isNaN(v) ? e.def : v}); } return o;
    }
    function entries():Array { var self:SwlPadSmall = this; var o:Array = [{name:"Addons", go:function() { self.page.show("addons"); }}, {name:"Settings", go:function() { self.page.show("settings"); }}, {name:"Move things on the screen", go:function() { self.moving(""); }}, {name:"How do you want to play?", go:function() { self.setup.show(true); }}, {name:"Report a problem", go:function() { self.report(true); }}, {name:"Help", go:function() { self.help(); }}]; if (desk()) o.unshift({name:"Hotbars and keys", go:function() { self.hotbars(); }}); return o; } // of the button's list
    function report(write:Boolean):Void { if (write) { page.shut(); _global.com.GameInterface.Chat.SetChatInput("/padreport "); } else send("command", "99 "); } // with the line begun for the player's own words, or at once
    function help():Void { for (var i:Number = 0; i < list.length; i++) { var h:String = HELP[list[i].name] != undefined ? HELP[list[i].name] : list[i].help; if (h != "" && h != undefined) print("/" + list[i].name + "  " + h); } print("If something is wrong: " + WHERE); }
    static var WHERE:String = "https://github.com/unfaiyted/swl-enhanced/blob/main/docs/problems.md"; // as in SwlPadChat
    function usual():Void { // "Back to the usual settings": the rows of this page and of "Hotbars", asked first
        var L:Array = settings().concat(hotbarRows()); var o:Array = []; var i:Number; for (i = 0; i < L.length; i++) { var e:Object = L[i]; if (e.def != undefined && e.kind != "go" && num(e.key, e.now != undefined ? e.now : e.def) != e.def) o.push(e); }
        if (!o.length) page.said = "Everything is at its default already."; else if (page.certain("usual")) { for (i = 0; i < o.length; i++) change(o[i].key, String(o[i].def)); page.said = "Done: " + o.length + (o.length == 1 ? " setting changed." : " settings changed."); } page.redraw();
    }

    // ---- the other UI ----
    function controller(picked:Boolean):Void { // picked: by a button of the controller; then it goes back when the controller is gone (SwlPadMode.told)
        var was:Number = trial() ? 1 : 2; settle(); print("The controller plays now. " + "The first lines of the settings lead back to mouse and keyboard." + (picked ? " When the controller is gone, that comes by itself or you are asked." : "")); if (picked) change("Settings.Before", String(was)); change("Settings.Mode", "0"); leave(); }
    function leave():Void { // see SwlPadMode. The last line may be the last thing this clip does
        say("small: the large UI takes over"); left = true; stop(); inst = undefined; bars(false); DistributedValue.SetDValue("SwlPadBar", true); DistributedValue.SetDValue("SwlPadSmall", false);
    }

    // ---- chat commands, as in SwlPadChat ----
    static function words():String {
        var all:String = String(DistributedValue.GetDValue("SwlPadArgs", "")); if (all == "none") return ""; var a:Array = all.split(" "); var o:Array = []; for (var i:Number = 0; i < a.length; i++) if (a[i] != "" && a[i].charAt(0) != "%" && a[i] != "undefined") o.push(a[i]); return o.join(" ");
    }
    function typed():Void {
        var n:Number = Number(number.GetValue()); if (!(n > 0) || hidden) return; var w:String = words(); number.SetValue(0); DistributedValue.SetDValue("SwlPadArgs", "none"); say("small: command " + n);
        if (n >= 99) { send("command", n + " " + w); return; } if (n == 8) return; if (n == 12) { sprintTyped(w); return; } if (n == 3 && w == "") { moving(""); return; } if (n == 1 && w != "") { var a:Object = {settings:2, addons:4, help:6, mode:9, setup:10}; n = a[w.toLowerCase()]; if (n == undefined) n = 3; else w = ""; }
        if (n == 1 || n == 2 || n == 4) { if (page.open) page.shut(); else page.show(n == 4 ? "addons" : "settings"); } else if (n == 9) { w = w.toLowerCase(); if (w == "game" || w == "native") { if (desk()) style(2, false); else print("These are the game's own controls."); } else if (w == "hotbar" || w == "hotbars") { if (trial()) hotbars(); else style(1, false); } else if (w == "mouse") { if (trial()) mouse(num("Style1.ClassicMouse", 0) == 0); else print("That mouse belongs to our hotbars: /padmode hotbar first."); } else if (w == "extra") { if (extra()) hotbars(); else style(2, true); } else controller(); }
        else if (n == 6) help(); else if (n == 10) { if (setup.open) setup.shut(); else setup.show(); }
        else print("That is only there with the controller. /padmode switches to it.");
    }

    // ---- lines of the DLL ----
    function poll():Void { // one object for all questions, see SwlPadBar.poll
        if (busy > 0 && tick - busy < 90) return; if (line == undefined || busy > 0) { var x:XML = new XML(); var self:SwlPadSmall = this; line = x; x.onLoad = function(ok:Boolean) { if (x != self.line || SwlPadSmall.inst != self) return; self.busy = 0; if (ok) self.heard(x.firstChild.attributes); }; }
        busy = tick; line.load("SwlPad/state.xml");
    }
    function heard(a:Object):Void {
        if (a.k == undefined || a.k.length != 16) return; if (SwlPadHint.pads(a.b)) SwlPadHint.repaint(root); SwlPadSmallStage.told(this, parseInt(a.e, 10)); pad.heard(a); pick.told(a.r); if (a.c != cfg && getTimer() > waits) { if (cfg != "") read(); cfg = a.c; } var n:Number = parseInt(a.o, 10); if (isNaN(n) || n == told) return; var from:Number = told; told = n; if (from == undefined || n < from) return;
        var x:XML = new XML(); x.ignoreWhite = true; x.onLoad = function(ok:Boolean) { if (ok) for (var c:XMLNode = x.firstChild.firstChild; c != null; c = c.nextSibling) { var i:Number = parseInt(c.attributes.n, 10); var s:String = c.attributes.t; if (!(i > from && i <= n)) continue; if (c.nodeName == "D" && c.attributes.c == "big") SwlPadBig.mark(); else if (c.nodeName == "D" && String(c.attributes.c).substr(0, 6) == "stage ") SwlPadSmallStage.order(SwlPadSmall.inst, parseInt(c.attributes.i, 10), String(c.attributes.c)); else if (c.nodeName == "D") SwlPadSmallDev.run(SwlPadSmall.inst, parseInt(c.attributes.i, 10), String(c.attributes.c)); else if (s.substr(0, 9) == "[follow] ") SwlPadSmall.inst.trail.told(s.substr(9).split(" ")); else if (!SwlPadRecord.heard(SwlPadSmallRec, s)) SwlPadSmall.print(s); } }; x.load("SwlPad/say.xml");
    }

    // ---- what addons want to know, as in SwlPadData ----
    function wanted():Boolean { for (var i:Number = 0; i < addons.length; i++) { var k:String = addons[i].key; if (addons[i].main && k != "Addons.stage" && k != "Addons.rumble" && k != "Addons.sprint" && k != "Addons.remind" && num(k, 0) != 0) return true; } return false; }
    function data(k:String, v:Object):Void { var s:String = v == undefined || (typeof v == "number" && isNaN(Number(v))) ? "" : String(v).split("\n").join(" ").substr(0, 100); if (last[k] === s) return; last[k] = s; send("data", k + "=" + s); }
    function person(p:String, c:Character):Void { var S:Object = _global.Enums.Stat; var any:Boolean = c != undefined; data(p + "name", any ? c.GetName() : ""); data(p + "level", any ? c.GetStat(S.e_Level, 2) : ""); data(p + "health", any ? Math.round(c.GetStat(S.e_Health, 2)) : ""); data(p + "healthmax", any ? Math.round(c.GetStat(S.e_Life, 2)) : ""); }
    var place:Number; var zone:String; var asked:Number; var from:Number; var mission:String; var due:Number; // names that were asked for, and when
    function tell():Void {
        SwlPadFinds.look();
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
        if (was) return; tick++; if (wants != undefined && move == undefined && getTimer() > late) { unwish(); print("Moving things on the screen did not open: the file SwlPadMove.swf is missing or damaged. Install SWL Enhanced again."); } if (tick % 12 == 1 || (pad.win != undefined && tick % 2 == 0)) poll(); if (tick % 8 == 3 && cfg != "") tell(); if (tick % 15 == 7) SwlPadBig.look(num("Addon.looks.Big", 1) != 0, num("Addon.looks.Flat", 0) != 0); trail.frame(tick); if (sprint == undefined ? tick % 15 == 2 : getTimer() - sprint.at >= SwlPadSprint.EVERY) sprintLook(); if (page.open) page.frame(); setup.frame(); pick.frame(); pad.frame(tick); button.frame(); dodge.step(tick); if (page.open || setup.open) shutAt = getTimer(); else if ((page.made || setup.made) && getTimer() - shutAt > LONG && tick % 60 == 0 && !Character.GetClientCharacter().IsInCombat()) idle(); if (SwlPadSmallStage.live) SwlPadSmallStage.frame(this);
    }
    static var LONG:Number = 60000; var shutAt:Number; function idle():Void { // windows closed for a minute go with all their parts, as in the large UI: the client goes through everything there is, also what is hidden
        if (page.made) { page.mc.removeMovieClip(); page = new SwlPadSmallPage(root.createEmptyMovieClip("page", 10), this); } if (setup.made) { setup.mc.removeMovieClip(); setup = new SwlPadSmallSetup(root.createEmptyMovieClip("setup", 12), this); }
    }
    function rest():Void { SwlPadSmallStage.told(this, 0); page.shut(); button.shut(); setup.rest(); pick.rest(); unwish(); move.shut(); front(3); } // a cutscene: nothing of ours stays open, so the mouse, Escape and a controller are the game's
}
