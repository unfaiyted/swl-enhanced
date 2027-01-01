// The settings of the small UI, for the mouse and for a controller while it is open (SwlPadSmallPad): what counts with mouse and keyboard, the addons, the hotbars, and a page for each addon. A click on the right side of a row changes it, the wheel scrolls.
// Beside the list stands a card, as in the large UI: about the row the pointer was on last, or that was clicked; before that, about the page. The class is let go with its texts, see SwlPadSmall.idle.
class SwlPadSmallPage {
    static var W:Number = 1040; static var H:Number = 560; static var RH:Number = 30; static var ROWS:Number = 14; static var TOP:Number = 82; static var IN:Number = 590; static var FLIP:Number = 430; // rows, how wide one is, and where its button begins
    static var IX:Number = 622; static var IW:Number = 404; static var IH:Number = 418; static var FASTEST:Number = 26; // the card; lines a second with the right stick
    static var STATES:Object = {recommended:"Recommended", nogain:"No gain found", untested:"Not tested enough yet", testing:"For measuring only"}; // as in the large UI
    static var VIEWS:Array = ["settings", "addons", "hotbars"]; static var TABS:Array = ["Settings", "Addons", "Hotbars"];
    var mc:MovieClip; var host:SwlPadSmall; var open:Boolean; var made:Boolean; var lines:Array; var bar:MovieClip; var shut_:MovieClip; var back_:MovieClip; var info:MovieClip; var name_:TextField; var body:TextField; var slide:MovieClip; var shown_:String; var part:Number; var rolled:Number; var note:TextField; var help:SwlPadHint; var top:Number; var over:Number; var wheel:Object; var view:String; var group:Number; var data:SwlPadSmallData; var state:Number; var tabs:Array; var tabRow:MovieClip; var tabsOf:String; var sure:String; var sureAt:Number; var said:String;
    function SwlPadSmallPage(m:MovieClip, h:SwlPadSmall) { mc = m; host = h; open = made = false; top = group = part = rolled = 0; over = -1; view = "settings"; tabsOf = sure = said = ""; tabs = []; mc._visible = false; var self:SwlPadSmallPage = this; data = new SwlPadSmallData(h, function():Void { if (self.group >= self.data.groups.length) self.group = 0; self.redraw(); }); }

    // ---- what there is ----
    function addon(id:String):Object { for (var i:Number = 0; i < host.addons.length; i++) if (host.addons[i].key == "Addons." + id) return host.addons[i]; return undefined; }
    static function nameOf(s:String):String { var i:Number = s.indexOf(":"); return i > 0 && i < 24 ? s.substr(0, i) : s; } // "Perf: how the game runs"
    function main(a:Object, row:Object):Object { row.key = a.key; row.kind = "b"; row.def = 0; row.runs = a.runs; return row; }
    function rows():Array { // [{key, name, about, kind, ...}]
        var o:Array = []; var i:Number; if (view == "settings") return host.settings(); if (view == "hotbars") return host.hotbarRows();
        if (view == "addons") { for (i = 0; i < host.addons.length; i++) if (host.addons[i].main) o.push(main(host.addons[i], {name:host.addons[i].title, open:host.addons[i].key.substr(7)})); if (!o.length) o.push({head:"No addons found. They go into swlpad\\addons in the game folder."}); return o; }
        if (group == 0) { o.push(main(addon(data.id), {name:nameOf(addon(data.id).title) + " is switched on"})); if (data.advises()) o.push({key:"use", kind:"do", name:"Use the recommended settings", word:"Use them"}); }
        if (!data.ready) o.push({head:"One moment..."}); return data.groups.length ? o.concat(data.groups[group].rows) : o;
    }

