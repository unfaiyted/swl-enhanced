// "When you pick up a controller" (Settings.PickUp): with mouse and keyboard a button of a controller was pressed, which the DLL only tells of (src/pickup.h). Now it asks whether to change to the controller, or changes at once. The press itself does nothing else.
// Never in a fight, during a cast, in a cutscene, beside an open window or while somebody types: it waits for the end of that. Whoever says no is not asked again until the game is started anew.
import com.GameInterface.Game.Character;
class SwlPadSmallPick {
    static var refused:Boolean; static var LONG:Number = 120000; // for how long a press is remembered
    var host:SwlPadSmall; var number:Number; var at:Number; var cast:Number; var said:Boolean; var why:String; var offer:SwlPadOffer;
    function SwlPadSmallPick(h:SwlPadSmall) { host = h; }
    function how():Number { return host.num("Settings.PickUp", 1); }
    function told(r:String):Void { // state.xml: 00 no controller; another number than before: a press
        var n:Number = parseInt(r, 10); if (!(n > 0)) return; var from:Number = number; number = n; if (from == undefined || n == from || how() == 0 || host.num("Settings.Setup", 0) != 0) return; /* the window of the first start asks for more than this */
        if ((refused && how() != 2) || host.pad.win != undefined || at != undefined) return; at = getTimer(); said = false; cast = undefined; why = "";
    }
    static function typing():Boolean { // as SwlPadDesk.typing: a text field of the game has the keyboard
        var p:String = Selection.getFocus(); if (p == undefined || p == null || p == "") return false; var t = eval(p); if (t == undefined || t["type"] != "input") return false; for (; t != undefined; t = t._parent) if (t._visible == false) return false; return true;
    }
    function busy(c:Character):String { // "" or why not now
        if (c.IsInCombat()) return "a fight"; var p:Number = c.GetCommandProgress(); var was:Number = cast; cast = isNaN(p) ? 0 : p; if (was == undefined || was != cast) return "a cast"; // it moves: something is being cast. So this takes two looks
        if (typing()) return "typing"; if (host.pad.win != undefined || host.button.open) return "a window of ours"; var w:String = SwlPadTheirs.open(); return w == "" ? "" : "the game's window " + w;
    }
    function frame():Void {
        if (offer != undefined && Character.GetClientCharacter().IsInCombat()) { rest(); at = getTimer(); said = false; cast = undefined; why = ""; } // somebody attacks: the aim is given back, and it asks after the fight
        if (at == undefined || host.tick % 6 != 0) return; if (getTimer() - at > LONG || how() == 0) { at = undefined; return; } var c:Character = Character.GetClientCharacter(); if (c == undefined || !(c.GetStat(_global.Enums.Stat.e_Level, 2) > 0)) return;
        var s:String = busy(c); if (s != "") { if (s != why && s != "a cast") SwlPadSmall.say("controller: not now, " + s); why = s; if (s == "a fight" && !said) { said = true; _global.com.GameInterface.Chat.SignalShowFIFOMessage.Emit(how() == 2 ? "The controller takes over after the fight" : "You can change to the controller after the fight", 0); } return; }
        at = undefined; if (how() == 2) { host.controller(true); return; } var self:SwlPadSmallPick = this;
        offer = new SwlPadOffer(host.root.createEmptyMovieClip("offer", 14), "Play with the controller?", "You pressed a button of your controller. If you change over, hotbar and windows are the ones for a controller. You can go back at any time in the settings.", function(n:Number) { self.answer(n); }); host.pad.take(offer);
    }
    function answer(n:Number):Void { host.pad.let(offer); offer = undefined; if (n == 2) { refused = true; SwlPadSmall.print("You keep mouse and keyboard, and are not asked again until you start the game anew. /pad > \"When you pick up a controller\" switches the question off."); return; } if (n == 1) host.change("Settings.PickUp", "2"); host.controller(true); }
    function rest():Void { // a cutscene, or our end: the question goes without an answer
        at = undefined; if (offer == undefined) return; var o:SwlPadOffer = offer; offer = undefined; o.done = true; host.pad.let(o); o.mc.removeMovieClip();
    }
}
