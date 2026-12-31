// "How do you want to play?": the window of the first start. It comes once after a first installation, when somebody is in the world and out of a fight; later with /padsetup or from the button's list. Until something is chosen the game's own controls stay.
// Settings.Setup=1 in the swlpad.ini of a first installation asks for it. A file without that line is from before, and its owner has chosen.
import com.GameInterface.Game.Character;
class SwlPadSmallSetup {
    static var W:Number = 588; static var H:Number = 414; static var CW:Number = 264; static var OWN:Number = 0; static var PAD:Number = 1; static var asked:Boolean; // asked: once while the game runs, also if it was closed without a choice
    static var NAMES:Array = ["The game's own controls", "Controller"];
    static var ABOUT:Array = ["For mouse and keyboard. Everything looks and works as the game has it; added are only our addons, which you can switch on and off.", "For a controller. A cross hotbar, and windows, chat and quest list made for it. Mouse and keyboard still work beside it."];
    var mc:MovieClip; var host:SwlPadSmall; var open:Boolean; var made:Boolean; var choice:Number; var step:Number; var better:Boolean; var touched:Boolean; var since:Number; var cards:Array; var first:MovieClip; var second:MovieClip; var yes:MovieClip; var no:MovieClip; var later:MovieClip; var next:MovieClip; var help:SwlPadHint; var data:SwlPadSmallData; static var n:Number = 0;
    function SwlPadSmallSetup(m:MovieClip, h:SwlPadSmall) { mc = m; host = h; open = made = false; choice = OWN; step = 0; better = true; cards = []; mc._visible = false; data = new SwlPadSmallData(h, function():Void {}); }

    // ---- when ----
    function frame():Void {
        if (open) { data.frame(); return; } if (host.tick % 30 != 0 || asked || host.num("Settings.Setup", 0) == 0) return;
        var c:Character = Character.GetClientCharacter(); if (c == undefined || !(c.GetStat(_global.Enums.Stat.e_Level, 2) > 0) || c.IsInCombat() || host.pad.win != undefined || host.button.open) { since = undefined; return; }
        if (since == undefined) since = getTimer(); else if (getTimer() - since > 5000) { asked = true; show(); }
    }

