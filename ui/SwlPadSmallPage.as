// The settings of the small UI, for the mouse and for a controller while it is open (SwlPadSmallPad): what still counts with the game's own controls, the addons, and a page for each addon. A click on the right side of a row changes it, the wheel scrolls.
class SwlPadSmallPage {
    static var W:Number = 720; static var RH:Number = 30; static var ROWS:Number = 12; static var TOP:Number = 82; static var IN:Number = 692; static var H:Number = 554;
    var mc:MovieClip; var host:SwlPadSmall; var open:Boolean; var made:Boolean; var lines:Array; var bar:MovieClip; var shut_:MovieClip; var back_:MovieClip; var about:TextField; var help:SwlPadHint; var top:Number; var over:Number; var wheel:Object; var view:String; var group:Number; var data:SwlPadSmallData; var state:Number; var tabs:Array; var tabRow:MovieClip; var tabsOf:String; var sure:String; var sureAt:Number; var said:String;
    function SwlPadSmallPage(m:MovieClip, h:SwlPadSmall) { mc = m; host = h; open = made = false; top = group = 0; over = -1; view = "settings"; tabsOf = sure = said = ""; tabs = []; mc._visible = false; var self:SwlPadSmallPage = this; data = new SwlPadSmallData(h, function():Void { if (self.group >= self.data.groups.length) self.group = 0; self.redraw(); }); }

    // ---- what there is ----
    function addon(id:String):Object { for (var i:Number = 0; i < host.addons.length; i++) if (host.addons[i].key == "Addons." + id) return host.addons[i]; return undefined; }
    static function nameOf(s:String):String { var i:Number = s.indexOf(":"); return i > 0 && i < 24 ? s.substr(0, i) : s; } // "Perf: how the game runs"
    function main(a:Object, row:Object):Object {
        var on_:Boolean = host.num(a.key, 0) != 0; row.key = a.key; row.kind = "b"; row.def = 0; row.runs = a.runs; row.about = a.runs == 3 && on_ ? "Kept off because the game ended early twice in a row. A click turns it on again." : a.runs == 2 && on_ ? "Stopped by an error. See swlpad.log in the game folder." : a.about == undefined ? "An addon from the folder swlpad\\addons." : a.about; return row;
    }
    function rows():Array { // [{key, name, about, kind, ...}]
        var o:Array = []; var i:Number; if (view == "settings") return host.settings();
        if (view == "addons") { for (i = 0; i < host.addons.length; i++) if (host.addons[i].main) o.push(main(host.addons[i], {name:host.addons[i].title, open:host.addons[i].key.substr(7)})); if (!o.length) o.push({head:"No addons found. They go into swlpad\\addons in the game folder."}); return o; }
        if (group == 0) { o.push(main(addon(data.id), {name:nameOf(addon(data.id).title) + " is switched on"})); if (data.advises()) { var n:Number = data.wanted().length; o.push({key:"use", kind:"do", name:"Use the recommended settings", word:"Use them", about:n ? n + (n == 1 ? " setting differs" : " settings differ") + " from what we play with ourselves. What is a matter of taste stays as you have it." : "Everything is set as recommended."}); } }
        if (!data.ready) o.push({head:"One moment..."}); return data.groups.length ? o.concat(data.groups[group].rows) : o;
    }
    function text(e:Object):String {
        if (e == undefined || e.head != undefined) return ""; var s:String = e.about == undefined ? "" : e.about; if (view != "addon" || e.runs != undefined || e.kind == "do") return s;
        var word:Function = function(v:Number):String { return e.kind == "b" ? (v != 0 ? "on" : "off") : String(v); }; return (e.kind == "c" ? "" : "Default: " + word(Number(e.def)) + (e.wanted != undefined ? "     Recommended: " + word(e.wanted) : "") + "\n") + s + (e.notice == "" ? "" : " " + e.notice);
    }

