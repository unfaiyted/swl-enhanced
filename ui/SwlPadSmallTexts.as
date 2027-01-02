// The game's messages at places of the player's own (SwlPadMessages), with mouse and keyboard: moved in SwlPadMove, settings from SwlPadSmall, which only calls frame() while there is something to do.
class SwlPadSmallTexts extends SwlPadMessages {
    var host:SwlPadSmall; function SwlPadSmallTexts(h:SwlPadSmall) { super(); host = h; }
    function opened():Boolean { return host.move != undefined; }
    function setting(key:String, usual:Number):Number { return host.num(key, usual); }
    function stamp():Object { return host.values; }
    function over():Void { apply(false); chosen = []; read(false); } // moving has ended: what stands where the game has it is left alone again
    function sign():Void { host.top.mail.place(); }
    function say(s:String):Void { SwlPadSmall.say(s); }
}
