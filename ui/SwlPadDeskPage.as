// The window for the hotbars for mouse and keyboard: what is on them (SwlPadDeskFill), the shape, place and keys of each, what counts for all of them, and the mouse, which is for trying out. While it is open a click on a slot chooses it and dragging works though they are locked.
import com.GameInterface.Game.CharacterBase;
class SwlPadDeskPage {
    static var W:Number = 780; static var H:Number = 592; static var RH:Number = 30; static var ROWS:Number = 12; static var TOP:Number = 122; static var NOTE:Number = 352; static var LONG:Number = 60000; static var TABS:Array = ["Slots", "Shape and place", "All of them", "Mouse, on trial"]; static var NOALT:String = "With an Alt key in use, holding Alt no longer shows the pointer."; static var SLOTS:Number = 0; static var SHAPE:Number = 1; static var ALL:Number = 2; static var MOUSE:Number = 3;
    static var KEYS:Array = ["None", "1 to =", "Shift with 1 to =", "Ctrl with 1 to =", "Alt with 1 to ="]; static var SHAPES:Array = [12, 6, 4, 3, 2, 1]; static var WAYS:Array = ["Instead of the game's bar", "Extra, the game's bar stays"];
    var mc:MovieClip; var host:SwlPadDesk; var open:Boolean; var made:Boolean; var asks:Boolean; var tab:Number; var bar:Number; var slot:Number; var lines:Array; var tabs:Array; var bars:Array; var first:MovieClip; var which:MovieClip; var slots:SwlPadDeskFill; var note:TextField; var ear:Object; var wheel:Object; var node:Object; var aimed:Boolean; var input:TextField; var said:String; var sign:MovieClip; var shutAt:Number; var held:Object; var stay:Object; var stays:Number; // held: keys that were down already when we began to wait for one; stay: takes Escape while we wait, and until stays, a moment longer; bar: the one on "Shape and place"; sign: the line at the top while they are moved
    function SwlPadDeskPage(h:SwlPadDesk) { host = h; open = asks = false; tab = bar = shutAt = 0; slot = -1; said = ""; clean(); }
    function clean():Void { made = false; if (mc != undefined) mc.removeMovieClip(); mc = host.root.createEmptyMovieClip("page", 10); mc._visible = false; slots = undefined; }

