// A teleport within the zone. The client closes all windows of the world for it and opens them again, us too, in one frame: we used to learn of it by being loaded anew. With "keepui" of Perf (docs/client/loading.md) we stay, so here we notice by ourselves and let go of what belongs to the place left behind, as a new start would.
// The client still takes the mark for "in the world" away and gives it back, both in one frame. So it takes a listener, looking once a frame would miss it. Without keepui we are gone before frame() comes, and nothing of this happens.
import com.GameInterface.DistributedValue;
class SwlPadArrive {
    static var INPLAY:Number = 1; var host:SwlPadBar; var mode:DistributedValue; var went:Boolean; var times:Number;
    function SwlPadArrive(b:SwlPadBar) { host = b; went = false; times = 0; mode = DistributedValue.Create("guimode"); mode.SignalChanged.Connect(changed, this); }
    function stop():Void { mode.SignalChanged.Disconnect(changed, this); }
    function here():Boolean { return (Number(mode.GetValue()) & INPLAY) != 0; }
    function changed():Void { if (!here()) went = true; }
    function frame():Void {
        if (!went || !here()) return; went = false; times++; var h:SwlPadBar = host; h.tip.gone();
        if (h.shown > 0) { h.showScreen(0); SwlPadCfg.tap("NONE"); } for (var i:Number = 1; i < h.screens.length; i++) { var s:Object = h.screens[i]; if (s.parked == true) { s.parked = false; s.open = true; s.show(false); } } // what waited under a question of the game, as in SwlPadBar.escaped
        h.target.stop(); h.target = new SwlPadTarget(h); // who is near: heard of anew, no sooner than after a new start
        h.frames.follow(h.frames.foe, undefined, "", undefined); h.cast.follow(h.cast.bars[1], undefined, ""); // both look again by themselves
        h.alive(); h.acts.bagNews = h.awake = h.restyle = true; h.tracker.onQuests(); h.idle.sweep(); SwlPadBar.say("arrived somewhere else, the interface stayed");
    }
}
