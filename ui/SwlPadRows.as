// Rows of settings that can be changed, as a part of a window: sliders, switches, choices, buttons and links, with their defaults and what each does. The rows come from SwlPadMenuRows; the window has the headings around them and the two lines below, see foot().
class SwlPadRows {
    static var RH:Number = 29; // of a line
    var mc:MovieClip; var host:SwlPadBar; var wide:Number; var R:Number; var slide:Number; var rows:Number; var L:Array; var row:Number; var top:Number; var lines:Array; var bar:MovieClip; var where:String; var pick:Function; // R: where values end; slide: how wide a slider is; where: what "Triangle again" puts back; pick(row): choose what a button does
    var said:String; var undo:Object; var asked:Number; var many:Number; var was:Number; var wasAt:Number; var leaving:Number;
    function SwlPadRows(p:MovieClip, n:String, b:SwlPadBar, x:Number, y:Number, w:Number, count:Number) {
        mc = SwlPadArt.clip(p, n); mc._x = x; mc._y = y; host = b; wide = w; R = w - 12; slide = w < 600 ? 116 : 146; rows = count; L = []; lines = []; row = top = 0; said = where = ""; asked = many = leaving = wasAt = 0; was = -1;
        for (var r:Number = 0; r < rows; r++) lines.push(line(r)); bar = SwlPadArt.scroller(mc, "bar", w + 5, 0, rows * RH);
    }
    static function tri(m:MovieClip, x:Number, y:Number, d:Number):Void { m.lineStyle(); m.beginFill(SwlPadArt.LINE, 100); m.moveTo(x, y); m.lineTo(x - 7 * d, y - 5); m.lineTo(x - 7 * d, y + 5); m.lineTo(x, y); m.endFill(); }
    function line(r:Number):Object {
        var l:MovieClip = SwlPadArt.clip(mc, "row" + r); l._y = r * RH; var y:Number = (RH - 2) / 2; var hot:MovieClip = SwlPadArt.clip(l, "hot"); SwlPadArt.chosen(hot, 0, 0, wide, RH - 2, 100);
        var head:MovieClip = SwlPadArt.clip(l, "head"); head._y = 3; var words_:TextField = SwlPadArt.heading(head, "h", 0, 0, wide, "");
        var star:MovieClip = SwlPadArt.clip(l, "star"); SwlPadArt.box(star, 8, y - 3, 6, 6, 3, SwlPadArt.COIN, 100); var art:MovieClip = SwlPadArt.clip(l, "art"); art._x = 90; art._y = 1; art._xscale = art._yscale = (RH - 4) / SwlPadBar.SIZE * 100;
        var arrows:MovieClip = SwlPadArt.clip(l, "arrows");
        var s:MovieClip = SwlPadArt.clip(l, "slider"); s._x = R - slide - 70; SwlPadArt.box(s, 0, y - 3, slide, 6, 3, SwlPadArt.TRACK, 100); var fill:MovieClip = SwlPadArt.clip(s, "fill"); SwlPadArt.box(fill, 0, y - 3, 100, 6, 0, SwlPadArt.THUMB, 100); var tick:MovieClip = SwlPadArt.clip(s, "tick"); SwlPadArt.box(tick, -1, y - 7, 2, 14, 0, SwlPadArt.FAINT, 90); var knob:MovieClip = SwlPadArt.clip(s, "knob"); SwlPadArt.box(knob, -6, y - 6, 12, 12, 6, SwlPadArt.LINE, 100);
        var w:MovieClip = SwlPadArt.clip(l, "switch_"); w._x = R - 42; var off:MovieClip = SwlPadArt.clip(w, "off"); SwlPadArt.box(off, 0, y - 10, 42, 20, 10, SwlPadArt.TRACK, 100); var lit:MovieClip = SwlPadArt.clip(w, "lit"); SwlPadArt.box(lit, 0, y - 10, 42, 20, 10, SwlPadArt.TABON[0], 100); var dot:MovieClip = SwlPadArt.clip(w, "dot"); SwlPadArt.box(dot, 0, y - 8, 16, 16, 8, SwlPadArt.LINE, 100);
        return {mc:l, hot:hot, head:head, star:star, art:art, icon:undefined, path:"", arrows:arrows, slider:s, fill:fill, tick:tick, knob:knob, sw:w, lit:lit, dot:dot, key:new SwlPadHint(l, "k", 24, 4, 250, 14, "left", false, SwlPadArt.TEXT), name:SwlPadArt.text(l, "n", 22, 3, 390, 14, "left", false, SwlPadArt.TEXT), title:words_, val:SwlPadArt.text(l, "v", 0, 3, 10, 14, "right", false, SwlPadArt.COIN)};
    }
    function show(a:Array, at:Number):Void { L = a; row = at < a.length ? at : 0; if (L[row].head != undefined) row++; top = 0; calm(); }
    function calm():Void { said = ""; undo = undefined; before = undefined; leaving = 0; } // no question, no answer: what is no longer on the screen is no longer armed