    // ---- what there is to set ----
    function rows():Array { // [{k, name, kind, about, ...}] b: on or off, n: a number, e: one of a list, do: a button. get and set: for what is not simply one of our values
        var l:String = SwlPadDesk.letter(bar); var self:SwlPadDeskPage = this; var extra:Boolean = host.way == 2;
        if (tab == SHAPE) return [{k:"On" + l, name:"Show this hotbar", kind:"b", about:"One that is off costs nothing, and its keys are the game's."}, {k:"Cols" + l, name:"Shape", kind:"e", list:SHAPES, words:shapes(), about:"In a row, in a column, or in a block."}, {k:"Count" + l, name:"Slots", kind:"n", low:1, high:12, step:1, about:"How many of the twelve are there. What is in the others is kept, and their keys are the game's."},
            {k:"Keys" + l, name:"Keys", kind:"e", list:[0, 1, 2, 3, 4], words:KEYS, about:"For all its slots at once. " + (extra ? "The game itself uses 1 and 2, and Shift with 1 to 3, for abilities and quick items: a slot with something in it takes them from the game." : "A click works with any of them.") + " For one slot alone: \"Slots\"." + (host.num("Keys", bar) == 4 && !host.pointed() ? " " + NOALT : "")}, {k:"Size" + l, name:"Size", kind:"n", low:50, high:200, step:5, about:"In percent."},
            {name:"Move the hotbars", kind:"do", word:"Move", about:"Then drag them with the left button. \"Done\" or Escape ends it.", go:function() { self.arrange(); }}, {name:"Back to its usual place", kind:"do", word:"Put back", about:extra ? "Above the game's ability bar, one above the other." : "At the lower edge, one above the other.", go:function() { self.home(); }}];
        if (tab == ALL) { var o:Array = [{name:"What they are for", kind:"e", list:[1, 2], words:WAYS, get:function() { return self.host.way; }, set:function(v:Number) { self.host.go(v); }, about:extra ? "Extra hotbars are for what the game's bar has no place for: mounts, pets, items, emotes. Nothing of the game's bar changes, and a key is only taken when you give it to a slot. Each of the two ways keeps its own hotbars." : "The game's ability bar is hidden, and 1 to = use what is on ours. Each of the two ways keeps its own hotbars."}, {k:"Lock", name:"Locked", kind:"b", about:"No slip of the mouse moves anything. While this window is open, or with Shift held, you can drag all the same."}, {k:"Names", name:"Names of the keys on the slots", kind:"b", about:"Small, at the lower right of each slot."}];
            if (!extra) o.push({k:"Hide", name:"Hide the game's ability bar", kind:"b", about:"Only on the screen: none of the game's settings is changed, and without us it is there again."}); o.push({name:extra ? "No extra hotbars" : "Back to the game's own controls", kind:"do", word:extra ? "Switch them off" : "End the trial", about:extra ? "At once. What is on them is kept." : "At once, with the game's own bar and keys. Your hotbars are kept.", go:function() { self.host.go(0); }}); return o; }
        return trials();
    }
    function trials():Array { // the rows of the page "Mouse, on trial", up to ROWS: only there with way 1, so nothing of it counts for the extra hotbars
        return SwlPadDeskTarget.rows();
    }
    function shapes():Array { var n:Number = SwlPadDeskRow.clamp(host.num("Count", bar), 1, 12); var o:Array = []; for (var i:Number = 0; i < SHAPES.length; i++) { var c:Number = Math.min(n, SHAPES[i]); o.push(c + " x " + Math.ceil(n / c)); } return o; }
    function clash(b:Number):String { // two hotbars with the same keys, said before anybody wonders
        var o:Array = []; for (var i:Number = 0; i < 12; i++) { var n:Number = b * 12 + i; if (host.act(n) == "NONE" || !host.there(n)) continue; var t:Number = host.taken(n, host.keyOf(n)); if (t >= 0 && o.length < 3) o.push(SwlPadDesk.pretty(host.keyOf(n)) + " is also on hotbar " + (Math.floor(t / 12) + 1)); } return o.length ? o.join(", ") + ". The hotbar with the lower number gets it." : "";
    }
    function home():Void { host.change("PosX" + SwlPadDesk.letter(bar), -1); }

    // ---- moving them ----
    function arrange():Void {
        shut(); host.arrange(true); var self:SwlPadDeskPage = this; wake_(); node = escape(function() { self.done(); }); var w:Number = 430; var k:Number = SwlPadArt.scale(); var v:Object = Stage["visibleRect"]; sign = host.root.createEmptyMovieClip("sign", 12); sign._xscale = sign._yscale = k * 100; sign._x = v.x + (v.width - w * k) / 2; sign._y = v.y + v.height * .1; SwlPadArt.glass(sign, 0, 0, w, 42, 5, 92); SwlPadArt.text(sign, "t", 16, 9, w - 110, 14, "left", false, SwlPadArt.TEXT).text = "Drag the hotbars to where you want them."; button(sign, "done", w - 92, 8, 80, "Done", function() { self.done(); self.show(); });
    }
    function done():Void { if (!host.arranging) return; host.arrange(false); sign.removeMovieClip(); sign = undefined; unescape_(node); node = undefined; sleep_(); }

