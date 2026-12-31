// The window for the hotbars for mouse and keyboard: a page for each of the five, one for all of them, one for trying out, and what is in a slot and its key. While it is open a click on a slot chooses it and dragging works though they are locked.
import com.GameInterface.Game.CharacterBase;
class SwlPadDeskPage {
    static var W:Number = 780; static var H:Number = 452; static var RH:Number = 30; static var ROWS:Number = 8; static var TOP:Number = 84; static var LIST:Number = 11; static var TABS:Array = ["Hotbar 1", "Hotbar 2", "Hotbar 3", "Hotbar 4", "Hotbar 5", "All of them", "On trial"];
    static var KEYS:Array = ["None", "1 to =", "Shift with 1 to =", "Ctrl with 1 to =", "Alt with 1 to ="]; static var SHAPES:Array = [12, 6, 4, 3, 2, 1];
    static var GROUPS:Array = [["Abilities", ["Q", "MOUSE1", "1", "MOUSE2", "2", "E", "Z", "C", "SHIFT+R"]], ["Potion, quick items", ["TAB", "SHIFT+1", "SHIFT+2", "SHIFT+3"]], ["From your bags", "bag"], ["Mission items", "quest"], ["Mounts", 0], ["Pets", 1], ["Emotes", 2], ["Windows and moving", ["X", "I", "N", "J", "M", "L", "Y", "H", "SHIFT+P", "O", "SHIFT+T", "SHIFT+V", "SHIFT+J", "SHIFT+I", "P", "SHIFT+F", "SHIFT+G", "V"]]];
    static var GAME:Object = {W:"walking", A:"walking", S:"walking", D:"walking", SPACE:"jumping", F:"talking and opening", X:"sprinting", TAB:"the potion", Q:"ability 1", E:"ability 6", Z:"the ultimate", C:"the gadget", I:"the bags", N:"the abilities", J:"the journal", M:"the map", L:"the achievements", Y:"crafting", H:"the auction house", P:"the agents", O:"the emotes", B:"the browser", V:"the camera", R:"answering in the chat"}; // the game's keys as they come
    var mc:MovieClip; var host:SwlPadDesk; var open:Boolean; var made:Boolean; var asks:Boolean; var tab:Number; var slot:Number; var group:Number; var top:Number; var items:Array; var lines:Array; var list:Array; var sides:Array; var tabs:Array; var first:MovieClip; var second:MovieClip; var note:TextField; var what:TextField; var keyText:TextField; var bar:MovieClip; var ear:Object; var wheel:Object; var node:Object; var aimed:Boolean; var input:TextField; var said:String;
    function SwlPadDeskPage(m:MovieClip, h:SwlPadDesk) { mc = m; host = h; open = made = asks = false; tab = group = top = 0; slot = -1; said = ""; mc._visible = false; }

    // ---- what there is to set ----
    function rows():Array { // [{k, name, kind, about, ...}] b: on or off, n: a number, e: one of a list
        var l:String = SwlPadDesk.letter(tab); var self:SwlPadDeskPage = this;
        if (tab < 5) return [{k:"On" + l, name:"Show this hotbar", kind:"b", about:"One that is off costs nothing, and its keys are the game's."}, {k:"Cols" + l, name:"Shape", kind:"e", list:SHAPES, words:shapes(), about:"In a row, in a column, or in a block."}, {k:"Count" + l, name:"Slots", kind:"n", low:1, high:12, step:1, about:"How many of the twelve are there. What is in the others is kept."}, {k:"Keys" + l, name:"Keys", kind:"e", list:[0, 1, 2, 3, 4], words:KEYS, about:"For all its slots at once. A click works with any of them. For one slot alone: click it."}, {k:"Size" + l, name:"Size", kind:"n", low:50, high:200, step:5, about:"In percent."}, {name:"Move the hotbars", kind:"do", word:"Move", about:"Then drag them with the left button. Escape, or a click beside them, ends it.", go:function() { self.arrange(); }}, {name:"Back to its usual place", kind:"do", word:"Put back", about:"At the lower edge, one above the other.", go:function() { self.home(); }}];
        if (tab == 5) return [{k:"Lock", name:"Locked", kind:"b", about:"No slip of the mouse moves anything. While this window is open, or with Shift held, you can drag all the same."}, {k:"Names", name:"Names of the keys on the slots", kind:"b", about:"Small, at the lower right of each slot."}, {k:"Hide", name:"Hide the game's ability bar", kind:"b", about:"Only on the screen: none of the game's settings is changed, and without us it is there again."}];
        return SwlPadDeskTarget.rows().concat([{name:"Back to the game's own controls", kind:"do", word:"End the trial", about:"At once, with the game's own bar and keys. Your hotbars are kept.", go:function() { self.end(); }}]);
    }
    function shapes():Array { var n:Number = SwlPadDeskRow.clamp(host.num("Count", tab), 1, 12); var o:Array = []; for (var i:Number = 0; i < SHAPES.length; i++) { var c:Number = Math.min(n, SHAPES[i]); o.push(c + " x " + Math.ceil(n / c)); } return o; }
    function clash():String { // two hotbars with the same keys, said before anybody wonders
        var o:Array = []; for (var i:Number = 0; i < 12; i++) { var n:Number = tab * 12 + i; if (host.act(n) == "NONE" || host.num("On", tab) == 0) continue; var t:Number = host.taken(n, host.keyOf(n)); if (t >= 0 && o.length < 3) o.push(SwlPadDesk.pretty(host.keyOf(n)) + " is also on hotbar " + (Math.floor(t / 12) + 1)); } return o.length ? o.join(", ") + ". The hotbar with the lower number gets it." : "";
    }
    function arrange():Void { shut(); host.arrange(true); var self:SwlPadDeskPage = this; wake_(); node = escape(function() { self.done(); }); }
    function done():Void { if (!host.arranging) return; host.arrange(false); unescape_(node); node = undefined; sleep_(); }
    function home():Void { host.change("PosX" + SwlPadDesk.letter(tab), -1); }
    function end():Void { shut(); SwlPadDesk.send("set", "Settings.Mode=2"); host.values["Settings.Mode"] = "2"; host.leave(); }

