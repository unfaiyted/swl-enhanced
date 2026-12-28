// Keypads and the puzzles built like one (safe, phone, ribcage, staff, piano of an Egyptian door). The player enters the code; nothing here says which key is which where the picture does not.
class SwlPadKeypad {
    var own:SwlPadWorld; var kind:String; var c:Object; var w:Object; var light:Boolean; var sel:Number; var down:Object; var downAt:Number;
    function SwlPadKeypad(o:SwlPadWorld) { own = o; kind = "keypad"; light = false; sel = -1; downAt = 0; }
    function like(m:Object):Boolean { return typeof(m.KeypadNumberToKeypadButton) == "function"; }
    function fits(m:Object):Boolean { if (!(m.m_Skin._width > 0) || m.m_NumDisplay == undefined || typeof(m.onBackspaceButtonRelease) != "function" || typeof(m.onEnterButtonRelease) != "function" || typeof(m.CloseButtonHandler) != "function") return false; var a:Array = keys(m); for (var i:Number = 0; i < a.length; i++) if (typeof(a[i].onRelease) != "function") return false; return a.length > 1; }
    static function keys(m:Object):Array { // digits, delete and enter; some pictures hide the ones they do not have
        var o:Array = []; for (var i:Number = 0; i < 12; i++) { var b:Object = m.m_Skin["m_numpad" + (i < 10 ? i + 48 : i == 10 ? 8 : 13)]; if (b != undefined && b._visible && b._width > 6 && b._height > 6) o.push(b); } return o;
    }
    function begin(m:Object):Void { c = m; w = m; sel = -1; down = undefined; }
    function alive():Boolean { return SwlPadWorld.up(c) && SwlPadWorld.up(c.m_Skin); }
    function shown():Void { if (sel < 0) { var a:Array = keys(c); sel = 0; for (var i:Number = 0; i < a.length; i++) if (a[i] == c.m_Skin.m_numpad53) sel = i; } look(); }
    function hidden():Void { up_(); }
    function end():Void { up_(); }
    function back():Boolean { return false; }
    function close():Void { c.CloseButtonHandler(); }
    function box():Object { return c.m_Skin.m_Background; }
    function tick(o:Boolean):Void { if (down != undefined && own.n - downAt > 110) up_(); if (o) look(); }
    function up_():Void { var b:Object = down; down = undefined; if (b == undefined || !alive()) return; if (b.name != undefined) c["on" + b.name + "ButtonRelease"](); else b.onRelease(); }
    function hit(b:Object):Void { up_(); if (!alive()) return; down = b; downAt = own.n; if (b.name != undefined) c["on" + b.name + "ButtonPress"](); else b.onPress(); } // down and up again a moment later, as with the mouse
    function press(b:Number):Void {
        var a:Array = keys(c); if (SwlPadWorld.way(b)) { var r:Array = []; for (var i:Number = 0; i < a.length; i++) r.push(a[i].getBounds(c.m_Skin)); sel = SwlPadWorld.next(r, sel, b); look(); }
        else if (b == SwlPadMenu.CROSS) hit(a[sel]); else if (b == SwlPadMenu.SQUARE) hit({name:"Backspace"}); else if (b == SwlPadMenu.TRIANGLE) hit({name:"Enter"});
    }
    function look():Void { var b:Object = keys(c)[sel]; if (b != undefined) own.put(c.m_Skin, b.getBounds(c.m_Skin), true); }
    function title():String { return ""; }
    function hint():String { return "Cross: press     Square: " + (c.m_Skin == c.phone ? "clear" : "delete") + "     Triangle: enter     Circle: leave"; }
}
