// The game's own displays and where they stand: through the settings that the game's own edit mode uses. The one list of them, for the HUD layout of the controller (SwlPadLayout) and for the one of the mouse (SwlPadMove, which has a renamed copy).
import com.GameInterface.DistributedValue;
class SwlPadPlaces {
    static var PARTS:Array = [ // name, the game's module, prefix of its settings
        ["The game's health display", "PlayerInfo", "PlayerInfo"], ["The game's target display", "TargetInfo", "TargetInfo"], ["The game's cast bar", "PlayerCastBar", "PlayerCastbar"], ["The game's cast bar, target", "TargetCastBar", "TargetCastbar"], ["Compass", "Compass", "Compass"], ["Left weapon gauge", "LeftWeaponStatus", "LeftWeaponStatus"], ["Right weapon gauge", "RightWeaponStatus", "RightWeaponStatus"],
        ["Left weapon energy", "LeftEnergy", "LeftEnergy"], ["Right weapon energy", "RightEnergy", "RightEnergy"], ["The game's ability bar", "AbilityBar", "AbilityBar"], ["Ultimate ability", "UltimateAbility", "UltimateAbility"], ["The game's mission tracker", "MissionTracker", "MissionTracker"], ["Notifications", "SignUpNotifications", "SignupNotifications"], ["Minimap", "", "Minimap"], ["PvP score", "PvPMiniScoreView", "PvPMiniScoreboard"], ["Envelope and other notices", "AnimaWheelLink", "AnimaWheelLink"]];
    static function num(k:String, other:Number):Number { var n:Number = Number(DistributedValue.GetDValue(k)); return isNaN(n) ? other : n; }
    static function module(n:String):MovieClip { return n == "" ? undefined : _global.com.Utils.HUDController.GetModule(n); }
    static function mode(v:Boolean):Void { _global.com.Utils.GlobalSignal.SignalSetGUIEditMode.Emit(v); } // empty displays show a placeholder then
    static function map(top:Number, right:Number):Void { DistributedValue.SetDValue("MinimapTopOffset", top); DistributedValue.SetDValue("MinimapRightOffset", right); _global.com.GameInterface.WaypointInterface.MoveMinimap(top, right); }
    static function put(p:Array, x:Number, y:Number):Void { var m:MovieClip = module(p[1]); var s:Object = Stage["visibleRect"]; m._x = x; m._y = y; DistributedValue.SetDValue(p[2] + "X", x - s.x); DistributedValue.SetDValue(p[2] + "Y", y - s.y); } // x, y: of the module itself
    static function size(p:Array, v:Number):Void { DistributedValue.SetDValue(p[2] + "Scale", Math.max(50, Math.min(200, v))); } // the game lays everything out anew by itself
    static function reset(p:Array):Void {
        if (p[2] == "Minimap") { map(25, 0); DistributedValue.SetDValue("MinimapScale", 100); return; }
        DistributedValue.SetDValue(p[2] + "X", "undefined"); DistributedValue.SetDValue(p[2] + "Y", "undefined"); DistributedValue.SetDValue(p[2] + "Scale", 100); _global.com.Utils.HUDController.Layout(); // the game works out the standard place again
    }
    static function step(d:Number, a:Number, b:Number, low:Number, high:Number):Number { // how far may a thing from a to b go by d, so that 30 of it stay between low and high? What is out there already comes in all at once, with a step towards the middle
        if (a > high - 30) return d < 0 ? Math.min(d, high - b) : 0; if (b < low + 30) return d > 0 ? Math.max(d, low - a) : 0; return (d > 0 && a + d > high - 30) || (d < 0 && b + d < low + 30) ? 0 : d;
    }
    static function inside(m:MovieClip, left:Number, top:Number, w:Number, h:Number):Void { // a part of ours has just been put where the settings say, which may have been chosen on a larger screen: 60 of its box (in its own measure) stay to be seen. The settings stay as they are, so on the larger screen it is where it was
        var v:Object = Stage["visibleRect"]; var k:Number = m._xscale / 100; var x:Number = m._x + left * k - v.x; var y:Number = m._y + top * k - v.y; w *= k; h *= k; var a:Number = Math.min(60, w); var b:Number = Math.min(60, h);
        if (x + w < a) m._x += a - x - w; else if (x > v.width - a) m._x -= x - v.width + a; if (y + h < b) m._y += b - y - h; else if (y > v.height - b) m._y -= y - v.height + b;
    }
    static function area(p:Array):Object {
        if (p[2] == "Minimap") { var s:Object = Stage["visibleRect"]; var k:Number = 215 * num("MinimapScale", 100) / 100; var r:Number = s.x + s.width - num("MinimapRightOffset", 0); var t:Number = s.y + num("MinimapTopOffset", 25); return {xMin:r - k, xMax:r, yMin:t, yMax:t + k}; }
        if (p[1] == "AnimaWheelLink" || p[1] == "SignUpNotifications") { var e:MovieClip = module(p[1]).m_EditModeMask; if (e._visible && e._width > 4) return e.getBounds(_root); } // what it hides, its list among it, counts for Flash too
        return module(p[1]).getBounds(_root);
    }
}