    // ---- buttons ----
    function deep():Boolean { return undo.all === false || (leaving > 0 && before == undefined); } // a question: Circle leaves it, not the window
    function press(b:Number):Boolean { // false: not one of ours
        var M:Object = SwlPadMenu; var t:Number = getTimer(); many = b == was && t - wasAt < 170 ? many + 1 : 0; was = b; wasAt = t; if (b != M.CROSS || t - leaving > 15000) { leaving = 0; before = undefined; } if (b != M.TRIANGLE) undo = undefined; said = "";
        if (!L.length) return false; if (b == M.UP || b == M.DOWN) step(b == M.UP ? -1 : 1); else if (b == M.L2 || b == M.R2) page(b == M.L2 ? -1 : 1); else if (b == M.TRIANGLE) standard(); else if (b == M.LEFT || b == M.RIGHT || b == M.CROSS) adjust(L[row], b); else return false; return true;
    }
    function step(d:Number):Void { var n:Number = L.length; for (var i:Number = 0; i < n; i++) { row = (row + d + n) % n; if (L[row].head == undefined) return; } }
    function long_():Boolean { return L.length > rows; }
    function page(d:Number):Void { // as many rows as are seen, in a list that is longer
        if (!long_()) return; var n:Number = L.length; var to:Number = Math.max(0, Math.min(n - 1, row + d * (rows - 1))); while (L[to].head != undefined && to > 0 && to < n - 1) to += d; if (L[to].head != undefined) to++; row = to;
    }

