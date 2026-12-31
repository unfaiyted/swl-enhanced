// The keys of the hotbars for mouse and keyboard, in their window: one slot after the other takes the next key pressed; a question when the game uses that key for something else; the page "Keys", with what the left and the right button do, and the list of
// the keys that were taken from the game. Waiting for a key itself is SwlPadDeskPage.ask, what the game's keys are for is SwlPadDeskGame.
class SwlPadDeskKeys {
    static var ROWS:Number = 7; static var TOP:Number = 340; static var RH:Number = 27; static var CLICKS:Array = ["LeftClick", "RightClick"]; static var SAYS:Array = ["Attacks, as in the game", "Attacks nobody", "What a slot holds"];
    var page:SwlPadDeskPage; var host:SwlPadDesk; var run:Boolean; var row:Number; var question:Object; var moves:Object; var picks:String; var hint:String; var mc:MovieClip; var ask:MovieClip; var node:Object; var lines:Array; var top:Number; var found:Array; // run: slot after slot, on the hotbar row; question: {k, g}: the key, and what the game has it for; moves: the same, while that gets another key; picks: a button of the mouse whose slot is chosen by the next click
    function SwlPadDeskKeys(p:SwlPadDeskPage) { page = p; host = p.host; run = false; picks = hint = ""; top = 0; found = []; }

    // ---- one after the other ----
    function start(b:Number):Void { page.quiet(); drop(); if (host.num("On", b) == 0) return; page.tab = SwlPadDeskPage.SLOTS; run = true; row = b; go(b * 12); }
    function go(n:Number):Void { // to that slot, or to the end
        var b:Number = row; if (n < b * 12) n = b * 12; if (n >= b * 12 + SwlPadDeskRow.clamp(host.num("Count", b), 1, 12)) { run = false; page.said = "That was the last slot of hotbar " + (b + 1) + "."; page.redraw(); return; }
        page.slot = n; page.bar = b; page.slots.open_(n); page.ask();
    }
    function step(d:Number, none:Boolean):Void { page.quiet(); moves = undefined; if (none) page.key("NONE"); go(page.slot + d); }
    function stopped():Void { run = false; moves = undefined; hint = ""; } // Escape, or a click elsewhere
    function drop():Void { shut(); stopped(); picks = ""; }

    // ---- a key was pressed ----
    function mouse(vk:Number):Void { if (page.asks) page.answer((Key.isDown(18) ? "ALT+" : Key.isDown(17) ? "CTRL+" : Key.isDown(16) ? "SHIFT+" : "") + "MOUSE" + (vk == 2 ? 2 : vk - 1)); } // from the DLL, which keeps it from the game
    static function click(k:String):Boolean { k = k.substr(k.length - 6); return k == "MOUSE1" || k == "MOUSE2"; }
    function clicks():Boolean { return host.way == 1 && !host.pointed(); } // can the left and the right button be keys?
    function got(k:String):Void {
        hint = ""; if (moves != undefined) { move(k); return; } var c:Boolean = click(k); if (c && !clicks()) { again(host.way != 1 ? "Beside the game's own bar these two buttons stay the game's." : "While the right button turns the view, these two cannot be keys."); return; }
        var o:Number = host.game.mover(k); if (o >= 0) { again(SwlPadDesk.spoken(k) + " is the other key for " + SwlPadDeskGame.words(o) + "."); return; }
        var g:Number = host.game.foreign(k); if (g >= 0 && host.game.moved(g) == "" && SwlPadDesk.same(host.keyOf(page.slot)) != SwlPadDesk.same(k)) { question = {k:k, g:g}; put(); page.redraw(); return; } give(k);
    }
    function again(s:String):Void { hint = s + " Press another one."; page.ask(); }
    function give(k:String):Void {
        shut(); var n:Number = page.slot; if (n < 0) return; if (SwlPadDesk.same(host.keyOf(n)) != SwlPadDesk.same(k)) page.key(k); if (click(k) && host.acts.describe(host.act(n)).kind != "spell") page.said = SwlPadDesk.spoken(k) + ": this slot. It no longer talks or opens; " + talks() + "."; if (run) go(n + 1); else page.redraw();
    }
    function talks():String { var g:Number = SwlPadDeskGame.find("ActionModeTargeting_Use"); var k:String = host.game.moved(g); if (k == "") { k = host.game.key(g); if (k == "" || host.taken(-1, k) >= 0) return "nor does a key, see the page \"Keys\""; } return SwlPadDesk.spoken(k) + " does"; } // which key is left for it
    function move(k:String):Void { // another key for what the game used this one for: only one that nothing else has
        var q:Object = moves; var s:String = SwlPadDesk.spoken(k); var g:Number = host.game.foreign(k); if (g < 0) g = host.game.mover(k); var t:Number = host.taken(-1, k); if (click(k)) { again("Not these two buttons."); return; } if (SwlPadDesk.same(k) == SwlPadDesk.same(q.k)) { again(s + " is for the slot."); return; } if (g >= 0 && g != q.g) { again(s + " is " + SwlPadDeskGame.words(g) + "."); return; } if (t >= 0) { again(s + " is on hotbar " + (Math.floor(t / 12) + 1) + "."); return; }
        moves = undefined; host.set(host.own("Move" + SwlPadDeskGame.LIST[q.g][0]), k); give(q.k); if (!run) { page.said = SwlPadDesk.spoken(q.k) + " is this slot's now, and " + s + " is " + SwlPadDeskGame.words(q.g) + "."; page.redraw(); }
    }