    // ---- the pointer of the game, and Escape ----
    function wake_():Void { aimed = CharacterBase.IsInReticuleMode(); if (aimed) CharacterBase.ExitReticuleMode(); }
    function sleep_():Void { if (aimed && !CharacterBase.IsInReticuleMode()) CharacterBase.SetReticuleMode(); aimed = false; }
    static function escape(f:Function):Object { var G:Object = _global.com.GameInterface; if (G.EscapeStack.Push == undefined || G.EscapeStackNode == undefined) return undefined; var o:Object = {f:f, call:function() { this.f(); }}; o.node = {}; o.node.__proto__ = G.EscapeStackNode.prototype; G.EscapeStackNode.apply(o.node); o.node.SignalEscapePressed.Connect(o.call, o); G.EscapeStack.Push(o.node); return o; } // as in SwlPadSmallPad
    static function unescape_(o:Object):Void { if (o != undefined) o.node.SignalEscapePressed.Disconnect(o.call, o); }

    // ---- building ----
    static function solid(m:MovieClip, w:Number, h:Number):Void { m.beginFill(0, 0); SwlPadArt.path(m, 0, 0, w, h, 0); m.endFill(); }
    function button(p:MovieClip, n:String, x:Number, y:Number, w:Number, label:String, f:Function):MovieClip { var b:MovieClip = SwlPadArt.button(p, n, x, y, w, RH - 4, label); b.onPress = f; b.onRollOver = function() { SwlPadArt.lit(b, true); }; b.onRollOut = b.onReleaseOutside = b.onDragOut = function() { SwlPadArt.lit(b, false); }; return b; }
    function make():Void {
        made = true; var self:SwlPadDeskPage = this; SwlPadArt.panel(mc, W, H, "Hotbars for mouse and keyboard"); var ground:MovieClip = SwlPadArt.clip(mc, "ground"); solid(ground, W, H); ground.useHandCursor = false; ground.onPress = function() { if (self.asks) self.answer(""); }; button(mc, "shut", W - 88, 7, 74, "Close", function() { self.shut(); });
        tabs = []; var w:Number = (W - 28) / TABS.length; var i:Number; for (i = 0; i < TABS.length; i++) tabOf(i, 14 + i * w, w - 4); SwlPadArt.box(SwlPadArt.clip(mc, "base"), 14, 71, W - 28, 1, 0, SwlPadArt.RULE, 100); first = SwlPadArt.clip(mc, "first"); second = SwlPadArt.clip(mc, "second"); lines = []; for (i = 0; i < ROWS; i++) lineOf(i);
        sides = []; for (i = 0; i < GROUPS.length; i++) sideOf(i); list = []; for (i = 0; i < LIST; i++) itemOf(i); bar = SwlPadArt.scroller(second, "bar", W - 20, TOP + 28, LIST * 24); what = SwlPadArt.text(second, "what", 22, TOP - 4, W - 44, 16, "left", true, SwlPadArt.TEXT); keyText = SwlPadArt.text(second, "keys", 22, H - 72, W - 44, 13, "left", false, SwlPadArt.SOFT);
        button(second, "ask", 22, H - 46, 150, "Another key", function() { self.ask(); }); button(second, "usual", 178, H - 46, 150, "Its usual key", function() { self.usual(); }); button(second, "none", 334, H - 46, 150, "No key", function() { self.said = ""; self.host.change("Key" + SwlPadDesk.place(self.slot), "NONE"); }); button(second, "empty", 490, H - 46, 150, "Empty this slot", function() { self.host.fill(self.slot, "NONE"); });
        note = SwlPadArt.text(mc, "note", 22, H - 104, W - 44, 14, "left", false, SwlPadArt.SOFT); note.multiline = note.wordWrap = true; note._height = 60; wheel = {onMouseWheel:function(d) { if (self.open && self.slot >= 0 && self.mc.hitTest(_root._xmouse, _root._ymouse, false)) self.roll(d > 0 ? -2 : 2); }}; ear = {onKeyDown:function() { self.heard(Key.getCode()); }};
    }
    function tabOf(i:Number, x:Number, w:Number):Void { var self:SwlPadDeskPage = this; var t:MovieClip = SwlPadArt.tab(mc, "tab" + i, x, 46, w, TABS[i]); t.onPress = function() { self.go(i); }; tabs.push(t); }
    function lineOf(i:Number):Void {
        var self:SwlPadDeskPage = this; var m:MovieClip = SwlPadArt.clip(first, "row" + i); m._x = 14; m._y = TOP + i * RH; var hot:MovieClip = SwlPadArt.clip(m, "hot"); SwlPadArt.chosen(hot, 0, 0, W - 28, RH - 2, 60); hot._visible = false; var h:MovieClip = SwlPadArt.clip(m, "hit"); solid(h, W - 28, RH - 2); h.useHandCursor = false; h.onPress = function() {}; h.onRollOver = function() { self.tell(i); };
        lines.push({mc:m, hot:hot, name:SwlPadArt.text(m, "name", 12, 4, 420, 14, "left", false, SwlPadArt.TEXT), less:button(m, "less", 456, 1, 26, "-", function() { self.turn(i, -1); }), val:SwlPadArt.text(m, "val", 486, 4, 214, 14, "center", false, SwlPadArt.COIN), more:button(m, "more", 704, 1, 26, "+", function() { self.turn(i, 1); }), flip:button(m, "flip", 456, 1, 274, "", function() { self.turn(i, 0); })});
    }
    function pane(n:String, x:Number, y:Number, w:Number, f:Function):Object { var m:MovieClip = SwlPadArt.clip(second, n); m._x = x; m._y = y; var on_:MovieClip = SwlPadArt.clip(m, "on"); SwlPadArt.chosen(on_, 0, 0, w, 22, 60); on_._visible = false; var hot:MovieClip = SwlPadArt.clip(m, "hot"); SwlPadArt.box(hot, 0, 0, w, 22, 2, SwlPadArt.LINE, 10); hot._visible = false; solid(SwlPadArt.clip(m, "hit"), w, 22); m.onPress = f; m.onRollOver = function() { hot._visible = true; }; m.onRollOut = m.onReleaseOutside = m.onDragOut = function() { hot._visible = false; }; return {mc:m, chosen_:on_, t:SwlPadArt.text(m, "t", 10, 1, w - 16, 13, "left", false, SwlPadArt.TEXT)}; }
    function sideOf(i:Number):Void { var self:SwlPadDeskPage = this; var o:Object = pane("side" + i, 16, TOP + 28 + i * 24, 200, function() { self.pick(i); }); o.t.text = GROUPS[i][0]; sides.push(o); }
    function itemOf(i:Number):Void { var self:SwlPadDeskPage = this; list.push(pane("item" + i, 226, TOP + 28 + i * 24, W - 254, function() { self.take(self.top + i); })); }

