// The addons: a list of all there are, and for each a page with its settings in groups and an explanation of the chosen one. Whatever is said about an addon comes from its own files, see docs/addons.md; nothing here knows a certain addon.
class SwlPadAddons {
    static var ME:Number = 32; static var W:Number = 880; static var H:Number = 540; static var X0:Number = 20; static var LW:Number = 526; static var END:Number = 466; // the left half, and where both halves end
    static var CH:Number = 58; static var CARDS:Number = 7; static var TOP:Number = 50; static var RH:Number = 29; static var ROWS:Number = 13; static var LOW:Number = 80; static var R:Number = 508; static var SX:Number = 346; static var SW:Number = 92; // rows of the list; rows of a page, which begin at LOW below the tabs, else at TOP; where values end; the slider
    static var IX:Number = 556; static var IW:Number = 304; // the card with the explanation
    static var STATES:Array = ["recommended", "Recommended", "nogain", "No gain found", "untested", "Not tested enough yet", "testing", "For measuring only"];
    var mc:MovieClip; var host:SwlPadBar; var open:Boolean; var made:Boolean; var data:SwlPadAddonData; var sel:Number; var top:Number; var inside:Boolean; var page:Number; var row:Number; var from:Number; var kept:Array; var state:Number; // sel, top: in the list. inside: on a page; row, from: there
    var cards:Array; var lines:Array; var area:MovieClip; var tabRow:MovieClip; var tabs:Array; var tabsOf:String; var bar:MovieClip; var info:MovieClip; var ground:MovieClip; var name_:TextField; var body:TextField; var slide:MovieClip; var shown_:String; var high:Number; var sub:TextField; var none:TextField;
    var sure:SwlPadSure; var note:SwlPadHint; var help:SwlPadHint; var said:String; var undo:Array; var was:Number; var wasAt:Number; var many:Number;
    function SwlPadAddons(m:MovieClip, b:SwlPadBar) {
        mc = m; host = b; mc._visible = false; open = made = inside = false; sel = top = page = row = from = many = wasAt = state = high = 0; was = -1; kept = []; said = shown_ = tabsOf = ""; var self:SwlPadAddons = this; data = new SwlPadAddonData(function():Void { self.came(); });
    }
    function make():Void {
        made = true; SwlPadArt.panel(mc, W, H, "Addons"); sub = SwlPadArt.text(mc, "sub", 250, 14, W - 272, 13, "right", false, SwlPadArt.SOFT); var i:Number;
        cards = []; for (i = 0; i < CARDS; i++) cards.push(card(i)); area = SwlPadArt.clip(mc, "area"); area._x = X0; lines = []; for (i = 0; i < ROWS; i++) lines.push(line(i)); bar = SwlPadArt.scroller(mc, "bar", X0 + LW + 4, TOP, END - TOP);
        info = SwlPadArt.clip(mc, "info"); info._x = IX; ground = SwlPadArt.clip(info, "ground"); name_ = SwlPadArt.text(info, "name", 12, 9, IW - 24, 16, "left", true, SwlPadArt.TEXT); body = SwlPadArt.text(info, "body", 12, 36, IW - 30, 14, "left", false, SwlPadArt.TEXT); body.multiline = body.wordWrap = name_.multiline = name_.wordWrap = true; slide = SwlPadArt.scroller(info, "slide", IW - 10, 36, 100);
        none = SwlPadArt.text(mc, "none", X0, 200, LW, 15, "center", false, SwlPadArt.SOFT); SwlPadArt.rule(mc, 20, H - 66, W - 40, 1, 55); note = new SwlPadHint(mc, "note", 32, H - 58, W - 64, 14, "left", false, SwlPadArt.SOFT); sure = new SwlPadSure(mc, "sure", 20, H - 62, W - 40); help = new SwlPadHint(mc, "help", 14, H - 30, W - 28, 13, "center", false, SwlPadArt.SOFT);
    }
    function stop():Void { data.waits = false; }
    static function flip(l:MovieClip, y:Number):Object { // an on / off switch at the end of a row
        var w:MovieClip = SwlPadArt.clip(l, "switch_"); w._x = R - 42; var off:MovieClip = SwlPadArt.clip(w, "off"); SwlPadArt.box(off, 0, y - 10, 42, 20, 10, SwlPadArt.TRACK, 100); var lit:MovieClip = SwlPadArt.clip(w, "lit"); SwlPadArt.box(lit, 0, y - 10, 42, 20, 10, SwlPadArt.TABON[0], 100); var dot:MovieClip = SwlPadArt.clip(w, "dot"); SwlPadArt.box(dot, 0, y - 8, 16, 16, 8, SwlPadArt.LINE, 100); return {mc:w, lit:lit, dot:dot};
    }
    static function turn(s:Object, v:Boolean):Void { s.lit._visible = v; s.dot._x = v ? 24 : 2; }
    function card(i:Number):Object { // a row of the list
        var l:MovieClip = SwlPadArt.clip(mc, "card" + i); l._x = X0; l._y = TOP + i * (CH + 1); SwlPadArt.plate(l, 0, 0, LW, CH - 2, 3, 55); var hot:MovieClip = SwlPadArt.clip(l, "hot"); SwlPadArt.chosen(hot, 0, 0, LW, CH - 2, 100);
        return {mc:l, hot:hot, name:SwlPadArt.text(l, "name", 14, 6, 340, 16, "left", false, SwlPadArt.TEXT), about:SwlPadArt.text(l, "about", 14, 30, R - 70, 13, "left", false, SwlPadArt.SOFT), val:SwlPadArt.text(l, "val", R - 156, 8, 106, 14, "right", false, SwlPadArt.FAINT), sw:flip(l, 19)};
    }
    function line(i:Number):Object { // a row of a page
        var l:MovieClip = SwlPadArt.clip(area, "row" + i); l._y = i * RH; var y:Number = (RH - 2) / 2; var hot:MovieClip = SwlPadArt.clip(l, "hot"); SwlPadArt.chosen(hot, 0, 0, LW, RH - 2, 100); var star:MovieClip = SwlPadArt.clip(l, "star"); SwlPadArt.box(star, 7, y - 3, 6, 6, 3, SwlPadArt.COIN, 100);
        var s:MovieClip = SwlPadArt.clip(l, "slider"); s._x = SX; SwlPadArt.box(s, 0, y - 3, SW, 6, 3, SwlPadArt.TRACK, 100); var fill:MovieClip = SwlPadArt.clip(s, "fill"); SwlPadArt.box(fill, 0, y - 3, 100, 6, 0, SwlPadArt.THUMB, 100); var tick:MovieClip = SwlPadArt.clip(s, "tick"); SwlPadArt.box(tick, -1, y - 7, 2, 14, 0, SwlPadArt.FAINT, 90); var knob:MovieClip = SwlPadArt.clip(s, "knob"); SwlPadArt.box(knob, -6, y - 6, 12, 12, 6, SwlPadArt.LINE, 100); var go:MovieClip = SwlPadArt.clip(l, "go"); SwlPadRows.tri(go, R, y, 1);
        return {mc:l, hot:hot, star:star, slider:s, fill:fill, tick:tick, knob:knob, go:go, sw:flip(l, y), name:SwlPadArt.text(l, "n", 18, 3, 250, 14, "left", false, SwlPadArt.TEXT), val:SwlPadArt.text(l, "v", R - 98, 3, 50, 14, "right", false, SwlPadArt.FAINT)};
    }