    // ---- the question ----
    function put():Void {
        var self:SwlPadDeskKeys = this; var q:Object = question; var w:Number = 500; var h:Number = 206; node = SwlPadDeskPage.escape(function() { self.no(); }); ask = page.mc.createEmptyMovieClip("question", 950); var veil:MovieClip = SwlPadArt.clip(ask, "veil"); SwlPadArt.box(veil, 0, 0, SwlPadDeskPage.W, SwlPadDeskPage.H, 5, 0x05070A, 70); veil.onPress = function() {}; veil.useHandCursor = false;
        var m:MovieClip = SwlPadArt.clip(ask, "m"); m._x = (SwlPadDeskPage.W - w) / 2; m._y = 176; SwlPadArt.box(SwlPadArt.clip(m, "dark"), 0, 0, w, h, 6, SwlPadArt.GROUND, 100); SwlPadArt.glass(m, 0, 0, w, h, 6, 96); var at:Number = 20 + SwlPadDeskCap.draw(m, "cap", 20, 16, q.k, true); var name:String = SwlPadDeskGame.words(q.g);
        SwlPadArt.short(SwlPadArt.text(m, "t", at + 14, 18, w - at - 30, 16, "left", false, SwlPadArt.COIN), "In the game: " + name); var t:TextField = SwlPadArt.text(m, "about", 20, 50, w - 40, 13, "left", false, SwlPadArt.SOFT); t.text = "A key can do only one of the two while this hotbar is in use.";
        button(m, "use", 78, "Use it here. No key then for " + name, function() { self.give(self.question.k); }); button(m, "both", 118, "Use it here, and choose another key for " + name, function() { self.other(); }); button(m, "no", 158, "Choose another key for this slot", function() { self.no(); });
    }
    function button(m:MovieClip, n:String, y:Number, s:String, f:Function):Void { var b:MovieClip = page.button(m, n, 20, y, 460, s, f); SwlPadArt.short(b.t, s); }
    function shut():Void { if (ask == undefined) return; SwlPadDeskPage.unescape_(node); node = undefined; ask.removeMovieClip(); ask = undefined; question = undefined; }
    function no():Void { shut(); page.ask(); }
    function other():Void { var q:Object = question; shut(); moves = q; page.ask(); }

