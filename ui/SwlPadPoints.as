// On the experience line: where the next ability point (AP) and the next skill point (SP) come. As small marks inside the line, which take no room of their own (at the highest level, where there is no way to mark, the line itself is shared by the two), as marks with the game's signs, or as two short lines of their own below it (Xp.Points). All of them grow from the same experience as the level. See docs/hud.md.
// The game says how much is missing (GetXPToNextAP, GetXPToNextSP); 0 means there is none to earn, and then nothing is shown for it. Looked at only when the game reports a change of these numbers, never by the clock.
import com.GameInterface.Game.*;
class SwlPadPoints {
    static var NONE:Number = 0; static var SMALL:Number = 1; static var LINES:Number = 2; static var MARKS:Number = 3; // how: the values of Xp.Points
    static var W:Number = 278; static var X:Number = 20; static var GAP:Number = 12; static var DOWN:Number = 7; static var COL:Array = [0xFF9D2E, 0x3FD0F0]; // one of the two lines, where it begins, between them, below the line of the level; the game's orange and light blue, the first a little redder than our line for the level
    static var SIGN:Number = 15; static var OVER:Number = -5; static var UNDER:Number = 7; // the marks: room for one sign, from above the line down to its sign
    static var STATS:Array = ["e_XP", "e_XP_Billions", "e_NextXP", "e_LastXP", "e_Level", "e_XPtoNextAP", "e_XPtoNextSP"]; static var ids:Object;
    var mc:MovieClip; var two:Array; var due:Boolean; var how:Number; // two: for each kind what is missing, its line, its mark and its number, made when they are first shown. due: something has changed
    function SwlPadPoints(p:MovieClip) { mc = SwlPadArt.clip(p, "points"); mc._visible = false; due = true; how = NONE; two = []; for (var i:Number = 0; i < 2; i++) two.push({left:0, whole:0, part:-1, share:""}); }
    function heard(id:Number):Void { // a value of your character has changed: many a second in a fight, nearly all of them others
        if (due) return; if (ids == undefined) { ids = {}; var S:Object = _global.Enums.Stat; for (var i:Number = 0; i < STATS.length; i++) if (S[STATS[i]] != undefined) ids["s" + S[STATS[i]]] = true; } if (ids["s" + id]) due = true;
    }
    function seat(x:Number, y:Number, k:Number):Void { mc._x = x; mc._y = y; mc._xscale = mc._yscale = 100 * k; }

    // ---- the parts ----
    static function sign(m:MovieClip, i:Number, y:Number):Void { var w:Number = SwlPadIcon.put(m, "sign", "T" + (i + 1), 0, y, 12); if (w > 0) m["sign"]._x = -w / 2; else { var e:SwlPadEdge = new SwlPadEdge(m, "word", -X / 2, y - 3, X, 12, "center", true, COL[i]); e.text = SwlPadSkills.unit(i); } } // the game's, in the middle of 0
    function makeLine(i:Number):Void {
        var m:MovieClip = SwlPadArt.clip(mc, "p" + i); m._x = i ? GAP / 2 : -W - GAP / 2; m._visible = false; var s:MovieClip = SwlPadArt.clip(m, "s"); s._x = X / 2 - 2; sign(s, i, 0);
        SwlPadArt.box(m, X - 1, 3, W - X + 1, 6, 2, SwlPadArt.GROUND, 75); two[i].mc = m; two[i].fill = SwlPadParty.plain(m, "fill", X, 4, W - X - 1, 4, COL[i], 100);
    }
    function makeMark(i:Number):Void { // the two stand on either side of their place, so that both can be seen if they come together
        var m:MovieClip = SwlPadArt.clip(mc, "m" + i); var x:Number = i ? 0 : -2; m._visible = false; SwlPadArt.box(m, x - 1, OVER - 1, 4, UNDER - OVER + 1, 0, SwlPadArt.GROUND, 80); var t:MovieClip = SwlPadArt.clip(m, "tick"); SwlPadArt.box(t, x, OVER, 2, UNDER - OVER, 0, COL[i], 100);
        var s:MovieClip = SwlPadArt.clip(m, "s"); sign(s, i, UNDER); two[i].mark = m; two[i].sign = s; two[i].at = undefined;
    }
    function makeTick(i:Number):Void { var m:MovieClip = SwlPadArt.clip(mc, "k" + i); var x:Number = i ? 0 : -3; m._visible = false; SwlPadArt.box(m, x - 1, -1, 5, 6, 0, SwlPadArt.GROUND, 100); SwlPadArt.box(m, x, -1, 3, 6, 0, COL[i], 100); two[i].tick = m; } // no higher than the line with its dark edge
    function makeShare(i:Number):Void { two[i].bar = SwlPadParty.plain(mc, "b" + i, -SwlPadFrames.LINE / 2, 0, SwlPadFrames.LINE, 2, COL[i], 100); }
    function makeNumber(i:Number):Void { var m:MovieClip = SwlPadArt.clip(mc, "n" + i); m._visible = false; sign(m, i, UNDER); two[i].number = m; two[i].text = new SwlPadEdge(m, "left", 10, UNDER - 3, 110, 12, "left", true, SwlPadArt.TEXT); }