    // ---- moving about ----
    function show():Void { if (!host.ready) return; if (host.arranging) done(); if (!made) make(); if (open) return; open = true; slot = -1; said = ""; mc._visible = true; SwlPadArt.place(mc, W, H); _global.Mouse.addListener(wheel); wake_(); var self:SwlPadDeskPage = this; node = escape(function() { self.shut(); }); redraw(); }
    function shut():Void { if (host.arranging) done(); if (!open) return; if (asks) answer(""); open = false; mc._visible = false; _global.Mouse.removeListener(wheel); unescape_(node); node = undefined; sleep_(); }
    function go(i:Number):Void { if (asks) answer(""); tab = i; slot = -1; said = ""; redraw(); }
    function fill(n:Number):Void { show(); if (asks) answer(""); slot = n; tab = Math.floor(n / 12); said = ""; var k:String = host.act(n); var g:Number = 0; for (var i:Number = 0; i < GROUPS.length; i++) if (GROUPS[i][1] instanceof Array) for (var j:Number = 0; j < GROUPS[i][1].length; j++) if (GROUPS[i][1][j] == k) g = i; if (k.substr(0, 4) == "ITEM") g = 2; else if (k.substr(0, 3) == "TAG") g = 4 + Math.max(0, SwlPadDeskTags.kindOf(Number(k.substr(3)))); else if (k == "NONE") g = group; pick(g); } // a click on a slot
    function pick(g:Number):Void { // what there is in a group: [{act, name}]
        group = g; top = 0; items = []; var G:Object = GROUPS[g][1]; var i:Number; if (G instanceof Array) for (i = 0; i < G.length; i++) items.push({act:G[i], name:host.acts.title(G[i])});
        else if (typeof(G) == "string") { host.acts.scanBag(); for (var k:String in host.acts.items) { var e:Object = host.acts.items[k]; if ((e.inv == host.acts.quest) == (G == "quest")) items.push({act:"ITEM" + e.id, name:e.item.m_Name + (e.count > 1 ? "   " + e.count : "")}); } items.sortOn("name"); }
        else { var a:Array = SwlPadDeskTags.gather(Number(G)); if (Number(G) < 2 && a.length > 1) items.push({act:"TAG" + (Number(G) + 1), name:SwlPadDeskTags.title(Number(G) + 1)}); for (i = 0; i < a.length; i++) items.push({act:"TAG" + a[i].id, name:a[i].name}); } redraw();
    }
    function take(i:Number):Void { if (items[i] == undefined) return; said = "Now on hotbar " + (Math.floor(slot / 12) + 1) + "."; host.fill(slot, items[i].act); }
    function roll(d:Number):Void { var n:Number = Math.max(0, Math.min(items.length - LIST, top + d)); if (n != top) { top = n; redraw(); } }