    // ---- the page ----
    function holder(b:Number):Number { return host.taken(-1, "MOUSE" + (b + 1)); } // the slot that has this button
    function side(b:Number):Number { return holder(b) >= 0 ? 2 : host.num(CLICKS[b]) != 0 ? 1 : 0; }
    function choose(b:Number, v:Number):Void { if (!clicks()) { page.said = ""; return; } if (v == 2) { drop(); picks = "MOUSE" + (b + 1); page.tab = SwlPadDeskPage.SLOTS; page.slot = -1; page.said = ""; page.redraw(); return; } var n:Number = holder(b); if (n >= 0) host.set(host.own("Key" + SwlPadDesk.place(n)), "USUAL"); host.change(CLICKS[b], v); }
    function pick(n:Number):Void { var k:String = picks; picks = ""; page.slot = n; page.slots.open_(n); got(k); }
    function rows():Array {
        var self:SwlPadDeskKeys = this; var b:Number = page.bar; var l:String = SwlPadDesk.letter(b); var o:Array = [{name:"One slot after the other", kind:"do", word:"Set the keys of hotbar " + (b + 1), about:"The slots light up one by one, and each takes the next key you press, alone or with Shift, Ctrl or Alt, or a button of the mouse. A click on the key in the drawing under \"Slots\" changes only that one.", go:function() { self.start(self.page.bar); }},
            {k:"Keys" + l, name:"All of them at once", kind:"e", list:[0, 1, 2, 3, 4], words:SwlPadDeskPage.KEYS, about:"For the slots that have no key of their own." + (host.num("Keys", b) == 4 && !host.pointed() ? " " + SwlPadDeskPage.NOALT : "")}];
        if (host.way != 1) return o; for (var i:Number = 0; i < 2; i++) o.push(sideOf(i)); return o;
    }
    function sideOf(b:Number):Object { var self:SwlPadDeskKeys = this; var n:Number = holder(b); return {name:b ? "Right button of the mouse" : "Left button of the mouse", kind:"e", list:[0, 1, 2], words:[SAYS[0], SAYS[1], n < 0 ? SAYS[2] : "Hotbar " + (Math.floor(n / 12) + 1) + ", slot " + (n % 12 + 1)], get:function() { return self.side(b); }, set:function(v:Number) { self.choose(b, v); },
        about:clicks() ? "While you aim. It goes on talking and opening doors, unless a slot has it that is no ability. Windows and setting down an ability are never touched." : "Now the right button turns the view (\"Mouse\"), so neither of the two attacks."}; }
    function make():Void {
        var self:SwlPadDeskKeys = this; var W:Number = SwlPadDeskPage.W; mc = SwlPadArt.clip(page.mc, "taken"); SwlPadArt.rule(mc, 20, TOP - 38, W - 40, 1, 60); SwlPadArt.text(mc, "head", 26, TOP - 30, 460, 15, "left", false, SwlPadArt.COIN); page.button(mc, "all", W - 176, TOP - 31, 154, "Give all back", function() { self.back(self.found); }); lines = []; for (var i:Number = 0; i < ROWS; i++) lineOf(i); SwlPadArt.text(mc, "foot", 26, TOP + ROWS * RH + 6, W - 52, 13, "left", false, SwlPadArt.SOFT);
    }
    function lineOf(i:Number):Void { var self:SwlPadDeskKeys = this; var m:MovieClip = SwlPadArt.clip(mc, "l" + i); m._x = 26; m._y = TOP + i * RH; SwlPadArt.text(m, "k", 0, 3, 132, 14, "left", true, SwlPadArt.TEXT); SwlPadArt.text(m, "n", 136, 3, 236, 14, "left", false, SwlPadArt.TEXT); SwlPadArt.text(m, "w", 380, 3, 220, 13, "left", false, SwlPadArt.SOFT); page.button(m, "back", 606, 0, 122, "Give back", function() { self.back([self.found[self.top + i]]); }); lines.push(m); }
    function taken():Array { // {k, g, n}: the key, what the game has it for, and the slot that has it; without a slot only the other key is left of it
        var o:Array = []; var had:Object = {}; for (var n:Number = 0; n < SwlPadDesk.BARS * 12; n++) { if (!host.there(n) || host.act(n) == "NONE") continue; var k:String = host.keyOf(n); var g:Number = host.game.foreign(k); if (g >= 0) { o.push({k:k, g:g, n:n}); had["g" + g] = true; } } for (var i:Number = 0; i < SwlPadDeskGame.LIST.length; i++) if (host.game.moved(i) != "" && !had["g" + i]) o.push({k:host.game.key(i), g:i, n:-1}); return o;
    }
    function back(a:Array):Void { for (var i:Number = 0; i < a.length; i++) { var e:Object = a[i]; if (e == undefined) continue; if (e.n >= 0) host.set(host.own("Key" + SwlPadDesk.place(e.n)), "NONE"); if (host.game.moved(e.g) != "") host.set(host.own("Move" + SwlPadDeskGame.LIST[e.g][0]), "NONE"); } host.apply(); page.redraw(); }
    function roll(d:Number):Void { var n:Number = Math.max(0, Math.min(found.length - ROWS, top + d)); if (n != top) { top = n; redraw(); } }
    function redraw():Void {
        if (mc == undefined) make(); found = taken(); if (top > Math.max(0, found.length - ROWS)) top = Math.max(0, found.length - ROWS); mc.head.text = found.length ? "Keys taken from the game: " + found.length : "No key is taken from the game"; SwlPadArt.able(mc.all, found.length > 0); mc.all._visible = found.length > 1;
        for (var i:Number = 0; i < ROWS; i++) { var m:MovieClip = lines[i]; var e:Object = found[top + i]; m._visible = e != undefined; if (e == undefined) continue; var to:String = host.game.moved(e.g); SwlPadArt.short(m.k, e.k == "" ? "-" : SwlPadDesk.spoken(e.k)); SwlPadArt.short(m.n, SwlPadDeskGame.words(e.g)); SwlPadArt.short(m.w, (e.n < 0 ? "" : "Hotbar " + (Math.floor(e.n / 12) + 1) + ", slot " + (e.n % 12 + 1)) + (to == "" ? "" : (e.n < 0 ? "Also on " : ". Now on ") + SwlPadDesk.spoken(to))); }
        var u:String = host.game.unread(); SwlPadArt.short(mc.foot, found.length > ROWS ? "The wheel shows more." : !host.game.told() ? "The game has not told its keys, so we go by its usual ones." : u != "" ? "Not understood, so the usual key counts: " + u + "." : host.way == 1 ? "The keys of the game's own ability bar rest while these hotbars are in use. Nothing is changed in the game." : "Nothing is changed in the game's own list of keys.");
    }
}
