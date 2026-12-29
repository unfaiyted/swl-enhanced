// The settings of the small UI: one window for the mouse, with what still counts without a controller. A click on the right side of a row changes it, the wheel scrolls.
import com.GameInterface.Game.CharacterBase;
class SwlPadSmallPage {
    static var W:Number = 600; static var RH:Number = 30; static var ROWS:Number = 13; static var TOP:Number = 50; static var R:Number = 566;
    var mc:MovieClip; var host:SwlPadSmall; var open:Boolean; var made:Boolean; var lines:Array; var bar:MovieClip; var shut:MovieClip; var about:TextField; var top:Number; var over:Number; var aimed:Boolean; var node:Object; var wheel:Object;
    function SwlPadSmallPage(m:MovieClip, h:SwlPadSmall) { mc = m; host = h; open = made = aimed = false; top = 0; over = -1; mc._visible = false; }

    function rows():Array { // [{key, name, about, kind, ...}]
        var o:Array = [{key:"mode", name:"Controls: the game's own", about:"Switches to the controller: our hotbar, windows, chat and quest list, and the buttons of the pad. Your own settings of the game are noted before, and come back when you switch again.", kind:"go", word:"Use a controller"},
            {key:"Settings.Notices", name:"Say when something was updated", about:"A line at the top of the screen when the core or an addon was updated.", kind:"b", def:1}, {key:"Settings.SmoothUI", name:"Less stutter: clean up while standing still", about:"The game regularly cleans up the memory of its windows, and stands still for a moment while it does. This waits until you do nothing.", kind:"b", def:1}, {head:"Addons, found in swlpad\\addons"}];
        var shown:Boolean = false; for (var i:Number = 0; i < host.addons.length; i++) { var a:Object = host.addons[i]; if (a.main) shown = host.num(a.key, 0) != 0; else if (!shown) continue; // what belongs to an addon only while that is on
            o.push({key:a.key, name:(a.main ? "" : "      ") + a.title, runs:a.runs, about:a.main ? (a.runs == 3 && shown ? "Kept off because the game ended early twice in a row. A click turns it on again." : a.runs == 2 && shown ? "Stopped by an error. See swlpad.log in the game folder." : a.about == undefined ? "An addon from the folder swlpad\\addons." : a.about) : "Belongs to the addon above. Default: " + (a.kind == "b" ? (a.def ? "on" : "off") : a.def), kind:a.kind, def:a.def, low:a.low, high:a.high, step:a.step}); }
        return o;
    }
    function make():Void {
        made = true; var H:Number = TOP + ROWS * RH + 62; SwlPadArt.panel(mc, W, H, "Settings, without the controller"); lines = []; var self:SwlPadSmallPage = this; var ground:MovieClip = mc.createEmptyMovieClip("ground", mc.getNextHighestDepth()); SwlPadArt.path(ground, 0, 0, W, H, 0); ground.beginFill(0, 0); SwlPadArt.path(ground, 0, 0, W, H, 0); ground.endFill(); ground.useHandCursor = false; ground.onPress = function() {}; // a click beside a row does not reach the game
        for (var i:Number = 0; i < ROWS; i++) { var m:MovieClip = SwlPadArt.clip(mc, "row" + i); m._x = 14; m._y = TOP + i * RH; var hot:MovieClip = SwlPadArt.clip(m, "hot"); SwlPadArt.chosen(hot, 0, 0, W - 28, RH - 2, 60); hot._visible = false; var hit:MovieClip = SwlPadArt.clip(m, "hit"); hit.beginFill(0, 0); SwlPadArt.path(hit, 0, 0, W - 28, RH - 2, 0); hit.endFill();
            var l:Object = {mc:m, hot:hot, name:SwlPadArt.text(m, "name", 12, 4, 380, 14, "left", false, SwlPadArt.TEXT), less:key(m, "less", 396, 24, "-", i, -1), val:SwlPadArt.text(m, "val", 422, 4, 104, 14, "center", false, SwlPadArt.COIN), more:key(m, "more", 528, 24, "+", i, 1), flip:key(m, "flip", 396, 156, "", i, 0)}; lines.push(l); over_(hit, i); }
        bar = SwlPadArt.scroller(mc, "bar", W - 12, TOP, ROWS * RH); about = SwlPadArt.text(mc, "about", 22, TOP + ROWS * RH + 8, W - 44, 13, "left", false, SwlPadArt.SOFT); about.multiline = about.wordWrap = true; about._height = 50;
        shut = SwlPadArt.button(mc, "shut", W - 88, 8, 74, 25, "Close"); press(shut, function() { self.show(false); });
        wheel = {onMouseWheel:function(d) { if (self.open && self.mc.hitTest(_root._xmouse, _root._ymouse, false)) self.roll(d > 0 ? -2 : 2); }};
    }
    function key(m:MovieClip, n:String, x:Number, w:Number, label:String, i:Number, d:Number):MovieClip { var b:MovieClip = SwlPadArt.button(m, n, x, 1, w, RH - 4, label); var self:SwlPadSmallPage = this; press(b, function() { self.turn(i, d); }); b.i = i; return b; }
    function press(b:MovieClip, f:Function):Void { var self:SwlPadSmallPage = this; b.onPress = f; b.onRollOver = function() { SwlPadArt.lit(b, true); if (b.i != undefined) self.at(b.i); }; b.onRollOut = b.onReleaseOutside = b.onDragOut = function() { SwlPadArt.lit(b, false); }; }
    function over_(m:MovieClip, i:Number):Void { var self:SwlPadSmallPage = this; m.useHandCursor = false; m.onRollOver = function() { self.at(i); }; m.onPress = function() {}; }
    function at(i:Number):Void { over = i; var e:Object = rows()[top + i]; for (var k:Number = 0; k < ROWS; k++) lines[k].hot._visible = k == i && e != undefined && e.head == undefined; about.text = e.about == undefined ? "" : e.about; }
    function roll(d:Number):Void { var n:Number = Math.max(0, Math.min(rows().length - ROWS, top + d)); if (n != top) { top = n; redraw(); } }
    function turn(i:Number, d:Number):Void {
        var e:Object = rows()[top + i]; if (e == undefined) return; if (e.kind == "go") { host.controller(); return; } var v:Number = host.num(e.key, e.def);
        if (e.runs == 3 && v != 0) { host.turnOn(e.key); return; } if (e.kind == "b") { host.change(e.key, v != 0 ? "0" : "1"); return; } if (d == 0) return; host.change(e.key, String(Math.max(e.low, Math.min(e.high, Math.round((v + d * e.step) * 100) / 100))));
    }
    function show(v:Boolean):Void {
        if (v == open) return; if (v && !made) make(); open = v; mc._visible = v; var K:Object = _global.Mouse; var self:SwlPadSmallPage = this;
        if (v) { over = -1; about.text = "Point at a line to read what it does. Commands: /padhelp"; redraw(); SwlPadArt.place(mc, W, TOP + ROWS * RH + 62); K.addListener(wheel); aimed = CharacterBase.IsInReticuleMode(); if (aimed) CharacterBase.ExitReticuleMode(); // so that there is a pointer
            var G:Object = _global.com.GameInterface; if (G.EscapeStack.Push != undefined && G.EscapeStackNode != undefined) { node = {}; node.__proto__ = G.EscapeStackNode.prototype; G.EscapeStackNode.apply(node); node.SignalEscapePressed.Connect(escape, this); G.EscapeStack.Push(node); } }
        else { K.removeListener(wheel); node.SignalEscapePressed.Disconnect(escape, this); node = undefined; if (aimed && !CharacterBase.IsInReticuleMode()) CharacterBase.SetReticuleMode(); }
    }
    function escape():Void { show(false); }
    function redraw():Void {
        if (!open) return; var L:Array = rows(); if (top > L.length - ROWS) top = Math.max(0, L.length - ROWS); SwlPadArt.slide(bar, top, ROWS, L.length, ROWS * RH);
        for (var i:Number = 0; i < ROWS; i++) { var l:Object = lines[i]; var e:Object = L[top + i]; l.mc._visible = e != undefined; if (e == undefined) continue; var n:Boolean = e.kind == "n"; var v:Number = host.num(e.key, e.def); l.less._visible = l.more._visible = l.val._visible = n; l.flip._visible = e.head == undefined && !n;
            l.name.textColor = e.head == undefined ? SwlPadArt.TEXT : SwlPadArt.FAINT; SwlPadArt.short(l.name, e.head == undefined ? e.name : e.head); if (n) l.val.text = String(v); else if (e.head == undefined) { l.flip.t.text = e.kind == "go" ? e.word : e.runs == 3 && v != 0 ? "Kept off, turn on" : v != 0 ? "On" : "Off"; l.flip.t.textColor = e.kind == "go" ? SwlPadArt.TEXT : v != 0 ? SwlPadArt.GOOD : SwlPadArt.FAINT; } }
        if (over >= 0) at(over);
    }
    function frame():Void { if (host.tick % 30 == 0 && CharacterBase.IsInReticuleMode()) show(false); } // aiming again: nobody can click any more
}
