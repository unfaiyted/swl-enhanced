// "Character select" and "Exit game" of our main menu ask, and that is enough: the player's second Cross there also answers the game's own question for the same thing, by pressing "Exit now" in its window as soon as it is there. See docs/menus.md.
// The answer is good once, for a few seconds, and only for a window that was not there before. In a fight, in an activity of the group finder, or when anything is unclear, the game's window stays up with its countdown, and Circle ends it (SwlPadPrompt).
import com.GameInterface.Game.Character;
class SwlPadLeave {
    static var WAIT:Number = 3000; static var CLOSING:Number = 1000; // ms: how long the answer is good for; how long the window may take to go away afterwards
    static var until:Number = 0; static var gone:Number = 0;
    static function window():Object { // what is in the game's window, or undefined
        var l:Object = _root["logoutwindow"]; if (l == undefined) l = _root["LogoutWindow"]; var w:Object = l["m_Window"]; return SwlPadPrompt.up(l) && SwlPadPrompt.up(w) && SwlPadPrompt.up(w.m_Content) ? w.m_Content : undefined;
    }
    static function held():Boolean { // true: the game's countdown is worth having. Whatever cannot be told counts as such
        var c:Object = Character.GetClientCharacter(); return !(c.IsInCombat() == false) || c.IsThreatened() == true || c.IsDead() == true || SwlPadGroupData.state() == SwlPadGroupData.ACTIVE;
    }
    static function meant():Void { until = held() || window() != undefined ? 0 : getTimer() + WAIT; gone = 0; } // the player has just said yes; call it before the game is asked to leave
    static function busy():Boolean { var n:Number = getTimer(); return n < until || n < gone; } // SwlPadPrompt leaves the window alone meanwhile
    static function look(host:SwlPadBar):Void { // from the clock of SwlPadPopup, every frame, before it looks for windows
        if (until == 0) return; var why:String = getTimer() >= until ? "no window came" : host.shown != 0 ? "another screen was opened" : held() ? "not now" : ""; if (why != "") { until = 0; SwlPadBar.say("leaving: " + why + ", so the game's window asks if it comes"); return; }
        var w:Object = window(); if (w == undefined || w.m_ExitButton == undefined || w.SlotExit == undefined) return;
        until = 0; gone = getTimer() + CLOSING; SwlPadBar.say("leaving: the game's window is answered with your yes from the menu"); w.SlotExit();
    }
    static function stop():Void { until = gone = 0; }
}