    // ---- the pointer of the game, and Escape ----
    function wake_():Void { aimed = CharacterBase.IsInReticuleMode(); if (aimed) CharacterBase.ExitReticuleMode(); }
    function sleep_():Void { if (aimed && !CharacterBase.IsInReticuleMode()) CharacterBase.SetReticuleMode(); aimed = false; }
    static function escape(f:Function):Object { var G:Object = _global.com.GameInterface; if (G.EscapeStack.Push == undefined || G.EscapeStackNode == undefined) return undefined; var o:Object = {f:f, call:function() { this.f(); }}; o.node = {}; o.node.__proto__ = G.EscapeStackNode.prototype; G.EscapeStackNode.apply(o.node); o.node.SignalEscapePressed.Connect(o.call, o); G.EscapeStack.Push(o.node); return o; } // as in SwlPadSmallPad
    static function unescape_(o:Object):Void { if (o != undefined) o.node.SignalEscapePressed.Disconnect(o.call, o); }

    // ---- building ----
    static function solid(m:MovieClip, w:Number, h:Number):Void { m.beginFill(0, 0); SwlPadArt.path(m, 0, 0, w, h, 0); m.endFill(); }
    function button(p:MovieClip, n:String, x:Number, y:Number, w:Number, label:String, f:Function):MovieClip { var b:MovieClip = SwlPadArt.button(p, n, x, y, w, RH - 4, label); b.onPress = f; b.onRollOver = function() { SwlPadArt.lit(b, true); }; b.onRollOut = b.onReleaseOutside = b.onDragOut = function() { SwlPadArt.lit(b, false); }; return b; }
    function make():Void {
        made = true; var self:SwlPadDeskPage = this; SwlPadArt.panel(mc, W, H, "Hotbars, on trial"); var ground:MovieClip = SwlPadArt.clip(mc, "ground"); solid(ground, W, H); ground.useHandCursor = false; ground.onPress = function() { if (self.asks) self.answer(""); }; button(mc, "shut", W - 88, 7, 74, "Close", function() { self.shut(); });
        tabs = []; var w:Number = (W - 28) / TABS.length; var i:Number; for (i = 0; i < TABS.length; i++) tabOf(i, 14 + i * w, w - 4); SwlPadArt.box(SwlPadArt.clip(mc, "base"), 14, 71, W - 28, 1, 0, SwlPadArt.RULE, 100); first = SwlPadArt.clip(mc, "first"); lines = []; for (i = 0; i < ROWS; i++) lineOf(i);
        which = SwlPadArt.clip(first, "which"); bars = []; for (i = 0; i < SwlPadDesk.BARS; i++) barOf(i); slots = new SwlPadDeskFill(mc, host, this);
        note = SwlPadArt.text(first, "note", 26, NOTE, W - 52, 14, "left", false, SwlPadArt.SOFT); note.multiline = note.wordWrap = true; note._height = 120; wheel = {onMouseWheel:function(d) { if (self.open && self.tab == 0 && self.slot >= 0 && self.mc.hitTest(_root._xmouse, _root._ymouse, false)) self.slots.roll(d > 0 ? -1 : 1); }, onMouseDown:function() { if (self.asks && !self.covers(_root._xmouse, _root._ymouse)) self.answer(""); }}; /* a click into the world: whoever plays on does not choose a key */ ear = {onKeyDown:function() { self.heard(Key.getCode()); }, onKeyUp:function() { delete self.held["k" + Key.getCode()]; }};
    }
    function tabOf(i:Number, x:Number, w:Number):Void { var self:SwlPadDeskPage = this; var t:MovieClip = SwlPadArt.tab(mc, "tab" + i, x, 46, w, TABS[i]); t.onPress = function() { self.go(i); }; tabs.push(t); }
    function barOf(i:Number):Void { var self:SwlPadDeskPage = this; var b:MovieClip = SwlPadArt.button(which, "bar" + i, 14 + i * 100, 82, 94, 26, "Hotbar " + (i + 1)); b.onPress = function() { self.bar = i; self.redraw(); }; bars.push(b); }
    function lineOf(i:Number):Void {
        var self:SwlPadDeskPage = this; var m:MovieClip = SwlPadArt.clip(first, "row" + i); m._x = 14; m._y = TOP + i * RH; var hot:MovieClip = SwlPadArt.clip(m, "hot"); SwlPadArt.chosen(hot, 0, 0, W - 28, RH - 2, 60); hot._visible = false; var h:MovieClip = SwlPadArt.clip(m, "hit"); solid(h, W - 28, RH - 2); h.useHandCursor = false; h.onPress = function() {}; h.onRollOver = function() { self.tell(i); };
        lines.push({mc:m, hot:hot, name:SwlPadArt.text(m, "name", 12, 4, 420, 14, "left", false, SwlPadArt.TEXT), less:button(m, "less", 456, 1, 26, "-", function() { self.turn(i, -1); }), val:SwlPadArt.text(m, "val", 486, 4, 214, 14, "center", false, SwlPadArt.COIN), more:button(m, "more", 704, 1, 26, "+", function() { self.turn(i, 1); }), flip:button(m, "flip", 456, 1, 274, "", function() { self.turn(i, 0); })});
    }

