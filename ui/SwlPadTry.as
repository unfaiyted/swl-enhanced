// While you change how a part of the screen looks, you see that part: the quest list, health, party, casts, loot and the dodge bar are hidden behind the settings or have nothing to show just then, so they come with what they have or with an example, and the window of the settings goes aside as far as it must. For SwlPadMenu; the HUD layout has examples of its own (SwlPadLayout).
class SwlPadTry {
    static var OF:Object = {Quests:["Quests"], Loot:["Loot"], Party:["Party"], Cast:["Cast"], CastTarget:["Cast", "2"], Health:["Frames"], Target:["Frames", "2"], Xp:["Frames"], Dodge:["Dodge"], Chat:["Chat"]}; static var ALL:Array = ["Quests", "Frames", "Party", "Cast", "Dodge"]; // first word of a setting: what it changes. Not the loot in ALL: at first it has the place of the party list
    static var EDGE:Number = 10; static var STEPS:Number = 6;
    var host:SwlPadBar; var mc:MovieClip; var lit:Array; var x:Number; var y:Number; var left:Number; var word:String; var late:Boolean; var px:Number; var py:Number; var moved:Boolean; var held:Boolean; // px, py: the mouse; moved: since the last choice; held: chosen with the mouse, and the window must not slip away under it. late: something has just changed its size, and stands where it belongs in the next frame. lit: what is shown now; x, y: where the window goes; left: in how many frames
    function SwlPadTry(m:MovieClip, b:SwlPadBar) { mc = m; host = b; lit = []; left = 0; }
    static function parts(key:String):Array { if (key == undefined) return []; if (key == "HUD.Size") return ALL; var p:Array = OF[key.split(".")[0]]; return p == undefined ? [] : p; }
    function has(p:String):Boolean { for (var i:Number = 0; i < lit.length; i++) if (lit[i] == p) return true; return false; }
    function row(key:String):Void { // the setting that is chosen now; undefined: none, or the window is closed
        var now:Array = parts(key); word = key == undefined ? "" : key.split(".")[0]; if (now.join() == lit.join()) return; var was:Array = lit; lit = now; var i:Number;
        for (i = 0; i < was.length; i++) if (!has(was[i])) one(was[i], false); for (i = 0; i < now.length; i++) { var old:Boolean = false; for (var j:Number = 0; j < was.length; j++) if (was[j] == now[i]) old = true; if (!old) one(now[i], true); }
        held = moved == true || (px != undefined && (_root._xmouse != px || _root._ymouse != py)); /* the click can come before our next step */ moved = false; if (key != undefined) aim(STEPS);
    }
    function one(p:String, v:Boolean):Void { if (p == "Quests") host.tracker.preview(v); else if (p == "Frames") host.frames.preview(v); else if (p == "Party") host.party.preview(v); else if (p == "Cast") host.cast.preview(v); else if (p == "Dodge") host.dodge.preview(v); else if (p == "Loot") host.gains.preview(v); }
    function clips():Array {
        var o:Array = []; for (var i:Number = 0; i < lit.length; i++) { var p:String = lit[i]; if (p == "Quests") o.push(host.tracker.mc); else if (p == "Frames") { if (word != "Target") o.push(host.frames.me.mc); if (word != "Health") o.push(host.frames.foe.mc); } else if (p == "Party") o.push(host.party.mc); else if (p == "Cast") { if (word != "CastTarget") o.push(host.cast.bars[0].mc); if (word != "Cast") o.push(host.cast.bars[1].mc); } else if (p == "Dodge") o.push(host.dodge.mc); else if (p == "Loot") o.push(host.gains.mc); else if (p == "Chat") o.push(host.log.mc); }
        return o;
    }
    static function over(x:Number, y:Number, w:Number, h:Number, a:Array):Number { var n:Number = 0; for (var i:Number = 0; i < a.length; i++) n += Math.max(0, Math.min(x + w, a[i].xMax) - Math.max(x, a[i].xMin)) * Math.max(0, Math.min(y + h, a[i].yMax) - Math.max(y, a[i].yMin)); return n; }
    function aim(steps:Number):Void { // the place that covers least of what is shown: where it stands, else to a side, else up
        var v:Object = Stage["visibleRect"]; var k:Number = mc._xscale / 100; var w:Number = SwlPadMenu.W * k; var h:Number = SwlPadMenu.H * k; var free:Number = v.height - h; var mx:Number = v.x + (v.width - w) / 2; var my:Number = v.y + Math.max(Math.min(20, free / 2), free * .3); // as SwlPadArt.fit
        var i:Number; var a:Array = []; var c:Array = clips(); for (i = 0; i < c.length; i++) if (c[i]._visible) { var b:Object = c[i].getBounds(_root); if (b.xMax > b.xMin && b.yMax > b.yMin) a.push(b); }
        var l:Number = v.x + EDGE; var r:Number = v.x + v.width - w - EDGE; var u:Number = v.y + EDGE; var P:Array = [[mx, my], [l, my], [r, my], [mx, u], [l, u], [r, u]]; var best:Number; for (i = 0; i < P.length; i++) { var n:Number = over(P[i][0], P[i][1], w, h, a); if (best == undefined || n < best - 1) { best = n; x = P[i][0]; y = P[i][1]; } }
        left = steps; if (!steps) { mc._x = x; mc._y = y; }
    }
    function again():Void { aim(0); late = true; }
    function under():Boolean { return mc._xmouse >= 0 && mc._ymouse >= 0 && mc._xmouse <= SwlPadMenu.W && mc._ymouse <= SwlPadMenu.H; }
    function frame():Void { var nx:Number = _root._xmouse; var ny:Number = _root._ymouse; if (px != undefined && (nx != px || ny != py)) moved = true; px = nx; py = ny; if (held && left > 0) { if (under()) return; held = false; } if (late) { late = false; if (lit.length) aim(STEPS); } if (left > 0) { mc._x += (x - mc._x) / left; mc._y += (y - mc._y) / left; left--; } }
}
