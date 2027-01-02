// The addon "sprint" (docs/pets.md, "Sprint by itself"): once you have run for a moment outside a fight, it asks the game for the sprint you have chosen, once, as the game's own sprint button does.
// Both UIs have a copy of it, see ui/bare.sh. They call look() a few times a second while the addon is on, and rest() when it is off.
// The game's function switches both on and off. So the state is read right before, and nothing is asked while an answer is awaited. It is left alone until you stand still only if you have ended it yourself, and that it knows: key() is called for each press of the sprint key and for our own mounts.
// A fight tells its end by a signal, and then the next look asks at once if you run. A refusal soon after that is no reason to rest for long, so a few more tries follow quickly.
import com.GameInterface.SpellBase; import com.GameInterface.DistributedValue; import com.GameInterface.Game.Character;
class SwlPadSprint {
    static var BUFFS:Array = [7481588, 7758936, 7758937, 7758938, 9114480, 9115262]; // one for each speed, the same for every mount; the mounts window has the same list
    static var EVERY:Number = 90; static var GAP:Number = 2500; static var ANSWER:Number = 4000; static var PAUSES:Array = [10, 30, 60, 120, 300]; // ms between two looks; a longer one is a scene or a loading screen; for the server; seconds after the first refusal, the second and so on
    static var SOON:Array = [500, 1000, 2000, 3000]; static var FRESH:Number = 10000; static var CAUSE:Number = 2000; static var HAND:Number = 3000; static var LATE:Number = 600; static var BRIEF:Number = 3000; // after a fight, or an end that was not yours: how long the first answers are awaited before it asks again, in ms, and for how long that holds; a fight that begins so soon after the end has caused it; a press so long before the end was it, or so soon after it, as we hear of both on different ways; a sprint that lasts no longer was ended by the place
    static var SHOPS:Array = ["bank_window", "tradepost_window"];
    static var STANDS:Number = .5; static var RUNS:Number = 2; static var JUMP:Number = 40; static var LEAP:Number = 8; static var STRETCH:Number = 400; // metres a second: below it you stand, from it on you run, and what no legs and no mount can do, if it is so many metres as well (after a long frame the place catches up at once); ms over which the speed has to hold on average, as two looks alone are too rough to tell walking from running
    var at:Number; var T:Array; var X:Array; var Z:Array; var slow:Number; var still:Boolean; var zone:Number; var ran:Number; var stood:Number; var was:Boolean; var asked:Number; var fails:Number; var wait:Number; var off:Boolean; var lost:Number; var casts:Boolean; var castAt:Number; var who:Object; // T, X, Z: the last looks, when and where; slow: looks in a row in which you did not run; still: nothing to watch closely; ran: since when you run; was: you sprinted at the last look; asked: when, 0 no answer is awaited; off: ended by hand; lost: when it ended, by whatever
    var fights:Boolean; var turned:Number; var over:Number; var tries:Number; var took:Number; var pressed:Number; var onAt:Number; var brief:Number; var why:String; var told:Number; var news:Boolean; var said:Boolean; var quick:Boolean; // turned: when fights has changed; over: when the last fight ended; tries: quick ones since then; took: how long the answers took lately, ms, so that a slow one is not asked for twice; pressed: your sprint key; onAt: when it began; brief: how many in a row ended at once; why, told: what has kept it from asking after the fight, and how often that was said; news: we listen to the game's short messages; said: one has come; quick: the sprint came after more than one request in a row
    function SwlPadSprint() { at = lost = over = turned = castAt = pressed = onAt = -99999; asked = fails = wait = stood = tries = took = brief = told = 0; was = off = casts = still = fights = news = said = quick = false; clear(); }
    function clear():Void { T = []; X = []; Z = []; slow = 0; }
    static function say(s:String):Void { _global.com.GameInterface.LogBase.Warning("SwlPad", s); }
    function since(n:Number):String { return over > 0 && n - over < 60000 ? ", " + Math.round((n - over) / 100) / 10 + " s after the fight" : ""; }
    static function up(c:Object):Boolean { var b:Object = c.m_InvisibleBuffList; for (var i:Number = 0; i < BUFFS.length; i++) if (b[BUFFS[i]] != undefined) return true; return false; }
    static function open(c:Object):Boolean { return c != undefined && c._parent != undefined && c._visible != false; }
    static function talks():Boolean { // with somebody of the game, a shop or another player
        var o:Object = _root["dialoguecontroller"]["m_DialogueWindows"]; for (var k:String in o) if (o[k]["IsLocked"]() == true) return true; /* there is one for everybody you walk past, and locked means that you talk */ for (var i:Number = 0; i < SHOPS.length; i++) if (DistributedValue.GetDValue(SHOPS[i], false) == true) return true; return open(_root["tradecontroller"]["m_TradeWindow"]) || open(_root["shopcontroller"]["m_Window"]);
    }