    // ---- what there is ----
    static function all():Array { // the addons: what bar.xml says of each, [title, "Addons.<name>", ...]; see SwlPadCfg.load
        var o:Array = []; var A:Array = SwlPadCfg.ADDONS; for (var i:Number = 0; i < A.length; i++) if (A[i][1].substr(0, 7) == "Addons.") o.push({key:A[i][1], id:A[i][1].substr(7), name:nameOf(A[i][0]), about:A[i][9] == undefined || A[i][9] == "" ? rest(A[i][0]) : A[i][9], r:SwlPadCfg.num(A[i][1]) == 0 ? 0 : A[i][8] > 0 ? A[i][8] : 1, row:A[i]}); return o;
    }
    static function nameOf(s:String):String { var i:Number = s.indexOf(":"); return i > 0 && i < 24 ? s.substr(0, i) : s; } // "Perf: how the game runs"
    static function rest(s:String):String { var i:Number = s.indexOf(":"); if (!(i > 0 && i < 24)) return ""; s = SwlPadMenuRows.plain(s.substr(i + 1)); return s.charAt(0).toUpperCase() + s.substr(1); }
    function now():Object { var A:Array = all(); if (!(sel < A.length)) sel = Math.max(0, A.length - 1); return A[sel]; }
    function rows():Array { // of the group that is shown. The first also has the switch of the addon and the recommended settings: {main}, {use}, else a setting
        var o:Array = []; if (page == 0) { o.push({main:true}); if (data.advises()) o.push({use:true}); } return data.groups.length ? o.concat(data.groups[page].rows) : o;
    }
    function came():Void { if (!inside || !made) return; if (!(page < data.groups.length)) page = 0; if (kept.length != data.groups.length) kept = []; redraw(); }
    function config():Void { // the settings have come anew: an addon may have started, stopped, or be gone
        if (!open) return; SwlPadArt.fit(mc, W, H); if (inside) { var a:Object = now(); if (a.id != data.name) leave(); else if (a.r != state) { state = a.r; data.tries = 0; data.ask(); } } redraw();
    }

