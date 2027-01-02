// What SwlPadRecord measures of the small interface, and of the hotbars for mouse and keyboard beside it.
import com.GameInterface.Game.Character;
class SwlPadSmallRec {
    static function clear():Void {}
    static function parts():Array {
        var b:SwlPadSmall = SwlPadSmall.inst; var T:Array = [["state.xml, asking", b, "poll"], ["state.xml, reading", b, "heard"], ["facts for addons", b, "tell"], ["following", b.trail, "frame"], ["the open window", b.page, "frame"], ["the first questions", b.setup, "frame"], ["windows for a controller", b.pad, "frame"], ["choosing somebody", b.pick, "frame"], ["the small button", b.button, "frame"]];
        var d:Object = _global.SwlPadDesk.inst; if (d != undefined) T.push(["hotbars: asking", d, "poll"], ["hotbars: reading", d, "heard"], ["hotbars: drawing", d, "work"], ["hotbars: is somebody typing", d, "typing"], ["hotbars: the game's bar hidden", d, "cover"], ["hotbars: more commands", d.tags, "frame"], ["hotbars: targets", d.target, "frame"], ["hotbars: window", d.page, "frame"], ["hotbars: the rest", d, "frame"]); T.push(["the step itself", b, "frame", 2]); return T;
    }
    static function taken():Boolean { return false; }
    static function few():Array {
        var b:SwlPadSmall = SwlPadSmall.inst; var T:Array = [["state.xml, reading", b, "heard"], ["the open window", b.page, "frame"]]; var d:Object = _global.SwlPadDesk.inst; if (d != undefined) T.push(["hotbars: reading", d, "heard"], ["hotbars: drawing", d, "work"], ["hotbars: the rest", d, "frame"]); T.push(["the step itself", b, "frame", 2]); return T;
    }
    static function signals():Array { var me:Object = Character.GetClientCharacter(); if (who == undefined || !who.GetID().Equal(me.GetID())) who = me; return [[who, "SignalStatChanged", "life and values, yours"], [who, "SignalBuffAdded", "effect added, yours"], [who, "SignalBuffUpdated", "effect renewed, yours"], [who, "SignalBuffRemoved", "effect gone, yours"]]; } static var who:Object; // the client may hand out another object for the same character each time
    static function near():Object { return undefined; } // nobody here keeps a list, so SwlPadRecord does
    static function window():Number { return SwlPadSmall.inst.page.open ? 33 : 0; }
    static function made():Number { var n:Number = _global.GUIFramework.SFClipLoader.m_NextClipID; return n > 0 ? n : 0; }
}
