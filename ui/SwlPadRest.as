// A cutscene. The client closes the windows of the world for it and opens them at its end, us too: we used to be thrown away and made anew, in the frame that is the longest already. With "keepscene" of Perf (docs/client/loading.md) the client only hides us, tells us so, and shows us again.
// While hidden we do nothing at all: no question to the DLL, no line to it, no sound, no rumble, nothing for the game, and what the game says is not acted on. For the DLL we are gone, as before. Back again we look at everything as after a new start: the character and the bags, who is near, quests, chat.
// Without keepscene the client says that it closes us and throws us away in the same call, so none of this happens: it begins with the next frame.
// A window of ours that is open or in the middle of something with the game (often a talk) is ended as by being thrown away: its own stop(), which is all the game was told of it before. It is made anew at the end of the scene, only it. Windows of the game are not closed by us for a scene.
// While something is moved about on the screen, or one of the parts that are always there has the pad (quests, chat, map), everything is made anew after the scene, as without keepscene.
class SwlPadRest {
    static var asked:Boolean = false; static var rests:Boolean = false; static var clocks:Array = []; static var missing:Array = []; static var all:Boolean = false; /* everything was thrown away: after the scene it waits for a character, see gone.h */ // asked: the client has hidden us; rests: we have done what belongs to it; clocks: what runs by itself, and is stopped meanwhile
    static function watch(mc:MovieClip):Void { gone(); mc.OnModuleDeactivated = function() { SwlPadRest.asked = true; SwlPadRest.hush(true); }; mc.OnModuleActivated = function() { SwlPadRest.asked = false; SwlPadRest.hush(false); }; } // called by the client
    static function hush(yes:Boolean):Void { for (var k:String in _root) { var w:Object = _root[k].m_WeaponStatus; if (w != undefined) w.m_PlaySound = !yes; } } // the game's gauges of the weapons rest as well, and would sound when a weapon is ready or empty
    static function gone():Void { SwlPadMode.drop(); SwlPadMode.goneAt = undefined; /* the game keeps the class */ hush(false); asked = rests = false; clocks = []; missing = []; all = false; }
    static function hold(mc:MovieClip):Boolean { // true: nothing to do in this frame
        if (asked != rests) { rests = asked; if (rests) SwlPadMode.drop(); /* Escape belongs to the scene; the question comes again after it */ var h:SwlPadBar = SwlPadBar.inst; if (h != undefined) { var a:Array = rests ? busy(h) : undefined; if (!rests) up(h); else if (a != undefined) down(h, a); else { h.stop(); SwlPadBar.inst = undefined; empty(mc); SwlPadBar.say("a scene, something was open: made anew after it"); all = true; } } } if (all && !rests && !SwlPadBar.left()) all = false; return rests || all;
    }
    static function busy(h:SwlPadBar):Array { // the windows that are open or have something under way with the game. undefined: not to be told apart, so all of it goes
        if (h.editing || h.placing.up == true || SwlPadStage.live) return undefined; var some:Array = []; var t:Object = h.screens[10]; some[h.shown] = some[h.next] = true; if (t.npc != undefined || t.ask.wait.length > 0) some[10] = true; if (h.screens[9].shop != undefined) some[9] = true; if (h.screens[28].now != undefined) some[28] = true; if (h.screens[23].game.now != undefined) some[23] = true; if (h.screens[27].swap.waits() || h.screens[27].scene.waits()) some[27] = true;
        for (var k:Number = 0; k < SwlPadIdle.ALL.length; k++) { var n:Number = SwlPadIdle.ALL[k][0]; if (SwlPadIdle.busy(h.screens[n])) some[n] = true; } var a:Array = []; for (var i:Number = 1; i < h.screens.length; i++) if (some[i] == true || h.screens[i].parked == true) { if (SwlPadIdle.kind(i) == undefined) return undefined; a.push(i); } return a;
    }
    static function parts(mc:MovieClip):Array { var a:Array = []; for (var k:String in mc) { var c:Object = mc[k]; if (typeof(c) == "movieclip" && c._parent == mc && c.getDepth() >= 0 && c.getDepth() < 1000) a.push(c); } return a; } // ours have small numbers
    static function empty(mc:MovieClip):Void { var a:Array = parts(mc); while (a.length) a.pop().removeMovieClip(); }
    static function down(h:SwlPadBar, open:Array):Void {
        missing = []; for (var o:Number = 0; o < open.length; o++) { var s:Object = h.screens[open[o]]; var m:MovieClip = s.mc != undefined ? s.mc : s.clock; missing.push([open[o], m._name, m.getDepth()]); if (s.stop != undefined) s.stop(); m.removeMovieClip(); } h.shown = h.next = 0;
        h.tip.gone(); clocks = []; var a:Array = parts(h.root); for (var i:Number = 0; i < a.length; i++) if (a[i].onEnterFrame != undefined) { clocks.push({c:a[i], f:a[i].onEnterFrame}); delete a[i].onEnterFrame; }
        SwlPadCfg.flush(); SwlPadBar.front(3); SwlPadBar.reticle(true); h.acts.belongings(false); h.acts.potions(false); h.target.stop(); h.tracker.rest(true);
        h.gains.stop(); var low:MovieClip = h.gains.mc._parent; h.gains.mc.removeMovieClip(); h.gains = new SwlPadGains(low, h); h.gains.apply(); SwlPadBar.say("a scene, the interface rests" + (open.length ? ", windows ended for it: " + open.join(" ") : ""));
    }
    static function up(h:SwlPadBar):Void {
        var began:Number = getTimer();
        while (clocks.length) { var o:Object = clocks.pop(); if (o.c._parent != undefined && o.c.onEnterFrame == undefined) o.c.onEnterFrame = o.f; }
        for (var i:Number = 0; i < missing.length; i++) h.idle.anew(missing[i]); missing = [];
        SwlPadBar.front(0); SwlPadBar.reticle(SwlPadCfg.num("HUD.Reticle") != 0); h.linked = false; h.uses = h.presses = h.hits = undefined; h.asked = h.told = h.claim = h.opening = h.toldDeep = h.busy = 0; h.echoes = []; h.line = undefined; // numbers of the DLL: what happened meanwhile is not made up for
        h.screens[10].check = undefined; var d:SwlPadDailyGame = h.screens[23].game; d.were = [false, false]; d.due = false; d.sent = d.asks = 0; d.called(); h.party.alive(); if (Number(h.chat.number.GetValue()) > 0) h.chat.number.SetValue(0); h.tracker.rest(false); SwlPadFeel.hp = -1; SwlPadFeel.waits = undefined; SwlPadFeel.told = {}; // no push for what happened in the scene
        h.away = true; h.arrive.went = true; SwlPadBar.say("the scene is over, the interface is back, " + (getTimer() - began) + " ms"); // the character's things are read anew, and then as after a teleport, see SwlPadArrive
    }
}