    // ---- moving about ----
    function show():Void { if (!host.ready) return; if (host.arranging) done(); if (!made) make(); if (open) return; open = true; said = ""; slots.load(); if (slot < 0 && host.slots.length) slot = host.slots[0].at; if (slot >= 0) slots.open_(slot); mc._visible = true; SwlPadArt.place(mc, W, H); _global.Mouse.addListener(wheel); wake_(); var self:SwlPadDeskPage = this; node = escape(function() { self.shut(); }); redraw(); }
    function shut():Void { if (host.arranging) done(); if (!open) return; if (asks) answer(""); free_(); open = false; shutAt = getTimer(); mc._visible = false; _global.Mouse.removeListener(wheel); unescape_(node); node = undefined; sleep_(); }
    function covers(x:Number, y:Number):Boolean { return open && x >= mc._x && y >= mc._y && x < mc._x + W * mc._xscale / 100 && y < mc._y + H * mc._yscale / 100; } // a slot behind the window is not under the pointer
    function go(i:Number):Void { if (asks) answer(""); tab = i; said = ""; redraw(); }
    function fill(n:Number):Void { show(); if (asks) answer(""); slot = n; bar = Math.floor(n / 12); tab = 0; said = ""; slots.open_(n); redraw(); } // a click on a slot, here or on the hotbars
    function frame(tick:Number):Void { if (stay != undefined && !asks && getTimer() > stays) free_(); if (open) { if (tab == 0 && tick % 30 == 7) slots.frame(); } else if (made && getTimer() - shutAt > LONG && tick % 60 == 7) clean(); } // closed for a minute it goes with all its parts: the client goes through everything there is, also what is hidden

    // ---- another key ----
    function ask():Void { // a text field of our own has the keyboard while we wait, so the game does nothing with the key
        if (asks || slot < 0) return; asks = true; said = ""; held = {}; for (var i:Number = 8; i < 223; i++) if (Key.isDown(i)) held["k" + i] = true; /* walking on, say: what the keyboard repeats is no answer */ free_(); var self:SwlPadDeskPage = this; stay = escape(function() { self.answer(""); }); mc.createTextField("input", 900, -5000, -5000, 10, 10); input = mc["input"]; input.type = "input"; Selection.setFocus(input); Key.addListener(ear); host.focus = undefined; host.typing(); redraw();
    }
    function free_():Void { unescape_(stay); stay = undefined; } // Escape only ends the waiting. The game tells of it after the key itself or before, so it is not given back at once, or the same press would close the window, too
    function heard(n:Number):Void { if (!asks || n == 16 || n == 17 || n == 18 || held["k" + n]) return; var k:String = n == 27 || n == 13 || (Key.isDown(18) && (n == 9 || n == 115)) /* Alt+Tab and Alt+F4 are for windows */ ? undefined : SwlPadDeskCap.code(n); if (k == undefined) { answer(""); said = n == 27 ? "" : "This key cannot be used here."; redraw(); return; } answer((Key.isDown(18) ? "ALT+" : Key.isDown(17) ? "CTRL+" : Key.isDown(16) ? "SHIFT+" : "") + k); }
    function answer(k:String):Void { if (!asks) return; asks = false; said = ""; stays = getTimer() + 400; Key.removeListener(ear); Selection.setFocus(null); input.removeTextField(); input = undefined; host.focus = undefined; if (k == "") redraw(); else key(k); }
    function key(k:String):Void { if (slot < 0) return; said = k == "NONE" ? "This slot has no key now." : SwlPadDesk.pretty(k) + " is the key of this slot now."; if (k != "NONE" && host.taken(slot, k) >= 0) said = ""; host.change("Key" + SwlPadDesk.place(slot), k); } // whose it was before stands beside the key
    function usual():Void { if (slot < 0) return; said = host.num("Keys", Math.floor(slot / 12)) > 0 ? "As the whole hotbar has it." : "This hotbar has no keys for all its slots. Choose them under \"Shape and place\"."; host.change("Key" + SwlPadDesk.place(slot), "USUAL"); }

