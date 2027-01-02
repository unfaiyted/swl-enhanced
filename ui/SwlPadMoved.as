// The game's messages at places of the player's own (SwlPadMessages), with the controller's UI: moved in SwlPadLayout, settings from SwlPadCfg.
class SwlPadMoved extends SwlPadMessages {
    var host:SwlPadBar; function SwlPadMoved(b:SwlPadBar) { super(); host = b; SwlPadRota.add(b, "movedclock", this, true, "frame"); }
    function rests():Boolean { return !some && !host.screens[13].open; } // as opened(), without the call
    function opened():Boolean { return host.screens[13].open; }
    function setting(key:String, usual:Number):Number { return SwlPadCfg.num(key); }
    function stamp():Object { return SwlPadCfg.nums; }
    function sign():Void { SwlPadTop.mail.place(); }
    function say(s:String):Void { SwlPadBar.say(s); }
    function stop():Void { SwlPadRota.end(this); super.stop(); }
}
