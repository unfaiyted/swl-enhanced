// How a button in our menus feels, for the "rumble" addon. The DLL gives the click itself, at the press (src/click.h), so here is only what it cannot know: "felt <n> <what> <press>" with 2 refused, 3 nothing more in that direction, 4 it worked, 1 it did something after all. Nothing is said for an ordinary press.
class SwlPadTouch {
    static var SURE:Object = {s1:true, s35:true}; // the screens where we say "nothing more": settings and controller. On others something may move that our numbers do not show; there every press keeps its click (FEEL=1 test/ui.sh finds such)
    static var next:Number = 0; static var now:Number = 0; static var button:Number = -1; static var was:Array; static var dead:String = ""; static var presses_:Number = 0; // now: the press being worked on, or the last one; 0 if the mouse did it. dead: the direction that led nowhere
    static function tell(what:Number):Void { if (now > 0) SwlPadCfg.steps("felt", what, now); }
    static function press(n:Number, b:Number):Void { next = SwlPadFeel.wants("Menu") ? n : 0; button = b; }
    static function flat(b:Number):Boolean { return b < 4 || b == 8 || b == 9 || b == 16 || b == 17; } // D-pad and shoulder buttons only move something of ours, and what they move can be seen in our own numbers. The others may ask the game for something
    static function key():String { return SwlPadBar.inst.opening + "|" + SwlPadBar.inst.shown + "|" + button; }
    static function before():Void { now = next; next = 0; was = now > 0 && flat(button) && SURE["s" + SwlPadBar.inst.shown] ? shape() : undefined; }
    static function after(said:Boolean):Void {
        if (!(now > 0)) return; var k:String = key(); if (was == undefined) { dead = ""; return; } if (said || !same(was, shape())) { if (dead == k) tell(1); dead = ""; } else if (dead != k) { dead = k; tell(3); } was = undefined;
    }
    static function says(kind:String):Void { if (!SwlPadFeel.wants("Menu")) return; if (kind == "refuse") tell(2); else if (kind == "done" || kind == "learn") tell(4); }
    // All numbers, texts and switches of the screen that has the buttons, two parts deep, and our settings. If none of them has changed, the press did nothing. In doubt it did something.
    static function same(a:Array, b:Array):Boolean { // a screen may note when it was last touched: a number that has become the time of this moment is no change
        if (a.length != b.length) return false; var t:Number = getTimer(); for (var i:Number = 0; i < a.length; i++) if (a[i] !== b[i] && String(a[i]) != String(b[i]) && !(typeof b[i] == "number" && b[i] > 1000 && Math.abs(t - b[i]) < 200)) return false; return true;
    }
    static function shape():Array { var s:SwlPadBar = SwlPadBar.inst; var out:Array = [s.shown, SwlPadCfg.changes, s.live, s.cursor]; if (s.shown > 0) part(s.screens[s.shown], out, 3); if (out.length >= 600) out.push(presses_++); return out; }
    static function part(o:Object, out:Array, deep:Number):Void {
        for (var k:String in o) { var v:Object = o[k]; var t:String = typeof v; if (t == "number" || t == "string" || t == "boolean") out.push(v); else if (t == "object" && v != null && deep > 0 && k.charAt(0) != "_" && !(v instanceof SwlPadBar) && !(v instanceof Array) && !(v instanceof TextField) && out.length < 600) part(v, out, deep - 1); }
    }
}