    // ---- the card beside the list: what it says, as [text, colour] one after the other ----
    static function add(o:Array, head:String, s:String):Void { if (s != undefined && s != "") o.push([(o.length ? "\n\n" : "") + head + "\n", SwlPadArt.FAINT], [s, SwlPadArt.SOFT]); }
    function advice():String { // is all as recommended? Nobody has to understand every switch
        if (!data.ready || !data.advises()) return ""; var n:Number = data.wanted().length; return n ? n + (n == 1 ? " setting differs" : " settings differ") + " from what is recommended. \"Use the recommended settings\" on the first page changes " + (n == 1 ? "it." : "them.") : "Everything is set as recommended already. You do not have to change anything here.";
    }
    function now(a:Object):String { var on_:Boolean = host.num(a.key, 0) != 0; return !on_ ? "Switched off." : a.runs == 3 ? "Kept off, because the game ended early twice in a row. A click turns it on again." : a.runs == 2 ? "Switched on, but stopped by an error. See swlpad.log in the game folder." : "Switched on."; }
    function commands(o:Array):Void { var C:Array = data.commands; if (!C.length) return; o.push(["\n\nIn the chat", SwlPadArt.FAINT]); for (var i:Number = 0; i < C.length; i++) o.push(["\n/" + C[i].name, SwlPadArt.COIN], [C[i].help == "" ? "" : "  " + C[i].help, SwlPadArt.SOFT]); }
    function page():Void { // no row chosen yet
        var o:Array = []; if (view == "addon") { var a:Object = addon(data.id); o.push([a.about == undefined ? "" : a.about, SwlPadArt.TEXT]); var s:String = advice(); if (s != "") o.push(["\n\n" + s, SwlPadArt.TEXT]); add(o, "Now", now(a)); add(o, "How this page works", "Point at a setting, or click it. This side then says what it is for, what you may notice and what was measured."); commands(o); tell(nameOf(a.title), o); return; }
        if (view == "addons") { o.push(["Addons are parts of SWL Enhanced that you switch on and off one by one. They also work with the game's own controls.", SwlPadArt.TEXT]); add(o, "How this page works", "Point at one, or click it, to read here what it does. A click on its name opens its settings."); tell("Addons", o); return; }
        if (view == "hotbars") { o.push([host.desk() ? "Your hotbars, on trial. What is in them has a window of its own; here is what counts for all of them." : "On trial: hotbars of ours for mouse and keyboard, beside the game's ability bar or instead of it. You can stop using them here at any time.", SwlPadArt.TEXT]); add(o, "Now", "You play " + host.playing() + "."); tell("Hotbars", o); return; }
        o.push(["You play " + host.playing() + ". The first line changes that. Below are the few settings of SWL Enhanced that count for mouse and keyboard.", SwlPadArt.TEXT]); add(o, "How this page works", "Point at a line, or click it, to read here what it does. The addons and the hotbars have pages of their own."); o.push(["\n\nIn the chat", SwlPadArt.FAINT], ["\n/padhelp", SwlPadArt.COIN], ["  lists all commands", SwlPadArt.SOFT]); add(o, "Version", host.values["About.version"]); tell("Settings", o);
    }
    static function word(e:Object, v:Number):String { return e.kind == "e" ? (e.names[v] == undefined ? e.names[e.def] : e.names[v]) : e.kind == "b" ? (v != 0 ? "On" : "Off") : v + (e.unit == undefined ? "" : e.unit); }
    function card(e:Object):Void { // about one row
        if (e == undefined || e.head != undefined) { page(); return; } var o:Array = []; var about:String = e.about == undefined ? "" : e.about;
        if (e.runs != undefined) { var a:Object = view == "addon" ? addon(data.id) : addon(e.open); o.push([a.about == undefined ? "An addon from the folder swlpad\\addons." : a.about, SwlPadArt.TEXT]); if (view == "addon" && advice() != "") o.push(["\n\n" + advice(), SwlPadArt.TEXT]); add(o, "Now", now(a)); if (view == "addon") commands(o); else add(o, "Its settings", "A click on the name opens them. They can also be set while the addon is off."); tell(nameOf(a.title), o); return; }
        if (e.kind == "do") { o.push(["The easy way: this sets everything as we play with it ourselves. After that you do not have to look at the single settings.", SwlPadArt.TEXT]); add(o, "Now", advice()); add(o, "Good to know", "You are asked before anything changes. What is a matter of taste stays as you have it. An update never changes your settings by itself."); tell("The recommended settings", o); return; }
        if (STATES[e.state] != undefined) o.push([STATES[e.state] + "\n\n", e.state == "recommended" ? SwlPadArt.GOOD : SwlPadArt.SOFT]); if (about != "") o.push([about, SwlPadArt.TEXT]); add(o, "What you may notice", e.notice); add(o, "What was measured", e.measured);
        if (e.kind == "c") add(o, "In the chat", "/" + e.def); else if (e.kind == "b" || e.kind == "n" || e.kind == "e") { o.push([(o.length ? "\n\n" : "") + "Default: ", SwlPadArt.FAINT], [word(e, Number(e.def)), SwlPadArt.SOFT]); if (e.wanted != undefined) o.push(["     Recommended: ", SwlPadArt.FAINT], [word(e, e.wanted), SwlPadArt.SOFT]); }
        if (e.short_ != undefined && e.short_ != "") o.push(["\nShort name: ", SwlPadArt.FAINT], [e.short_, SwlPadArt.SOFT], ["     In addon.ini: ", SwlPadArt.FAINT], [e.key.substr(e.key.lastIndexOf(".") + 1), SwlPadArt.SOFT]); tell(e.name, o);
    }
    function tell(title:String, parts:Array):Void { // writes it, if it is not there yet. Then it begins at the top
        var s:String = ""; for (var i:Number = 0; i < parts.length; i++) s += parts[i][0] = SwlPadHint.words(parts[i][0]); if (title + s == shown_) return; shown_ = title + s; name_.text = title; var y:Number = 9 + name_.textHeight + 9; var tall:Number = IH - y - 8; body._y = y; body._height = tall; body.text = s; body.scroll = 1;
        var f:TextFormat = new TextFormat(); var from:Number = 0; for (var k:Number = 0; k < parts.length; k++) { var to:Number = from + parts[k][0].length; if (to > from) { f.color = parts[k][1]; body.setTextFormat(from, to, f); } from = to; }
        if (body.maxscroll > 1) { var one:Number = body.textHeight / (body.maxscroll + body.bottomScroll - body.scroll); body._height = Math.floor((tall - 4) / one) * one + 5; } slide._y = y; mark(); // no half lines at the end
    }
    function mark():Void { var seen:Number = body.bottomScroll - body.scroll + 1; SwlPadArt.slide(slide, body.scroll - 1, seen, seen + body.maxscroll - 1, body._height); }
    function read(d:Number):Void { var to:Number = Math.max(1, Math.min(body.maxscroll, body.scroll + d)); if (to != body.scroll) { body.scroll = to; mark(); } }
    function stick():Void { // the right stick reads on, as in the large UI
        var t:Number = getTimer(); var dt:Number = Math.min(.1, (t - rolled) / 1000); rolled = t; var z:String = host.pad.sticks; if (!host.pad.mine || z.length != 9) return; var v:Number = (10 - parseInt(z.substr(6, 2), 10)) / 10; if (!(Math.abs(v) >= .1)) { part = 0; return; }
        if (part == 0) part = v > 0 ? 1 : -1; else part += v * Math.abs(v) * FASTEST * dt; var n:Number = part > 0 ? Math.floor(part) : Math.ceil(part); if (n == 0) return; part -= n; if (part == 0) part = n > 0 ? .001 : -.001; read(n);
    }