    // ---- casts ----
    function hear(c:Object):Void { // c: you, or nobody any more
        if (who != undefined) { who.SignalCommandStarted.Disconnect(begins, this); who.SignalCommandEnded.Disconnect(ends, this); who.SignalCommandAborted.Disconnect(ends, this); who.SignalToggleCombat.Disconnect(combat, this); } who = c; casts = false; listen(false); if (c == undefined) return;
        c.SignalCommandStarted.Connect(begins, this); c.SignalCommandEnded.Connect(ends, this); c.SignalCommandAborted.Connect(ends, this); c.SignalToggleCombat.Connect(combat, this); c.ConnectToCommandQueue();
    }
    function begins():Void { casts = true; castAt = getTimer(); }
    function ends():Void { casts = false; castAt = getTimer(); }

    // ---- fights, and what the game says ----
    function combat(v:Boolean):Void { // the game's signal, and for safety each look as well
        if (v == fights) return; var n:Number = getTimer(); turned = n; fights = v == true; asked = 0; listen(false); tries = brief = 0; if (!fights) { over = n; still = false; wait = 0; why = undefined; told = 0; say("sprint: the fight is over"); return; }
        if (n - lost < CAUSE) { off = false; say("sprint: a fight begins " + Math.round((n - lost) / 100) / 10 + " s after the end, so that was it"); }
    }
    function listen(v:Boolean):Void { said = false; if (v == news) return; news = v; var C:Object = _global.com.GameInterface.Chat.SignalShowFIFOMessage; if (v) C.Connect(hears, this); else C.Disconnect(hears, this); } // only while an answer is awaited
    function hears(s:String):Void { if (said) return; said = true; say("sprint: the game says: " + String(s).split("\n").join(" ").substr(0, 80)); }

