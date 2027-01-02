// What comes once after the controller was chosen: "Should the controller rumble?", then the picture of the controller (SwlPadDiagram). Settings.PadWelcome says what is still due: 1 and 2 both, 3 the picture, 0 or no such line nothing.
// Circle skips one step, Options all of it. Nothing of this exists before or after.
class SwlPadWelcome {
    static var ME:Number = 38; static var W:Number = 520; static var H:Number = 212; static var askedAt:Number = 0;
    var mc:MovieClip; var host:SwlPadBar; var open:Boolean; var made:Boolean; var sel:Number; var yes:Boolean; var title:TextField; var text:SwlPadHint; var help:SwlPadHint; var B:Array; var tries:Number;
    function SwlPadWelcome(m:MovieClip, b:SwlPadBar) { mc = m; host = b; open = made = false; mc._visible = false; }
    static function add(b:SwlPadBar):Void { b.screens[ME] = new SwlPadWelcome(b.root.createEmptyMovieClip("welcome", 55), b); askedAt = 0; }
    static function put(n:Number):Void { if (SwlPadCfg.num("Settings.PadWelcome") != n) { SwlPadCfg.change("Settings.PadWelcome", String(n)); SwlPadCfg.flush(); } }
    // Asked by SwlPadPopup twice a second while none of its windows is up: in the world, nothing open, nobody fights or casts
    static function look(host:SwlPadBar):Void {
        var w:Number = SwlPadCfg.num("Settings.PadWelcome"); if (!(w > 0)) return; var n:Number = getTimer(); if (host.shown != 0 || SwlPadAgain.busy() || host.cast.bars[0].busy) { askedAt = n; return; } if (askedAt == 0) askedAt = n; if (n - askedAt < 3000) return; askedAt = n;
        if (w < 3 && !SwlPadDiagram.rumble()) { put(3); w = 3; } host.request(w < 3 ? ME : SwlPadDiagram.ME);
    }
    function make():Void {
        made = true; SwlPadArt.panel(mc, W, H, ""); title = SwlPadArt.text(mc, "title", 20, 9, W - 40, 18, "left", false, SwlPadArt.TEXT); text = new SwlPadHint(mc, "text", 20, 56, W - 44, 15, "left", false, SwlPadArt.TEXT); text.room = 60; help = new SwlPadHint(mc, "help", 14, H - 30, W - 28, 13, "center", false, SwlPadArt.SOFT); B = [];
        for (var i:Number = 0; i < 3; i++) B.push(SwlPadArt.button(mc, "b" + i, 20 + i * 163, 130, 154, 32, ""));
    }
    function names():Array { return yes ? ["Adjust now", "Done"] : ["Yes", "No", "Try it"]; }
    function show(v:Boolean):Void {
        if (v == open) return; if (v && !made) make(); open = v; mc._visible = v; if (!v) { if (host.next == 0) put(0); SwlPadCfg.flush(); return; } // closed altogether, so the picture does not come either
        yes = false; sel = 0; tries = 0; SwlPadArt.place(mc, W, H); redraw();
    }
    function fit():Void { if (open) SwlPadArt.fit(mc, W, H); }
    function stop():Void {}
    function redraw():Void {
        if (!open) return; var N:Array = names(); title.text = yes ? "Rumble is on" : "Should the controller rumble?"; text.text = yes ? "You can change it at any time under main menu > Addons > Rumble." : tries ? "Did you feel it? If not, the controller cannot do it, or it is switched off in Steam." : "It shakes when you are hit, dodge, or find something rare. How strongly, and for what, can be set.";
        for (var i:Number = 0; i < 3; i++) { B[i]._visible = i < N.length; if (i >= N.length) continue; SwlPadArt.label(B[i].t, N[i]); SwlPadArt.lit(B[i], i == sel); } help.text = host.help(["Left / Right: choose", "Cross: " + N[sel].toLowerCase(), yes ? "" : "Square: no", "Circle: go on"]);
    }
    function deep():Boolean { return open; } // Circle goes on to the picture
    function back():Void { on_(); }
    function on_():Void { put(3); host.showScreen(SwlPadDiagram.ME); }
    function press(b:Number):Void {
        var M:Object = SwlPadMenu; var n:Number = names().length; if (b == M.LEFT || b == M.RIGHT) sel = (sel + (b == M.LEFT ? n - 1 : 1)) % n; else if (b == M.SQUARE && !yes) { no(); return; } else if (b == M.CROSS) {
            if (yes) { if (sel == 1) { on_(); return; } put(3); SwlPadDiagram.lead = SwlPadDiagram.STRAIGHT; host.showScreen(32); host.screens[32].peek("rumble"); return; }
            if (sel == 1) { no(); return; } if (sel == 2) { tries++; SwlPadCfg.steps("shake", host.opening, 1); } else { SwlPadCfg.change("Addons.rumble", "1"); put(3); host.applyConfig(); SwlPadSound.play("done"); yes = true; sel = 1; }
        } else return; redraw();
    }
    function no():Void { if (SwlPadCfg.num("Addons.rumble") != 0) { SwlPadCfg.change("Addons.rumble", "0"); host.applyConfig(); } on_(); }
    function spot(px:Number, py:Number):Object { var self:SwlPadWelcome = this; for (var i:Number = 0; i < names().length; i++) if (SwlPadSpot.hit(B[i].hot, px, py)) { var k:Number = i; if (sel != i) { sel = i; redraw(); } return {key:"w" + i, box:B[i].hot, left:function() { self.sel = k; self.host.press(SwlPadMenu.CROSS); }}; } return undefined; }
}
