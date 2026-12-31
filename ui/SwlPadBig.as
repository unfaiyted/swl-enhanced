// Names over heads, fight numbers and the sign of an object that are bigger on the screen than the game ever makes them (docs/addons.md, "Too big on the screen"): looks four times a second, writes one line about each into the log, and all of them when somebody marks the moment.
// Everything is read from the game's own three modules. Lines hold sizes, places and times: never a name, a number of a character or a text. In two copies, for the large and for the small UI, so nothing of ours is used in here.
class SwlPadBig {
    static var PLATE:Number = 145; static var HIT:Number = 305; static var FAR:Number = 10000; // the largest the game makes itself, in percent: Nametag.as 60 to 140, DamageInfo.as a critical hit that begins at 300 and is at 100 after 0.3 s; and the largest distance that makes sense
    static var MINUTE:Number = 6; static var MARK:Number = 20; // lines a minute, and for one mark
    static var seq:Number = 0; static var from:Number = -60000; static var lines:Number = 0; static var last:Number; static var gap:Number = 0; static var turn:Number = -1; static var many:Object = {plate:0, hit:0, sign:0};
    static function part(n:String):MovieClip { return _root[n]; }
    static function all():Array { // [{kind, c: the clip whose size is meant, o: the one it hangs in}]
        var L:Array = []; many = {plate:0, hit:0, sign:0}; var A:Array = part("nametagcontroller").m_NametagArray; for (var i:Number = 0; i < A.length; i++) if (A[i]._parent != undefined && A[i]._visible) { many.plate++; L.push({kind:"plate", c:A[i], o:A[i]}); }
        var D:MovieClip = part("damageinfo"); for (var k:String in D) { var hit:Boolean = k.substr(0, 12) == "DamageHolder"; if (!hit && k.substr(0, 10) != "BuffHolder") continue; var h:MovieClip = D[k]; if (h._parent == undefined) continue; many.hit++; var t:MovieClip = h.m_DamageClip; L.push({kind:hit ? "hit" : "buff", c:t._parent == undefined ? h : t, o:h}); }
        var s:MovieClip = part("interactioncontroller").m_ActiveDynelBubble; if (s._parent != undefined && s._visible) { many.sign++; L.push({kind:"sign", c:s, o:s}); } return L;
    }
    static function calm(c:MovieClip, o:MovieClip, most:Number, now:Number):Boolean { // surely as it should be, with as few questions as possible. What is no number fails every comparison
        if (c.swlbig == undefined) c.swlbig = now; var x:Number = c._xscale; var y:Number = c._yscale; if (!(x > -most && x < most && y > -most && y < most && c._x - c._x == 0 && c._y - c._y == 0)) return false; var z:Number = o["_z"]; if (z != undefined && !(z >= 0 && z <= FAR)) return false; if (o === c) return true; x = o._xscale; y = o._yscale; return x > -PLATE && x < PLATE && y > -PLATE && y < PLATE;
    }
    static function some(u:Number, now:Number):Array { // those that need a closer look, and one of the others in turn, for its width on the screen: with thirty of them the closer look at all takes four times as long
        var A:Array = part("nametagcontroller").m_NametagArray; var D:MovieClip = part("damageinfo"); var S:MovieClip = part("interactioncontroller").m_ActiveDynelBubble; turn++; var M:Array = ["nametagcontroller", "damageinfo", "interactioncontroller"]; for (var m:Number = 0; m < 3; m++) { var q:MovieClip = part(M[m]); if (q._parent != undefined && !(long_(q, 100, 0) <= u * 250)) return all(); }
        var n:Number = 0; var L:Array = []; for (var i:Number = 0; i < A.length; i++) { var c:MovieClip = A[i]; if (c._parent == undefined) continue; if (!calm(c, c, PLATE, now)) return all(); if (n++ == turn && c._visible) L.push({kind:"plate", c:c, o:c}); }
        for (var k:String in D) { var h:MovieClip = D[k]; var t:MovieClip = h.m_DamageClip; if (t._parent == undefined) { if (k.substr(0, 10) == "BuffHolder") t = h; else continue; } if (!calm(t, h, 160, now)) return all(); if (n++ == turn) L.push({kind:k.charAt(0) == "B" ? "buff" : "hit", c:t, o:h}); }
        if (S._parent != undefined) { if (!calm(S, S, 101, now)) return all(); if (n++ == turn && S._visible) L.push({kind:"sign", c:S, o:S}); } if (turn >= n) turn = -1; return L;
    }
    static function odd(n:Number):Boolean { return typeof(n) != "number" || isNaN(n) || !isFinite(n); }
    static function long_(c:MovieClip, x:Number, y:Number):Number { var a:Object = {x:0, y:0}; var b:Object = {x:x, y:y}; c.localToGlobal(a); c.localToGlobal(b); return Math.sqrt((b.x - a.x) * (b.x - a.x) + (b.y - a.y) * (b.y - a.y)); } // on the screen, with everything it hangs in; for 100 it is the size in percent
    static function unit():Number { var n:Number = Number(_global.com.GameInterface.DistributedValueBase.GetDValue("GUIResolutionScale")); return n > 0 ? n : 1; }
    static function own(c:MovieClip):Number { return odd(c._xscale) || odd(c._yscale) ? NaN : Math.max(Math.abs(c._xscale), Math.abs(c._yscale)); }
    static function why(e:Object, u:Number, now:Number):String { // "" while it is as the game makes it
        var c:MovieClip = e.c; if (c.swlbig == undefined) c.swlbig = now; var z:Number = e.o["_z"]; var s:Number = own(c); var h:Number = e.o === c ? 100 : own(e.o);
        if (isNaN(s) || isNaN(h) || odd(c._x) || odd(c._y)) return "nan"; if (z != undefined && (isNaN(z) || z < 0 || z > FAR)) return "z"; if (c._alpha < 5 || e.o._alpha < 5) return "";
        if (e.kind == "sign" ? s > 101 : e.kind == "plate" ? s > PLATE : s > HIT || h > PLATE) return "scale"; if (e.kind != "plate" && s > 160 && now - c.swlbig > 1000) return "stuck";
        var t:Number = long_(c, 100, 0); if (odd(t)) return "nan"; if (t > s * h / 100 * u * 2.5) return "parent"; return c._width * t / Math.max(s, 1) > Stage.width * .7 ? "size" : "";
    }
    static function r(n:Number, k:Number):String { if (n == undefined) return "-"; return odd(n) ? "nan" : String(Math.round(n * k) / k); }
    static function tell(e:Object, w:String, u:Number, now:Number, fixed:Boolean, t:Array):Void {
        var c:MovieClip = e.c; var p:Object = {x:0, y:0}; c.localToGlobal(p); var b:Object = c.getBounds(c); var run:Boolean = c.onEnterFrame != undefined || e.o.onEnterFrame != undefined;
        line(e.kind + " " + w + " own=" + r(c._xscale, 10) + "," + r(c._yscale, 10) + " holder=" + (e.o === c ? "-" : r(e.o._xscale, 10)) + " screen=" + r(t[0], 10) + "," + r(t[1], 10) + " size=" + r((b.xMax - b.xMin) * t[0] / 100, 1) + "x" + r((b.yMax - b.yMin) * t[1] / 100, 1) + " z=" + r(e.o["_z"], 100) + " away=" + r(e.o.m_Distance, 100) + " at=" + r(p.x, 1) + "," + r(p.y, 1) + " side=" + r((p.x - Stage.width / 2) / Stage.width * 2, 100) + " alpha=" + r(c._alpha, 1) + " age=" + r(now - c.swlbig, 1) + " moves=" + (run ? 1 : 0) + " fixed=" + (fixed ? 1 : 0) + ends(u));
    }
    static function ends(u:Number):String { return " res=" + r(u, 1000) + " stage=" + Stage.width + "x" + Stage.height + " zone=" + r(_global.com.GameInterface.Game.Character.GetClientCharacter().GetPlayfieldID(), 1) + " gap=" + r(gap, 1) + " there=" + many.plate + "," + many.hit + "," + many.sign; }
    static function line(s:String):Void { seq++; _global.com.GameInterface.LogBase.Warning("SwlPad", "big " + seq + " " + s); }
    static function mend(e:Object, w:String):Boolean { // back to the usual size; nothing is ever hidden. A module that is too big as a whole is left alone: its size is the player's own setting
        var c:MovieClip = e.c; if (w == "parent" || w == "size") return false; if (w == "z") { e.o["_z"] = 0; return true; } if (odd(c._x)) c._x = 0; if (odd(c._y)) c._y = 0; if (isNaN(own(e.o)) || own(e.o) > PLATE) e.o._xscale = e.o._yscale = 100; if (c !== e.o && (isNaN(own(c)) || own(c) > 160)) c._xscale = c._yscale = 100; return true;
    }
    static function look(watch:Boolean, repair:Boolean):Void { // four times a second
        var now:Number = getTimer(); gap = last == undefined ? 0 : now - last; last = now; if (!watch && !repair) return; var u:Number = unit(); var L:Array = some(u, now); if (!L.length) return;
        for (var i:Number = 0; i < L.length; i++) { var e:Object = L[i]; var w:String = why(e, u, now); if (w == "") continue; var t:Array = [long_(e.c, 100, 0), long_(e.c, 0, 100)]; var said:Boolean = e.c.swlbigsaid == w; if (now - from > 60000) { from = now; lines = 0; } if (watch && !said && lines < MINUTE) { lines++; e.c.swlbigsaid = w; all(); tell(e, w, u, now, repair && w != "parent" && w != "size", t); } if (repair) mend(e, w); }
    }
    static function mark():Void { // somebody sees it right now: everything there is, as it is, the largest first, and the three modules themselves
        var now:Number = getTimer(); var u:Number = unit(); var L:Array = all(); for (var i:Number = 0; i < L.length; i++) { L[i].t = [long_(L[i].c, 100, 0), long_(L[i].c, 0, 100)]; L[i].by = odd(L[i].t[0]) ? 1000000000 : L[i].t[0]; } L.sortOn("by", Array.NUMERIC | Array.DESCENDING); var o:Array = []; var M:Array = ["nametagcontroller", "damageinfo", "interactioncontroller"]; for (var m:Number = 0; m < 3; m++) { var c:MovieClip = part(M[m]); o.push(c._parent == undefined ? "-" : r(long_(c, 100, 0), 10)); }
        line("all mark modules=" + o.join(",") + " root=" + r(_root._xscale, 10) + ends(u)); for (var j:Number = 0; j < L.length && j < MARK; j++) { var w:String = why(L[j], u, now); tell(L[j], w == "" ? "mark" : "mark-" + w, u, now, false, L[j].t); }
        _global.com.GameInterface.UtilsBase.PrintChatText("Marked: the sizes of " + L.length + " names, numbers and signs are in swlpad.log.");
    }
}
