// A cutscene. The client closes the windows of the world for it and opens them at its end, us too: we used to be thrown away and made anew, in the frame that is the longest already. With "keepscene" of Perf (docs/client/loading.md) the client only hides us, tells us so, and shows us again.
// While hidden we do nothing at all: no question to the DLL, no line to it, no sound, no rumble, nothing for the game, and what the game says is not acted on. For the DLL we are gone, as before. Back again we look at everything as after a new start: the character and the bags, who is near, quests, chat.
// Without keepscene the client says that it closes us and throws us away in the same call, so none of this happens: it begins with the next frame.
// If anything of ours is open or under way when the scene begins (often a talk), it is ended as by being thrown away, and we are made anew at the end of the scene. Windows of the game are not closed by us for a scene.
class SwlPadRest {
    static var asked:Boolean = false; static var rests:Boolean = false; static var clocks:Array = []; // asked: the client has hidden us; rests: we have done what belongs to it; clocks: what runs by itself, and is stopped meanwhile
    static function watch(mc:MovieClip):Void { asked = rests = false; clocks = []; mc.OnModuleDeactivated = function() { SwlPadRest.asked = true; }; mc.OnModuleActivated = function() { SwlPadRest.asked = false; }; } // called by the client
    static function gone():Void { asked = rests = false; clocks = []; }
    static function hold(mc:MovieClip):Boolean { // true: nothing to do in this frame
        if (asked != rests) { rests = asked; var h:SwlPadBar = SwlPadBar.inst; if (h != undefined) { if (!rests) up(h); else if (free(h)) down(h); else { h.stop(); SwlPadBar.inst = undefined; empty(mc); SwlPadBar.say("a scene, something was open: made anew after it"); } } } return rests;
    }
    static function free(h:SwlPadBar):Boolean { // nothing open, nothing under way with the game
        if (h.shown != 0 || h.next != 0 || h.editing || h.placing.up == true || h.later.left.length > 0 || SwlPadStage.live || SwlPadBar.left()) return false; var t:Object = h.screens[10]; if (t.npc != undefined || t.ask.wait.length > 0 || h.screens[9].shop != undefined || h.screens[28].now != undefined || h.screens[23].game.now != undefined || h.screens[27].swap.waits() || h.screens[27].scene.waits()) return false;
        for (var i:Number = 1; i < h.screens.length; i++) if (h.screens[i].parked == true) return false; for (var k:Number = 0; k < SwlPadIdle.ALL.length; k++) if (SwlPadIdle.busy(h.screens[SwlPadIdle.ALL[k][0]])) return false; return true;
    }
    static function parts(mc:MovieClip):Array { var a:Array = []; for (var k:String in mc) { var c:Object = mc[k]; if (typeof(c) == "movieclip" && c._parent == mc && c.getDepth() >= 0 && c.getDepth() < 1000) a.push(c); } return a; } // ours have small numbers
    static function empty(mc:MovieClip):Void { var a:Array = parts(mc); while (a.length) a.pop().removeMovieClip(); }
    static function down(h:SwlPadBar):Void {
        h.tip.gone(); clocks = []; var a:Array = parts(h.root); for (var i:Number = 0; i < a.length; i++) if (a[i].onEnterFrame != undefined) { clocks.push({c:a[i], f:a[i].onEnterFrame}); delete a[i].onEnterFrame; }
        SwlPadCfg.flush(); SwlPadBar.front(3); SwlPadBar.reticle(true); h.belongings(false); h.potions(false); h.target.stop(); h.tracker.rest(true);
        h.gains.stop(); var low:MovieClip = h.gains.mc._parent; h.gains.mc.removeMovieClip(); h.gains = new SwlPadGains(low, h); h.gains.apply(); SwlPadBar.say("a scene, the interface rests");
    }
    static function up(h:SwlPadBar):Void {
        var began:Number = getTimer();
        while (clocks.length) { var o:Object = clocks.pop(); if (o.c._parent != undefined && o.c.onEnterFrame == undefined) o.c.onEnterFrame = o.f; }
        SwlPadBar.front(0); SwlPadBar.reticle(SwlPadCfg.num("HUD.Reticle") != 0); h.linked = false; h.uses = h.presses = h.hits = undefined; h.asked = h.told = h.claim = h.opening = h.toldDeep = h.busy = 0; h.echoes = []; h.line = undefined; // numbers of the DLL: what happened meanwhile is not made up for
        h.screens[10].check = undefined; var d:SwlPadDailyGame = h.screens[23].game; d.were = [false, false]; d.due = false; d.sent = d.asks = 0; d.called(); h.party.alive(); if (Number(h.chat.number.GetValue()) > 0) h.chat.number.SetValue(0); h.tracker.rest(false); SwlPadFeel.hp = -1; SwlPadFeel.waits = undefined; SwlPadFeel.told = {}; // no push for what happened in the scene
        h.away = true; h.arrive.went = true; SwlPadBar.say("the scene is over, the interface is back, " + (getTimer() - began) + " ms"); // the character's things are read anew, and then as after a teleport, see SwlPadArrive
    }
}
