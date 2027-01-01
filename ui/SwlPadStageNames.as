// The "clean" switch of the stage, docs/stage.md: names of people in our UI are replaced by invented ones, the chat and the game's displays with names in them are hidden. All of it is put back afterwards.
// The names themselves and the texts are in SwlPadNames. Names are never logged.
import com.GameInterface.DistributedValue; import com.GameInterface.Game.Character;
class SwlPadStageNames {
    static var NOTE:String = "Welcome! We meet on Fridays for dungeons, and help each other with everything else.";
    static var GAME:Array = ["NametagController", "Fifo", "TeamGUI", "TargetInfo", "FriendlyMenu"]; // the game's displays with names: name tags, short messages, team, target
    static var gone:Array = []; static var ready:Boolean = false;

    static function begin():Void { end(); SwlPadNames.begin(); ready = false; }
    static function end():Void {
        SwlPadNames.end(); ready = false;
        for (var j:Number = 0; j < gone.length; j++) if (gone[j]._parent != undefined) gone[j]._visible = true; if (gone.length) SwlPadBar.inst.log.apply(); gone = [];
    }
    static function tidy(h:SwlPadBar):Boolean { return ready && h.log.hidden && !h.log.lifted && DistributedValue.GetDValue(SwlPadLog.OFF, false) == true; } // the game's own chat is drawn by the client itself: only its switch hides it

    // ---- whose names ----
    static function collect(h:SwlPadBar):Void {
        var c:Object = Character.GetClientCharacter(); SwlPadNames.person(SwlPadCabalData.name(), SwlPadNames.CABAL); SwlPadNames.me(c);
        var a:Array = SwlPadParty.order(); for (var i:Number = 0; i < a.length; i++) if (!a[i].me) { SwlPadNames.person(a[i].el.m_Name); SwlPadNames.person(Character.GetCharacter(a[i].id).GetName()); }
        SwlPadNames.friends();
        var T:Array = [c.GetOffensiveTarget(), c.GetDefensiveTarget()]; for (var t:Number = 0; t < 2; t++) if (SwlPadTarget.real(T[t]) && T[t].IsPlayer() == true) SwlPadNames.person(Character.GetCharacter(T[t]).GetName()); ready = true;
    }

    // ---- every frame ----
    static function frame(h:SwlPadBar):Void {
        if (!ready || h.tick % 10 == 0) collect(h); if (SwlPadStagePlay.writes(h)) h.root.chatlog._visible = true; else away(h.root.chatlog); for (var i:Number = 0; i < GAME.length; i++) away(SwlPadMessages.part(GAME[i]));
        var note:TextField = h.screens[25].note; if (h.shown == 25 && note.text != "" && note.text != NOTE) SwlPadNames.change(note, NOTE); SwlPadNames.walk(h.root);
    }
    static function away(c:MovieClip):Void { if (c._parent == undefined || !c._visible) return; c._visible = false; for (var i:Number = 0; i < gone.length; i++) if (gone[i] == c) return; gone.push(c); }
}
