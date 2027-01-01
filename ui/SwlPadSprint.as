// The addon "sprint" (docs/pets.md, "Sprint by itself"): once you have run for a moment outside a fight, it asks the game for the sprint you have chosen, once, as the game's own sprint button does.
// Both UIs have a copy of it, see ui/bare.sh. They call look() a few times a second while the addon is on, and rest() when it is off.
// The game's function switches both on and off. So the state is read right before, nothing is asked while an answer is awaited, and if the sprint ends and it was not us, it is left alone until you stand still.
import com.GameInterface.SpellBase; import com.GameInterface.DistributedValue; import com.GameInterface.Game.Character;
class SwlPadSprint {
    static var BUFFS:Array = [7481588, 7758936, 7758937, 7758938, 9114480, 9115262]; // one for each speed, the same for every mount; the mounts window has the same list
    static var EVERY:Number = 90; static var GAP:Number = 2500; static var ANSWER:Number = 4000; static var QUIET:Number = 5000; static var PAUSES:Array = [10, 30, 60, 120, 300]; // ms between two looks; a longer one is a scene or a loading screen; for the server; after a fight; seconds after the first refusal, the second and so on
    static var SHOPS:Array = ["bank_window", "tradepost_window"];
    static var STANDS:Number = .5; static var RUNS:Number = 2; static var JUMP:Number = 40; // metres a second: below it you stand, from it on you run, and what no legs and no mount can do
    var at:Number; var x:Number; var z:Number; var zone:Number; var ran:Number; var stood:Number; var was:Boolean; var asked:Number; var fails:Number; var wait:Number; var off:Boolean; var lost:Number; var fought:Number; var casts:Boolean; var castAt:Number; var who:Object; // ran: since when you run; was: you sprinted at the last look; asked: when, 0 no answer is awaited; off: ended by hand; lost: when
    function SwlPadSprint() { at = lost = fought = castAt = -99999; asked = fails = wait = stood = 0; was = off = casts = false; }
    static function say(s:String):Void { _global.com.GameInterface.LogBase.Warning("SwlPad", "sprint: " + s); }
    static function up(c:Object):Boolean { var b:Object = c.m_InvisibleBuffList; for (var i:Number = 0; i < BUFFS.length; i++) if (b[BUFFS[i]] != undefined) return true; return false; }
    static function open(c:Object):Boolean { return c != undefined && c._parent != undefined && c._visible != false; }
    static function talks():Boolean { // with somebody of the game, a shop or another player
        var o:Object = _root["dialoguecontroller"]["m_DialogueWindows"]; for (var k:String in o) if (o[k]["IsLocked"]() == true) return true; /* there is one for everybody you walk past, and locked means that you talk */ for (var i:Number = 0; i < SHOPS.length; i++) if (DistributedValue.GetDValue(SHOPS[i], false) == true) return true; return open(_root["tradecontroller"]["m_TradeWindow"]) || open(_root["shopcontroller"]["m_Window"]);
    }

    // ---- casts ----
    function hear(c:Object):Void { // c: you, or nobody any more
        if (who != undefined) { who.SignalCommandStarted.Disconnect(begins, this); who.SignalCommandEnded.Disconnect(ends, this); who.SignalCommandAborted.Disconnect(ends, this); } who = c; casts = false; if (c == undefined) return;
        c.SignalCommandStarted.Connect(begins, this); c.SignalCommandEnded.Connect(ends, this); c.SignalCommandAborted.Connect(ends, this); c.ConnectToCommandQueue();
    }
    function begins():Void { casts = true; castAt = getTimer(); if (castAt - lost < 1500) off = false; } // the cast has ended it, not you
    function ends():Void { casts = false; castAt = getTimer(); }

    // ---- what you do ----
    function rest():Void { if (who != undefined) hear(undefined); at = -99999; asked = 0; } // switched off
    function press():Void { off = false; wait = 0; } // you have switched it on: whatever it was waiting for. How often the game refused is kept, so the next pause is no shorter
    function anew(c:Object, pf:Number):Void { zone = pf; ran = undefined; off = was = false; asked = stood = 0; hear(c); } // another place, up again, after a scene: you have to run for a moment again
    function look(after:Number, busy:Boolean, led:Boolean):Void { // after: seconds you have to run first; busy: a window has you; led: you follow somebody, which only walks
        var n:Number = getTimer(); var gap:Number = n - at; if (gap < EVERY) return; var c:Object = Character.GetClientCharacter(); if (c == undefined) return; at = n;
        var p:Object = c.GetPosition(_global.Enums.AttractorPlace.e_Ground); var dx:Number = p.x - x; var dz:Number = p.z - z; x = p.x; z = p.z; var v:Number = Math.sqrt(dx * dx + dz * dz) * 1000 / gap; var pf:Number = c.GetPlayfieldID();
        if (isNaN(v) || gap > GAP || v > JUMP || pf != zone || c.IsDead() == true) { anew(c, pf); was = up(c); return; }
        var now:Boolean = up(c); if (casts && n - castAt > 20000) casts = false; // an end we never heard of
        if (c.IsInCombat() == true) { if (n - lost < 3000) off = false; /* the fight has ended it */ fought = n; asked = 0; ran = undefined; was = now; return; }
        if (was && !now) { asked = 0; if (!casts && n - castAt > 1500) { off = true; lost = n; say("ended, not by us, so it rests until you stand still"); } } was = now;
        if (asked > 0) { if (now) { asked = fails = 0; say("on"); } else if (n - asked > ANSWER) { asked = 0; var s:Number = PAUSES[Math.min(fails, PAUSES.length - 1)]; wait = n + s * 1000; fails++; say("refused " + fails + " times, the next try in " + s + " s at the earliest"); } }
        if (v < STANDS) { if (stood == 0) stood = n; else if (n - stood >= 200) { ran = undefined; off = false; } return; } stood = 0; if (led || v < RUNS) { ran = undefined; return; } if (ran == undefined) ran = n;
        if (now || off || asked > 0 || busy || casts || n - castAt < 1000 || n - fought < QUIET || n < wait || n - ran < after * 1000 || talks()) return; if (DistributedValue.GetDValue("PetsSprints_Allowed", true) == false) return;
        asked = n; say("asked the game, after " + Math.round((n - ran) / 100) / 10 + " s"); var S:Object = SpellBase; S.SummonMountFromTag(); // without a number: what the game's sprint button does, with the sprint or mount chosen there
    }
}