    // ---- another key ----
    function ask():Void { // a text field of our own has the keyboard while we wait, so the game does nothing with the key
        if (asks) return; asks = true; said = "Press the key now, also together with Shift, Ctrl or Alt. A click changes nothing."; mc.createTextField("input", 900, -50, -50, 10, 10); input = mc["input"]; input.type = "input"; Selection.setFocus(input); Key.addListener(ear); host.focus = undefined; host.typing(); redraw();
    }
    static function code(n:Number):String { // the names of src/mapper.h
        if (n >= 48 && n <= 57 || n >= 65 && n <= 90) return String.fromCharCode(n); if (n >= 112 && n <= 123) return "F" + (n - 111); if (n >= 96 && n <= 105) return "NUM" + (n - 96); var N:Object = {k9:"TAB", k32:"SPACE", k33:"PGUP", k34:"PGDN", k35:"END", k36:"HOME", k45:"INSERT", k46:"DELETE", k106:"NUMMUL", k107:"NUMADD", k109:"NUMSUB", k110:"NUMDOT", k111:"NUMDIV", k186:"SEMICOLON", k187:"EQUALS", k188:"COMMA", k189:"MINUS", k190:"PERIOD", k191:"SLASH", k192:"GRAVE", k219:"LBRACKET", k220:"BACKSLASH", k221:"RBRACKET", k222:"QUOTE"}; return N["k" + n];
    }
    function heard(n:Number):Void { if (!asks || n == 16 || n == 17 || n == 18) return; var k:String = n == 27 || n == 13 ? undefined : code(n); if (k == undefined) { answer(""); said = n == 27 ? "" : "This key cannot be used here."; redraw(); return; } answer((Key.isDown(18) ? "ALT+" : Key.isDown(17) ? "CTRL+" : Key.isDown(16) ? "SHIFT+" : "") + k); }
    function answer(k:String):Void {
        if (!asks) return; asks = false; said = ""; Key.removeListener(ear); Selection.setFocus(null); input.removeTextField(); input = undefined; host.focus = undefined; if (k == "") { redraw(); return; }
        var t:Number = host.taken(slot, k); if (t >= 0) said = SwlPadDesk.pretty(k) + " is already the key of hotbar " + (Math.floor(t / 12) + 1) + ", slot " + (t % 12 + 1) + ". The one with the lower number gets it."; else if (GAME[k] != undefined) said = "The game has " + k + " for " + GAME[k] + ", if you have not changed that. While this slot has something in it, the slot gets the key."; else said = SwlPadDesk.pretty(k) + " is the key of this slot now.";
        host.change("Key" + SwlPadDesk.place(slot), k);
    }
    function usual():Void { said = host.num("Keys", Math.floor(slot / 12)) > 0 ? "" : "This hotbar has no keys of its own. Choose them on its page."; host.change("Key" + SwlPadDesk.place(slot), "USUAL"); } // as the whole hotbar has it

