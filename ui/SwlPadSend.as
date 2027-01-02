// How a finished line gets to the game: one at a time, and it is only gone ("done") once the DLL has pressed Enter for it. If not, SwlPadLog.refuse() gives it back to where it was written.
import com.GameInterface.DistributedValue;
class SwlPadSend {
    static var WAY:String = "SwlPadChatWay"; /* for this session of the game: how a line can be sent ("hidden", or "shown" if the game's window has to be there) */ static var PAD:Number = 1; static var OURS:Number = 2; static var PRESS:Number = 6000; /* who sends a line: the on-screen keyboard, or we (to follow somebody); undefined: our typing bar. The DLL presses Enter for those two within 10 s after the press, and ours takes up to 3 s on the way */ static var nth:Number; /* the number of the last Enter we asked for */
    var log:SwlPadLog; var jobs:Array; var step:Number; var since:Number; var way:String; var echoed:Boolean; var straight:String; var said:Number; var word:Number; var rest:Number; var mine:Number; var around:Boolean;
    function SwlPadSend(l:SwlPadLog) { log = l; jobs = []; step = 0; since = 0; echoed = around = false; said = 0; }
    function send(s:String, d:SwlPadTo, id:String, by:Number):Void { if (s == undefined || s == "") { SwlPadBar.say("chat: a line without words was not sent"); return; } /* a DLL of another version hands lines over in another form: nobody shall read "undefined" */ jobs.push({raw:s, s:SwlPadLinks.expand(d == undefined ? s : d.full(s)), d:d, id:id, by:by, at:getTimer()}); } // d: undefined for a command
    function fits():Boolean { var j:Object = jobs[0]; if (j.by != undefined && getTimer() - j.at > PRESS) { jobs.shift(); step = 0; log.refuse(j, "it had to wait too long"); return false; } if (j.d == undefined || j.d.check()) return true; jobs.shift(); step = 0; log.refuse(j); return false; } // the last look before it goes: it may have waited
    function over():Void { SwlPadLog.answer(jobs.shift().id, "done"); }
    function echo():Void { echoed = true; }
    static function put(s:String):Void { _global.com.GameInterface.Chat.SetChatInput(s); if (nth == undefined) nth = random(90000); nth = nth % 99999 + 1; _global.com.GameInterface.LogBase.Warning("SwlPad", "enter " + nth + " now"); } // not from 1 after a reload: the DLL still has the word about the last one
    function go(r:Number):Void { around = false; put(jobs[0].s); since = getTimer(); rest = r; if (isNaN(word)) { over(); step = 0; since += r; } else step = 3; } // rest: how long the window of the game needs afterwards. A DLL that says nothing about its Enter is taken at its word, as before
    function refused():Boolean { return Math.floor(word / 10) == nth && word % 10 == 2; }
    function entered():Void { // waits for what the DLL says about the Enter: only then the line is gone
        if (refused()) { _global.com.GameInterface.Chat.SetChatInput(""); log.refuse(jobs.shift(), "the DLL has pressed no Enter for it"); } // out of the game's line first, or the next Enter would send it after all
        else if (Math.floor(word / 10) == nth) over(); else if (getTimer() - since > 3000) { over(); SwlPadBar.say("chat: no word about an Enter, so its line is not sent again"); SwlPadChat.print("Your last line may not have been sent."); } else return; step = 0; since += rest;
    }
    // The direct way (src/direct.h, DirectChat in swlpad.ini): the DLL takes the marked line before the game's chat input sees it. said: from state.xml, the number of its last line times ten, plus 0 off, 1 ready, 2 sent, 3 not taken
    function heard(q:Number, e:Number):Void { word = e; said = isNaN(q) ? 0 : q; if (said % 10 == 0 && step < 10) straight = undefined; } // switched on again, it is tried again
    function hand(s:String):Void { mine = Math.floor(said / 10) % 99998 + 1; put("/swlpaddirect " + mine + " " + s); }
    function direct(n:Number):Void { // waits for what became of it. A line is only sent again, the other way, if the DLL says that it was not sent
        var r:Number = Math.floor(said / 10) == mine ? said % 10 : 0;
        if (!echoed && refused()) { _global.com.GameInterface.Chat.SetChatInput(""); step = 0; since = n; log.refuse(jobs.shift(), "the DLL has pressed no Enter for it"); return; }
        if (step == 10) { if (echoed || n - since > 2500) { straight = echoed ? "yes" : "no"; SwlPadBar.say("chat: lines go " + (echoed ? "straight to the game, without its window" : "through the game's window, the direct way does not answer")); step = 0; since = n; } return; } // the DLL presses no second Enter within 200 ms, so the line itself waits 400 after the one that tried the way
        if (r == 2) over(); else if (r == 3) around = true; else if (n - since > 3000) { over(); straight = "no"; SwlPadBar.say("chat: no word about a line, so it is not sent again; the next ones go through the game's window"); SwlPadChat.print("Your last line may not have been sent."); } else return; step = 0; since = n;
    }
    function waits():Boolean { var s:Number = log.host.shown; return log.host.opening > 0 && (s == 10 || s == 21 || s == 24 || s == 28); } // Enter could answer a question, close a trade or go to a computer in the world. Menu::asks() in settings.h says the same
    function work():Void { // one line at a time. The first one finds out whether the game takes it while its window is hidden, with a command of ours that does nothing
        if (step == 3) { entered(); return; } if (jobs.length == 0 || log.typing || waits() || SwlPadStage.live) return; var n:Number = getTimer(); if (way == undefined) { var w:String = String(DistributedValue.GetDValue(WAY, "")); if (w == "hidden" || w == "shown") way = w; } // the game keeps this over a reload only if CharPrefs.xml has declared it, so we never rely on it
        if (step >= 10) { direct(n); return; }
        if (step == 0) { if (n < since + 400 || !fits()) return; since = n; if (log.hidden && said % 10 > 0 && straight != "no" && !around && jobs[0].s.charAt(0) == "/") { echoed = false; step = straight == "yes" ? 11 : 10; if (step == 10) SwlPadLog.say("probe", "now"); hand(step == 10 ? "/padecho" : jobs[0].s); return; } if (!log.hidden || way == "hidden") { go(0); return; } if (way == "shown") { step = 2; log.until = n + 1300; log.lift(true); } else { step = 1; echoed = false; SwlPadLog.say("probe", "now"); put("/padecho"); } }
        else if (step == 1) { if (!echoed && refused()) { step = 0; log.refuse(jobs.shift(), "the DLL has pressed no Enter to try the way"); } else if (echoed || n - since > 1200) { way = echoed ? "hidden" : "shown"; DistributedValue.SetDValue(WAY, way); SwlPadBar.say("chat: lines are sent " + (echoed ? "without" : "through") + " the game's window"); step = 0; since = n; } }
        else if (n - since > 450) { if (fits()) go(500); }
    }
}
