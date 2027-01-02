// The game's own displays and where they stand: through the settings that the game's own edit mode uses. The one list of them, for the HUD layout of the controller (SwlPadLayout) and for the one of the mouse (SwlPadMove, which has a renamed copy).
import com.GameInterface.DistributedValue;
class SwlPadPlaces {
    static var PARTS:Array = [ // name, the game's module, prefix of its settings
        ["The game's health display", "PlayerInfo", "PlayerInfo"], ["The game's target display", "TargetInfo", "TargetInfo"], ["The game's cast bar", "PlayerCastBar", "PlayerCastbar"], ["The game's cast bar, target", "TargetCastBar", "TargetCastbar"], ["Compass", "Compass", "Compass"], ["Left weapon gauge", "LeftWeaponStatus", "LeftWeaponStatus"], ["Right weapon gauge", "RightWeaponStatus", "RightWeaponStatus"],
        ["Left weapon energy", "LeftEnergy", "LeftEnergy"], ["Right weapon energy", "RightEnergy", "RightEnergy"], ["The game's ability bar", "AbilityBar", "AbilityBar"], ["Ultimate ability", "UltimateAbility", "UltimateAbility"], ["The game's mission tracker", "MissionTracker", "MissionTracker"], ["Notifications", "SignUpNotifications", "SignupNotifications"], ["Minimap", "", "Minimap"], ["PvP score", "PvPMiniScoreView", "PvPMiniScoreboard"], ["Envelope and other notices", "AnimaWheelLink", "AnimaWheelLink"],
        ["Mission timer", "ScryTimer", "ScryTimer"], ["Mission counter", "ScryCounter", "ScryCounter"], ["Mission timer with counter", "ScryTimerCounterCombo", "ScryTimerCounterCombo"], ["Mission progress bar", "ScryProgress", "ScryProgress"]];
    // Shown by the game only now and then, so there is a stand-in for them: about how large, where the game puts them by itself (from the right edge, or -1: in the middle; from above), and an example
    static var RARE:Object = {PvPMiniScoreboard:[300, 54, -1, 30, "PvP score"], ScryTimer:[170, 50, 215, 70, "05:00"], ScryCounter:[170, 50, 215, 30, "3 / 10"], ScryTimerCounterCombo:[170, 50, -1, 35, "05:00     3 / 10"], ScryProgress:[260, 40, -1, 30, "Progress"]};
    // About how large the others are, and where the game puts them by itself: part of the screen and points from there, across and down. For those that are not loaded now
    static var USUAL:Object = {PlayerInfo:[250, 46, .5, -525, 1, -85], TargetInfo:[260, 60, .5, 370, 1, -118], PlayerCastbar:[230, 30, .5, -490, 1, -30], TargetCastbar:[230, 30, .5, 330, 1, -30], Compass:[420, 34, .5, -210, 0, 6], LeftWeaponStatus:[90, 60, .5, -320, 1, -225], RightWeaponStatus:[90, 60, .5, 115, 1, -225], LeftEnergy:[152, 20, .5, -251, 1, -112], RightEnergy:[152, 20, .5, 99, 1, -112], AbilityBar:[500, 60, .5, -250, 1, -115], MissionTracker:[299, 125, 1, -60, 0, 375], SignupNotifications:[44, 44, 0, 11, 0, 38], AnimaWheelLink:[44, 44, 1, -48, 1, -68]};
    static function usual(p:Array):Object { var s:Array = USUAL[p[2]]; var v:Object = Stage["visibleRect"]; var k:Number = num("GUIResolutionScale", 1) * num(p[2] + "Scale", 100) / 100; return {x:v.x + num(p[2] + "X", v.width * s[2] + s[3] * k), y:v.y + num(p[2] + "Y", v.height * s[4] + s[5] * k), w:s[0] * k, h:s[1] * k, k:k}; }
    // The game's list of quests shows nothing at all without a quest, not even in its own edit mode: there only the column for the signs has a frame. Its words stand left of that column, or right of it in the left half of the screen
    static var none:Boolean; static var askedAt:Number;
    static function empty(p:Array):Boolean { // is it there, but with nothing in it? The quests are asked for twice a second at most
        if (p[2] != "MissionTracker") return false; var m:MovieClip = module(p[1]); if (m == undefined || !m._visible || m["m_MissionTrackerItem"] != undefined) return false; var n:Number = getTimer(); if (!(n - askedAt < 500)) { askedAt = n; none = !(com.GameInterface.QuestsBase.GetAllActiveQuests().length > 0); } return none;
    }
    static function quests(x:Number, y:Number, k:Number):Object { var v:Object = Stage["visibleRect"]; var left:Boolean = x - v.x < v.width / 2; return {xMin:left ? x : x - 244 * k, xMax:left ? x + 299 * k : x + 55 * k, yMin:y - 5 * k, yMax:y + 120 * k}; } // where a quest will stand
    static function num(k:String, other:Number):Number { var n:Number = Number(DistributedValue.GetDValue(k)); return isNaN(n) ? other : n; }
    static function module(n:String):MovieClip { if (scry(n)) return found(n); return n == "" ? undefined : _global.com.Utils.HUDController.GetModule(n); }
    // The mission timers and counters are no modules: the client loads each as a clip when a mission wants it, and it knows its own settings. They are looked for only while somebody arranges the screen
    static function scry(n:String):Boolean { return n.substr(0, 4) == "Scry"; }
    static var clips:Object = {}; static var looked:Object = {};
    static function found(n:String):MovieClip {
        var c:MovieClip = clips[n]; if (c != undefined && c._parent != undefined) return c; delete clips[n]; if (getTimer() - looked[n] < 400) return undefined; looked[n] = getTimer();
        for (var k:String in _root) { c = _root[k]; if (typeof(c) == "movieclip" && c["m_EditModeMask"] != undefined && c["m_ScaleMonitor"].GetName() == n + "Scale") { clips[n] = c; return c; } } return undefined;
    }
    static function there(p:Array):Boolean { var m:MovieClip = module(p[1]); return m != undefined && m != null && m._visible && m._alpha > 0; }
    static function stand(p:Array):Object { // where such a one will be when the game shows it
        var s:Array = RARE[p[2]]; var v:Object = Stage["visibleRect"]; var q:Boolean = scry(p[1]); var k:Number = num(p[2] + "Scale", 100) / 100 * (q ? 1 : num("GUIResolutionScale", 1)); var w:Number = s[0] * k; var x:Number = num(p[2] + "X", s[2] < 0 ? (v.width - w) / 2 : v.width - s[0] - s[2]) + (q ? 0 : v.x); var y:Number = num(p[2] + "Y", s[3]) + (q ? 0 : v.y); return {xMin:x, xMax:x + w, yMin:y, yMax:y + s[1] * k};
    }
    static function mode(v:Boolean):Void { _global.com.Utils.GlobalSignal.SignalSetGUIEditMode.Emit(v); } // empty displays show a placeholder then
    static function map(top:Number, right:Number):Void { DistributedValue.SetDValue("MinimapTopOffset", top); DistributedValue.SetDValue("MinimapRightOffset", right); _global.com.GameInterface.WaypointInterface.MoveMinimap(top, right); }
    static function put(p:Array, x:Number, y:Number):Void { var m:MovieClip = module(p[1]); var s:Object = Stage["visibleRect"]; if (scry(p[1])) s = {x:0, y:0}; /* these take the numbers as they are */ m._x = x; m._y = y; DistributedValue.SetDValue(p[2] + "X", x - s.x); DistributedValue.SetDValue(p[2] + "Y", y - s.y); } // x, y: of the module itself
    static function size(p:Array, v:Number):Void { DistributedValue.SetDValue(p[2] + "Scale", Math.max(50, Math.min(200, v))); } // the game lays everything out anew by itself
    static function reset(p:Array):Void {
        if (p[2] == "Minimap") { map(25, 0); DistributedValue.SetDValue("MinimapScale", 100); return; }
        DistributedValue.SetDValue(p[2] + "X", "undefined"); DistributedValue.SetDValue(p[2] + "Y", "undefined"); DistributedValue.SetDValue(p[2] + "Scale", 100); again(p); // the game works out the standard place again
    }
    static function again(p:Array):Void { if (!scry(p[1])) _global.com.Utils.HUDController.Layout(); else module(p[1])["SlotUpdateLayout"](); } // where its settings say
    static function step(d:Number, a:Number, b:Number, low:Number, high:Number):Number { // how far may a thing from a to b go by d, so that 30 of it stay between low and high? What is out there already comes in all at once, with a step towards the middle
        if (a > high - 30) return d < 0 ? Math.min(d, high - b) : 0; if (b < low + 30) return d > 0 ? Math.max(d, low - a) : 0; return (d > 0 && a + d > high - 30) || (d < 0 && b + d < low + 30) ? 0 : d;
    }
    static function inside(m:MovieClip, left:Number, top:Number, w:Number, h:Number):Void { // a part of ours has just been put where the settings say, which may have been chosen on a larger screen: 60 of its box (in its own measure) stay to be seen. The settings stay as they are, so on the larger screen it is where it was. heldX, heldY: by how much it was moved, for SwlPadLayout.from
        var v:Object = Stage["visibleRect"]; var k:Number = m._xscale / 100; var x:Number = m._x + left * k - v.x; var y:Number = m._y + top * k - v.y; w *= k; h *= k; var a:Number = Math.min(60, w); var b:Number = Math.min(60, h); var x0:Number = m._x; var y0:Number = m._y;
        if (x + w < a) m._x += a - x - w; else if (x > v.width - a) m._x -= x - v.width + a; if (y + h < b) m._y += b - y - h; else if (y > v.height - b) m._y -= y - v.height + b; m.heldX = m._x - x0; m.heldY = m._y - y0;
    }
    static function area(p:Array):Object {
        if (p[2] == "Minimap") { var s:Object = Stage["visibleRect"]; var k:Number = 215 * num("MinimapScale", 100) / 100; var r:Number = s.x + s.width - num("MinimapRightOffset", 0); var t:Number = s.y + num("MinimapTopOffset", 25); return {xMin:r - k, xMax:r, yMin:t, yMax:t + k}; }
        if (empty(p)) { var l:MovieClip = module(p[1]); return quests(l._x, l._y, l._xscale / 100); } if (RARE[p[2]] != undefined && !there(p)) return stand(p); if (p[1] == "AnimaWheelLink" || p[1] == "SignUpNotifications" || scry(p[1])) { var e:MovieClip = module(p[1]).m_EditModeMask; if (e._visible && e._width > 4) return e.getBounds(_root); } // what it hides, its list among it, counts for Flash too
        return module(p[1]).getBounds(_root);
    }
}
