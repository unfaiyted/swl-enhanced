// "How do you want to play?": the window of the first start, with a card for each of the three ways and a small picture on it. It comes once after a first installation, when somebody is in the world and out of a fight; later from the settings, the button's list or with /padsetup. Until something is chosen the game's own controls stay.
// Settings.Setup=1 in the swlpad.ini of a first installation asks for it. A file without that line is from before, and its owner has chosen.
import com.GameInterface.Game.Character;
class SwlPadSmallSetup {
    static var W:Number = 872; static var H:Number = 456; static var CW:Number = 264; static var CH:Number = 296; static var PAD:Number = 0; static var BARS:Number = 1; static var OWN:Number = 2; static var TICK:Number = 240; static var asked:Boolean; // the cards, by the numbers of Settings.Mode. TICK: from here down a click on a card is one on its tick. asked: once while the game runs, also if it was closed without a choice
    static var NAMES:Array = ["Controller", "Our hotbars", "The game's own look"]; static var FOR:Array = ["with a controller", "with mouse and keyboard", "with mouse and keyboard"];
    static var ABOUT:Array = ["A hotbar for the buttons of a controller, and large windows, chat and quest list to go with it. The mouse still works beside it.", "Your abilities on the keys 1, 2, 3 and so on, in place of the game's bar. On trial.", "The screen, the keys and the mouse stay as the game has them."];
    var mc:MovieClip; var host:SwlPadSmall; var open:Boolean; var made:Boolean; var choice:Number; var more:Boolean; var step:Number; var brief:Boolean; var better:Boolean; var touched:Boolean; var since:Number; var over:Number; var cards:Array; var tick_:MovieClip; var free:MovieClip; var mouse:Boolean; var plain:MovieClip; var world:MovieClip; var row:MovieClip; var first:MovieClip; var second:MovieClip; var yes:MovieClip; var no:MovieClip; var later:MovieClip; var next:MovieClip; var help:SwlPadHint; var data:SwlPadSmallData; var advised:Boolean; var own:MovieClip; static var n:Number = 0; // more: the tick on the third card, extra hotbars; over: the card under the pointer, or -1; row: they in its picture; mouse: the tick on the second, the mouse as in The Secret World (docs/classic.md); free: that tick; plain and world: what its picture shows without and with it; brief: only the cards, no question about Perf; own: the box about settings of Perf that are not as recommended, somebody has set those; advised: its tick, to change them all the same
    function SwlPadSmallSetup(m:MovieClip, h:SwlPadSmall) { mc = m; host = h; open = made = more = brief = mouse = false; choice = OWN; over = -1; step = 0; better = true; advised = false; cards = []; mc._visible = false; var self:SwlPadSmallSetup = this; data = new SwlPadSmallData(h, function():Void { self.redraw(); }); }

    // ---- when ----
    function fresh():Boolean { return host.num("Settings.Setup", 0) != 0; } // nobody has chosen yet
    function frame():Void {
        if (open) { data.frame(); if (over >= 0) near(); return; } if (host.tick % 30 != 0 || asked || !fresh()) return;
        var c:Character = Character.GetClientCharacter(); if (c == undefined || !(c.GetStat(_global.Enums.Stat.e_Level, 2) > 0) || c.IsInCombat() || host.pad.win != undefined || host.button.open) { since = undefined; return; }
        if (since == undefined) since = getTimer(); else if (getTimer() - since > 5000) { asked = true; show(); }
    }

