// How a button in our menus feels, for the "rumble" addon. The DLL gives the click itself, at the press (src/click.h), so here is only what it cannot know: "felt <n> <what> <press>" with 2 refused, 4 it worked. Nothing is said for an ordinary press.
// The DLL also knows 3, nothing more in that direction, and 1, it did something after all. We do not say them yet: see docs/rumble.md, "Later".
class SwlPadTouch {
    static var next:Number = 0; static var now:Number = 0; // now: the press being worked on, or the last one; 0 if the mouse did it
    static function press(n:Number):Void { next = SwlPadFeel.wants("Menu") ? n : 0; }
    static function before():Void { now = next; next = 0; }
    static function says(kind:String):Void { if (now > 0 && SwlPadFeel.wants("Menu")) { if (kind == "refuse") SwlPadCfg.steps("felt", 2, now); else if (kind == "done" || kind == "learn") SwlPadCfg.steps("felt", 4, now); } }
}