    // ---- where they are ----
    static function place(left:Number, x:Number, last:Number, next:Number):Number { return left > 0 && next > last && x + left < next ? Math.max(0, Math.min(1, (x + left - last) / (next - last))) : -1; } // on the line of this level, 0 to 1. -1: not on it, as the point comes with the next level or later. As in the game
    static function inside(a:Number, most:Number):Number { return Math.max(-most, Math.min(most, a)); }
    static function apart(a:Number, b:Number, most:Number):Array { // where the two signs go so that neither covers the other nor leaves the line
        a = inside(a, most); b = inside(b, most); if (Math.abs(a - b) >= SIGN) return [a, b]; var h:Number = SIGN / 2; var m:Number = Math.max(h - most, Math.min(most - h, (a + b) / 2)); return a <= b ? [m - h, m + h] : [m + h, m - h];
    }
    // want: Xp.Points, x: your experience, last and next: where this level began and ends; next is no more than last at the highest one. true: at least one of the two lines is shown
    function read(want:Number, level:Number, x:Number, last:Number, next:Number):Boolean {
        var C:Object = CharacterBase; how = want; var some:Boolean = false; var top:Boolean = !(next > last); var i:Number; for (i = 0; i < 2; i++) {
            var o:Object = two[i]; var left:Number = want != NONE ? Number(i ? C.GetXPToNextSP() : C.GetXPToNextAP()) : 0; if (!(left > 0)) left = 0; var r:Number = -1; if (left > 0) { if (left > o.left) o.whole = left; some = true; } o.left = left; // more missing than before: a point was earned, and this is what the next one takes. So the line is right from then on, whatever GetXPPerAP says
            if (left > 0 && (want == LINES || (want == SMALL && top))) { var per:Number = Number(i ? C.GetXPPerSP(level) : C.GetXPPerAP(level)); r = 1 - left / Math.max(left, Math.max(o.whole, per > 0 ? per : 0)); if (want == LINES && o.mc == undefined) makeLine(i); } var own:Number = want == LINES ? r : -1; o.way = r;
            if (own != o.part) { o.part = own; o.mc._visible = own >= 0; if (own >= 0) o.fill._xscale = 100 * own; } }
        shares(want == SMALL && top); ticks(want == SMALL, x, last, next); marks(want == MARKS, x, last, next); numbers(want == MARKS && top); if (mc._visible != some) mc._visible = some; return some && want == LINES;
    }
    function ticks(on_:Boolean, x:Number, last:Number, next:Number):Void { for (var i:Number = 0; i < 2; i++) { var o:Object = two[i]; var p:Number = on_ ? place(o.left, x, last, next) : -1; var at:Number = p < 0 ? undefined : Math.round(SwlPadFrames.LINE * p) - SwlPadFrames.LINE / 2; if (at == o.place) continue; o.place = at; if (p >= 0 && o.tick == undefined) makeTick(i); o.tick._visible = p >= 0; if (p >= 0) o.tick._x = at; } }
    function shares(on_:Boolean):Void { // the highest level: how far each point is, in the line itself, one above the other; one alone has all of it
        var both:Boolean = two[0].left > 0 && two[1].left > 0; for (var i:Number = 0; i < 2; i++) { var o:Object = two[i]; var v:Boolean = on_ && o.left > 0; var now:String = v ? o.way + (both ? "h" : "f") : ""; if (now == o.share) continue; o.share = now; if (v && o.bar == undefined) makeShare(i); o.bar._visible = v; if (v) { o.bar._xscale = 100 * Math.max(0, Math.min(1, o.way)); o.bar._yscale = both ? 100 : 200; o.bar._y = both && i ? 2 : 0; } }
    }
    function marks(on_:Boolean, x:Number, last:Number, next:Number):Void {
        var a:Array = []; var i:Number; var half:Number = SwlPadFrames.LINE / 2; for (i = 0; i < 2; i++) { var p:Number = on_ ? place(two[i].left, x, last, next) : -1; a.push(p < 0 ? undefined : Math.round(2 * half * p) - half); if (p >= 0 && two[i].mark == undefined) makeMark(i); }
        var both:Boolean = a[0] != undefined && a[1] != undefined; if (both && Math.abs(a[0] - a[1]) < 3) a[1] = a[0]; // side by side, not one over half of the other
        if (a[0] == two[0].at && a[1] == two[1].at) return; var s:Array = both ? apart(a[0], a[1], half - 6) : [inside(a[0], half - 6), inside(a[1], half - 6)];
        for (i = 0; i < 2; i++) { var o:Object = two[i]; o.at = a[i]; if (o.mark == undefined) continue; o.mark._visible = a[i] != undefined; if (a[i] != undefined) { o.mark._x = a[i]; o.sign._x = s[i] - a[i]; } }
    }
    function numbers(on_:Boolean):Void { // at the highest level there is no way to mark: what is missing, as the game says it there
        var both:Boolean = two[0].left > 0 && two[1].left > 0; for (var i:Number = 0; i < 2; i++) { var o:Object = two[i]; var v:Boolean = on_ && o.left > 0; if (!v) { if (o.number._visible) o.number._visible = false; continue; } if (o.number == undefined) makeNumber(i); o.text.text = SwlPadQuestData.number(o.left); o.number._visible = true; o.number._x = Math.round(!both ? -(o.text.textWidth + 16) / 2 + 6 : i ? 16 : -o.text.textWidth - 26); }
    }
}