    // ---- coming and going ----
    function show(v:Boolean):Void {
        if (v == open) return; if (v && !made) make(); open = v; mc._visible = v; sure.no(); said = ""; undo = undefined; if (!v) { SwlPadDiagram.left(host); data.waits = false; SwlPadCfg.flush(); return; }
        inside = false; var A:Array = all(); for (var i:Number = 0; i < A.length; i++) if (A[i].r == 3) { sel = i; break; } SwlPadArt.place(mc, W, H); redraw(); // one that is kept off is most likely what somebody comes for
    }
    function enter():Void { var a:Object = now(); if (a == undefined) return; inside = true; page = row = from = 0; kept = []; undo = undefined; said = ""; state = a.r; data.open(a.id); }
    function peek(id:String):Void { var A:Array = all(); for (var i:Number = 0; i < A.length; i++) if (A[i].id == id) { sel = i; enter(); redraw(); return; } } // for SwlPadStageLook
    function next():Void { var n:Number = all().length; if (n) sel = (sel + 1) % n; enter(); redraw(); } // the same: the page of the one below
    function leave():Void { inside = false; data.waits = false; undo = undefined; said = ""; sure.no(); }
    function deep():Boolean { return inside || sure.key != "" || (open && SwlPadDiagram.leads()); }
    function back():Void { if (sure.key != "") sure.no(); else if (SwlPadDiagram.leads()) { SwlPadDiagram.home(host); return; } else leave(); said = ""; redraw(); }
    function go(p:Number):Void { var n:Number = data.groups.length; if (n < 2) return; kept[page] = row; page = (p + n) % n; row = kept[page] > 0 ? kept[page] : 0; from = 0; redraw(); }

