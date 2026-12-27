// The game's own login reward window. It also opens by itself after logging in, so it is used as it is: what Cross does is marked on its buttons.
import com.GameInterface.Claim;
import com.GameInterface.DistributedValue;
class SwlPadDailyGame {
    static var VAR:String = "dailyLogin_window"; static var NAME:String = "dailyloginwindow";
    var host:SwlPadBar; var now:MovieClip; var shut:MovieClip; var n:Number; var at:Number; var tries:Number; var looked:Number; var since:Number; var mark:MovieClip; var sides:Array; var drawn:String; var tag:MovieClip; var words:SwlPadHint;
    function SwlPadDailyGame(p:MovieClip, b:SwlPadBar) { host = b; n = at = since = getTimer(); looked = tries = 0; sides = []; drawn = ""; tag = SwlPadArt.clip(p, "tag"); SwlPadArt.box(tag, 0, 0, 460, 30, 14, 0x0B0E14, 88); words = new SwlPadHint(tag, "words", 10, 4, 440, 14, "center", false, 0xFFFFFF); tag._visible = false; }
    static function content(c:MovieClip):MovieClip { var m:MovieClip = c["m_Window"]["m_Content"]; return m != undefined && m["m_Skin"] != undefined ? m : undefined; }
    function find():MovieClip { // the game may put a number behind the name, so the rest of the list is looked through now and then
        var c:MovieClip = content(_root[NAME]); if (c != undefined || n - looked < 500 || !DistributedValue.GetDValue(VAR)) return c != undefined ? c : now != undefined && now._parent != undefined ? now : undefined;
        looked = n; for (var k:String in _root) if (k.substr(0, NAME.length) == NAME) { c = content(_root[k]); if (c != undefined) return c; } return undefined;
    }
    function tick(open:Boolean):Boolean { // true if there is a window to use, or one has just gone
        n = getTimer(); var c:MovieClip = SwlPadCfg.num("Settings.OurDaily") == 0 ? undefined : find(); if (c == undefined) shut = undefined; else if (c == shut) c = undefined; // closed by us, and on its way out
        if (c != now) { unmark(); now = c; tries = 0; at = n; if (!open) return false; since = n; return true; } if (now == undefined) return false; if (open) { draw(); return false; }
        if (host.linked && host.shown == 0 && tries < 3 && n - at >= (tries == 0 ? 300 : 3000)) { tries++; at = n; host.request(23); } return false; // again if the DLL missed it
    }
    function show(v:Boolean):Void { tag._visible = v; if (v) { since = n; draw(); } else unmark(); }
    function close():Void { if (now == undefined) return; unmark(); shut = now; now = undefined; DistributedValue.SetDValue(VAR, false); }

    // ---- its pages: news first, then one page per calendar ----
    function skin():MovieClip { return now["m_Skin"]; }
    function news():Boolean { return skin()["ClaimReward"] == undefined; }
    function can(b:String):Boolean { return now[b] != undefined && now[b]["disabled"] != true; }
    function claimable():Boolean { return !news() && Claim.RewardAvailable(now["m_CurrentTrack"]) == true && skin()["m_ClaimButton"]["disabled"] != true; }
    function press(b:Number):Void {
        if (now == undefined || n - since < 400) return; // not a press from before it opened
        if (b == SwlPadMenu.L1 || b == SwlPadMenu.LEFT) { if (can("m_PrevButton")) now["PreviousTrack"](); } else if (b == SwlPadMenu.R1 || b == SwlPadMenu.RIGHT) { if (can("m_NextButton")) now["NextTrack"](); }
        else if (b == SwlPadMenu.CROSS) { if (news()) now["NextTrack"](); else if (claimable()) { skin()["ClaimReward"](); SwlPadDailyData.counted = undefined; } } draw();
    }

    // ---- marks ----
    static function bounds(m:MovieClip, p:MovieClip):Object { var b:Object = m.getBounds(p); return b == undefined || !(b.xMax - b.xMin > 0) || b.xMax - b.xMin > 9999 ? undefined : b; }
    function unmark():Void { mark.removeMovieClip(); mark = undefined; for (var i:Number = 0; i < sides.length; i++) sides[i].removeMovieClip(); sides = []; drawn = ""; }
    function side(b:String, i:Number):Void { var o:Object = can(b) ? bounds(now[b], now) : undefined; if (o == undefined) return; var g:MovieClip = now.createEmptyMovieClip("swlpad" + b, now.getNextHighestDepth()); g._x = (o.xMin + o.xMax) / 2; g._y = o.yMin - 12; SwlPadArt.glyph(g, false, i, 1.6); sides.push(g); }
    function draw():Void {
        if (now == undefined) return; var s:MovieClip = skin(); var act:Boolean = news() || claimable(); var key:String = s + " " + now["m_CurrentTrack"] + act + can("m_PrevButton") + can("m_NextButton");
        if (key != drawn || (act && mark._parent == undefined)) {
            unmark(); drawn = key; var t:MovieClip = s[news() ? "m_NextButton" : "m_ClaimButton"]; var b:Object = act ? bounds(t, s) : undefined;
            if (b != undefined) { var w:Number = b.xMax - b.xMin; var h:Number = b.yMax - b.yMin; mark = s.createEmptyMovieClip("swlpadmark", s.getNextHighestDepth()); mark._x = b.xMin; mark._y = b.yMin; SwlPadArt.box(mark, 0, 0, w, h, 6, 0x5CC8FF, 18); SwlPadArt.ring(mark, -2, -2, w + 4, h + 4, 7, 2, 0xBFE6FF, 95); var g:MovieClip = mark.createEmptyMovieClip("g", 1); g._x = 18; g._y = h / 2; SwlPadArt.glyph(g, true, 2, 1.4); }
            side("m_PrevButton", 3); side("m_NextButton", 1); words.text = (news() ? "Cross: to the rewards     " : act ? "Cross: claim     " : "") + (can("m_PrevButton") || can("m_NextButton") ? "L1 / R1: other page     " : "") + "Circle: close";
        }
        var v:Object = Stage["visibleRect"]; var a:Object = bounds(now._parent["m_Background"] != undefined ? now._parent["m_Background"] : MovieClip(now._parent), tag._parent); if (a == undefined) return; var y:Number = a.yMax + 6; if (y + 34 > v.y + v.height) y = a.yMin - 36; if (y < v.y) y = v.y + v.height - 34; // below it, above it, or at the very bottom
        tag._x = Math.max(v.x + 4, Math.min(v.x + v.width - 464, (a.xMin + a.xMax) / 2 - 230)); tag._y = y;
    }
}
