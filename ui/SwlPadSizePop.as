// The question about sizes for a small screen (SwlPadSizeAsk) with the controller's UI: one of those that SwlPadPopup brings up in the world, as SwlPadAgain. It takes a few buttons only; who walks on or is attacked goes on playing, and it waits.
class SwlPadSizePop {
    var pop:SwlPadPopup; var held:Boolean; var easy:Boolean; var w:MovieClip; var ask:SwlPadSizeAsk; var since:Number; var shownAt:Number;
    function SwlPadSizePop(p:SwlPadPopup) { pop = p; held = false; easy = true; since = shownAt = 0; }
    function find():Boolean { return SwlPadSizes.asks(SwlPadCfg.values); }
    function alive():Boolean { return ask != undefined || find(); }
    function begin():Void { since = pop.n; }
    function wants():Boolean { return pop.n - since > 5000 && !SwlPadAgain.busy() && !pop.host.cast.bars[0].busy; } // the world has just come up
    function ready():Boolean { return wants(); }
    function ours():Boolean { return false; }
    function over():Boolean { return false; }
    function bare():Boolean { return true; } // no line below: it has one of its own
    function shown():Void {
        shownAt = pop.n; if (ask != undefined) { ask.fresh(); return; } var self:SwlPadSizePop = this; w = pop.mc.createEmptyMovieClip("sizes", pop.mc.getNextHighestDepth());
        ask = new SwlPadSizeAsk(w, SwlPadSizes.KEYS.length, SwlPadCfg.num("HUD.MenuSize"), SwlPadCfg.num("HUD.TextSize"), function(n:Number) { self.answer(n); }); ask.pad(); SwlPadBar.say("popup: asks about sizes for a small screen");
    }
    function end(shut:Boolean):Void { if (ask == undefined) return; var a:SwlPadSizeAsk = ask; ask = undefined; a.done = true; a.mc.removeMovieClip(); w = undefined; }
    function stay():Void { if (ask == undefined) return; SwlPadSizes.later = true; end(); } // Circle: at the next start
    function tick(open:Boolean):Void { if (open && !SwlPadSizes.small() || open && SwlPadAgain.busy()) { if (!SwlPadSizes.small()) end(); pop.leave(); since = pop.n; } else if (!open && pop.later && wants()) { pop.later = false; pop.tries = 0; } } // after the fight it comes by itself: it is asked only once
    function box(m:MovieClip):Object { return w.getBounds(m); }
    function title():String { return "This question waits for you"; }
    function colour():Number { return SwlPadArt.TEXT; }
    function hint():String { return SwlPadPopup.key() + ": answer"; }
    function answer(n:Number):Void {
        ask = undefined; w = undefined; if (n == SwlPadSizeAsk.CLOSED) SwlPadSizes.later = true; else { SwlPadCfg.change("Settings.SmallScreen", String(n)); SwlPadCfg.flush(); SwlPadSound.play("done"); SwlPadBar.say("sizes for a small screen: " + (n ? "yes" : "no")); if (n) pop.host.applyConfig(); } if (pop.open) pop.leave();
    }
    function press(b:Number):Void { if (pop.n - shownAt < 400) return; ask.press(b); } // what comes at once was meant for the game
}