    // ---- what you do ----
    function key():Void { // you have pressed the sprint key, or got on or off with a slot or window of ours
        var n:Number = getTimer(); pressed = n; asked = 0; listen(false); if (!up(Character.GetClientCharacter()) && !was && n - lost < LATE) hand(n); }
    function hand(n:Number):Void { off = true; say("sprint: ended by you, so it rests until you stand still"); }
    function kept(n:Number, s:String):Void { if (s == why) return; why = s; if (over > 0 && n - over < 60000 && ++told < 13) say("sprint: not now: " + s + since(n)); }
    function rest():Void { if (who != undefined) hear(undefined); at = -99999; asked = 0; fights = false; over = -99999; clear(); } // switched off
    function press():Void { off = false; wait = tries = brief = 0; } // you have switched it on: whatever it was waiting for. How often the game refused is kept, so the next pause is no shorter
    function anew(c:Object, pf:Number):Void { zone = pf; ran = undefined; off = was = still = false; lost = -99999; asked = stood = 0; clear(); hear(c); } // another place, up again, after a scene: you have to run for a moment again
    function keep(n:Number, p:Object):Void { T.push(n); X.push(p.x); Z.push(p.z); }
    function way(i:Number, p:Object):Number { var dx:Number = p.x - X[i]; var dz:Number = p.z - Z[i]; return Math.sqrt(dx * dx + dz * dz); } // metres from there to here
    function look(after:Number, busy:Boolean, led:Boolean):Void { // after: seconds you have to run first; busy: a window has you; led: you follow somebody, which only walks
        var n:Number = getTimer(); var gap:Number = n - at; if (gap < EVERY) return; var c:Object = Character.GetClientCharacter(); if (c == undefined) return; at = n;
        var p:Object = c.GetPosition(_global.Enums.AttractorPlace.e_Ground); var pf:Number = c.GetPlayfieldID(); var l:Number = T.length; var d:Number = l ? way(l - 1, p) : 0; var v:Number = d * 1000 / gap; // v: since the last look
        if (!l || isNaN(d) || gap > GAP || (v > JUMP && d > LEAP) || pf != zone || c.IsDead() == true) { anew(c, pf); if (p.x != undefined) keep(n, p); was = up(c); return; }
        while (T.length > 1 && n - T[1] >= STRETCH) { T.shift(); X.shift(); Z.shift(); } var mean:Number = way(0, p) * 1000 / (n - T[0]); keep(n, p); // over the last 400 ms, or longer if the looks are far apart
        var now:Boolean = up(c); if (casts && n - castAt > 20000) casts = false; // an end we never heard of
        var f:Boolean = c.IsInCombat() == true; if (f != fights && n - turned > 1000) combat(f); /* the signal may come a moment before the word */ still = fights;
        if (was && !now) { // ended. By whom?
            asked = 0; lost = n; tries = 0; listen(false); if (f || fights || n - over < 1000) say("sprint: the fight has ended it"); /* in a fight the looks are half a second apart, so a short one may be over already */ else if (pressed > onAt && n - pressed < HAND) hand(n); else { if (ran != undefined) ran = n; brief = n - onAt < BRIEF ? brief + 1 : 0; if (brief > 0 && quick) took = Math.max(took, 1000); /* perhaps the first answer was only late, and our second request has ended it: more patience from now on */ if (brief < 2) say("sprint: ended, not by you: it starts again when you have run for a moment"); else { var r:Number = PAUSES[Math.min(brief - 2, PAUSES.length - 1)]; wait = n + r * 1000; say("sprint: ended at once " + brief + " times, the next try in " + r + " s at the earliest"); } }
        }
        if (now && !was) { onAt = n; off = false; quick = tries > 0; if (asked == 0) say("sprint: on, not by us" + since(n)); } was = now;
        if (asked > 0) {
            if (now) { took = Math.max(took * .5, n - asked); say("sprint: on, answered in " + Math.round((n - asked) / 100) / 10 + " s" + since(n)); asked = fails = tries = 0; listen(false); }
            else { var soon:Boolean = tries < SOON.length && n - Math.max(over, lost) < FRESH; if (n - asked > (soon ? Math.max(SOON[tries], Math.min(took * 1.5 + 200, 2000)) : ANSWER)) {
                asked = 0; listen(false); if (soon) { tries++; say("sprint: no answer, quick try " + tries + since(n)); } else { var s:Number = PAUSES[Math.min(fails, PAUSES.length - 1)]; wait = n + s * 1000; fails++; say("sprint: refused " + fails + " times, the next try in " + s + " s at the earliest"); } } }
        }
        if (v < STANDS) { if (stood == 0) stood = n; else if (n - stood >= 200) { ran = undefined; off = false; if (!fights && !now) kept(n, "you stand"); } return; } stood = 0; if (led) { ran = undefined; return; } if (v < RUNS) { if (++slow > 1 || mean < RUNS) ran = undefined; return; } slow = 0; /* one slow look may be a long frame */ if (ran == undefined || (n - ran > STRETCH && mean < RUNS)) ran = n; if (mean < RUNS) return;
        if (f || fights || now || asked > 0) return; // while you fight it only goes on looking whether you run, so that it can ask as soon as the fight is over
        if (off) { kept(n, "you have ended it yourself"); return; } if (n - pressed < 1500) return; /* the game is at your own press */ if (busy) { kept(n, "a window"); return; } if (casts || n - castAt < (n - over < FRESH ? 200 : 1000)) { kept(n, "a cast"); return; } if (n < wait) { kept(n, "a pause, as it was refused"); return; } if (n - ran < after * 1000) { kept(n, "you have only begun to run"); return; }
        if (talks()) { kept(n, "you talk or trade"); return; } if (DistributedValue.GetDValue("PetsSprints_Allowed", true) == false) { kept(n, "the game allows no sprint now"); return; }
        asked = n; why = undefined; listen(true); say("sprint: asked the game, after " + Math.round((n - ran) / 100) / 10 + " s" + since(n)); var S:Object = SpellBase; S.SummonMountFromTag(); // without a number: what the game's sprint button does, with the sprint or mount chosen there
    }
}