    // ---- buttons ----
    function press(b:Number):Void {
        var M:Object = SwlPadMenu; var t:Number = getTimer(); many = b == was && t - wasAt < 170 ? many + 1 : 0; was = b; wasAt = t; said = "";
        if (sure.key != "") { if (b == M.SQUARE) { sure.no(); redraw(); return; } if (!(b == M.CROSS && (sure.asks("use") || sure.asks(asked()))) && !(b == M.TRIANGLE && sure.asks("all" + page))) sure.no(); }
        if (inside) onPage(b); else { var n:Number = all().length; if (!n) return; if (b == M.UP || b == M.DOWN) sel = (sel + (b == M.UP ? n - 1 : 1)) % n; else if (b == M.CROSS) enter(); else if (b == M.LEFT || b == M.RIGHT) power(b == M.RIGHT); }
        redraw();
    }
    function onPage(b:Number):Void {
        var M:Object = SwlPadMenu; if (b == M.L1 || b == M.R1) { go(page + (b == M.L1 ? -1 : 1)); return; } var L:Array = rows(); var n:Number = L.length; var e:Object = L[row]; if (b == M.UP || b == M.DOWN) { row = (row + (b == M.UP ? n - 1 : 1)) % n; return; }
        if (b == M.SQUARE) { if (undo == undefined) return; for (var i:Number = 0; i < undo.length; i++) SwlPadAddonData.put(undo[i].e, undo[i].v); undo = undefined; said = "Everything is as it was before."; SwlPadSound.play("done"); return; }
        if (b == M.TRIANGLE) { standard(L, e); return; } if (e.main) { if (b == M.CROSS) power(now().r == 3 || now().r == 0); else if (b == M.LEFT || b == M.RIGHT) power(b == M.RIGHT); return; } if (e.use) { if (b == M.CROSS) recommend(); return; }
        if (e.kind == "c") { if (b == M.CROSS && sure.yes(asked())) { var ok:Boolean = data.does(e); said = ok ? "Asked for. The answer is in the chat." : now().name + " has to be switched on and running for this."; SwlPadSound.play(ok ? "done" : "refuse"); } return; }
        if (b != M.LEFT && b != M.RIGHT && b != M.CROSS) return; var v:Number = SwlPadAddonData.num(e); if (e.kind == "b") { var to:Number = b == M.CROSS ? (v != 0 ? 0 : 1) : b == M.RIGHT ? 1 : 0; if (to != v) change(e, to); return; }
        if (b == M.CROSS) return; var most:Number = Math.max(1, Math.floor((e.high - e.low) / e.step / 14)); var fast:Number = Math.min(most, many > 24 ? 10 : many > 12 ? 5 : many > 5 ? 2 : 1); v += (b == M.LEFT ? -1 : 1) * e.step * fast; change(e, Math.max(e.low, Math.min(e.high, Math.round(v * 100) / 100))); // held longer it goes faster
    }
    function asked():String { var e:Object = inside ? rows()[row] : undefined; return e.kind == "c" ? "do" + e.own : ""; } // a row that does something is always asked about
    function change(e:Object, v:Number):Void { if (v == SwlPadAddonData.num(e)) return; undo = undefined; SwlPadAddonData.put(e, v); }
    function power(v:Boolean):Void { var a:Object = now(); if (a == undefined || v == (a.r != 0 && a.r != 3) || (!v && a.r == 0)) return; a.row[8] = v ? 1 : 0; state = v ? 1 : 0; SwlPadCfg.change(a.key, v ? "1" : "0"); host.applyConfig(); } // one that is kept off: on again, the DLL knows it by the same line
    function many_(L:Array):Void { undo = []; for (var i:Number = 0; i < L.length; i++) { undo.push({e:L[i].e, v:SwlPadAddonData.num(L[i].e)}); SwlPadAddonData.put(L[i].e, L[i].v); } SwlPadSound.play("done"); }
    function recommend():Void {
        var L:Array = data.wanted(); if (!L.length) { sure.no(); said = "Everything is set as recommended already."; return; } if (!sure.yes("use")) return; many_(L); said = "Done." + (now().r == 0 ? "  " + now().name + " itself is still switched off." : "");
    }
    function standard(L:Array, e:Object):Void { // Triangle: this one back to its default. If it is there already: all of the group, after a question
        if (e.key != undefined && SwlPadAddonData.changed(e)) { change(e, Number(e.def)); said = "Back to its default."; return; } var o:Array = off(L); if (!o.length) { sure.no(); said = "Everything here is at its default."; return; } if (!sure.yes("all" + page)) return; many_(o); said = "Done.";
    }
    static function off(L:Array):Array { var o:Array = []; for (var i:Number = 0; i < L.length; i++) if (L[i].key != undefined && SwlPadAddonData.changed(L[i])) o.push({e:L[i], v:Number(L[i].def)}); return o; }
    function question():String {
        if (sure.asks(asked())) return "Press Cross again: " + rows()[row].title;
        if (!sure.asks("use")) { var n:Number = off(rows()).length; return "Press Triangle again to put all of this group back to its default: " + n + (n == 1 ? " change" : " changes"); }
        var L:Array = data.wanted(); var on_:Number = 0; var off_:Number = 0; for (var i:Number = 0; i < L.length; i++) if (L[i].e.kind == "b") { if (L[i].v != 0) on_++; else off_++; } var w:Array = []; if (on_) w.push(on_ + " on"); if (off_) w.push(off_ + " off"); if (L.length - on_ - off_) w.push(L.length - on_ - off_ + " to another value"); return "Press Cross again to change your settings: " + w.join(", ");
    }

