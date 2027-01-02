// A small letter of ours for unread mail while the game's menu line, which has the sign for it, is hidden by us (docs/hud.md, "The sign for new mail"). Never both: it goes in the same step in which the menu line comes. Not in a conversation.
// The client says by itself when mail comes and when all is read, as it does for the menu line; asked is it once at the start, once when the character is there, and once after a letter was changed, deleted or read in our own window. Used by both of our UIs, in the small one as a copy (ui/bare.sh).
class SwlPadMail {
    var mc:MovieClip; var texts:SwlPadMessages; var unread:Boolean; var ask:Boolean; var seen:Boolean; var made:Boolean; var ears:Array; var wide:Number; var high:Number; var click:Function; // texts: knows its place, which is one of the messages that can be moved
    function SwlPadMail(m:MovieClip, t:SwlPadMessages, f:Function) { mc = m; texts = t; click = f; mc._visible = unread = seen = made = false; mc.steady = true; ears = []; hear(); }
    function hear():Void { ask = true; var T:Object = api(); ear(T.SignalNewMailNotification, came); ear(T.SignalAllMailRead, read); ear(T.SignalMailUpdated, other); ear(T.SignalMailDeleted, other); var C:Object = _global.com.GameInterface.Game; C = C.CharacterBase.SignalClientCharacterAlive != undefined ? C.CharacterBase : C.Character; ear(C.SignalClientCharacterAlive, other); }
    static function api():Object { var G:Object = _global.com.GameInterface; return G.Tradepost.HasUnreadMail != undefined ? G.Tradepost : G.TradepostBase; }
    function ear(s:Object, f:Function):Void { if (s == undefined) return; s.Connect(f, this); ears.push([s, f]); }
    function stop():Void { for (var i:Number = 0; i < ears.length; i++) ears[i][0].Disconnect(ears[i][1], this); ears = []; mc._visible = seen = false; }
    function came():Void { unread = true; }
    function read():Void { unread = false; }
    function other():Void { ask = true; } // many may come in one frame: asked once, in the next step
    function step(c:SwlPadTopClips, talk:Boolean, moving:Boolean):Void { // after the menu line has had its step. moving: things are being arranged, so it stands there as an example
        if (ask) { ask = false; unread = api().HasUnreadMail() == true; } var v:Boolean = moving || (unread && c.off && !talk && _root["mainmenuwindow"] != undefined && !c.talking()); if (v != seen) { seen = v; if (v) { make(); place(); } mc._visible = v; } if (!v) return; var s:Object = Stage["visibleRect"]; if (s.width != wide || s.height != high) place();
    }
    function make():Void { // as large as its frame in SwlPadMessages.area: 30 by 26
        if (made) return; made = true; SwlPadArt.box(mc, 0, 0, 30, 26, 4, SwlPadArt.GROUND, 60); var w:Number = SwlPadIcon.put(mc, "sign", "MailIcon", 0, 4, 18); if (w > 0) mc["sign"]._x = (30 - w) / 2; else { var s:MovieClip = SwlPadArt.clip(mc, "sign"); s._x = 5; s._y = 3; s.lineStyle(1.6, SwlPadArt.TEXT, 100); SwlPadArt.path(s, 1, 3, 18, 14, 1.5); s.moveTo(1.6, 4); s.lineTo(10, 11); s.lineTo(18.4, 4); s.lineStyle(); }
        var self:SwlPadMail = this; mc.onPress = function() { self.click(); };
    }
    function place():Void { // at the edge, if its place was chosen on a larger screen
        if (!made) return; var v:Object = Stage["visibleRect"]; wide = v.width; high = v.height; var a:Object = texts.area(SwlPadMessages.MAIL); var w:Number = a.xMax - a.xMin; var h:Number = a.yMax - a.yMin; var k:Number = w / 30 * 100; var x:Number = Math.max(v.x, Math.min(v.x + v.width - w, a.xMin)); var y:Number = Math.max(v.y, Math.min(v.y + v.height - h, a.yMin));
        if (Math.abs(mc._xscale - k) > .1) mc._xscale = mc._yscale = k; if (Math.abs(mc._x - x) > .1) mc._x = x; if (Math.abs(mc._y - y) > .1) mc._y = y;
    }
}