    // ---- changing and drawing ----
    function value(e:Object):Number { return host.num(e.k); }
    static function at(e:Object, v:Number):Number { for (var i:Number = 0; i < e.list.length; i++) if (e.list[i] == v) return i; return 0; }
    function turn(i:Number, d:Number):Void {
        var e:Object = rows()[i]; if (e == undefined) return; if (e.kind == "do") { e.go(); return; } var v:Number = value(e); if (e.kind == "b") v = v != 0 ? 0 : 1; else if (e.kind == "n") v = Math.max(e.low, Math.min(e.high, v + (d < 0 ? -e.step : e.step))); else v = e.list[(at(e, v) + (d < 0 ? e.list.length - 1 : 1)) % e.list.length]; host.change(e.k, v); tell(i);
    }
    function tell(i:Number):Void { var e:Object = rows()[i]; for (var j:Number = 0; j < ROWS; j++) lines[j].hot._visible = j == i && e != undefined; if (slot < 0) { var c:String = tab < 5 ? clash() : ""; note.text = (e == undefined ? "" : e.about) + (c == "" ? "" : "\n" + c); note.textColor = SwlPadArt.SOFT; } }
    function redraw():Void {
        if (!open) return; var i:Number; for (i = 0; i < tabs.length; i++) SwlPadArt.lit(tabs[i], i == tab); first._visible = slot < 0; second._visible = slot >= 0; if (slot >= 0) { fields(); return; } note._y = H - 104; var L:Array = rows(); for (i = 0; i < ROWS; i++) { var l:Object = lines[i]; var e:Object = L[i]; l.mc._visible = e != undefined; if (e == undefined) continue; var flat:Boolean = e.kind == "b" || e.kind == "do"; l.name.text = e.name; l.less._visible = l.more._visible = l.val._visible = !flat; l.flip._visible = flat; var v:Number = value(e); if (flat) { l.flip.t.text = e.kind == "do" ? e.word : v != 0 ? "On" : "Off"; l.flip.t.textColor = e.kind == "do" ? SwlPadArt.TEXT : v != 0 ? SwlPadArt.GOOD : SwlPadArt.FAINT; } else l.val.text = e.kind == "e" ? e.words[at(e, v)] : String(v); }
        tell(-1); if (tab < 5) note.text = "Click a slot on the screen to fill it or to change its key. Drag moves what is in it." + (clash() == "" ? "" : "\n" + clash());
    }
    function fields():Void { // one slot
        var k:String = host.act(slot); what.text = "Hotbar " + (Math.floor(slot / 12) + 1) + ", slot " + (slot % 12 + 1) + ":  " + host.acts.title(k); var i:Number; for (i = 0; i < sides.length; i++) sides[i].chosen_._visible = i == group; for (i = 0; i < LIST; i++) { var e:Object = items[top + i]; list[i].mc._visible = e != undefined; if (e != undefined) { SwlPadArt.short(list[i].t, e.name, W - 280); list[i].chosen_._visible = e.act == k; } } SwlPadArt.slide(bar, top, LIST, items.length, LIST * 24 - 2);
        var key:String = host.keyOf(slot); var t:Number = key == "" ? -1 : host.taken(slot, key); keyText.text = said != "" ? said : key == "" ? "No key. A click works." : "Key: " + SwlPadDesk.pretty(key) + (t < 0 ? "" : ". Hotbar " + (Math.floor(t / 12) + 1) + " has it too, and the one with the lower number gets it"); keyText.textColor = asks ? SwlPadArt.COIN : said != "" ? SwlPadArt.GOOD : SwlPadArt.SOFT; note.text = items.length ? "" : "Nothing here."; note._y = TOP + 34; note._x = 236; if (!items.length) return; note._x = 22;
    }
}
