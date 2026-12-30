// The second mode of the developer's stage, docs/showcase.md: the player plays and is filmed. Names and the chat are hidden as on the stage (SwlPadStageNames), nothing else changes and nothing is held back: no screen opens, no button is pressed.
// Tells the DLL whether all names are hidden, and what goes on, so that a scene can begin by itself: "stage <n> play <hidden> <what> <reports handed in>".
class SwlPadStagePlay {
    static var lit:Boolean = false; static var handed:Number = 0; static var said:String = ""; static var FIGHT:Number = 1; static var LOOT:Number = 2; static var TALK:Number = 4; // as in src/stage.h
    static function told(e:Number):Void { var v:Boolean = e == 3; if (v == lit) return; lit = v; said = ""; if (v) SwlPadStageNames.begin(); else SwlPadStageNames.end(); }
    static function writes(h:SwlPadBar):Boolean { return lit && h.log.typing == true; } // then the chat is there, to see what one types. The DLL knows of it first and takes no picture
    static function what(h:SwlPadBar):Number { return (h.character.IsInCombat() == true ? FIGHT : 0) + (SwlPadLoot.bag() != undefined ? LOOT : 0) + (h.screens[10].npc != undefined ? TALK : 0); }
    static function frame(h:SwlPadBar):Void { // the last thing in every frame
        SwlPadStageNames.frame(h); var s:String = "play " + (!writes(h) && SwlPadStageNames.tidy(h) ? 1 : 0) + " " + what(h) + " " + handed; if (s != said || h.tick % 30 == 0) { said = s; SwlPadStage.line(s); }
    }
}