    // ---- drawing ----
    static function part(p:MovieClip):MovieClip { return SwlPadArt.clip(p, "p" + (n++)); }
    static function line(p:MovieClip, w:Number, q:Array):Void { var k:MovieClip = part(p); k.lineStyle(w, SwlPadArt.SOFT, 100); k.moveTo(q[0], q[1]); for (var i:Number = 2; i < q.length; i += 2) k.lineTo(q[i], q[i + 1]); k.lineStyle(); }
    static function dot(p:MovieClip, x:Number, y:Number, r:Number):Void { var q:Array = []; for (var i:Number = 0; i < 25; i++) q.push(x + r * Math.cos(i * Math.PI / 12), y + r * Math.sin(i * Math.PI / 12)); line(p, 1.5, q); }
    static function cell(p:MovieClip, x:Number, y:Number, s:Number):Void { SwlPadArt.box(part(p), x, y, s, s, 2, 0x59616B, 100); SwlPadArt.ring(part(p), x, y, s, s, 2, 1, 0xB9C0C8, 80); }
    static function picture(p:MovieClip, kind:Number):Void { // 240 x 128: a small screen
        SwlPadArt.box(part(p), 0, 0, 240, 128, 3, 0x20262C, 100); SwlPadArt.ring(part(p), .5, .5, 239, 127, 3, 1, SwlPadArt.LINE, 30); var i:Number; var h:MovieClip = part(p); h.lineStyle(1, 0xFFFFFF, 25); h.moveTo(1, 84); h.lineTo(60, 66); h.lineTo(96, 78); h.lineTo(150, 58); h.lineTo(239, 80); h.lineStyle();
        if (kind == OWN) { SwlPadArt.box(part(p), 0, 0, 240, 7, 0, 0x0C0E11, 100); for (i = 0; i < 6; i++) cell(p, 70 + i * 17, 106, 14); SwlPadArt.ring(part(p), 109, 20, 22, 32, 10, 1.5, SwlPadArt.SOFT, 100); line(p, 1.5, [120, 21, 120, 31]); return; }
        var D:Array = [[0, -1], [1, 0], [0, 1], [-1, 0]]; for (var g:Number = 0; g < 4; g++) for (i = 0; i < 4; i++) cell(p, 39 + g * 46 + D[i][0] * 11 + (g > 1 ? 14 : 0), 100 + D[i][1] * 11, 10);
        SwlPadArt.ring(part(p), 92, 22, 56, 28, 13, 1.5, SwlPadArt.SOFT, 100); dot(p, 114, 41, 4); dot(p, 126, 41, 4); line(p, 1.5, [100, 32, 108, 32]); line(p, 1.5, [104, 28, 104, 36]); dot(p, 136, 29, 1.2); dot(p, 136, 36, 1.2); dot(p, 132, 32.5, 1.2); dot(p, 140, 32.5, 1.2);
    }
    static function words(p:MovieClip, x:Number, y:Number, w:Number, size:Number, col:Number, s:String, rows:Number):TextField { var f:TextField = SwlPadArt.text(p, "t" + (n++), x, y, w, size, "left", false, col); if (rows > 1) { f.multiline = f.wordWrap = true; f._height = size * 1.6 * rows; } f.text = s; return f; }
    function card(i:Number):MovieClip {
        var k:MovieClip = SwlPadArt.clip(first, "card" + i); k._x = 20 + i * (CW + 20); k._y = 56; SwlPadArt.group(part(k), 0, 0, CW, 254); var hot:MovieClip = SwlPadArt.clip(k, "hot"); SwlPadArt.chosen(hot, 0, 150, CW, 32, 100); var p:MovieClip = part(k); p._x = p._y = 12; picture(p, i); words(k, 14, 153, 236, 16, SwlPadArt.TEXT, NAMES[i], 1); words(k, 14, 190, 238, 13, SwlPadArt.SOFT, ABOUT[i], 4);
        SwlPadSmallButton.hit(SwlPadArt.clip(k, "hit"), 0, 0, CW, 254); var self:SwlPadSmallSetup = this; k.onPress = function() { self.touched = true; self.choice = i; self.redraw(); }; return k;
    }
    function key(p:MovieClip, name:String, x:Number, y:Number, w:Number, label:String, f:Function):MovieClip { var b:MovieClip = SwlPadArt.button(p, name, x, y, w, 30, label); b.onPress = f; b.onRollOver = function() { SwlPadArt.lit(b, true); }; var self:SwlPadSmallSetup = this; b.onRollOut = b.onReleaseOutside = b.onDragOut = function() { self.redraw(); }; return b; }
    function make():Void {
        made = true; var self:SwlPadSmallSetup = this; SwlPadArt.panel(mc, W, H, NAMES[0]); var ground:MovieClip = SwlPadArt.clip(mc, "ground"); SwlPadSmallButton.hit(ground, 0, 0, W, H); ground.useHandCursor = false; ground.onPress = function() {}; // a click beside a card does not reach the game
        first = SwlPadArt.clip(mc, "first"); second = SwlPadArt.clip(mc, "second"); for (var i:Number = 0; i < 2; i++) cards.push(card(i));
        SwlPadArt.group(part(second), 20, 56, W - 40, 134); words(second, 34, 66, 500, 16, SwlPadArt.TEXT, "Make the game run better?", 1); words(second, 34, 92, W - 68, 13, SwlPadArt.SOFT, "Switches on the addon Perf with its recommended settings: more fps and fewer hitches. You can look at every setting later, under Addons > Perf.", 2);
        yes = key(second, "yes", 34, 146, 130, "Yes", function() { self.better = true; self.redraw(); }); no = key(second, "no", 176, 146, 130, "No", function() { self.better = false; self.redraw(); });
        SwlPadArt.rule(part(mc), 20, 324, W - 40, 1, 55); words(mc, 22, 334, W - 44, 13, SwlPadArt.SOFT, "You can change this at any time: type /padsetup in the chat.", 1); help = new SwlPadHint(mc, "help", 22, 375, 260, 13, "left", false, SwlPadArt.SOFT);
        later = key(mc, "later", W - 300, 368, 130, "", function() { if (self.step) self.back(); else self.wait(); }); next = key(mc, "next", W - 158, 368, 138, "", function() { self.go(); });
    }
    function redraw():Void {
        if (!open) return; first._visible = step == 0; second._visible = step == 1; for (var i:Number = 0; i < 2; i++) cards[i].hot._visible = choice == i; SwlPadArt.lit(yes, better); SwlPadArt.lit(no, !better); SwlPadArt.lit(later, false); SwlPadArt.lit(next, host.pad.used);
        SwlPadArt.label(mc["head"], step ? NAMES[choice] : "How do you want to play?"); later.t.text = step ? "Back" : "Decide later"; next.t.text = step || !perf() ? "Done" : "Next"; help.text = !host.pad.used ? "" : "Left / Right: choose     Cross: " + (step || !perf() ? "done" : "next") + "     Circle: " + (step ? "back" : "close");
    }

    // ---- choosing ----
    function perf():Boolean { return host.page.addon("perf") != undefined; }
    function show():Void {
        if (open) return; if (!made) make(); open = true; asked = true; touched = false; choice = OWN; step = 0; better = host.num("Settings.Setup", 0) != 0 || host.num("Addons.perf", 0) != 0; if (perf()) data.open("perf"); mc._visible = true; SwlPadArt.place(mc, W, H); host.pad.take(this); redraw();
    }
    function shut():Void { if (!open) return; open = false; mc._visible = false; data.waits = false; host.pad.let(this); } // without a choice: at the next start of the game it asks again
    function rest():Void { if (!open) return; shut(); asked = undefined; since = undefined; } // a cutscene came: it asks again afterwards
    function wait():Void { settle(); shut(); SwlPadSmall.print("The game's own controls, then. /padsetup asks again."); }
    function settle():Void { if (host.num("Settings.Setup", 0) != 0) host.change("Settings.Setup", "0"); }
    function deep():Boolean { return step == 1; }
    function back():Void { step = 0; redraw(); }
    function press(b:Number):Void {
        var P:Object = SwlPadSmallPad; if (!touched) { touched = true; if (step == 0) { choice = PAD; redraw(); return; } } // who presses a button of a controller has one: that card first
        if (b == P.LEFT || b == P.RIGHT) { if (step) better = b == P.LEFT; else choice = b == P.LEFT ? OWN : PAD; redraw(); } else if (b == P.CROSS) go();
    }
    function go():Void {
        if (step == 0 && perf()) { step = 1; redraw(); return; }
        if (perf()) { if ((host.num("Addons.perf", 0) != 0) != better) host.change("Addons.perf", better ? "1" : "0"); if (better) data.recommend(); }
        settle(); if (choice == PAD) { host.controller(); return; } shut(); if (host.trial()) { host.style(false); return; } SwlPadSmall.print("The game's own controls. The small button at the top of the screen, or /pad, opens the addons and settings.");
    }
    function config():Void { if (open) redraw(); }
}
