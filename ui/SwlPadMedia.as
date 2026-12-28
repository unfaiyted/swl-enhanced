// Pictures, documents, radio and films the game shows in its media window. Only a few buttons are taken, so the sticks stay with the game.
class SwlPadMedia {
    var own:SwlPadWorld; var kind:String; var c:Object; var w:Object; var light:Boolean;
    function SwlPadMedia(o:SwlPadWorld) { own = o; kind = "media"; light = true; }
    function like(m:Object):Boolean { return m.m_Window.m_EscToClose != undefined; }
    function fits(m:Object):Boolean { return typeof(m.CloseWindowHandler) == "function" && typeof(m.m_Window.GetContent) == "function" && m.m_Window.m_Background != undefined; }
    function begin(m:Object):Void { c = m; w = m.m_Window; }
    function alive():Boolean { return SwlPadWorld.up(c) && SwlPadWorld.up(c.m_Window); }
    function shown():Void {} function hidden():Void {} function end():Void {} function tick(o:Boolean):Void {}
    function back():Boolean { return false; }
    function close():Void { c.CloseWindowHandler(); }
    function box():Object { return w; }
    function film():Object { var v:Object = w.GetContent().m_VideoPlayer; return (typeof(v.PausePlayVideo) == "function") ? v : undefined; }
    function over():Number { var b:Object = w.getBounds(own.host.root); return b.yMax - b.yMin - Stage["visibleRect"].height; } // how much of it does not fit on the screen
    function press(b:Number):Void {
        if (b == SwlPadMenu.CROSS) { var f:Object = film(); if (f != undefined) f.PausePlayVideo(); return; } if ((b != SwlPadMenu.UP && b != SwlPadMenu.DOWN) || !(over() > 0)) return;
        var v:Object = Stage["visibleRect"]; var r:Object = w.getBounds(own.host.root); var d:Number = v.height / 5 * (b == SwlPadMenu.UP ? 1 : -1); d = b == SwlPadMenu.UP ? Math.min(d, Math.max(0, v.y + 8 - r.yMin)) : Math.max(d, Math.min(0, v.y + v.height - 60 - r.yMax)); w._y += d;
    }
    function title():String { return ""; }
    function hint():String { return (film() != undefined ? (film().m_IsPlaying ? "Cross: pause     " : "Cross: play     ") : "") + (over() > 0 ? "Up / Down: scroll     " : "") + "Circle: close"; }
}
