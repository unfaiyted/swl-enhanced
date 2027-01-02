// "Top menu" and "Compass" with mouse and keyboard (Style1.TopMenu, Style1.Compass; docs/hud.md). Our small button goes and comes with the menu line, and is there whenever the pointer is.
import com.GameInterface.DistributedValue; import com.GameInterface.Game.CharacterBase;
class SwlPadSmallTop {
    static var HAND:Number = 100; // ms the pointer has to be free
    var host:SwlPadSmall; var clips:SwlPadTopClips; var mail:SwlPadMail; var near:Boolean; var aims:Boolean; // near: the button may be seen
    function SwlPadSmallTop(h:SwlPadSmall) { host = h; clips = new SwlPadTopClips(); near = true; aims = false; mail = new SwlPadMail(h.root.createEmptyMovieClip("mailsign", 4), h.texts, function() { DistributedValue.SetDValue("tradepost_window", true); }); } // a click does what it does on the sign of the game
    function config():Void { clips.set(host.num("Style1.TopMenu", 1), host.num("Style1.Compass", 1) != 0); if (clips.how != SwlPadTopClips.IN_MENUS) nears(true); }
    function nears(v:Boolean):Void { if (v == near) return; near = v; host.button.config(); }
    function frame():Void { // the one question to the game only while it is needed, and in every second step
        if (host.cfg == "" || SwlPadSmallStage.live) return; bar(); mail.step(clips, false, host.move != undefined);
    }
    function bar():Void {
        if (clips.how != SwlPadTopClips.IN_MENUS) { if (!clips.still()) clips.step(false); return; }
        if (host.tick % 2 == 0) aims = CharacterBase.IsInReticuleMode() == true; clips.step(clips.pointer(!aims, HAND)); nears(!aims || !clips.off);
    }
    function stop():Void { clips.hear(false); mail.stop(); }
}
