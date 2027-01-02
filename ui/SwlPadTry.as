// While you change how a part of the screen looks, you see that part: the quest list, health, party, casts, loot and the dodge bar are hidden behind the settings or have nothing to show just then, so they come with what they have or with an example, and the window of the settings goes aside as far as it must. For SwlPadMenu; the HUD layout has examples of its own (SwlPadLayout).
class SwlPadTry {
    static var OF:Object = {Quests:["Quests"], Loot:["Loot"], Party:["Party"], Cast:["Cast"], CastTarget:["Cast", "2"], Health:["Frames"], Target:["Frames", "2"], Xp:["Frames"], Dodge:["Dodge"], Chat:["Chat"]}; static var ALL:Array = ["Quests", "Frames", "Party", "Cast", "Dodge"]; // first word of a setting: what it changes. Not the loot in ALL: at first it has the place of the party list
    static var EDGE:Number = 10; static var STEPS:Number = 6; static var LEAST:Number = .64;
    var host:SwlPadBar; var mc:MovieClip; var lit:Array; var x:Number; var y:Number; var left:Number; var word:String; var late:Boolean; var px:Number; var py:Number; var moved:Boolean; var held:Boolean; var z:Number; var full:Number; // z: how large the window becomes, 1 is as drawn; full: how large it is when nothing has to stay free. px, py: the mouse; moved: since the last choice; held: chosen with the mouse, and the window must not slip away under it. late: something has just changed its size, and stands where it belongs in the next frame. lit: what is shown now; x, y: where the window goes; left: in how many frames
    function SwlPadTry(m:MovieClip, b:SwlPadBar) { mc = m; host = b; lit = []; left = 0; }
    static function parts(key:String):Array { if (key == undefined) return []; if (key == "HUD.Size") return ALL; var p:Array = OF[key.split(".")[0]]; return p == undefined ? [] : p; }
    function has(p:String):Boolean { for (var i:Number = 0; i < lit.length; i++) if (lit[i] == p) return true; return false; }
    function row(key:String):Void { // the setting that is chosen now; undefined: none, or the window is closed
        var now:Array = parts(key); word = key == undefined ? "" : key.split(".")[0]; if (now.join() == lit.join()) return; var was:Array = lit; lit = now; var i:Number;
        for (i = 0; i < was.length; i++) if (!has(was[i])) one(was[i], false); for (i = 0; i < now.length; i++) { var old:Boolean = false; for (var j:Number = 0; j < was.length; j++) if (was[j] == now[i]) old = true; if (!old) one(now[i], true); }
        look(); held = moved == true; moved = false; /* the click can come before our next step */ if (key != undefined) aim(STEPS);
    }
    function one(p:String, v:Boolean):Void { if (p == "Quests") host.tracker.preview(v); else if (p == "Frames") host.frames.preview(v); else if (p == "Party") host.party.preview(v); else if (p == "Cast") host.cast.preview(v); else if (p == "Dodge") host.dodge.preview(v); else if (p == "Loot") host.gains.preview(v); }
    function clips():Array {
        var o:Array = []; for (var i:Number = 0; i < lit.length; i++) { var p:String = lit[i]; if (p == "Quests") o.push(host.tracker.mc); else if (p == "Frames") { if (word != "Target") o.push(host.frames.me.mc); if (word != "Health") o.push(host.frames.foe.mc); } else if (p == "Party") o.push(host.party.mc); else if (p == "Cast") { if (word != "CastTarget") o.push(host.cast.bars[0].mc); if (word != "Cast") o.push(host.cast.bars[1].mc); } else if (p == "Dodge") o.push(host.dodge.mc); else if (p == "Loot") o.push(host.gains.mc); else if (p == "Chat") o.push(host.log.mc); }
        return o;
    }
    static function over(x:Number, y:Number, w:Number, h:Number, a:Array):Number { var n:Number = 0; for (var i:Number = 0; i < a.length; i++) n += Math.max(0, Math.min(x + w, a[i].xMax) - Math.max(x, a[i].xMin)) * Math.max(0, Math.min(y + h, a[i].yMax) - Math.max(y, a[i].yMin)); return n; }
    function aim(steps:Number):Void { // the place that covers nothing of what is shown: where it stands, else to a side, else up or down. If there is none, it gets a little smaller, only as far as it must and while this setting is chosen: on a small screen a bar in the middle leaves no side wide enough. If that does not help either, as large as there is room below the game's menu line, where it covers least. Never behind that line
        var v:Object = Stage["visibleRect"]; var i:Number; var a:Array = []; var c:Array = clips(); for (i = 0; i < c.length; i++) if (c[i]._visible) { var b:Object = c[i].getBounds(_root); if (b.xMax > b.xMin && b.yMax > b.yMin) a.push(b); }
        full = SwlPadArt.scale(SwlPadMenu.W, SwlPadMenu.H); var u:Number = a.length ? roof(v) : v.y + EDGE; var most:Number = a.length ? Math.min(1, (v.y + v.height - EDGE - u) / (SwlPadMenu.H * full)) : 1; var s:Number; for (s = most; s >= LEAST; s -= .02) if (put(v, full * s, a, u) < 1) break; if (s < LEAST) put(v, full * most, a, u);
        left = steps; if (!steps) { mc._x = x; mc._y = y; mc._xscale = mc._yscale = z * 100; }
    }
    static function roof(v:Object):Number { // how high it may go: below the game's menu line, which comes with this window if it is hidden while you play
        var y_:Number = v.y + EDGE; var m:MovieClip = _root["mainmenuwindow"]; if (m == undefined || SwlPadTop.clips.how == SwlPadTopClips.NEVER) return y_; var b:Object = (m.m_BackgroundBar != undefined ? m.m_BackgroundBar : m).getBounds(_root); return b.yMax > v.y && b.yMax < v.y + 80 ? Math.max(y_, b.yMax + 6) : y_;
    }
    function put(v:Object, k:Number, a:Array, u:Number):Number { // the best place at this size, and how much it covers there
        var w:Number = SwlPadMenu.W * k; var h:Number = SwlPadMenu.H * k; var free:Number = v.height - h; var mx:Number = v.x + (v.width - w) / 2; var my:Number = v.y + Math.max(Math.min(20, free / 2), free * .3); /* as SwlPadArt.fit */ var l:Number = v.x + EDGE; var r:Number = v.x + v.width - w - EDGE; if (a.length) my = Math.max(my, u); var d:Number = v.y + v.height - h - EDGE; var P:Array = [[mx, my], [l, my], [r, my], [mx, u], [l, u], [r, u], [mx, d], [l, d], [r, d]]; var best:Number;
        for (var i:Number = 0; i < P.length; i++) { var n:Number = over(P[i][0], P[i][1], w, h, a); if (best == undefined || n < best - 1) { best = n; x = P[i][0]; y = P[i][1]; } } z = k; return best;
    }
    function again(ox:Number, oy:Number, k:Number):Void { // its size was fitted anew, which has put it in the middle; ox, oy, k: where it stood, and its scale. A changed setting does this, too, so under the mouse it goes back to where it was
        if (held && Math.abs(full * 100 - mc._xscale) < .1) { var nx:Number = mc._x; var ny:Number = mc._y; var nk:Number = mc._xscale; mc._x = ox; mc._y = oy; mc._xscale = mc._yscale = k; if (under()) { aim(STEPS); return; } mc._x = nx; mc._y = ny; mc._xscale = mc._yscale = nk; }
        aim(0); late = true;
    }
    function look():Void { var M:SwlPadMouse = host.mouse; var nx:Number = M.live ? M.x : _root._xmouse; var ny:Number = M.live ? M.y : _root._ymouse; if (px != undefined && (nx != px || ny != py)) moved = true; px = nx; py = ny; } // the pointer of the game, or the one the DLL tells of
    function under():Boolean { var p:Object = host.mouse.at(mc); return p.x >= 0 && p.y >= 0 && p.x <= SwlPadMenu.W && p.y <= SwlPadMenu.H; }
    function frame():Void { look(); if (held && left > 0) { if (under()) return; held = false; } if (late) { late = false; if (lit.length) aim(STEPS); } if (left > 0) { mc._x += (x - mc._x) / left; mc._y += (y - mc._y) / left; mc._xscale = mc._yscale = mc._xscale + (z * 100 - mc._xscale) / left; left--; } }
}
