// "Addons were switched off": asked once you are in the world, when the DLL keeps addons off because the game ended early twice in a row (src/addons.h, r="3" in bar.xml). A question like those of SwlPadPrompt, but in a box of ours.
// Cross turns them on again, Triangle goes to the page with the addons, Circle switches them off, so the question does not come back.
import com.GameInterface.Game.Character;
class SwlPadAgain {
    static var W:Number = 440; static var H:Number = 116; var pop:SwlPadPopup; var held:Boolean; var easy:Boolean; var w:MovieClip; var body:TextField; var since:Number; var shownAt:Number;
    function SwlPadAgain(p:SwlPadPopup) { pop = p; held = false; easy = true; since = shownAt = 0; } // easy: only ever takes a few buttons
    static function off():Array { var o:Array = []; var A:Array = SwlPadCfg.ADDONS; for (var i:Number = 0; i < A.length; i++) if (A[i][8] == 3 && SwlPadCfg.num(A[i][1]) != 0) o.push(A[i]); return o; }
    function make():Void {
        w = pop.mc.createEmptyMovieClip("again", pop.mc.getNextHighestDepth()); SwlPadArt.panel(w, W, H, "Addons were switched off"); body = SwlPadArt.text(w, "body", 22, 48, W - 44, 14, "left", false, SwlPadArt.TEXT); body.multiline = body.wordWrap = true; body._height = 64; w._visible = false;
    }
    static function names(a:Array):String { var o:Array = []; for (var i:Number = 0; i < a.length && i < 4; i++) o.push(a[i][0]); return o.join(", ") + (a.length > 4 ? " and " + (a.length - 4) + " more" : ""); }

    // ---- what SwlPadPopup asks ----
    function find():Boolean { return off().length > 0; }
    function alive():Boolean { return find(); }
    function begin():Void { since = pop.n; if (w == undefined) make(); body.text = "The game ended early twice in a row. In case an addon was the reason, these stay off: " + names(off()) + "."; SwlPadBar.say("popup: addons kept off: " + names(off())); }
    static function busy():Boolean { var c:Character = Character.GetClientCharacter(); return c == undefined || c.IsInCombat() == true || c.IsDead() == true; }
    function wants():Boolean { return pop.n - since > 3000 && !busy(); } // the world has just come up
    function ready():Boolean { return wants(); }
    function ours():Boolean { return false; }
    function over():Boolean { return false; }
    function shown():Void { shownAt = pop.n; place(); }
    function end(shut:Boolean):Void { w._visible = false; }
    function stay():Void { answer("0"); SwlPadPopup.message("They stay off. Settings > Addons switches them on"); } // Circle
    function place():Void {
        var v:Object = Stage["visibleRect"]; var k:Number = SwlPadArt.strip_(W); w._xscale = w._yscale = k * 100; w._x = v.x + (v.width - W * k) / 2; w._y = v.y + v.height * .24; w._visible = true;
    }
    function tick(open:Boolean):Void { if (open && busy()) { pop.leave(); return; } if (wants() && (open || pop.host.shown == 0)) place(); else w._visible = false; }
    function box(m:MovieClip):Object { return w.getBounds(m); }
    function title():String { return pop.open ? "Turn them on again?" : "This question waits for you"; }
    function colour():Number { return SwlPadArt.TEXT; }
    function hint():String { return pop.open ? "Cross: turn on     Triangle: choose     Circle: leave off" : SwlPadPopup.key() + ": answer"; }
    function answer(v:String):Void { var a:Array = off(); for (var i:Number = 0; i < a.length; i++) { SwlPadCfg.change(a[i][1], v); a[i][8] = Number(v); } SwlPadCfg.flush(); SwlPadBar.say("popup: addons kept off, " + (v == "1" ? "turned on again" : "left off")); } // the DLL says soon whether they really run
    function press(b:Number):Void {
        if (pop.n - shownAt < 400) return; // meant for the game
        if (b == SwlPadMenu.CROSS) { answer("1"); SwlPadSound.play("done"); SwlPadPopup.message("Addons are being turned on"); }
        else if (b == SwlPadMenu.TRIANGLE) { var m:SwlPadMenu = pop.host.menu; m.page = m.pages.length - 1; m.row = m.top = 0; pop.host.request(1); }
    }
}