    // ---- drawing ----
    static function part(p:MovieClip):MovieClip { return SwlPadArt.clip(p, "p" + (n++)); }
    static function line(p:MovieClip, w:Number, q:Array):Void { var k:MovieClip = part(p); k.lineStyle(w, SwlPadArt.SOFT, 100); k.moveTo(q[0], q[1]); for (var i:Number = 2; i < q.length; i += 2) k.lineTo(q[i], q[i + 1]); k.lineStyle(); }
    static function dot(p:MovieClip, x:Number, y:Number, r:Number):Void { var q:Array = []; for (var i:Number = 0; i < 25; i++) q.push(x + r * Math.cos(i * Math.PI / 12), y + r * Math.sin(i * Math.PI / 12)); line(p, 1.5, q); }
    static function cell(p:MovieClip, x:Number, y:Number, s:Number):Void { SwlPadArt.box(part(p), x, y, s, s, 2, 0x59616B, 100); SwlPadArt.ring(part(p), x, y, s, s, 2, 1, 0xB9C0C8, 80); }
    static function hand(p:MovieClip, x:Number, y:Number):Void { // a keyboard and a mouse
        SwlPadArt.ring(part(p), x, y, 62, 30, 4, 1.5, SwlPadArt.SOFT, 100); for (var r:Number = 0; r < 2; r++) for (var i:Number = 0; i < 6; i++) SwlPadArt.box(part(p), x + 6 + i * 8.6, y + 6 + r * 7, 6, 4.5, 1, SwlPadArt.SOFT, 100); SwlPadArt.box(part(p), x + 16, y + 21, 30, 4, 1, SwlPadArt.SOFT, 100);
        SwlPadArt.ring(part(p), x + 74, y, 20, 30, 9, 1.5, SwlPadArt.SOFT, 100); line(p, 1.5, [x + 84, y + 1, x + 84, y + 11]);
    }
    static function picture(p:MovieClip, kind:Number):Void { // 240 x 128: a small screen, with what is at its lower edge
        SwlPadArt.box(part(p), 0, 0, 240, 128, 3, 0x20262C, 100); SwlPadArt.ring(part(p), .5, .5, 239, 127, 3, 1, SwlPadArt.LINE, 30); var i:Number; var h:MovieClip = part(p); h.lineStyle(1, 0xFFFFFF, 25); h.moveTo(1, 74); h.lineTo(60, 58); h.lineTo(96, 70); h.lineTo(150, 54); h.lineTo(239, 72); h.lineStyle();
        if (kind == OWN) { hand(p, 73, 16); for (i = 0; i < 7; i++) cell(p, 61 + i * 17, 108, 14); return; }
        if (kind == BARS) { for (i = 0; i < 12; i++) { cell(p, 13 + i * 18, 86, 16); cell(p, 13 + i * 18, 106, 16); SwlPadArt.text(p, "k" + i, 11 + i * 18, 103, 20, 12, "center", false, SwlPadArt.TEXT).text = "1234567890-=".charAt(i); } return; }
        var D:Array = [[0, -1], [1, 0], [0, 1], [-1, 0]]; for (var g:Number = 0; g < 4; g++) for (i = 0; i < 4; i++) cell(p, 39 + g * 46 + D[i][0] * 11 + (g > 1 ? 14 : 0), 100 + D[i][1] * 11, 10);
        SwlPadArt.ring(part(p), 92, 16, 56, 28, 13, 1.5, SwlPadArt.SOFT, 100); dot(p, 114, 35, 4); dot(p, 126, 35, 4); line(p, 1.5, [100, 26, 108, 26]); line(p, 1.5, [104, 22, 104, 30]); dot(p, 136, 23, 1.2); dot(p, 136, 30, 1.2); dot(p, 132, 26.5, 1.2); dot(p, 140, 26.5, 1.2);
    }
    static function chosen(p:MovieClip):Void { // somebody with the ring of a target at the feet, the pointer on them, and a mouse with both buttons lit
        dot(p, 92, 22, 6); line(p, 1.5, [92, 28, 92, 46]); line(p, 1.5, [82, 34, 102, 34]); line(p, 1.5, [85, 60, 92, 46, 99, 60]); var q:Array = []; for (var i:Number = 0; i < 25; i++) q.push(92 + 20 * Math.cos(i * Math.PI / 12), 61 + 6 * Math.sin(i * Math.PI / 12)); var r:MovieClip = part(p); r.lineStyle(2, 0xD04A3A, 100); r.moveTo(q[0], q[1]); for (var j:Number = 2; j < q.length; j += 2) r.lineTo(q[j], q[j + 1]); r.lineStyle();
        var a:MovieClip = part(p); a.lineStyle(1, 0x000000, 100); a.beginFill(0xFFFFFF, 100); a.moveTo(97, 36); a.lineTo(97, 53); a.lineTo(101, 49); a.lineTo(104, 56); a.lineTo(107, 55); a.lineTo(104, 48); a.lineTo(109, 48); a.lineTo(97, 36); a.endFill();
        SwlPadArt.box(part(p), 141, 18, 11, 14, 4, SwlPadArt.GOOD, 80); SwlPadArt.box(part(p), 154, 18, 11, 14, 4, SwlPadArt.GOOD, 80); SwlPadArt.ring(part(p), 140, 17, 26, 42, 11, 1.5, SwlPadArt.SOFT, 100); line(p, 1.5, [153, 18, 153, 33]); line(p, 1.5, [141, 33, 165, 33]);
    }
    static function words(p:MovieClip, x:Number, y:Number, w:Number, size:Number, col:Number, s:String, rows:Number):TextField { var f:TextField = SwlPadArt.text(p, "t" + (n++), x, y, w, size, "left", false, col); if (rows > 1) { f.multiline = f.wordWrap = true; f._height = size * 1.6 * rows; SwlPadArt.words(f, s); } else SwlPadArt.label(f, s); return f; }
    function card(i:Number):MovieClip {
        var k:MovieClip = SwlPadArt.clip(first, "card" + i); k._x = 20 + i * (CW + 20); k._y = 56; SwlPadArt.target(k, 0, 0, CW, CH); SwlPadArt.group(part(k), 0, 0, CW, CH); var near:MovieClip = SwlPadArt.clip(k, "near"); SwlPadArt.box(near, 0, 0, CW, CH, 5, SwlPadArt.LINE, 9); SwlPadArt.ring(near, .5, .5, CW - 1, CH - 1, 5, 1.5, SwlPadArt.LINE, 60); near._visible = false; var hot:MovieClip = SwlPadArt.clip(k, "hot"); SwlPadArt.chosen(hot, 0, 148, CW, 30, 100); SwlPadArt.ring(part(hot), .5, .5, CW - 1, CH - 1, 5, 1.5, SwlPadArt.LINE, 75); var p:MovieClip = part(k); p._x = p._y = 12; picture(p, i); if (i == BARS) { plain = part(p); hand(plain, 73, 16); world = part(p); chosen(world); } if (i == OWN) { row = part(p); for (var c:Number = 0; c < 5; c++) cell(row, 78 + c * 17, 88, 14); }
        words(k, 14, 150, 236, 16, SwlPadArt.TEXT, NAMES[i], 1); words(k, 14, 182, 238, 13, SwlPadArt.TEXT, FOR[i], 1); words(k, 14, 203, 238, 13, SwlPadArt.SOFT, ABOUT[i], i == PAD ? 4 : 2);
        var self:SwlPadSmallSetup = this; k.onPress = function() { self.take(i, k._ymouse >= SwlPadSmallSetup.TICK); }; k.onRollOver = function() { self.over = i; self.near(); }; k.onRollOut = k.onReleaseOutside = k.onDragOut = function() { if (self.over == i) self.over = -1; self.near(); };
        if (i == OWN) tick_ = box(k, "Add extra hotbars", "for pets, mounts, items. On trial"); else if (i == BARS) free = box(k, "The Secret World's mouse", "The pointer stays. Click = target"); return k;
    }
    function take(i:Number, low:Boolean):Void { touched = true; choice = i; if (low && i == OWN) more = !more; else if (low && i == BARS) mouse = !mouse; redraw(); } // a click on a card, low: on its tick, box or words
    function near():Void { // the card under the pointer, and its tick: what a click will take
        for (var i:Number = 0; i < 3; i++) { var k:MovieClip = cards[i]; var v:Boolean = i == over; if (k["near"]._visible != v) k["near"]._visible = v; v = v && k._ymouse >= TICK; if (k["tick"] != undefined && k["tick"]["near"]._visible != v) k["tick"]["near"]._visible = v; }
    }
    function box(k:MovieClip, head:String, about:String):MovieClip { // the tick. The card itself takes the click, as a clip inside a button hears nothing
        var tick_:MovieClip = SwlPadArt.clip(k, "tick"); tick_._x = 10; tick_._y = 244; var near:MovieClip = SwlPadArt.clip(tick_, "near"); SwlPadArt.box(near, -4, -2, CW - 12, 50, 4, SwlPadArt.LINE, 14); near._visible = false; SwlPadArt.box(part(tick_), 4, 5, 16, 16, 2, 0x20262C, 100); SwlPadArt.ring(part(tick_), 4.5, 5.5, 15, 15, 2, 1, 0xB9C0C8, 100); var y:MovieClip = SwlPadArt.clip(tick_, "yes"); y.lineStyle(2.5, SwlPadArt.GOOD, 100); y.moveTo(7, 13); y.lineTo(11, 17); y.lineTo(17, 8); y.lineStyle();
        words(tick_, 28, 1, 210, 14, SwlPadArt.TEXT, head, 1); words(tick_, 28, 21, 214, 13, SwlPadArt.SOFT, about, 1); return tick_;
    }
    function key(p:MovieClip, name:String, x:Number, y:Number, w:Number, label:String, f:Function):MovieClip { var b:MovieClip = SwlPadArt.button(p, name, x, y, w, 30, label); b.onPress = f; b.onRollOver = function() { SwlPadArt.lit(b, true); }; var self:SwlPadSmallSetup = this; b.onRollOut = b.onReleaseOutside = b.onDragOut = function() { self.redraw(); }; return b; }
    function make():Void {
        made = true; var self:SwlPadSmallSetup = this; SwlPadArt.panel(mc, W, H, NAMES[0]); var ground:MovieClip = SwlPadArt.clip(mc, "ground"); SwlPadArt.target(ground, 0, 0, W, H); ground.useHandCursor = false; ground.onPress = function() {}; // a click beside a card does not reach the game
        first = SwlPadArt.clip(mc, "first"); second = SwlPadArt.clip(mc, "second"); for (var i:Number = 0; i < 3; i++) cards.push(card(i));
        SwlPadArt.group(part(second), 20, 56, W - 40, 134); words(second, 34, 66, 500, 16, SwlPadArt.TEXT, "Make the game run better?", 1); words(second, 34, 92, W - 68, 13, SwlPadArt.SOFT, "Switches on the addon Perf: more fps and fewer hitches. You can look at every setting later, under Addons > Perf.", 2);
        yes = key(second, "yes", 34, 146, 130, "Yes", function() { self.better = true; self.redraw(); }); no = key(second, "no", 176, 146, 130, "No", function() { self.better = false; self.redraw(); });
        own = SwlPadArt.clip(second, "own"); own._x = 20; own._y = 204; SwlPadArt.target(own, 0, 0, W - 40, 82); SwlPadArt.group(part(own), 0, 0, W - 40, 82); own.says = words(own, 14, 8, W - 68, 13, SwlPadArt.TEXT, "", 1); box(own, "Set those as recommended, too", "Without this tick they stay as they are."); own["tick"]._y = 32; own.onPress = function() { self.advised = !self.advised; self.redraw(); }; own.onRollOver = function() { self.own["tick"]["near"]._visible = true; }; own.onRollOut = own.onReleaseOutside = own.onDragOut = function() { self.own["tick"]["near"]._visible = false; };
        SwlPadArt.rule(part(mc), 20, 366, W - 40, 1, 55); words(mc, 22, 376, W - 44, 13, SwlPadArt.SOFT, "You can change this at any time: the small button at the top of the screen, or /padsetup in the chat.", 1); help = new SwlPadHint(mc, "help", 22, 417, W - 330, 13, "left", false, SwlPadArt.SOFT);
        later = key(mc, "later", W - 300, 410, 130, "", function() { if (self.step) self.back(); else self.wait(); }); next = key(mc, "next", W - 158, 410, 138, "", function() { self.go(); });
    }
    function redraw():Void {
        if (!open) return; first._visible = step == 0; second._visible = step == 1; for (var i:Number = 0; i < 3; i++) cards[i].hot._visible = choice == i; tick_["yes"]._visible = row._visible = more; free["yes"]._visible = world._visible = mouse; plain._visible = !mouse; SwlPadArt.lit(yes, better); SwlPadArt.lit(no, !better); var differ:Number = other(); own._visible = differ > 0; if (differ) { SwlPadArt.label(own.says, differ + (differ == 1 ? " setting of Perf is" : " settings of Perf are") + " not as we recommend. You may have set " + (differ == 1 ? "it" : "them") + " yourself."); own["tick"]["yes"]._visible = advised; } SwlPadArt.lit(later, false); SwlPadArt.lit(next, host.pad.used); var last:Boolean = step == 1 || !perf();
        SwlPadArt.label(mc["head"], step ? NAMES[choice] : "How do you want to play?"); SwlPadArt.label(later.t, step ? "Back" : fresh() ? "Keep it as it is" : "Cancel"); SwlPadArt.label(next.t, last ? "Done" : "Next"); help.text = !host.pad.used ? "" : "Left / Right: choose     " + (step == 0 && choice != PAD ? "Triangle: " + (choice == OWN ? "extra hotbars     " : "that mouse     ") : step == 1 && other() > 0 ? "Triangle: set those, too     " : "") + "Cross: " + (last ? "done" : "next") + "     Circle: " + (step ? "back" : "close");
    }

