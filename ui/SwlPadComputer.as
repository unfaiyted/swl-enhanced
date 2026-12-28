// Computers and the game's text adventures: both show a text and take a typed line. Every word of the text can be put into that line, whatever it is, so the choice gives nothing away; anything else is typed on the chat's keyboard.
// What is written is never logged.
class SwlPadComputer {
    var own:SwlPadWorld; var kind:String; var c:Object; var w:Object; var light:Boolean; var game:Boolean; var words:Array; var seen:String; var sel:Number; var was:Object; var board:SwlPadWorldWrite; var typing:Boolean; static var CUT:String = "\"'`.,:;!?()[]{}<>*=|~-_";
    function SwlPadComputer(o:SwlPadWorld) { own = o; kind = "computer"; light = false; typing = false; words = []; sel = -1; }
    static function part(m:Object):Object { return m.m_ComputerInterfaceWindow; }
    function like(m:Object):Boolean { return part(m) != undefined || m.m_Window.m_Content.m_DisplayText != undefined; }
    function fits(m:Object):Boolean { var p:Object = part(m); if (p != undefined) return p.m_UserInputField != undefined && p.m_TextArea.textField.text != undefined && typeof(p.CloseComputerPuzzle) == "function" && typeof(own.host.root) == "movieclip" && _global.com.GameInterface.ComputerPuzzleIF.AcceptPlayerInput != undefined;
        p = m.m_Window.m_Content; return p.m_TextInput.text != undefined && p.m_CurrentRoom != undefined && typeof(p.SubmitInput) == "function" && typeof(p.GoToRoom) == "function" && typeof(m.CloseWindowHandler) == "function"; }
    function begin(m:Object):Void { c = m; game = part(m) == undefined; w = game ? m.m_Window.m_Content : part(m); sel = -1; seen = undefined; was = undefined; typing = false; }
    function alive():Boolean { return SwlPadWorld.up(c) && SwlPadWorld.up(w); }
    function field():Object { return game ? w.m_DisplayText : w.m_TextArea.textField; }
    function shown():Void { read(); if (typing) board.start(line()); }
    function hidden():Void { board.show(false); }
    function end():Void { plain(); board.show(false); typing = false; sel = -1; }
    function back():Boolean { if (!typing) return false; if (board.text != "") put(board.text); typing = false; return true; } // from the keyboard back to the words; the game's line keeps what was typed
    function close():Void { if (game) c.CloseWindowHandler(); else w.CloseComputerPuzzle(); }
    function box():Object { return game ? c.m_Window : w; }

    // ---- the line, as the game's own field has it: a real keyboard may write there too ----
    function line():String { var s = game ? w.m_TextInput.text : w.m_UserInputField.text; return s == undefined || (!game && s == w.INPUT_FIELD_HOLDER_TEXT) ? "" : String(s); }
    function put(s:String):Void { if (game) w.m_TextInput.text = s; else w.m_UserInputField.text = s; }
    function written(s:String, off:Boolean):Void { typing = false; board.show(false); put(s); send(); }
    function send():Void {
        if (game && w.m_Error) { w.GoToRoom(w.m_CurrentRoom.m_Id); return; } var s:String = line(); if (s == "") { own.tell("Choose a word or write one first"); return; }
        if (game) { w.SubmitInput(); if (alive()) w.m_TextInput.text = ""; return; } var ok:Boolean = _global.com.GameInterface.ComputerPuzzleIF.AcceptPlayerInput(s); if (!alive()) return; w.m_Character.AddEffectPackage("sound_fxpackage_GUI_computer_entry_" + (ok ? "success" : "fail") + ".xml"); put("");
    }

