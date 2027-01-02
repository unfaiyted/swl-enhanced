// What a part of the screen that is empty now, or not there at all, will about look like: drawn only while the screen is being arranged, a little see-through, in the part's own size (docs/hud.md, "Examples while you move things").
// For the game's displays and messages (SwlPadPlaces, SwlPadMessages). Used by SwlPadLayout and, as a copy, by SwlPadMove (ui/bare.sh). Our own displays have examples of their own, drawn by themselves (preview).
class SwlPadExample {
    static var QUESTS:Array = [["Example quest", 15], ["Tier 1 / 3", 12], ["This is where a step stands (0 / 1)", 13], ["And the next one (2 / 5)", 13]]; static var HIGH:Number = 125; // lines and size of their letters, and how high they are together, at 100 %
    static var CHAT:Array = ["Example: what people say stands here.", "And here is the next line."];
    static var BARS:Object = {PlayerInfo:["Your health", 80], TargetInfo:["Your target", 60], PlayerCastbar:["You cast", 60], TargetCastbar:["Your target casts", 60]};
    static function draw(m:MovieClip, key:String, say:String, w:Number, h:Number):Void { // in m, from 0, 0. key: as SwlPadPlaces has it, "" for a message. say: an example in words
        m.steady = true; var g:MovieClip = m.createEmptyMovieClip("in", 1); g._alpha = 80; if (key == "MissionTracker") { quests(g, w, h); return; } SwlPadArt.box(g, 0, 0, w, h, 4, SwlPadArt.GROUND, 60); var b:Array = BARS[key]; var i:Number; var t:Number;
        if (b != undefined) { t = Math.max(4, h * .34); SwlPadArt.box(g, 4, h - t - 4, w - 8, t, 1, SwlPadArt.CELL, 100); SwlPadArt.box(g, 4, h - t - 4, (w - 8) * b[1] / 100, t, 1, SwlPadArt.THUMB, 100); line(g, b[0], 0, 0, w, h - t - 4, "center"); return; }
        if (key == "LeftEnergy" || key == "RightEnergy") { t = (w - 8) / 5; for (i = 0; i < 5; i++) { SwlPadArt.box(g, 4 + i * t, 3, t - 2, h - 6, 1, i < 3 ? SwlPadArt.THUMB : SwlPadArt.CELL, 100); } return; }
        if (key == "AbilityBar") { t = (w - 6) / 7; var z:Number = Math.min(t - 4, h - 6); for (i = 0; i < 7; i++) SwlPadArt.ring(g, 3 + i * t + (t - z) / 2, (h - z) / 2, z, z, 2, 1, SwlPadArt.LINE, 70); return; }
        if (key == "Compass") { for (i = 1; i < 12; i++) if (i != 6) SwlPadArt.box(g, w * i / 12, h * .35, 1, h * (i % 3 ? .2 : .4), 0, SwlPadArt.LINE, 70); line(g, "N", w / 2 - 20, 0, 40, h, "center"); return; }
        if (key == "AnimaWheelLink" || key == "SignupNotifications") { var x:Number = w * .2; var y:Number = h * .3; t = h * .4; g.lineStyle(1.5, SwlPadArt.TEXT, 100); SwlPadArt.path(g, x, y, w - 2 * x, t, 1); g.moveTo(x, y); g.lineTo(w / 2, y + t * .6); g.lineTo(w - x, y); g.lineStyle(); return; }
        if (key == "Chat") { for (i = 0; i < CHAT.length; i++) SwlPadArt.text(g, "c" + i, 10, h - 34 - (CHAT.length - i) * 20, w - 20, 13, "left", false, i ? SwlPadArt.SOFT : SwlPadArt.TEXT).text = CHAT[i]; return; }
        line(g, say, 0, 0, w, h, "center");
    }
    static function line(g:MovieClip, s:String, x:Number, y:Number, w:Number, h:Number, how:String):Void { var z:Number = Math.round(Math.max(9, Math.min(30, Math.min(h * .5, (w - 16) / s.length / .55)))); SwlPadArt.text(g, "t", x + 4, y + (h - z * 1.4) / 2, w - 8, z, how, true, SwlPadArt.TEXT).text = s; }
    static function quests(g:MovieClip, w:Number, h:Number):Void { // as the game's own list: the words end beside the sign
        var k:Number = h / HIGH; SwlPadArt.box(g, 0, 0, w, h, 4, SwlPadArt.GROUND, 60); var y:Number = 6; for (var i:Number = 0; i < QUESTS.length; i++) { var z:Number = QUESTS[i][1]; SwlPadArt.text(g, "q" + i, 4, y * k, w - 58 * k, Math.round(z * k), "right", i == 0, i == 1 ? SwlPadArt.SOFT : SwlPadArt.TEXT).text = QUESTS[i][0]; y += z * 1.4 + (i == 1 ? 12 : 5); }
        SwlPadArt.ring(g, w - 46 * k, 8 * k, 36 * k, 36 * k, 3, 1.5, SwlPadArt.LINE, 80); SwlPadArt.box(g, w - 30 * k, 14 * k, 4 * k, 15 * k, 0, SwlPadArt.LINE, 90); SwlPadArt.box(g, w - 30 * k, 33 * k, 4 * k, 4 * k, 0, SwlPadArt.LINE, 90);
    }
}
