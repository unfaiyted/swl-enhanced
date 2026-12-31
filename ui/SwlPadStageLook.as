// One step into a screen, only to look, for the developer's stage: its button "look", which no controller has (docs/stage.md). The small map becomes the large one; the list of addons goes to the page of Perf, and from there to the next one; the Hotbar window shows what can go on a slot.
// The player gets there with Cross or Triangle, which the stage never presses. In there it may go on with the buttons below, and none of them chooses anything.
class SwlPadStageLook {
    static var BUTTON:Number = 18; // LOOK in src/stage.h
    static function can(h:SwlPadBar):Boolean { var s:Object = h.screens[h.shown]; return h.shown == 18 ? s.big != true && s.goals.pick.open != true : h.shown == 32 ? s.sure.key == "" : h.shown == 34 ? s.page == 0 && !s.deep() : false; }
    static function go(h:SwlPadBar):Void { var s:Object = h.screens[h.shown]; if (h.shown == 18) s.enlarge(0); else if (h.shown == 32) { if (s.inside) s.next(); else s.peek("perf"); } else s.peek(); }
    static function inside(h:SwlPadBar):Boolean { var s:Object = h.screens[h.shown]; return h.shown == 18 ? s.big == true && s.goals.pick.open != true : h.shown == 32 ? s.inside == true && s.sure.key == "" : h.shown == 34 ? s.picking == true : false; }
    static function may(n:Number, b:Number):Boolean { return b < 2 || (b < 4 && n != 32) || ((b == 8 || b == 9) && n != 18); } // on the page of an addon left and right change settings
}