    // ---- values ----
    static function kind(e:Object):String { return e.link != undefined ? "@" : e.names != undefined ? "e" : e.r[2]; }
    static function names(e:Object):Array { return e.names != undefined ? e.names : e.r[4]; }
    function get_(e:Object):Number { // displays of the game that our file does not mention are as the game has them
        var r:Array = e.r; if (SwlPadCfg.values[r[1]] != undefined || (r[2] != "h" && r[2] != "b") || !(r[4] instanceof Array) || !r[4].length) return SwlPadCfg.values[r[1]] == undefined ? Number(SwlPadMenuRows.def(r)) : SwlPadCfg.num(r[1]); return com.GameInterface.DistributedValue.GetDValue(r[4][0]) ? 1 : 0;
    }
    static function changed(e:Object):Boolean { if (e.r == undefined || SwlPadCfg.values[e.key] == undefined) return false; var d:String = SwlPadMenuRows.def(e.r); return e.r[2] == "k" ? SwlPadCfg.str(e.key).toUpperCase() != d.toUpperCase() : Math.abs(SwlPadCfg.num(e.key) - Number(d)) > .001; }
    function set(e:Object, v:String):Void { SwlPadCfg.change(e.key, v); }
    var whom:Number; function follow(e:Object):Void { // a link: another window, or something that is done here
        var n:Number = e.link; if (n > 0) { host.showScreen(n); return; } if (n != whom) { leaving = 0; before = undefined; whom = n; } // a click with the mouse on another line is no answer
        if (n == SwlPadMode.HERE) { said = "You play this way now."; SwlPadSound.play("done"); }
        else if (SwlPadMode.picks(n)) { if (leaving > 0 && getTimer() - leaving > 350) SwlPadMode.pick(host, n); else { leaving = getTimer(); said = SwlPadMode.ASK; SwlPadSound.play("ask"); } }
        else if (n == -2) { host.tip.again(); said = SwlPadCfg.num("Settings.Tips") != 0 ? "All tips will be shown again." : "They will be shown again once \"Show button tips\" is on."; SwlPadSound.play("done"); }
        else if (n == -7) { SwlPadChat.report(false, host); said = "Your report is being made. The chat says where it is."; SwlPadSound.play("done"); }
        else if (n == -8) SwlPadChat.report(true, host);
        else if (n == -9) usual();
        else if (n == -11) { if (leaving > 0 && getTimer() - leaving > 350) { leaving = 0; said = SwlPadGraphics.turn(SwlPadCfg.values, SwlPadCfg.change) + "."; SwlPadCfg.flush(); SwlPadSound.play("done"); } else { leaving = getTimer(); said = "Cross again: " + (SwlPadGraphics.on_(SwlPadCfg.values) ? "the graphics go back to what they were." : "the game's graphics settings are changed."); SwlPadSound.play("ask"); } }
        else if (n == -10) { SwlPadChat.print(SwlPadChat.WHERE); said = "The address is in the chat."; SwlPadSound.play("done"); }
        else { said = SwlPadData.mark(host); SwlPadSound.play(SwlPadData.works() ? "done" : "refuse"); }
    }
    function adjust(e:Object, b:Number):Void {
        var M:Object = SwlPadMenu; var k:String = kind(e); if (k == "@") { if (b == M.CROSS) follow(e); return; } if (k == "k") { if (b == M.CROSS) pick(e); return; }
        var r:Array = e.r; var v:Number = get_(e); var d:Number = b == M.LEFT ? -1 : 1;
        if (k == "n") { if (b == M.CROSS) return; var most:Number = Math.floor((r[5] - r[4]) / r[6] / 14); var fast:Number = many > 24 ? 10 : many > 12 ? 5 : many > 5 ? 2 : 1; if (fast > most) fast = most > 1 ? most : 1; v = Math.max(r[4], Math.min(r[5], Math.round((v + d * r[6] * fast) * 100) / 100)); } // held longer it goes faster
        else if (k == "e") { var n:Number = names(e).length; v = (v + d + n) % n; }
        else { var to:Number = b == M.CROSS ? (v != 0 ? 0 : 1) : b == M.RIGHT ? 1 : 0; if (to == v) return; v = to; }
        set(e, String(v)); host.applyConfig();
    }
    static function put(o:Array, e:Object):Void { var x:Object = {e:e, v:SwlPadCfg.str(e.key)}; if (e.key == "Settings.SmallScreen") o.unshift(x); else o.push(x); } // what goes back to its default, last to first, and comes again, first to last: the other sizes only mean the same while the ones for a small screen are on as they were
    // "Back to the usual settings": asked first, and the next press takes it back. Only the rows of the two lists of settings, so no hotbar, addon or place on the screen
    var before:Array; function usual():Void {
        var i:Number; if (before != undefined && leaving > 0) { if (getTimer() - leaving < 350) return; for (i = 0; i < before.length; i++) set(before[i].e, before[i].v); before = undefined; leaving = 0; said = "Everything is as it was before."; SwlPadSound.play("done"); host.applyConfig(); return; }
        before = undefined; var o:Array = []; for (var p:Number = 1; p < 36; p += 34) { var P:Array = SwlPadMenuRows.build(p); for (i = 0; i < P.length; i++) for (var j:Number = 0; j < P[i].rows.length; j++) { var e:Object = P[i].rows[j]; if (changed(e)) put(o, e); } }
        if (!o.length) { said = "Everything is at its default already."; leaving = 0; return; } if (!(leaving > 0)) { leaving = getTimer(); said = "{Cross} again: " + o.length + (o.length == 1 ? " change goes" : " changes go") + " back to default"; SwlPadSound.play("ask"); return; } if (getTimer() - leaving < 350) { said = "{Cross} again"; return; }
        for (i = o.length - 1; i >= 0; i--) set(o[i].e, SwlPadMenuRows.def(o[i].e.r)); before = o; leaving = getTimer(); said = "Done.   {Cross} again: undo it"; SwlPadSound.play("done"); host.applyConfig();
    }
    // Triangle: this row back to its default. Again: all of them. And again: everything as it was before that.
    function standard():Void {
        var t:Number = getTimer(); var i:Number; if (undo != undefined && t - asked < 350) return; asked = t; var e:Object = L[row];
        if (undo.all) { for (i = 0; i < undo.old.length; i++) set(undo.old[i].e, undo.old[i].v); undo = undefined; said = "Everything is as it was before."; host.applyConfig(); return; }
        if (undo == undefined) { if (changed(e)) { set(e, SwlPadMenuRows.def(e.r)); host.applyConfig(); } var n:Number = 0; for (i = 0; i < L.length; i++) if (changed(L[i])) n++; if (!n) { said = "Everything here is at its default."; return; } undo = {all:false}; said = "Triangle again: " + where + " back to default (" + n + (n == 1 ? " change)" : " changes)"); SwlPadSound.play("ask"); return; }
        var old:Array = []; for (i = 0; i < L.length; i++) if (changed(L[i])) put(old, L[i]); for (i = old.length - 1; i >= 0; i--) set(old[i].e, SwlPadMenuRows.def(old[i].e.r)); undo = {all:true, old:old}; said = "Done.   Triangle again: undo it"; SwlPadSound.play("done"); host.applyConfig();
    }
    function words(e:Object, v:String):String { // a value as the player reads it
        var k:String = kind(e); if (k == "k") return host.title(v.toUpperCase()); if (k == "@") return ""; var n:Number = Number(v); if (k == "h") return n != 0 ? "Shown" : "Hidden"; if (k == "b") return n == 0 ? "Off" : "On"; return k == "e" ? (names(e)[n] == undefined ? "?" : SwlPadHint.words(names(e)[n])) : v + (e.r[7] == undefined ? "" : e.r[7]);
    }