    // ---- building ----
    function make():Void {
        made = true; SwlPadArt.panel(mc, W, H, "Settings"); lines = []; var self:SwlPadSmallPage = this; var ground:MovieClip = SwlPadArt.clip(mc, "ground"); SwlPadSmallButton.hit(ground, 0, 0, W, H); ground.useHandCursor = false; ground.onPress = function() {}; // a click beside a row does not reach the game
        for (var i:Number = 0; i < ROWS; i++) { var m:MovieClip = SwlPadArt.clip(mc, "row" + i); m._x = 14; m._y = TOP + i * RH; var hot:MovieClip = SwlPadArt.clip(m, "hot"); SwlPadArt.chosen(hot, 0, 0, IN, RH - 2, 60); hot._visible = false; var hit:MovieClip = SwlPadArt.clip(m, "hit"); SwlPadSmallButton.hit(hit, 0, 0, IN, RH - 2);
            lines.push({mc:m, hot:hot, name:SwlPadArt.text(m, "name", 12, 4, 420, 14, "left", false, SwlPadArt.TEXT), more_:key(m, "open", 432, 90, "Settings", i, 9), less:key(m, "less", 532, 24, "-", i, -1), val:SwlPadArt.text(m, "val", 558, 4, 104, 14, "center", false, SwlPadArt.COIN), more:key(m, "more", 664, 24, "+", i, 1), flip:key(m, "flip", 532, 156, "", i, 0)}); over_(hit, i); }
        bar = SwlPadArt.scroller(mc, "bar", W - 12, TOP, ROWS * RH); about = SwlPadArt.text(mc, "about", 22, TOP + ROWS * RH + 6, W - 44, 13, "left", false, SwlPadArt.SOFT); about.multiline = about.wordWrap = true; about._height = 78; help = new SwlPadHint(mc, "help", 22, H - 27, W - 44, 13, "left", false, SwlPadArt.SOFT);
        shut_ = SwlPadArt.button(mc, "shut", W - 88, 8, 74, 25, "Close"); press_(shut_, function() { self.shut(); }); back_ = SwlPadArt.button(mc, "back", W - 170, 8, 74, 25, "Back"); press_(back_, function() { self.back(); });
        wheel = {onMouseWheel:function(d) { if (self.open && self.mc.hitTest(_root._xmouse, _root._ymouse, false)) self.roll(d > 0 ? -2 : 2); }};
    }
    function key(m:MovieClip, n:String, x:Number, w:Number, label:String, i:Number, d:Number):MovieClip { var b:MovieClip = SwlPadArt.button(m, n, x, 1, w, RH - 4, label); var self:SwlPadSmallPage = this; press_(b, function() { self.turn(i, d); }); b.i = i; return b; }
    function press_(b:MovieClip, f:Function):Void { var self:SwlPadSmallPage = this; b.onPress = f; b.onRollOver = function() { SwlPadArt.lit(b, true); if (b.i != undefined) self.at(b.i); }; b.onRollOut = b.onReleaseOutside = b.onDragOut = function() { SwlPadArt.lit(b, false); }; }
    function over_(m:MovieClip, i:Number):Void { var self:SwlPadSmallPage = this; m.useHandCursor = false; m.onRollOver = function() { self.at(i); }; m.onPress = function() { if (self.rows()[self.top + i].open != undefined) self.turn(i, 9); }; }
    function strip(L:Array, now:Number):Void { // the tabs: settings and addons, or the groups of one addon. Made anew for others
        var s:String = L.join("|"); var i:Number; if (s != tabsOf) { tabsOf = s; if (tabRow != undefined) tabRow.removeMovieClip(); tabRow = undefined; tabs = []; if (L.length > 1) { tabRow = SwlPadArt.clip(mc, "tabrow"); var w:Number = Math.min(150, (W - 28) / L.length); SwlPadArt.box(SwlPadArt.clip(tabRow, "base"), 14, 71, W - 28, 1, 0, SwlPadArt.RULE, 100); for (i = 0; i < L.length; i++) tabs.push(tabOf(i, 14 + i * w, w - 4, L[i])); } }
        for (i = 0; i < tabs.length; i++) SwlPadArt.lit(tabs[i], i == now);
    }
    function tabOf(i:Number, x:Number, w:Number, label:String):MovieClip { var t:MovieClip = SwlPadArt.tab(tabRow, "tab" + i, x, 46, w, label); SwlPadArt.short(t.t, label); var self:SwlPadSmallPage = this; t.onPress = function() { self.turnTo(i); }; return t; }

