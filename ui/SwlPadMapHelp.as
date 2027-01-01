// The line of buttons at the lower edge of our map (SwlPadMapWin). On the small map only what is used all the time; the others come while L1 is held, and with the mouse there are words to click. It is never longer than its window: first shorter words, then pictures without words. See "The line of buttons" in docs/map.md.
class SwlPadMapHelp {
    static var HOLD:Number = 150; static var GAP:Number = 20; static var GRIP:Number = 14; // how long L1 is held before the others come, so that nothing flickers when it is only pressed; between the line and its right end; what the corner for resizing takes
    static var CLICKS:Array = [["Large map", 15], ["Next floor", 17], ["Back to you", 7], ["Play on", 14]]; // what the mouse can click here, and the button it stands for. The cross and the other map are in the head, zooming is the wheel, and what Cross does is a click on the map
    var win:SwlPadMapWin; var more:SwlPadHint; var at:Number; var lit:Boolean; var mouse:Boolean; var look:Boolean; var was:String; // at: since when L1 is held; lit: the others are shown; mouse: the line is for the mouse; look: the head has room for the button of the other map
    function SwlPadMapHelp(w:SwlPadMapWin) { win = w; at = 0; lit = mouse = look = false; was = ""; more = new SwlPadHint(w.foot, "more", 0, 5, 120, 13, "right", false, SwlPadArt.SOFT); }
    function always(now:Number):Void { // every frame while the map is open
        var on_:Boolean = win.focused && !win.big; if (!on_ || win.host.sticks.charAt(8) != "1") at = 0; else if (!at) at = now; var l:Boolean = at > 0 && now - at >= HOLD; var m:Boolean = on_ && (win.host.hand || win.hand.used); var k:Boolean = m && win.face.two;
        if (l == lit && m == mouse && k == look) return; lit = l; mouse = m; if (k != look) { look = k; win.paint(); } else win.words();
    }
    // ---- what it says ----
    function tell(cross:String, floors_:Boolean, goals_:Boolean):Void { // cross: "Cross: track it", or "" where it has nothing to do with a marker
        var f:Boolean = floors_; var big:Boolean = win.big; var key:String = [win.focused && !win.goals.pick.open, big, lit, mouse, cross, f, goals_, win.face.help(), win.VW, SwlPadArt.grown, win.host.circle()].join("|"); if (key == was) return; was = key; var w:Number = win.VW - 8 - GRIP; var two:String = win.face.two ? "L3: other map" : "";
        if (!win.focused || win.goals.pick.open) { side(""); win.hint.text = ""; return; }
        if (big) { side(""); var c:String = win.host.circle(); var z:String = "L1 + {Right stick} zoom"; var fl:String = f ? "L2 / R2: floor" : ""; w = win.VW - 16;
            fit([[cross, "Square: more", "Triangle: where you are", "L1 + {Right stick} zoom", fl, win.face.help(), "R3: the game's window", goals_ ? "Up / Down: goal" : "", goals_ ? "Left / Right: one quest" : "", c], [cross, "Square: more", "Triangle: to you", z, fl, two, "R3: game's map", goals_ ? "Up / Down: goal" : "", goals_ ? "Left / Right: quest" : "", c],
                [cross, "Square: more", "Triangle: you", z, fl, win.face.two ? "L3: map" : "", "R3: game", goals_ ? "Up / Down: goal" : "", goals_ ? "Left / Right: quest" : "", c]], w, 1); return; }
        if (mouse) { side(""); fit([["Large map", f ? "Next floor" : "", "Back to you", "Play on"], ["Large map", f ? "Next floor" : "", "Play on"]], w, 1); return; } // a right click goes back to you, too
        if (lit) { side(""); var fl2:String = f ? "L2 / R2: floor" : ""; if (fit([["Right stick: zoom", win.face.help(), "R3: back to you", "D-pad: next marker", fl2], ["Right stick: zoom", two, "R3: to you", "D-pad: marker", fl2], ["Right stick: zoom", win.face.two ? "L3: map" : "", "R3: you", "D-pad: marker", fl2]], w, 1)) return;
            fit([["Right stick: zoom", two, "R3: to you", "D-pad: marker", fl2], ["Right stick: zoom", win.face.two ? "L3: map" : "", "R3: you", "D-pad: marker", f ? "L2 / R2:" : ""], ["Right stick:", win.face.two ? "L3:" : "", "R3:", "D-pad:", f ? "L2 / R2:" : ""]], w, 2); return; }
        var x:String = cross.split(" it").join(""); side("L1: more"); var r:Number = w - GAP - more.wide(); if (fit([[cross, "Square: play on", "Triangle: large map", "Circle: close"], [x, "Square: play on", "Triangle: large", "Circle: close"], [x, "Square: play", "Triangle: large", "Circle: close"]], r, 1)) return;
        side("L1:"); r = w - GAP - more.wide(); var p:String = cross == "" ? "" : "Cross:"; fit([[x, "Square: play", "Triangle: large", "Circle: close"], [x, "Square: play", "Triangle: large", "Circle:"], [x, "Square:", "Triangle: large", "Circle:"], [x, "Square:", "Triangle:", "Circle:"], [p, "Square:", "Triangle:", "Circle:"]], r, 1);
    }
    function side(s:String):Void { more.text = s; more.mc._x = win.VW - GRIP - 120; }
    function fit(lines:Array, w:Number, rows:Number):Boolean { // the first that fits, else the last
        var h:SwlPadHint = win.hint; h.w = w; for (var i:Number = 0; i < lines.length; i++) { var a:Array = lines[i]; var o:Array = []; for (var j:Number = 0; j < a.length; j++) if (a[j] != undefined && a[j] != "") o.push(a[j]); var s:String = o.join("     "); if (h.text == s) h.draw(); else h.text = s; if (h.rows <= rows) return true; } return false;
    }
    static function click(s:String):Number { for (var i:Number = 0; i < CLICKS.length; i++) if (CLICKS[i][0] == s) return CLICKS[i][1]; return undefined; }
}