    // ---- drawing ----
    function draw():Void {
        var n:Number = L.length; if (!(row >= 0 && row < n)) row = 0; if (L[row].head != undefined && row + 1 < n) row++; if (row < top) top = row; if (row == top && row > 0 && L[row - 1].head != undefined) top = row - 1; if (row >= top + rows - 1 && n > rows) top = row - rows + 2; if (top > n - rows) top = n - rows; if (!(top >= 0)) top = 0;
        for (var i:Number = 0; i < rows; i++) { var e:Object = L[top + i]; lines[i].mc._visible = e != undefined; if (e != undefined) one(lines[i], e, top + i == row); } SwlPadArt.slide(bar, top, rows, n);
    }
    function one(l:Object, e:Object, on_:Boolean):Void {
        var head:Boolean = e.head != undefined; l.hot._visible = on_; l.head._visible = head; l.title._visible = head; l.star._visible = false; l.name._visible = !head; l.key.visible = false; l.arrows._visible = l.slider._visible = l.sw._visible = l.art._visible = l.val._visible = false; if (head) { l.title.text = e.head; return; }
        var k:String = kind(e); var pic:Boolean = k == "k" && SwlPadHint.known(e.name); l.key.visible = pic; l.name._visible = !pic; if (pic) l.key.text = e.name; else { l.name._width = R - 22 - (k == "@" ? 20 : k == "b" || k == "h" ? 106 : k == "k" ? R - 122 : slide + 80); SwlPadArt.short(l.name, SwlPadHint.words(e.name)); } l.star._visible = changed(e); var v:Number = k == "@" || k == "k" ? 0 : get_(e);
        if (k == "@") { l.arrows._visible = true; ends(l.arrows, false, on_); return; }
        l.val._visible = true; l.val.textColor = k == "b" || k == "h" ? SwlPadArt.FAINT : SwlPadArt.COIN;
        if (k == "n") { var r:Array = e.r; var f:Number = (v - r[4]) / (r[5] - r[4]); if (!(f >= 0)) f = 0; if (f > 1) f = 1; var d:Number = (Number(SwlPadMenuRows.def(r)) - r[4]) / (r[5] - r[4]); l.slider._visible = true; l.fill._xscale = slide * f; l.knob._x = slide * f; l.tick._x = slide * d; place(l.val, R - 62, 64); l.val.text = words(e, String(v)); }
        else if (k == "b" || k == "h") { l.sw._visible = true; l.lit._visible = v != 0; l.dot._x = v != 0 ? 24 : 2; place(l.val, R - 206, 156); l.val.text = words(e, String(v)); }
        else if (k == "e") { l.arrows._visible = true; ends(l.arrows, true, on_); place(l.val, R - 200, 190); SwlPadArt.short(l.val, words(e, String(v))); var w:Number = l.val.textWidth; l.val._x = R - 35 - slide / 2 + w / 2 - 188; }
        else { var i:String = SwlPadBar.path(host.look(host.describe(SwlPadCfg.str(e.key).toUpperCase())).icon); place(l.val, 128, R - 128); SwlPadArt.short(l.val, words(e, SwlPadCfg.str(e.key))); l.val._x = 124 + l.val.textWidth - l.val._width; host.setIcon(l, i); l.art._visible = i != ""; }
    }
    static function place(t:TextField, x:Number, w:Number):Void { t._x = x; t._width = w; }
    function ends(a:MovieClip, both:Boolean, on_:Boolean):Void { SwlPadArt.wipe(a); if (both) tri(a, R - slide - 70, (RH - 2) / 2, -1); tri(a, R, (RH - 2) / 2, 1); a._alpha = on_ ? 100 : 35; }
    // The two lines below the rows: what the chosen one does, or what has just happened; and a question, in its golden bar.
    function foot(about:SwlPadHint, sure:SwlPadSure):Void {
        var c:Object = L[row]; var k:String = kind(c); var s:String = c == undefined ? "" : c.about == "@" ? "Only while \"Choose targets with the D-pad\" is on." : c.key == "Settings.FetchExtras" && SwlPadCfg.values["About.fullClient"] == "0" ? SwlPadCfg.FULL + c.about.substr(0, c.about.indexOf(" Off:")) : c.about;
        if (k == "e" && c.names == SwlPadMenuRows.OURS && s == "") s = "Ours works with the controller and with the mouse. The game's own only with the pointer."; if (k == "k" && s == "") s = "What this button does while no trigger is held."; if (c.key == "HUD.Size" && Math.round(SwlPadCfg.whole() * 100) < SwlPadCfg.num("HUD.Size")) s = "On this screen it stops at " + Math.round(SwlPadCfg.whole() * 100) + "%: there the parts would touch. Each also has a size of its own."; if (changed(c)) s += (s == "" ? "" : s.length > 90 ? "   " : "\n") + "{#FFD98A}Changed.{#} The default is: " + words(c, SwlPadMenuRows.def(c.r));
        var told:Boolean = c.link < 0 && said != ""; sure.key = told ? "" : said; sure.show(said); about.visible = sure.key == ""; about.text = told ? said : s; about.textColor = !told ? SwlPadArt.SOFT : c.link == -2 || c.link <= SwlPadMode.OWN || SwlPadData.works() ? SwlPadArt.GOOD : SwlPadArt.BAD;
    }
    function helps():Array { // for the line of help: what the buttons do with this row
        var c:Object = L[row]; if (c == undefined) return []; var k:String = kind(c);
        return [c.link == SwlPadMode.HERE ? "" : SwlPadMode.picks(c.link) ? "Cross: switch" : c.link == -2 ? "Cross: show them again" : c.link == -7 ? "Cross: make it" : c.link == -8 ? "Cross: write" : c.link == -9 || (c.link == -11 && SwlPadGraphics.on_(SwlPadCfg.values)) ? "Cross: put back" : c.link == -11 ? "Cross: set them" : c.link == -10 ? "Cross: into the chat" : c.link < 0 ? "Cross: leave a mark" : k == "@" ? "Cross: open" : k == "k" ? "Cross: choose" : "Left / Right: change", k == "@" ? "" : "Triangle: default", long_() ? "L2 / R2: further" : ""];
    }
}
