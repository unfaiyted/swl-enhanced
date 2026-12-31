// Is your dodge ready? The game shows it only on its ability bar, which ours replaces. After a dodge the client keeps a hidden effect on you for as long as it recharges; its end is known, so a bar can fill up.
import com.GameInterface.ProjectUtils;
class SwlPadDodge {
    static var READY:Number = 0x6FD3F2; static var WAIT:Number = 0x8A979C; static var LEFT:Number = -55; static var W:Number = 110; static var H:Number = 8;
    var host:SwlPadBar; var mc:MovieClip; var back:MovieClip; var fill:MovieClip; var flash:MovieClip; var name:SwlPadHint; var time:Object; var spell:Number; var end:Number; var whole:Number; var trying:Boolean; var state:String; var at:Number; var lines:Number; var theirs:Number;
    function SwlPadDodge(m:MovieClip, b:SwlPadBar) {
        host = b; mc = SwlPadArt.clip(m, "dodge"); trying = false; state = ""; end = whole = lines = 0; at = -9999; spell = ProjectUtils.GetUint32TweakValue("DashCooldownSpellID"); mc._visible = false;
        back = SwlPadArt.clip(mc, "back"); var track:MovieClip = SwlPadArt.clip(mc, "track"); SwlPadArt.box(track, LEFT, -H / 2, W, H, 0, SwlPadArt.TRACK, 90);
        fill = SwlPadArt.clip(mc, "fill"); fill._x = LEFT; flash = SwlPadArt.clip(mc, "flash"); flash._visible = false;
        name = new SwlPadHint(mc, "name", LEFT - 84, -9, 78, 13, "right", false, SwlPadArt.TEXT); name.edge = true; time = SwlPadFrames.twice(mc, "time", LEFT + W + 4, -9, 46, 13, "center", SwlPadArt.TEXT);
    }
    function paint(ready:Boolean):Void { fill.clear(); SwlPadArt.box(fill, 0, -H / 2, W, H, 0, ready ? READY : WAIT, 100); }
    function apply():Void { var v:Object = Stage["visibleRect"]; mc._x = v.x + v.width / 2 + SwlPadCfg.at("Dodge.X"); mc._y = v.y + v.height + SwlPadCfg.at("Dodge.Y"); mc._xscale = mc._yscale = SwlPadCfg.size("Dodge"); shape(); state = ""; frame(); }
    function shape():Void { // the bar stays in the middle, whatever else is shown
        var b:Boolean = SwlPadCfg.num("Dodge.Button") != 0; var n:Boolean = SwlPadCfg.num("Dodge.Name") != 0; var t:Number = SwlPadCfg.num("Dodge.Time"); var B:String = b ? SwlPadKeys.button("SHIFT") : ""; name.text = B + (n ? (B == "" ? "" : " ") + "Dodge" : "");
        var l:Number = LEFT - (name.text == "" ? 4 : B == "" ? 56 : n ? 90 : 40); var r:Number = LEFT + W + (t > 0 ? 54 : 4); var tall:Number = name.text == "" && !(t > 0) ? H + 8 : 22;
        SwlPadArt.wipe(back); SwlPadArt.box(back, l, -tall / 2, r - l, tall, Math.min(6, tall / 3), SwlPadArt.GROUND, 66); back._visible = SwlPadCfg.num("Dodge.Back") != 0; SwlPadArt.wipe(flash); SwlPadArt.ring(flash, l, -tall / 2, r - l, tall, Math.min(6, tall / 3), 2, READY, 100);
    }
    var part:Number; var shining:Boolean; // as they were last set: also the same value costs the client
    function preview(v:Boolean):Void { trying = v; frame(); }
    // Seconds until the next dodge, 0 if it is ready.
    var wait:Number; function left():Number { // wait: the answer of this step, for others
        var b:Object = spell > 0 ? host.character.m_InvisibleBuffList[spell] : undefined; if (b == undefined) { end = 0; return 0; } var now:Number = SwlPadFrames.now(); var e:Number = b.m_TotalTime / 1000;
        if (Math.abs(e - end) > .05) { end = e; whole = Math.max(.1, e - now); if (lines++ < 5) SwlPadBar.say("dodge: recharges for " + Math.round(whole * 10) / 10 + " s"); }
        return isNaN(e) ? 0 : Math.max(.05, e - now); // it is ready when the game takes the effect away, not when our clock says so
    }
    // The game's own ability bar, also while it is hidden, starts a timer for every dodge (50 calls a second) and then ends another one, so they add up for as long as the UI is loaded. Here each is ended once the dodge is back and the bar has nothing left to draw.
    function tidy(ready:Boolean):Void {
        if (!(spell > 0) || SwlPadCfg.num("Dodge.Tidy") == 0) { theirs = undefined; return; } var b:MovieClip = _root["abilitybar"]; var id:Number = b["m_IntervalId"]; if (theirs != undefined && theirs != id) clearInterval(theirs); theirs = id;
        if (ready && id != undefined) { clearInterval(id); b["m_IntervalId"] = theirs = undefined; }
    }
    function frame():Void {
        var how:Number = SwlPadCfg.num("Dodge.Show"); var n:Number = wait = left(); if (host.tick % 8 == 5) tidy(n == 0); var seen:Boolean = how > 0 && !host.frames.open && (trying || how == 1 || n > 0 || host.character.IsInCombat() == true || getTimer() - at < 900); if (mc._visible != seen) mc._visible = seen;
        var s:String = n > 0 ? (n < 10 ? String(Math.floor(n * 10) / 10) : String(Math.ceil(n))) : "Ready"; if (n > 0 && n < 10 && s.indexOf(".") < 0) s += ".0";
        if (s != state) { var was:String = state; if (was == "" || (was == "Ready") != (s == "Ready")) { paint(n == 0); name.textColor = n == 0 ? SwlPadArt.TEXT : SwlPadArt.FAINT; if (n == 0 && was != "") at = getTimer(); } state = s; SwlPadFrames.write(time, SwlPadCfg.num("Dodge.Time") > (s == "Ready" ? 1 : 0) ? s : ""); }
        if (!seen) return; var full:Number = n > 0 ? 100 * Math.max(0, Math.min(1, 1 - n / whole)) : 100; if (full != part) fill._xscale = part = full;
        var since:Number = getTimer() - at; var lit:Boolean = n == 0 && since < 900 && SwlPadCfg.num("Dodge.Flash") != 0; if (lit != shining) flash._visible = shining = lit; if (lit) flash._alpha = 100 * (1 - since / 900); // it catches the eye, once
    }
}