    // ---- building ----
    function make():Void {
        made = true; SwlPadArt.panel(mc, W, H, "Settings"); lines = []; var self:SwlPadSmallPage = this; var ground:MovieClip = SwlPadArt.clip(mc, "ground"); SwlPadArt.target(ground, 0, 0, W, H); ground.useHandCursor = false; ground.onPress = function() {}; // a click beside a row does not reach the game
        for (var i:Number = 0; i < ROWS; i++) { var m:MovieClip = SwlPadArt.clip(mc, "row" + i); m._x = 14; m._y = TOP + i * RH; var hot:MovieClip = SwlPadArt.clip(m, "hot"); SwlPadArt.chosen(hot, 0, 0, IN, RH - 2, 60); hot._visible = false; var hit:MovieClip = SwlPadArt.clip(m, "hit"); SwlPadArt.target(hit, 0, 0, IN, RH);
            lines.push({mc:m, hot:hot, hit:hit, name:SwlPadArt.text(m, "name", 12, 4, FLIP - 20, 14, "left", false, SwlPadArt.TEXT), more_:key(m, "open", FLIP - 98, 92, "Settings", i, 9), less:key(m, "less", FLIP, 24, "-", i, -1), val:SwlPadArt.text(m, "val", FLIP + 26, 4, 104, 14, "center", false, SwlPadArt.COIN), more:key(m, "more", FLIP + 132, 24, "+", i, 1), flip:key(m, "flip", FLIP, 156, "", i, 0)}); over_(hit, i); }
        bar = SwlPadArt.scroller(mc, "bar", 14 + IN + 5, TOP, ROWS * RH - 2); info = SwlPadArt.clip(mc, "info"); info._x = IX; info._y = TOP; SwlPadArt.group(SwlPadArt.clip(info, "ground"), 0, 0, IW, IH); name_ = SwlPadArt.text(info, "name", 14, 9, IW - 28, 16, "left", true, SwlPadArt.TEXT); body = SwlPadArt.text(info, "body", 14, 36, IW - 34, 14, "left", false, SwlPadArt.SOFT); name_.multiline = name_.wordWrap = body.multiline = body.wordWrap = true; name_._height = 60; body["mouseWheelEnabled"] = false; slide = SwlPadArt.scroller(info, "slide", IW - 11, 36, 100);
        note = SwlPadArt.text(mc, "note", 22, TOP + ROWS * RH + 5, W - 44, 13, "left", false, SwlPadArt.SOFT); help = new SwlPadHint(mc, "help", 22, H - 27, W - 44, 13, "left", false, SwlPadArt.SOFT);
        shut_ = SwlPadArt.button(mc, "shut", W - 88, 8, 74, 25, "Close"); press_(shut_, function() { self.shut(); }); back_ = SwlPadArt.button(mc, "back", W - 170, 8, 74, 25, "Back"); press_(back_, function() { self.back(); });
        wheel = {onMouseWheel:function(d) { if (!self.open || !self.mc.hitTest(_root._xmouse, _root._ymouse, false)) return; if (self.info.hitTest(_root._xmouse, _root._ymouse, false)) self.read(d > 0 ? -2 : 2); else self.roll(d > 0 ? -2 : 2); }};
    }
    function key(m:MovieClip, n:String, x:Number, w:Number, label:String, i:Number, d:Number):MovieClip { var b:MovieClip = SwlPadArt.button(m, n, x, 1, w, RH - 4, label); var self:SwlPadSmallPage = this; press_(b, function() { self.turn(i, d); }); b.i = i; return b; }
    function press_(b:MovieClip, f:Function):Void { var self:SwlPadSmallPage = this; b.onPress = f; b.onRollOver = function() { SwlPadArt.lit(b, true); if (b.i != undefined) self.at(b.i); }; b.onRollOut = b.onReleaseOutside = b.onDragOut = function() { SwlPadArt.lit(b, false); }; }
    function over_(m:MovieClip, i:Number):Void { var self:SwlPadSmallPage = this; m.onRollOver = function() { self.at(i); }; m.onPress = function() { var e:Object = self.rows()[self.top + i]; if (SwlPadSmallPage.whole(e)) self.turn(i, e.open != undefined ? 9 : 0); else self.at(i); }; }
    static function whole(e:Object):Boolean { return e.open != undefined || e.kind == "b" || e.kind == "e" || e.kind == "go"; } // its words do the same as its button. Not numbers, which go two ways, and not what is asked twice
    function strip(L:Array, now:Number):Void { // the tabs: settings and addons, or the groups of one addon. Made anew for others
        var s:String = L.join("|"); var i:Number; if (s != tabsOf) { tabsOf = s; if (tabRow != undefined) tabRow.removeMovieClip(); tabRow = undefined; tabs = []; if (L.length > 1) { tabRow = SwlPadArt.clip(mc, "tabrow"); var w:Number = Math.min(150, (W - 28) / L.length); SwlPadArt.box(SwlPadArt.clip(tabRow, "base"), 14, 71, W - 28, 1, 0, SwlPadArt.RULE, 100); for (i = 0; i < L.length; i++) tabs.push(tabOf(i, 14 + i * w, w - 4, L[i])); } }
        for (i = 0; i < tabs.length; i++) SwlPadArt.lit(tabs[i], i == now);
    }
    function tabOf(i:Number, x:Number, w:Number, label:String):MovieClip { var t:MovieClip = SwlPadArt.tab(tabRow, "tab" + i, x, 46, w, label); SwlPadArt.short(t.t, label); var self:SwlPadSmallPage = this; t.onPress = function() { self.turnTo(i); }; return t; }