    // ---- drawing ----
    function redraw():Void {
        if (!open) return; var A:Array = all(); var a:Object = now(); var i:Number; SwlPadArt.label(mc["head"], inside ? "Addons:  " + a.name : "Addons"); SwlPadArt.short(sub, inside ? a.about : A.length ? A.length + (A.length == 1 ? " addon" : " addons") : ""); area._visible = inside && data.ready; info._visible = A.length > 0 && (!inside || data.ready); tabRow._visible = inside && data.ready;
        for (i = 0; i < CARDS; i++) cards[i].mc._visible = false; none._visible = A.length == 0 || (inside && !data.ready); none.text = A.length == 0 ? "No addons found. They go into swlpad\\addons in the game folder." : "One moment..."; if (inside) { if (data.ready) drawPage(a); else bar._visible = false; } else drawList(A);
        sure.show(sure.key == "" ? "" : question()); note.visible = sure.key == ""; note.textColor = said != "" ? SwlPadArt.GOOD : SwlPadArt.SOFT; note.text = said != "" ? said : a.r == 3 ? "{#FFD98A}Kept off{#}, because the game ended early twice in a row.  D-pad right: turns it on again" : a.r == 2 ? "{#FF8A7A}Stopped by an error.{#} The file swlpad.log in the game folder says which." : inside && a.r == 0 ? a.name + " is switched off, so its settings do nothing yet." : "";
        var T:Array = data.groups; var e:Object = inside ? rows()[row] : undefined; help.text = sure.asks("use") ? host.helpAsk("use them") : sure.asks(asked()) ? host.helpAsk("do it") : sure.key != "" ? host.help(["Triangle: back to default", "Square: no"]) : !inside ? host.help(A.length ? ["Cross: open", "Left / Right: switch off or on"] : []) : host.help([e.kind == "c" ? "Cross: do it" : e.use ? "Cross: use them" : "Left / Right: change", "Triangle: default", undo != undefined ? "Square: undo" : "", more() ? "Right stick: read on" : ""]);
    }
    function more():Boolean { return info._visible && body.maxscroll > 1; }
    static function word(r:Number):String { return r == 3 ? "Kept off" : r == 2 ? "Stopped" : r ? "On" : "Off"; }
    function drawList(A:Array):Void {
        if (sel < top) top = sel; if (sel >= top + CARDS) top = sel - CARDS + 1; if (top > A.length - CARDS) top = Math.max(0, A.length - CARDS); bar._y = TOP; SwlPadArt.slide(bar, top, CARDS, A.length, END - TOP);
        for (var i:Number = 0; i < CARDS; i++) { var a:Object = A[top + i]; var c:Object = cards[i]; if (a == undefined) continue; c.mc._visible = true; c.hot._visible = top + i == sel; SwlPadArt.short(c.name, a.name); SwlPadArt.short(c.about, a.about); c.val.text = word(a.r); c.val.textColor = a.r == 2 ? SwlPadArt.BAD : a.r == 3 ? SwlPadArt.COIN : c.hot._visible ? SwlPadArt.SOFT : SwlPadArt.FAINT; turn(c.sw, a.r == 1 || a.r == 2); }
        var b:Object = A[sel]; if (b == undefined) return; tell(TOP, b.name, [[b.about, SwlPadArt.TEXT], ["\n\nNow\n", SwlPadArt.FAINT], [b.r == 3 ? "Kept off, because the game ended early twice in a row." : b.r == 2 ? "Switched on, but stopped by an error." : b.r ? "Switched on." : "Switched off.", SwlPadArt.SOFT], ["\n\nFolder\n", SwlPadArt.FAINT], ["swlpad\\addons\\" + b.id, SwlPadArt.SOFT]]);
    }
    function strip():Void { // the tabs belong to one addon, so they are made anew for another
        var i:Number; var N:Array = []; for (i = 0; i < data.groups.length; i++) N.push(data.groups[i].name); var s:String = data.name + "|" + N.join("|"); if (s != tabsOf) { tabsOf = s; if (tabRow != undefined) tabRow.removeMovieClip(); tabRow = undefined; tabs = []; if (N.length > 1) { tabRow = SwlPadArt.clip(mc, "tabrow"); tabs = SwlPadArt.strip(tabRow, "tab", 20, 46, W - 40, 8, N); for (i = 0; i < tabs.length; i++) SwlPadArt.short(tabs[i].t, N[i]); } }
        for (var t:Number = 0; t < tabs.length; t++) SwlPadArt.lit(tabs[t], t == page);
    }
    function drawPage(a:Object):Void {
        strip(); var y0:Number = tabs.length ? LOW : TOP; area._y = y0; var L:Array = rows(); var n:Number = L.length; if (!(row >= 0 && row < n)) row = 0; if (row < from) from = row; if (row == from && row > 0) from = row - 1; if (row >= from + ROWS - 1) from = row - ROWS + 2; if (from > n - ROWS) from = n - ROWS; if (!(from >= 0)) from = 0; bar._y = y0; SwlPadArt.slide(bar, from, ROWS, n, ROWS * RH);
        for (var i:Number = 0; i < ROWS; i++) { var e:Object = L[from + i]; lines[i].mc._visible = e != undefined; if (e != undefined) draw(lines[i], e, a, from + i == row); }
        var c:Object = L[row]; if (c.main) { var d:Number = data.wanted().length; var p:Array = [[a.about, SwlPadArt.TEXT], [data.advises() ? "\n\n" + (d ? d + (d == 1 ? " setting differs" : " settings differ") + " from what is recommended. The next row changes " + (d == 1 ? "it." : "them.") : "Everything is set as recommended already. You do not have to change anything here.") : "", SwlPadArt.TEXT], ["\n\nNow\n", SwlPadArt.FAINT], [a.r == 3 ? "Kept off, because the game ended early twice in a row." : a.r == 2 ? "Switched on, but stopped by an error." : a.r ? "Switched on. A change of a setting starts it anew, which takes a moment." : "Switched off. You can already set everything here.", SwlPadArt.SOFT]]; var C:Array = data.commands; if (C.length) p.push(["\n\nIn the chat\n", SwlPadArt.FAINT]); for (var k:Number = 0; k < C.length; k++) p.push([(k ? "\n" : "") + "/" + C[k].name, SwlPadArt.COIN], [C[k].help == "" ? "" : "  " + C[k].help, SwlPadArt.SOFT]); tell(y0, a.name, p); return; }
        if (c.use) { var w:Number = data.wanted().length; tell(y0, "The recommended settings", [["The easy way: this sets everything as we play with it ourselves. After that you do not have to look at the single settings. What is a matter of taste stays as you have it.", SwlPadArt.TEXT], ["\n\nNow\n", SwlPadArt.FAINT], [w ? w + (w == 1 ? " setting differs from them." : " settings differ from them.") : "Everything is set as recommended.", SwlPadArt.SOFT], ["\n\nGood to know\n", SwlPadArt.FAINT], ["You are asked before anything changes, and can undo it as long as this page is open. An update never changes your settings by itself.", SwlPadArt.SOFT]]); return; }
        var o:Array = []; var s:String = ""; for (var j:Number = 0; j < STATES.length; j += 2) if (STATES[j] == c.state) s = STATES[j + 1]; if (s != "") o.push([s, c.state == "recommended" ? SwlPadArt.GOOD : SwlPadArt.SOFT]); if (o.length) o.push(["\n\n", SwlPadArt.SOFT]);
        if (c.about != "") o.push([c.about + "\n\n", SwlPadArt.TEXT]); if (c.notice != "") o.push(["What you may notice\n", SwlPadArt.FAINT], [c.notice + "\n\n", SwlPadArt.SOFT]); if (c.measured != "") o.push(["What was measured\n", SwlPadArt.FAINT], [c.measured + "\n\n", SwlPadArt.SOFT]);
        if (c.kind == "c") { o.push(["In the chat: ", SwlPadArt.FAINT], ["/" + c.def, SwlPadArt.COIN]); tell(y0, c.title, o); return; }
        o.push(["Default: ", SwlPadArt.FAINT], [SwlPadAddonData.words(c, Number(c.def)), SwlPadArt.SOFT]); if (c.wanted != undefined) o.push(["     Recommended: ", SwlPadArt.FAINT], [SwlPadAddonData.words(c, c.wanted), SwlPadArt.SOFT]); if (c.short_ != "") o.push(["\nShort name: ", SwlPadArt.FAINT], [c.short_, SwlPadArt.SOFT]); o.push([(c.short_ != "" ? "     " : "\n") + "In addon.ini: ", SwlPadArt.FAINT], [c.own, SwlPadArt.SOFT]); tell(y0, c.title, o);
    }
    function draw(l:Object, e:Object, a:Object, on_:Boolean):Void {
        l.hot._visible = on_; var n:Boolean = e.kind == "n"; var key:Boolean = e.key != undefined; l.star._visible = key && SwlPadAddonData.changed(e); var does:Boolean = e.use || e.kind == "c"; l.go._visible = does; l.sw.mc._visible = !n && !does; l.slider._visible = n; l.val._visible = !does; l.val.textColor = on_ ? SwlPadArt.SOFT : SwlPadArt.FAINT; l.go._alpha = on_ ? 100 : 45;
        SwlPadArt.short(l.name, e.main ? a.name + " is switched on" : e.use ? "Use the recommended settings" : e.title, n ? SX - 30 : 380); l.name._width = n ? SX - 26 : 390;
        if (e.main) { l.val.text = word(a.r); l.val._width = 100; l.val._x = R - 150; l.val.textColor = a.r == 2 ? SwlPadArt.BAD : a.r == 3 ? SwlPadArt.COIN : l.val.textColor; turn(l.sw, a.r == 1 || a.r == 2); SwlPadArt.short(l.name, a.r == 1 ? a.name + " is switched on" : a.r == 0 ? a.name + " is switched off" : a.name, 300); return; } if (does) return;
        var v:Number = SwlPadAddonData.num(e); l.val.text = SwlPadAddonData.words(e, v); if (!n) { l.val._width = 40; l.val._x = R - 88; turn(l.sw, v != 0); return; }
        l.val.textColor = SwlPadArt.COIN; l.val._width = 58; l.val._x = R - 58; var f:Number = Math.max(0, Math.min(1, (v - e.low) / (e.high - e.low))); if (!(f >= 0)) f = 0; l.fill._xscale = SW * f; l.knob._x = SW * f; l.tick._x = SW * (Number(e.def) - e.low) / (e.high - e.low);
    }
    function tell(y:Number, title:String, parts:Array):Void { // the card: [text, colour] one after the other
        var tall:Number = END - y; info._y = y; if (tall != high) { high = tall; SwlPadArt.wipe(ground); SwlPadArt.group(ground, 0, 0, IW, tall); } var s:String = ""; for (var i:Number = 0; i < parts.length; i++) s += parts[i][0]; var k:String = y + title + s + SwlPadArt.grown; if (k == shown_) return; shown_ = k;
        SwlPadArt.words(name_, title); name_._height = 60; var at:Number = 9 + name_.textHeight + 9; body._y = at; body._height = tall - at - 8; SwlPadArt.words(body, s); body.textColor = SwlPadArt.SOFT; body.scroll = 1; var lines_:Number = body.maxscroll + body.bottomScroll - body.scroll; if (body.maxscroll > 1) { var one:Number = body.textHeight / lines_; body._height = Math.floor((tall - at - 12) / one) * one + 5; } // no half lines at the end
        var from_:Number = 0; for (var j:Number = 0; j < parts.length; j++) { var to:Number = from_ + parts[j][0].length; if (to > from_) { var f:TextFormat = new TextFormat(); f.color = parts[j][1]; body.setTextFormat(from_, to, f); } from_ = to; } slide._y = at; mark();
    }
    function mark():Void { var seen:Number = body.bottomScroll - body.scroll + 1; SwlPadArt.slide(slide, body.scroll - 1, seen, seen + body.maxscroll - 1, body._height); }
    function roll(d:Number):Boolean { if (!info._visible || !SwlPadScroll.field(body, d)) return false; mark(); return true; }
    function frame():Void { if (inside) data.frame(host.tick); }
}
