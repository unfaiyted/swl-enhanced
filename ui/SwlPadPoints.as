// Under the experience line: how far the next ability point (AP) and the next skill point (SP) are, two short lines with the game's sign for each. Both grow from the same experience as the level. See docs/hud.md.
// The game says how much is missing (GetXPToNextAP, GetXPToNextSP); 0 means there is none to earn, and then the line stays away. Looked at only when the game reports a change of these numbers, never by the clock.
import com.GameInterface.Game.*;
class SwlPadPoints {
    static var W:Number = 278; static var X:Number = 20; static var GAP:Number = 12; static var DOWN:Number = 7; static var COL:Array = [0xFF9D2E, 0x3FD0F0]; // one of the two, where its line begins, between them, below the line of the level; the game's orange and light blue, the first a little redder than our line for the level
    static var STATS:Array = ["e_XP", "e_XP_Billions", "e_NextXP", "e_LastXP", "e_Level", "e_XPtoNextAP", "e_XPtoNextSP"]; static var ids:Object;
    var mc:MovieClip; var two:Array; var due:Boolean; // due: something has changed
    function SwlPadPoints(p:MovieClip) {
        mc = SwlPadArt.clip(p, "points"); mc._visible = false; two = []; due = true; for (var i:Number = 0; i < 2; i++) {
            var m:MovieClip = SwlPadArt.clip(mc, "p" + i); m._x = i ? GAP / 2 : -W - GAP / 2; m._visible = false; var w:Number = SwlPadIcon.put(m, "sign", "T" + (i + 1), 0, 0, 12); if (w > 0) m["sign"]._x = (X - 4 - w) / 2; else { var e:SwlPadEdge = new SwlPadEdge(m, "word", -4, -3, X + 4, 12, "left", true, COL[i]); e.text = SwlPadSkills.unit(i); }
            SwlPadArt.box(m, X - 1, 3, W - X + 1, 6, 2, SwlPadArt.GROUND, 75); two.push({mc:m, fill:SwlPadParty.plain(m, "fill", X, 4, W - X - 1, 4, COL[i], 100), left:0, whole:0, part:-1}); }
    }
    function heard(id:Number):Void { // a value of your character has changed: many a second in a fight, nearly all of them others
        if (due) return; if (ids == undefined) { ids = {}; var S:Object = _global.Enums.Stat; for (var i:Number = 0; i < STATS.length; i++) if (S[STATS[i]] != undefined) ids["s" + S[STATS[i]]] = true; } if (ids["s" + id]) due = true;
    }
    function seat(x:Number, y:Number, k:Number):Void { mc._x = x; mc._y = y; mc._xscale = mc._yscale = 100 * k; }
    function read(want:Boolean, level:Number):Boolean { // true: at least one of them is shown
        var C:Object = CharacterBase; var some:Boolean = false; for (var i:Number = 0; i < 2; i++) {
            var o:Object = two[i]; var left:Number = want ? Number(i ? C.GetXPToNextSP() : C.GetXPToNextAP()) : 0; var r:Number = -1; if (left > 0) {
                if (left > o.left) o.whole = left; o.left = left; var per:Number = Number(i ? C.GetXPPerSP(level) : C.GetXPPerAP(level)); r = 1 - left / Math.max(left, Math.max(o.whole, per > 0 ? per : 0)); some = true; } // more missing than before: a point was earned, and this is what the next one takes. So the line is right from then on, whatever GetXPPerAP says
            else o.left = 0; if (r != o.part) { o.part = r; o.mc._visible = r >= 0; if (r >= 0) o.fill._xscale = 100 * r; } }
        if (mc._visible != some) mc._visible = some; return some;
    }
}