    // ---- moving about ----
    function go(v:String, id:String):Void { view = v; top = group = 0; over = open && host.pad.used ? 0 : -1; sure = said = ""; if (v == "addon") { state = addon(id).runs; data.open(id); } redraw(); }
    function turnTo(i:Number):Void { if (view != "addon") { go(VIEWS[i]); return; } if (i < 0 || i >= data.groups.length) return; group = i; top = 0; over = -1; sure = said = ""; redraw(); }
    function at_():Number { return view == "addons" ? 1 : view == "hotbars" ? 2 : 0; }
    function deep():Boolean { return view == "addon"; }
    function back():Void { go("addons"); }
    function at(i:Number):Void { if (i != over) said = ""; over = i; var e:Object = rows()[top + i]; for (var k:Number = 0; k < ROWS; k++) lines[k].hot._visible = k == i && e != undefined && e.head == undefined; card(e); say(e); }
    function say(e:Object):Void { // the line below: what was done, or what is asked
        var ask:Boolean = said == "" && e != undefined && sure == e.key && sure != ""; var n:Number = ask && e.kind == "do" ? data.wanted().length : 0; note.textColor = said != "" ? SwlPadArt.GOOD : ask ? SwlPadArt.COIN : SwlPadArt.SOFT;
        SwlPadArt.label(note, said != "" ? said : ask ? (host.pad.used ? SwlPadHint.words("Press {Cross} again: ") : "Click \"Again: yes\": ") + (n ? "changes " + n + (n == 1 ? " setting" : " settings") : e.name) : over < 0 ? "Point at a line: the right side says what it does." + (view == "addons" ? "" : " A click on the words of an On or Off changes it, too.") : view == "addon" && host.num("Addons." + data.id, 0) == 0 ? nameOf(addon(data.id).title) + " is switched off, so its settings do nothing yet." : "");
    }
    function roll(d:Number):Void { var n:Number = Math.max(0, Math.min(rows().length - ROWS, top + d)); if (n != top) { top = n; said = ""; redraw(); } }
    function press(b:Number):Void { // of a controller, as in the large UI
        var P:Object = SwlPadSmallPad; var L:Array = rows(); if (b == P.L1 || b == P.R1) { var n:Number = tabs.length; if (n) turnTo(((view == "addon" ? group : at_()) + (b == P.L1 ? n - 1 : 1)) % n); }
        else if (b == P.UP || b == P.DOWN || over < 0) { var d:Number = b == P.UP ? -1 : 1; var i:Number = over < 0 ? (d < 0 ? L.length : -1) : top + over; do { i += d; } while (L[i].head != undefined); if (i >= 0 && i < L.length) { said = sure = ""; if (i < top) top = i; if (i >= top + ROWS) top = i - ROWS + 1; over = i - top; } }
        else { var e:Object = L[top + over]; if (b == P.CROSS) turn(over, e.open != undefined ? 9 : 0); else if (b == P.LEFT || b == P.RIGHT) { var to:Number = b == P.RIGHT ? 1 : -1; if (e.kind == "n" || e.kind == "e" || (e.kind == "b" && (value(e) != 0) != (to > 0))) turn(over, to); } } redraw();
    }
    function value(e:Object):Number { return view == "addon" && e.runs == undefined ? data.num(e) : host.num(e.key, e.now != undefined ? e.now : e.def); }
    function certain(k:String):Boolean { if (sure == k && getTimer() - sureAt > 350) { sure = ""; return true; } if (sure != k) { sure = k; sureAt = getTimer(); } return false; } // asked twice
    function turn(i:Number, d:Number):Void {
        var e:Object = rows()[top + i]; if (e == undefined || e.head != undefined) return; if (sure != e.key) sure = ""; said = ""; over = i; if (d == 9) { if (e.open != undefined) go("addon", e.open); return; } if (e.kind == "go") { e.go(); return; }
        if (e.kind == "do") { if (!data.wanted().length) said = "Everything is set as recommended already."; else if (certain("use")) { var n:Number = data.recommend(); said = "Done: " + n + (n == 1 ? " setting changed." : " settings changed."); } redraw(); return; } if (e.kind == "c") { if (certain(e.key)) said = data.does(e) ? "Asked for. The answer is in the chat." : nameOf(addon(data.id).title) + " has to be switched on and running for this."; redraw(); return; }
        var v:Number = value(e); if (e.runs == 3 && v != 0) { host.turnOn(e.key); return; } if (e.kind == "e") { var c:Number = e.names.length; v = (v + (d < 0 ? c - 1 : 1)) % c; } else if (e.kind != "b") { if (d == 0) return; v = Math.max(e.low, Math.min(e.high, Math.round((v + d * e.step) * 100) / 100)); } else v = v != 0 ? 0 : 1; if (view == "addon" && e.runs == undefined) data.put(e, v); else host.change(e.key, String(v));
    }
    function show(v:String):Void { // one of VIEWS
        if (!made) make(); go(v); if (open) return; open = true; mc._visible = true; SwlPadArt.place(mc, W, H); _global.Mouse.addListener(wheel); host.pad.take(this); redraw();
    }
    function fits():Void { // another size, or another screen. What the pointer is on stays under it, so that "+" can be clicked again
        if (!open) return; var x:Number = mc._xmouse; var y:Number = mc._ymouse; SwlPadArt.fit(mc, W, H); shown_ = undefined; if (host.pad.used || x < 0 || y < 0 || x > W || y > H) return; var v:Object = Stage["visibleRect"]; var k:Number = mc._xscale / 100;
        mc._x = Math.max(v.x + SwlPadArt.EDGE, Math.min(v.x + v.width - SwlPadArt.EDGE - W * k, mc._x + (mc._xmouse - x) * k)); mc._y = Math.max(v.y + SwlPadArt.EDGE, Math.min(v.y + v.height - SwlPadArt.EDGE - H * k, mc._y + (mc._ymouse - y) * k));
    }
    function shut():Void { if (!open) return; open = false; mc._visible = false; data.waits = false; _global.Mouse.removeListener(wheel); host.pad.let(this); }
    function config():Void { if (!open) return; if (view == "addon") { var a:Object = addon(data.id); if (a == undefined) { go("addons"); return; } if (a.runs != state) { state = a.runs; data.open(data.id); } } redraw(); } // the settings have come anew. An addon that has started has commands now
    function redraw():Void {
        if (!open) return; var L:Array = rows(); var i:Number; var N:Array = TABS; if (view == "addon") { N = []; for (i = 0; i < data.groups.length; i++) N.push(data.groups[i].name); } strip(N, view == "addon" ? group : at_()); SwlPadArt.label(mc["head"], view == "addon" ? "Addons:  " + nameOf(addon(data.id).title) : "Settings, for mouse and keyboard"); back_._visible = view == "addon";
        if (top > L.length - ROWS) top = Math.max(0, L.length - ROWS); SwlPadArt.slide(bar, top, ROWS, L.length, ROWS * RH - 2);
        for (i = 0; i < ROWS; i++) { var l:Object = lines[i]; var e:Object = L[top + i]; l.mc._visible = e != undefined; if (e == undefined) continue; l.hit.useHandCursor = whole(e); var n:Boolean = e.kind == "n"; var h:Boolean = e.head != undefined; var v:Number = value(e); l.less._visible = l.more._visible = l.val._visible = n; l.flip._visible = !h && !n; l.more_._visible = e.open != undefined;
            l.name.textColor = h ? SwlPadArt.FAINT : SwlPadArt.TEXT; SwlPadArt.short(l.name, h ? e.head : e.runs != undefined && view == "addon" && v == 0 ? nameOf(addon(data.id).title) + " is switched off" : e.name, (l.name._width = (h ? IN : e.open != undefined ? FLIP - 98 : FLIP) - 18) - 6); if (n) { SwlPadArt.label(l.val, v + (e.unit == undefined ? "" : e.unit)); continue; } if (h) continue;
            var acts:Boolean = e.kind == "go" || e.kind == "do" || e.kind == "c"; SwlPadArt.label(l.flip.t, acts ? (sure == e.key ? "Again: yes" : e.kind == "c" ? "Do it" : e.word) : e.runs == 3 && v != 0 ? "Kept off, turn on" : e.kind == "e" ? word(e, v) : v != 0 ? "On" : "Off"); l.flip.t.textColor = acts ? (sure == e.key ? SwlPadArt.COIN : SwlPadArt.TEXT) : v != 0 ? SwlPadArt.GOOD : SwlPadArt.FAINT; }
        if (over >= 0) at(over); else { for (i = 0; i < ROWS; i++) lines[i].hot._visible = false; page(); say(); }
        help.text = !host.pad.used ? "" : (view == "addons" ? "Cross: open     Left / Right: off or on" : "Left / Right: change     Cross: choose") + (tabs.length ? "     L1 / R1: page" : "") + (body.maxscroll > 1 ? "     Right stick: read on" : "") + (view == "addon" ? "     Circle: back" : "     Circle: close");
    }
    function frame():Void { data.frame(); stick(); }
}
