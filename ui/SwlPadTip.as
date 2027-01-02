// The first times a screen opens, a small strip at the edge of its window names two or three buttons that its line of help leaves out. Gone at the first press or after some seconds. See docs/menus.md.
import com.GameInterface.DistributedValue;
class SwlPadTip {
    static var TIMES:Number = 2; static var STAY:Number = 9000; static var AFTER:Number = 450; static var KEPT:String = "SwlPadTips"; static var BIG:Number = 118; // how often each is shown, for how long, how long after opening; where the game remembers it, declared in CharPrefs.xml; the large map
    // The only place for the texts. Check a line against press() of its screen, and leave out what its line of help or its tabs show already. A screen without a row has nothing to add.
    static function table():Array { // screen, size of its window, tips
        return [[1, SwlPadMenu.W, SwlPadMenu.H, ["Left / Right held: a value changes faster", "Triangle again: all of this kind back to default"]], [35, SwlPadMenu.W, SwlPadMenu.H, ["Left / Right held: a value changes faster", "Triangle again: all of this kind back to default"]],
            [34, SwlPadHotbar.W, SwlPadHotbar.H, ["{Square} and then {Cross} on another slot: the two swap", "L1 / R1: size and look of the hotbar"]],
            [2, SwlPadBag.W, SwlPadBag.H, ["Square: put it on the hotbar, split it, upgrade it", "Options: close at once"]],
            [3, SwlPadHub.W, SwlPadHub.H, ["Left stick: the same as the D-pad", "D-pad: goes on at the other side", "Options: closes any of these windows at once"]],
            [4, SwlPadQuests.W, SwlPadQuests.H, ["Square: show on the map, share, pause, sort", "Up / Down: from the last back to the first"]],
            [6, SwlPadTravel.W, SwlPadTravel.H, ["Left / Right: next region", "Up / Down: goes on into the next region"]],
            [7, SwlPadGear.W, SwlPadGear.H, ["Square: upgrade it, hide a weapon", "Options: close at once"]],
            [9, SwlPadShop.W, SwlPadShop.H, ["Left / Right: a page back or on", "Up / Down: from the last back to the first"]],
            [16, SwlPadBank.W, SwlPadBank.H, ["Left / Right: at the edge, over to the other side", "Square: choose its place, split it"]],
            [18, 0, 0, ["Left stick: walk on, the map stays open", "L1 / R1: only quests, services or people"]],
            [BIG, 0, 0, ["L1 / R1: only quests, services or people", "Left stick: walk on, the large map goes away"]],
            [20, SwlPadLore.W, SwlPadLore.H, ["Right: unfold", "Left: fold up, or go to the heading above"]],
            [24, SwlPadTrade.W, SwlPadTrade.H, ["Left / Right held: a price runs faster", "Options: close at once"]],
            [26, SwlPadCraftView.W, SwlPadCraftView.H, ["Left / Right: between the workbench and your bags", "Square: put in one or ten, take everything out"]],
            [30, SwlPadInspectView.W, SwlPadInspectView.H, ["Left / Right: from the clothes to the talismans"]],
            [31, SwlPadClaim.W, SwlPadClaim.H, ["Triangle: take everything"]]];
    }
    var mc:MovieClip; var ground:MovieClip; var hint:SwlPadHint; var host:SwlPadBar; var now:Number; var since:Number; var waits:Boolean; var on_:Boolean; var seen:String; // now: the screen we are at; waits: it may still get its strip; seen: "s4.4.18.", one number for each time
    function SwlPadTip(m:MovieClip, b:SwlPadBar) { mc = m; host = b; now = since = 0; waits = on_ = mc._visible = false; ground = SwlPadArt.clip(mc, "ground"); hint = new SwlPadHint(mc, "hint", 10, 3, 1100, 13, "left", false, SwlPadArt.TEXT); seen = String(DistributedValue.GetDValue(KEPT, "")); if (seen.charAt(0) != "s") seen = "s"; }
    function count(n:Number):Number { var a:Array = seen.substr(1).split("."); var c:Number = 0; for (var i:Number = 0; i < a.length; i++) if (a[i] == String(n)) c++; return c; }
    function again():Void { keep("s"); }
    function keep(s:String):Void { seen = s; DistributedValue.SetDValue(KEPT, s); }
    function gone():Void { waits = false; if (on_) on_ = mc._visible = false; } // at any press; the press itself goes where it always goes
    function fight():Boolean { return host.character.IsInCombat() == true; }
    function frame():Void {
        var n:Number = host.shown == 18 && host.map.big ? BIG : host.shown; var t:Number = getTimer(); if (n != now) { gone(); now = n; since = t; waits = n > 0 && host.opening > 0 && !SwlPadStage.live; } // what the stage opens is not one of the first times
        if (on_) { if (t - since > STAY || (host.tick % 15 == 0 && fight()) || (now != BIG && host.deep())) gone(); return; } if (!waits || t - since < AFTER) return;
        waits = false; if (SwlPadCfg.num("Settings.Tips") == 0 || count(n) >= TIMES || (n != BIG && host.deep()) || fight()) return; var a:Array = table(); for (var i:Number = 0; i < a.length; i++) if (a[i][0] == n && put(a[i])) { on_ = true; since = t; keep(seen + n + "."); return; }
    }
    function stage():Boolean { var a:Array = table(); for (var i:Number = 0; i < a.length; i++) if (a[i][0] == host.shown && put(a[i])) { on_ = true; since = getTimer(); return true; } return false; } // for a picture: not counted, and nothing is remembered
    function put(e:Array):Boolean { // at the edge of the window: above it, else below; nowhere if both would cover something
        var s:MovieClip = host.shown == 18 ? host.map.mc : host.screens[host.shown].mc; var k:Number = s._xscale / 100; var w:Number = k * (host.shown == 18 ? host.map.W : e[1]); var h:Number = k * (host.shown == 18 ? host.map.H : e[2]);
        hint.text = e[3].join("     "); var end:MovieClip = hint.mc["p" + (hint.count - 1)]; var wide:Number = end._x + end.wide + 20; mc._xscale = mc._yscale = k * 100; var v:Object = Stage["visibleRect"]; var x:Number = Math.max(v.x + 4, s._x + w - wide * k); var y:Number = Math.max(s._y - 32 * k, Math.min(v.y + 2, s._y - 27 * k)); if (!room(x, y, wide * k, 26 * k)) { y = s._y + h + 6 * k; if (!room(x, y, wide * k, 26 * k)) return false; }
        if (ground.wide != wide) { ground.wide = wide; SwlPadArt.wipe(ground); SwlPadArt.glass(ground, 0, 0, wide, 26, 6, SwlPadArt.CLEAR); } mc._x = x; mc._y = y; mc._visible = true; return true;
    }
    function room(x:Number, y:Number, w:Number, h:Number):Boolean { // free of our own displays, and on the screen
        var v:Object = Stage["visibleRect"]; if (y < v.y + 2 || y + h > v.y + v.height - 2 || x + w > v.x + v.width - 2) return false; var a:Array = [];
        if (host.party.mc._visible && host.party.active) a.push(host.party.place()); if (host.log.mc._visible) a.push(host.log.ground.getBounds(_root)); if (host.tracker.rows.length) a.push(host.tracker.area()); if (host.bar._visible) { var b:Number = host.bar._xscale / 100; a.push({xMin:host.bar._x - SwlPadBar.WIDE / 2 * b, xMax:host.bar._x + SwlPadBar.WIDE / 2 * b, yMin:host.bar._y - (SwlPadBar.TALL / 2 + 12) * b, yMax:host.bar._y + (SwlPadBar.TALL / 2 + 12) * b}); }
        for (var i:Number = 0; i < a.length; i++) if (x < a[i].xMax && x + w > a[i].xMin && y < a[i].yMax && y + h > a[i].yMin) return false; return true;
    }
}