    // ---- changing and drawing ----
    function value(e:Object):Number { return e.get != undefined ? e.get() : host.num(e.k); }
    static function at(e:Object, v:Number):Number { for (var i:Number = 0; i < e.list.length; i++) if (e.list[i] == v) return i; return 0; }
    function turn(i:Number, d:Number):Void {
        var e:Object = rows()[i]; if (e == undefined) return; if (e.kind == "do") { e.go(); return; } var v:Number = value(e); if (e.kind == "b") v = v != 0 ? 0 : 1; else if (e.kind == "n") v = Math.max(e.low, Math.min(e.high, v + (d < 0 ? -e.step : e.step))); else v = e.list[(at(e, v) + (d < 0 ? e.list.length - 1 : 1)) % e.list.length]; if (e.set != undefined) { slot = -1; e.set(v); } else host.change(e.k, v); tell(i);
    }
    function tell(i:Number):Void { var e:Object = rows()[i]; for (var j:Number = 0; j < ROWS; j++) lines[j].hot._visible = j == i && e != undefined; var c:String = tab == SHAPE ? clash(bar) : ""; note.text = (e == undefined ? "" : e.about) + (c == "" ? "" : "\n" + c); }
    function redraw():Void {
        if (!open) return; if (tab == MOUSE && host.way == 2) tab = 0; if (slot >= 0 && host.rows[Math.floor(slot / 12)].slots[slot % 12] == undefined) slot = -1; var i:Number; for (i = 0; i < tabs.length; i++) SwlPadArt.lit(tabs[i], i == tab); tabs[MOUSE]._visible = host.way == 1; first._visible = tab != 0; slots.mc._visible = tab == 0; if (tab == 0) { slots.redraw(); return; }
        which._visible = tab == SHAPE; for (i = 0; i < bars.length; i++) { SwlPadArt.lit(bars[i], i == bar); bars[i].t.textColor = host.num("On", i) != 0 ? SwlPadArt.TEXT : SwlPadArt.FAINT; }
        var up:Number = tab == SHAPE ? TOP : 84; var L:Array = rows(); for (i = 0; i < ROWS; i++) { var l:Object = lines[i]; var e:Object = L[i]; l.mc._y = up + i * RH; l.mc._visible = e != undefined; if (e == undefined) continue; var flat:Boolean = e.kind == "b" || e.kind == "do"; l.name.text = e.name; l.less._visible = l.more._visible = l.val._visible = !flat; l.flip._visible = flat; var v:Number = value(e); if (flat) { l.flip.t.text = e.kind == "do" ? e.word : v != 0 ? "On" : "Off"; l.flip.t.textColor = e.kind == "do" ? SwlPadArt.TEXT : v != 0 ? SwlPadArt.GOOD : SwlPadArt.FAINT; } else l.val.text = e.kind == "e" ? e.words[at(e, v)] : String(v); }
        note._y = up + L.length * RH + 14; tell(-1);
    }
}
