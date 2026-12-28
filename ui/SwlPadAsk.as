// The question before anything that costs something or cannot be undone, for the windows with items: SwlPadSure's bar, what a yes does, and what the question is about.
// Once that changes, the question is void, and for a moment Cross does nothing at all: it was meant for the question.
// It also remembers what was drawn under the cursor. Bags and lists change by themselves, and a button must never reach something the player has not seen there.
class SwlPadAsk {
    static var CALM:Number = 350; static var AFTER:Number = 700; static var CHANGED:String = "Something changed here. Look again."; // ms
    var one:SwlPadSure; var two:SwlPadSure; var now:SwlPadSure; var act:Function; var print:Function; var was:String; var voidAt:Number; var seen:String; var newAt:Number; var moved:Boolean;
    function SwlPadAsk(p:MovieClip, n:String, x:Number, y:Number, w:Number) { two = new SwlPadSure(p, n + "2", x, y - 24, w, 50); one = new SwlPadSure(p, n, x, y, w); now = one; voidAt = newAt = -99999; was = seen = ""; moved = true; } // the bar for long questions grows upwards
    function open():Boolean { return now.asks(was); }
    function ask(words:String, about:Function, yes:Function):Void { // about: gives a text that changes when what is asked about does
        no(); one.words.text = words; now = one.words.high > 30 ? two : one; print = about; act = yes; was = "?" + about(); now.yes(was); now.show(words);
    }
    function no():Void { now.no(); was = ""; act = print = undefined; }
    function lost():Void { no(); voidAt = getTimer(); } // what Cross was meant for is gone
    function look():Boolean { if (!open() || "?" + print() == was) return false; lost(); return true; } // true: the question has just become void
    function press(b:Number):Boolean { // true: the button was for the question
        if (!open()) return b == SwlPadMenu.CROSS && getTimer() - voidAt < AFTER;
        if (b == SwlPadMenu.CROSS) { var f:Function = act; if (now.yes(was)) { no(); f(); } return true; } no(); return b == SwlPadMenu.SQUARE; // any other button drops it and still does its own thing
    }
    // ---- what is under the cursor ----
    function touch():Void { moved = true; } // at the start of every press: what changes now is the player's doing
    function saw(k:String):Void { if (k != seen) { newAt = moved ? -99999 : getTimer(); seen = k; } moved = false; } // whenever it is drawn
    function steady(k:String):Boolean { if (k != seen) { seen = k; newAt = getTimer(); moved = false; return false; } return getTimer() - newAt > CALM; } // a second press right after a refused one is refused too
}