    // ---- moving about ----
    function go(v:String, id:String):Void { view = v; top = group = 0; over = open && host.pad.used ? 0 : -1; sure = said = ""; if (v == "addon") { state = addon(id).runs; data.open(id); } redraw(); }
    function turnTo(i:Number):Void { if (view != "addon") { go(i ? "addons" : "settings"); return; } if (i < 0 || i >= data.groups.length) return; group = i; top = 0; over = -1; sure = said = ""; redraw(); }
    function deep():Boolean { return view == "addon"; }
    function back():Void { go("addons"); }
    function at(i:Number):Void { over = i; var e:Object = rows()[top + i]; for (var k:Number = 0; k < ROWS; k++) lines[k].hot._visible = k == i && e != undefined && e.head == undefined; about.text = said != "" ? said : text(e); }
    function roll(d:Number):Void { var n:Number = Math.max(0, Math.min(rows().length - ROWS, top + d)); if (n != top) { top = n; said = ""; redraw(); } }
    function press(b:Number):Void { // of a controller, as in the large UI
        var P:Object = SwlPadSmallPad; var L:Array = rows(); if (b == P.L1 || b == P.R1) { var n:Number = tabs.length; if (n) turnTo(((view == "addon" ? group : view == "addons" ? 1 : 0) + (b == P.L1 ? n - 1 : 1)) % n); }
        else if (b == P.UP || b == P.DOWN || over < 0) { var d:Number = b == P.UP ? -1 : 1; var i:Number = over < 0 ? (d < 0 ? L.length : -1) : top + over; do { i += d; } while (L[i].head != undefined); if (i >= 0 && i < L.length) { said = sure = ""; if (i < top) top = i; if (i >= top + ROWS) top = i - ROWS + 1; over = i - top; } }
        else { var e:Object = L[top + over]; if (b == P.CROSS) turn(over, e.open != undefined ? 9 : 0); else if (b == P.LEFT || b == P.RIGHT) { var to:Number = b == P.RIGHT ? 1 : -1; if (e.kind == "n" || (e.kind == "b" && (value(e) != 0) != (to > 0))) turn(over, to); } } redraw();
    }
    function value(e:Object):Number { return view == "addon" && e.runs == undefined ? data.num(e) : host.num(e.key, e.def); }
    function certain(k:String):Boolean { if (sure == k && getTimer() - sureAt > 350) { sure = ""; return true; } if (sure != k) { sure = k; sureAt = getTimer(); } return false; } // asked twice
    function turn(i:Number, d:Number):Void {
        var e:Object = rows()[top + i]; if (e == undefined || e.head != undefined) return; if (sure != e.key) sure = ""; said = ""; over = i; if (d == 9) { if (e.open != undefined) go("addon", e.open); return; } if (e.kind == "go") { e.go(); return; }
        if (e.kind == "do") { if (!data.wanted().length) said = "Everything is set as recommended already."; else if (certain("use")) { var n:Number = data.recommend(); said = "Done: " + n + (n == 1 ? " setting changed." : " settings changed."); } redraw(); return; } if (e.kind == "c") { if (certain(e.key)) said = data.does(e) ? "Asked for. The answer is in the chat." : "The addon has to be switched on and running for this."; redraw(); return; }
        var v:Number = value(e); if (e.runs == 3 && v != 0) { host.turnOn(e.key); return; } if (e.kind != "b") { if (d == 0) return; v = Math.max(e.low, Math.min(e.high, Math.round((v + d * e.step) * 100) / 100)); } else v = v != 0 ? 0 : 1; if (view == "addon" && e.runs == undefined) data.put(e, v); else host.change(e.key, String(v));
    }
    function show(v:String):Void { // "settings" or "addons"
        if (!made) make(); go(v); if (open) return; open = true; mc._visible = true; SwlPadArt.place(mc, W, H); _global.Mouse.addListener(wheel); host.pad.take(this); redraw();
    }
    function shut():Void { if (!open) return; open = false; mc._visible = false; data.waits = false; _global.Mouse.removeListener(wheel); host.pad.let(this); }
    function config():Void { if (!open) return; if (view == "addon") { var a:Object = addon(data.id); if (a == undefined) { go("addons"); return; } if (a.runs != state) { state = a.runs; data.open(data.id); } } redraw(); } // the settings have come anew. An addon that has started has commands now
    function redraw():Void {
        if (!open) return; var L:Array = rows(); var i:Number; var N:Array = ["Settings", "Addons"]; if (view == "addon") { N = []; for (i = 0; i < data.groups.length; i++) N.push(data.groups[i].name); } strip(N, view == "addon" ? group : view == "addons" ? 1 : 0); SwlPadArt.label(mc["head"], view == "addon" ? "Addons:  " + nameOf(addon(data.id).title) : "Settings, with the game's own controls"); back_._visible = view == "addon";
        if (top > L.length - ROWS) top = Math.max(0, L.length - ROWS); SwlPadArt.slide(bar, top, ROWS, L.length, ROWS * RH);
        for (i = 0; i < ROWS; i++) { var l:Object = lines[i]; var e:Object = L[top + i]; l.mc._visible = e != undefined; if (e == undefined) continue; var n:Boolean = e.kind == "n"; var h:Boolean = e.head != undefined; var v:Number = value(e); l.less._visible = l.more._visible = l.val._visible = n; l.flip._visible = !h && !n; l.more_._visible = e.open != undefined;
            l.name.textColor = h ? SwlPadArt.FAINT : SwlPadArt.TEXT; SwlPadArt.short(l.name, h ? e.head : e.runs != undefined && view == "addon" && v == 0 ? nameOf(addon(data.id).title) + " is switched off" : e.name, h ? 600 : e.open != undefined ? 410 : 505); l.name._width = h ? 610 : e.open != undefined ? 418 : 512; if (n) { l.val.text = String(v); continue; } if (h) continue;
            var acts:Boolean = e.kind == "go" || e.kind == "do" || e.kind == "c"; l.flip.t.text = acts ? (sure == e.key ? "Again: yes" : e.kind == "c" ? "Do it" : e.word) : e.runs == 3 && v != 0 ? "Kept off, turn on" : v != 0 ? "On" : "Off"; l.flip.t.textColor = acts ? (sure == e.key ? SwlPadArt.COIN : SwlPadArt.TEXT) : v != 0 ? SwlPadArt.GOOD : SwlPadArt.FAINT; }
        help.text = !host.pad.used ? "" : (view == "addons" ? "Cross: open     Left / Right: off or on" : "Left / Right: change     Cross: choose") + (tabs.length ? "     L1 / R1: page" : "") + (view == "addon" ? "     Circle: back" : "     Circle: close"); if (over >= 0) at(over); else about.text = "Point at a line to read what it does. Commands: /padhelp" + (host.values["About.version"] == undefined ? "" : "     Version " + host.values["About.version"]);
    }
    function frame():Void { data.frame(); }
}
