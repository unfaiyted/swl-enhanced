// Chat commands. Typing /name runs a small script the DLL wrote, which sets two variables of ours: the words after the command, then its number.
import com.GameInterface.DistributedValue;
class SwlPadChat {
    static var WHERE:String = "https://github.com/unfaiyted/swl-enhanced/blob/main/docs/problems.md";
    static var LIST:Array = []; static var PEOPLE:Array = []; static var seq:Number = 0; // from bar.xml. LIST: {name, help}; PEOPLE: entries of addons for the menu of a player, {id, name, group: only for members, why: what others are told, "" leaves it out}
    var host:SwlPadBar; var number:DistributedValue; var last:Number;
    function SwlPadChat(b:SwlPadBar) { host = b; number = DistributedValue.Create("SwlPadCommand"); if (Number(number.GetValue()) > 0) number.SetValue(0); number.SignalChanged.Connect(typed, this); SwlPadRota.add(b, "bigclock", {tick:function() { SwlPadBig.look(SwlPadCfg.values["Addon.looks.Big"] != "0", SwlPadCfg.num("Addon.looks.Flat") != 0); }, rests:function() { return true; }}, true); }
    function stop():Void { number.SignalChanged.Disconnect(typed, this); }
    static function print(s:String):Void { _global.com.GameInterface.UtilsBase.PrintChatText(s); }
    function news(n:Number):Void { // the DLL has lines of addons for the chat window
        if (isNaN(n) || n == last) return; var from:Number = last; last = n; if (from == undefined || n < from) return; // the first sight sets the start only
        var x:XML = new XML(); x.ignoreWhite = true; x.onLoad = function(ok:Boolean) { if (ok) for (var c:XMLNode = x.firstChild.firstChild; c != null; c = c.nextSibling) { var i:Number = parseInt(c.attributes.n, 10); if (c.nodeName == "D") { if (i > from && i <= n) if (c.attributes.c == "big") SwlPadBig.mark(); else SwlPadDev.run(SwlPadBar.inst, parseInt(c.attributes.i, 10), String(c.attributes.c)); } else if (i > from && i <= n && !SwlPadFollow.heard(c.attributes.t) && !SwlPadRecord.heard(SwlPadRecBar, c.attributes.t)) SwlPadChat.print(c.attributes.t); } }; x.load("SwlPad/say.xml");
    }
    static function report(write:Boolean, host:SwlPadBar):Void { // "Report a problem" in the settings: at once, or with the line begun for the player's own words
        if (!write) { seq++; _global.com.GameInterface.LogBase.Warning("SwlPad", "command " + seq + " 99 "); return; } host.showScreen(0); if (host.log.hidden) { SwlPadCfg.type("/padreport "); return; } _global.com.GameInterface.Chat.SetChatInput("/padreport "); SwlPadCfg.tap("NONE");
    }
    static function words():String { // places nobody filled stay as %2 and so on
        var all:String = String(DistributedValue.GetDValue("SwlPadArgs", "")); if (all == "none") return ""; // our own mark for "nothing new"; a typed none comes with the unfilled places behind it, and is a word like any other
        var a:Array = all.split(" "); var o:Array = []; for (var i:Number = 0; i < a.length; i++) if (a[i] != "" && a[i].charAt(0) != "%" && a[i] != "undefined") o.push(a[i]); return o.join(" ");
    }
    function typed():Void {
        var n:Number = Number(number.GetValue()); if (!(n > 0) || SwlPadRest.asked) return; var w:String = words(); number.SetValue(0); DistributedValue.SetDValue("SwlPadArgs", "none"); SwlPadBar.say("chat: command " + n + (w == "" ? "" : ", " + w.length + " letters"));
        if (n >= 99) { seq++; _global.com.GameInterface.LogBase.Warning("SwlPad", "command " + seq + " " + n + " " + w); return; } // an addon's, and 99: /padreport
        if (n == 1 && w != "") { var a:Object = {settings:2, hud:3, addons:4, target:5, help:6, chat:7, mode:9, setup:10, cost:11, controller:-35, hotbar:-34, buttons:-37}; var p:Array = w.toLowerCase().split(" "); n = a[p[0]]; w = p[0] == "cost" && p.length > 1 ? p[1] : ""; if (n == undefined || (p.length > 1 && n != 11)) { print("/pad knows: settings, buttons, controller, hotbar, hud, addons, target, chat, mode, setup, cost, help"); return; } }
        if (n < 0) { host.request(-n); return; } if (n == 8) { host.log.post.echo(); return; } if (n == 11) { SwlPadMeter.start(host, Number(w)); return; } if (n == 12) { SwlPadOwn.typed(w); return; }
        if (n == 9) SwlPadMode.choose(host, w); else if (n == 10) SwlPadMode.setup(); else if (n == 1) host.request(3); else if (n == 2) host.request(1); else if (n == 3) host.request(13); else if (n == 4) host.request(SwlPadAddons.ME);
        else if (n == 5) { var v:Boolean = SwlPadCfg.num("Settings.TabTarget") == 0; SwlPadCfg.change("Settings.TabTarget", v ? "1" : "0"); print("Tab targeting is " + (v ? "on" : "off")); }
        else if (n == 7) host.request(15);
        else if (n == 6) { for (var i:Number = 0; i < LIST.length; i++) if (LIST[i].help != "") print("/" + LIST[i].name + "  " + LIST[i].help); print("If something is wrong: " + WHERE); }
    }
}