    // ---- choosing ----
    function perf():Boolean { return !brief && host.page.addon("perf") != undefined; }
    function other():Number { return perf() && better && data.ready ? data.wanted().length : 0; } // settings of Perf that are not as recommended. Our defaults are, so the player has changed them: nothing here touches them without being told to
    function show(only:Boolean):Void { // only: the cards alone, for somebody who has answered the rest long ago
        if (open) return; if (!made) make(); open = true; asked = true; touched = !fresh(); brief = only == true && !fresh(); choice = host.trial() ? BARS : OWN; more = host.extra(); mouse = host.num("Style1.ClassicMouse", 0) != 0; step = 0; better = host.num("Addons.perf", fresh() ? 1 : 0) != 0; advised = false; if (perf()) data.open("perf"); mc._visible = true; SwlPadArt.place(mc, W, H, true); host.pad.take(this); redraw();
    }
    function shut():Void { if (!open) return; open = false; mc._visible = false; data.waits = false; over = -1; near(); host.pad.let(this); } // without a choice: at the next start of the game it asks again
    function rest():Void { if (!open) return; shut(); asked = undefined; since = undefined; } // a cutscene came: it asks again afterwards
    function wait():Void { var was:Boolean = fresh(); settle(); shut(); if (was) SwlPadSmall.print("The game's own controls, then. /padsetup asks again."); }
    function settle():Void { if (fresh()) host.change("Settings.Setup", "0"); }
    function deep():Boolean { return step == 1; }
    function back():Void { step = 0; redraw(); }
    function press(b:Number):Void {
        var P:Object = SwlPadSmallPad; if (!touched) { touched = true; if (step == 0) { choice = PAD; redraw(); return; } } // who presses a button of a controller has one: that card first
        if (b == P.LEFT || b == P.RIGHT) { if (step) better = b == P.LEFT; else choice = Math.max(PAD, Math.min(OWN, choice + (b == P.LEFT ? -1 : 1))); redraw(); } else if (b == P.TRIANGLE && step == 1 && other() > 0) { advised = !advised; redraw(); } else if (b == P.TRIANGLE && step == 0 && choice != PAD) { if (choice == OWN) more = !more; else mouse = !mouse; redraw(); } else if (b == P.CROSS) go();
    }
    function go():Void {
        if (step == 0 && perf()) { step = 1; redraw(); return; }
        if (perf()) { if ((host.num("Addons.perf", 0) != 0) != better) host.change("Addons.perf", better ? "1" : "0"); if (better && advised) data.recommend(); }
        var was:Boolean = fresh(); settle(); if (choice == PAD) { shut(); host.controller(false); return; } shut(); if (choice == BARS && mouse != (host.num("Style1.ClassicMouse", 0) != 0)) host.mouse(mouse, !host.trial()); if (was || choice != (host.trial() ? BARS : OWN) || (choice == OWN && more != host.extra())) host.style(choice, choice == OWN && more); // the same as before: nothing to say
    }
    function config():Void { if (open) redraw(); }
}
