// A small stand-in screen, number 30, with steps to go back from: Cross goes one deeper, Square leaves one by itself. Only for the scene "steps".
class Steps {
  static var one:Steps; var mc:MovieClip; var host:SwlPadBar; var n:Number; var t:TextField; var help:SwlPadHint; var asked:Number;
  static function start():Void { var b:SwlPadBar = SwlPadBar.inst; one = new Steps(b.root.createEmptyMovieClip("steps", 99), b); b.screens[30] = one; }
  static function wraps():Void { // at any width: no picture of a button is the last thing in its row, and nothing sticks out
    var m:MovieClip = one.mc.createEmptyMovieClip("wraps", 500); var bad:Array = []; for (var w:Number = 120; w < 700; w += 9) { var h:SwlPadHint = new SwlPadHint(m, "h" + w, 0, 0, w, 13, "left", false, SwlPadArt.SOFT); h.text = "Cross: open     L2 / R2: next group     Triangle: the game's window     Circle: close";
      for (var i:Number = 0; i < h.count; i++) { var p:MovieClip = h.mc["p" + i]; var q:MovieClip = h.mc["p" + (i + 1)]; if (p != undefined && q != undefined && p.key && q._y > p._y) bad.push(w); if (p._x + p.wide > w + .5) bad.push("wide" + w); } } m.removeMovieClip(); GameWindows.log("STEPS wraps " + (bad.length ? bad.join(" ") : "well")); }
  function Steps(m:MovieClip, b:SwlPadBar) { mc = m; host = b; n = asked = 0; mc._visible = false; SwlPadArt.panel(mc, 700, 200, "Steps"); t = SwlPadArt.text(mc, "t", 22, 60, 300, 16, "left", false, SwlPadArt.TEXT); help = new SwlPadHint(mc, "help", 14, 160, 672, 13, "center", false, SwlPadArt.SOFT); }
  function show(v:Boolean):Void { mc._visible = v; n = 0; if (v) SwlPadArt.place(mc, 700, 200); redraw(); GameWindows.log("STEPS " + (v ? "open" : "shut")); }
  function deep():Boolean { asked++; return n > 0; }
  function back():Void { n--; redraw(); GameWindows.log("STEPS back to " + n); }
  function press(b:Number):Void { if (b == SwlPadMenu.CROSS) n++; if (b == SwlPadMenu.SQUARE && n > 0) n--; redraw(); GameWindows.log("STEPS press " + b + ", now " + n); }
  function redraw():Void { t.text = "Step " + n; help.text = host.help(["L1 / R1: page", "Triangle: more", "", "Left / Right: change", "Cross: deeper", n > 0 ? "Square: one less" : undefined]); }
  function frame():Void {} function stop():Void {}
}