    // ---- the words on the screen ----
    function read():Void { // splits the text again when it has changed
        var s:String = String(field().text); if (s == seen) return; seen = s; words = []; sel = -1; was = undefined; own.unmark(); var a:Number = 0; var row:Number = 0; var n:Number = s.length;
        while (a < n) { var ch:Number = s.charCodeAt(a); if (ch == 10 || ch == 13) row++; if (ch <= 32 || ch == 160) { a++; continue; } var e:Number = a; while (e < n && s.charCodeAt(e) > 32 && s.charCodeAt(e) != 160) e++;
            var f:Number = a; var t:Number = e; while (f < t && CUT.indexOf(s.charAt(f)) >= 0) f++; while (t > f && CUT.indexOf(s.charAt(t - 1)) >= 0) t--; if (t > f) words.push({a:f, b:t, s:s.substring(f, t), row:row}); a = e; }
        var x = field(); if (typeof(x.getLineIndexOfChar) == "function") for (var i:Number = 0; i < words.length; i++) { var l = x.getLineIndexOfChar(words[i].a); if (l >= 0) words[i].row = l; } // lines as they are drawn, if the client tells
    }
    function plain():Void { if (was != undefined && alive() && field().text == seen) field().setTextFormat(was.a, was.b, was.f); was = undefined; own.unmark(); }
    function look():Void { // the word in white and underlined, with a frame where the client tells its place
        plain(); var o:Object = words[sel]; if (o == undefined) return; var x = field(); was = {a:o.a, b:o.b, f:x.getTextFormat(o.a, o.a + 1)}; var f:TextFormat = new TextFormat(); f.color = 0xFFFFFF; f.underline = true; x.setTextFormat(o.a, o.b, f); follow(o);
        if (typeof(x.getCharBoundaries) != "function") return; var p = x.getCharBoundaries(o.a); var q = x.getCharBoundaries(o.b - 1); if (!(p.width > 0) || !(q.width > 0)) return; own.put(x._parent, {xMin:x._x + p.x, yMin:x._y + p.y, xMax:x._x + (q.y > p.y ? p.x + p.width : q.x + q.width), yMax:x._y + p.y + p.height}, false);
    }
    function follow(o:Object):Void { // turns the page until the word is on it
        var x = field(); if (game) { if (x.maxscroll > 1) { var l:Number = o.row + 1; if (l < x.scroll) x.scroll = l; else if (l > x.bottomScroll) x.scroll = Math.min(x.maxscroll, l - (x.bottomScroll - x.scroll)); } return; }
        for (var i:Number = 0; i < 40; i++) { var h:Number = w.m_TextArea.m_Background._height; var p = typeof(x.getCharBoundaries) == "function" ? x.getCharBoundaries(o.a) : undefined; var y:Number = x._y + (p.height > 0 ? p.y : x._height * (o.row + .2) / Math.max(1, words[words.length - 1].row + 1)); var b:Number = y < -4 ? -1 : y > h - 6 ? 1 : 0; if (b == 0 || !page(b)) return; }
    }
    function pages():Boolean { return !game && w.m_TextArea.m_TopArrow._visible == true; }
    function page(d:Number):Boolean { // what a click on the game's arrows does, but not past the ends
        var t:Object = w.m_TextArea; var y:Number = t.textField._y; var h:Number = t.m_Background._height; if (!pages() || (d < 0 && y >= t.m_Background._y) || (d > 0 && y + t.textField._height <= t.m_Background._y + h)) return false; w.SlotButtonSelected({target:d < 0 ? t.m_TopArrow : t.m_BottomArrow}); return t.textField._y != y;
    }
    function move(b:Number):Void {
        var n:Number = words.length; if (n == 0) return; if (sel < 0) { sel = b == SwlPadMenu.UP ? n - 1 : 0; return; } if (b == SwlPadMenu.LEFT) { if (sel > 0) sel--; return; } if (b == SwlPadMenu.RIGHT) { if (sel < n - 1) sel++; return; }
        var o:Object = words[sel]; var d:Number = b == SwlPadMenu.UP ? -1 : 1; var i:Number = sel; while (i >= 0 && i < n && words[i].row == o.row) i += d; if (i < 0 || i >= n) return; var row:Number = words[i].row; var x:Number = o.a - from(o.row); var best:Number = i; // the word about as far along the next line
        while (i >= 0 && i < n && words[i].row == row) { if (Math.abs(words[i].a - from(row) - x) < Math.abs(words[best].a - from(row) - x)) best = i; i += d; } sel = best;
    }
    function from(row:Number):Number { for (var i:Number = 0; i < words.length; i++) if (words[i].row == row) return words[i].a; return 0; }

    function press(b:Number):Void {
        if (typing) { board.press(b); return; } if (game && w.m_Error && (b == SwlPadMenu.CROSS || b == 17)) { send(); return; }
        if (SwlPadWorld.way(b)) { move(b); look(); } else if (b == 17) send(); else if (b == SwlPadMenu.L1 || b == SwlPadMenu.R1) page(b == SwlPadMenu.L1 ? -1 : 1);
        else if (b == SwlPadMenu.TRIANGLE) { if (board == undefined) { var m:MovieClip = SwlPadArt.clip(own.mc, "board"); board = new SwlPadWorldWrite(m, own.host, this); } typing = true; board.start(line()); }
        else if (b == SwlPadMenu.SQUARE) { var s:String = line(); put(s.substr(0, Math.max(0, s.lastIndexOf(" ")))); }
        else if (b == SwlPadMenu.CROSS) { var o:Object = words[sel]; if (o == undefined) { own.tell("Choose a word with the D-pad first"); return; } var l:String = line(); put(l + (l == "" || l.charAt(l.length - 1) == " " ? "" : " ") + o.s); }
    }
    function tick(o:Boolean):Void { if (o) { read(); if (typing) own.unmark(); } }
    function title():String { if (typing) return ""; if (game && w.m_Error) return ""; var o:Object = words[sel]; return o == undefined ? "Words on the screen can be chosen with the D-pad" : "\"" + o.s + "\""; }
    function hint():String { if (typing) return "R2: send     Circle: back"; if (game && w.m_Error) return "Cross: go on     Circle: leave"; return "D-pad: word     Cross: put it in     Square: take out     R2: send\nTriangle: keyboard" + (pages() ? "     L1 / R1: page" : "") + "     Circle: leave"; }
}
