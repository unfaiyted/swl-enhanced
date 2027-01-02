// Mode=2, and Mode=1 with our hotbars for keys (docs/styles.md): the game's own controls. This UI puts back what it has changed and hands over to the small one, SwlPadSmall (docs/native.md).
import com.GameInterface.DistributedValue;
import com.GameInterface.Game.CharacterBase;
class SwlPadMode {
    static var NATIVE:Number = 2; static var left:Boolean = false; // left: we have handed over, and only wait to be unloaded
    static var ASK:String = "Cross again: the hotbar, our windows and the controller go away until you choose the controller again, with /pad or the small button at the top of the screen.";
    static var HERE:Number = -6; static var OWN:Number = -3; static var BARS:Number = -4; static var EXTRA:Number = -5; // the lines at the top of the settings (SwlPadMenuRows): the same choice as the cards of SwlPadSmallSetup
    static function wanted():Boolean { var m:Number = SwlPadCfg.num("Settings.Mode"); return m == NATIVE || m == 1; }
    static function print(s:String):Void { _global.com.GameInterface.UtilsBase.PrintChatText(s); }
    static function choose(host:SwlPadBar, w:String):Void { // /padmode
        w = w.toLowerCase(); if (w == "controller" || w == "pad") print("The controller is on already. /padmode switches to the game's own controls."); else if (w == "") go(host); else if (w == "game" || w == "native") go(host, NATIVE, false); else if (w == "hotbar" || w == "hotbars") go(host, 1); else if (w == "extra") go(host, NATIVE, true); else print("/padmode game  or  hotbar, extra, controller");
    }
    static function setup():Void { SwlPadWelcome.put(2); print("The controller is chosen. The first lines of the settings change how you play; so do /padmode game and /padmode hotbar. What comes after choosing it is shown again."); } // /padsetup
    static function picks(n:Number):Boolean { return n <= OWN && n > HERE; }
    static function pick(host:SwlPadBar, n:Number):Void { go(host, n == BARS ? 1 : NATIVE, n == EXTRA); }
    static function put(k:String, v:String):Void { if (SwlPadCfg.str(k) != v) SwlPadCfg.change(k, v); }
    static function go(host:SwlPadBar, to:Number, more:Boolean, back:Boolean):Void { // to: Settings.Mode; more: the extra hotbars, undefined leaves them as they are; back: only to how it was before the controller
        if (SwlPadCfg.num("Settings.Setup") == 1) SwlPadCfg.change("Settings.Setup", "0"); /* that is an answer to "How do you want to play?" */ if (SwlPadCfg.num("Settings.Before") != 0) SwlPadCfg.change("Settings.Before", "0");
        if (to == undefined) to = NATIVE; if ((to == 1 && !back) || more) put("Settings.HotbarTrial", "1"); if (to == NATIVE && more != undefined && (more || SwlPadCfg.num("Style1.Extra") != 0)) put("Style1.Extra", more ? "1" : "0"); SwlPadCfg.change("Settings.Mode", String(to)); leaves(host);
    }

    // The way back, for somebody who changed by picking up a controller (Settings.Before, SwlPadSmallPick): it is gone for ten seconds. r of state.xml is 00 then. Asked in every step.
    static var GONE:Number = 10000; static var goneAt:Number; static var refused:Boolean = false; static var offer:SwlPadOffer; static var node:Object; static var aimed:Boolean;
    static function told(host:SwlPadBar, r:String):Void {
        if (r != "00") { goneAt = undefined; drop(); return; } /* a no stays one, also when a controller falls asleep again and again */ if (offer != undefined && host.character.IsInCombat()) drop(); /* somebody attacks: aim again, and ask after the fight */ if (goneAt == undefined) goneAt = getTimer(); if (host.tick % 10 != 0 || getTimer() - goneAt < GONE || offer != undefined || refused || left) return;
        var to:Number = SwlPadCfg.num("Settings.Before"); var how:Number = SwlPadCfg.num("Settings.PickUp"); if ((to != 1 && to != NATIVE) || how == 0 || host.character.IsInCombat() != false || host.cast.bars[0].busy || host.shown > 0 || (SwlPadState.kept.w & 1)) return; if (how == 2) { go(host, to, undefined, true); return; }
        aimed = CharacterBase.IsInReticuleMode(); if (aimed) CharacterBase.ExitReticuleMode(); /* so that there is a pointer */ node = SwlPadOffer.escape(function() { SwlPadMode.offer.shut(); });
        offer = new SwlPadOffer(host.root.createEmptyMovieClip("offer", host.root.getNextHighestDepth()), "Back to mouse and keyboard?", "Your controller is gone. If you change back, the screen is again as you had it before you picked it up. If it comes back, this question goes by itself.", function(n:Number) { SwlPadMode.answer(host, n); });
    }
    static function drop():Void { // the question goes
        if (offer == undefined) return; var o:SwlPadOffer = offer; offer = undefined; SwlPadOffer.unescape_(node); node = undefined; if (!o.done) { o.done = true; o.mc.removeMovieClip(); } if (aimed && !CharacterBase.IsInReticuleMode()) CharacterBase.SetReticuleMode(); aimed = false;
    }
    static function answer(host:SwlPadBar, n:Number):Void { drop(); if (n == 2) { refused = true; return; } if (n == 1) SwlPadCfg.change("Settings.PickUp", "2"); go(host, SwlPadCfg.num("Settings.Before"), undefined, true); }
    static function leaves(host:SwlPadBar):Boolean { // asked whenever the settings are applied
        if (!wanted()) return false;
        if (DistributedValue.GetDValue("SwlPadSmall") == undefined) { SwlPadCfg.change("Settings.Mode", "0"); print("The game's own controls: restart the game once, as this is new, and choose it again."); SwlPadBar.say("mode: the small UI is not known yet, the game has to be restarted"); return false; }
        leave(host); return true;
    }
    static function rows():Array {
        var o:Array = [["player_cast_bar", false, true], ["target_cast_bar", false, true], ["CameraFollow", 2, 0, true], ["CrosshairType", 11, SwlPadCfg.num("HUD.ReticleKind"), true]]; var H:Array = SwlPadCfg.HUD;
        for (var h:Number = 0; h < H.length; h++) if (SwlPadCfg.values[H[h][1]] != undefined && H[h][2] == "h") for (var d:Number = 0; d < H[h][4].length; d++) o.push([H[h][4][d], SwlPadCfg.num(H[h][1]) != 0, true]); return o;
    }
    static function leave(host:SwlPadBar):Void {
        left = true; drop(); goneAt = undefined; if (host.tick > 60) print("You play with mouse and keyboard now. The small button at the top of the screen, or /pad, shows the settings; there you also find the way back to the controller."); if (host.shown > 0) host.showScreen(0);
        host.frames.gauges.back(); var n:Number = SwlPadKept.back(rows()); host.cast.hid = false; SwlPadTop.back(); host.frames.game(true); /* what is only hidden on the screen */ host.stop(); SwlPadBar.inst = undefined;
        for (var h:Number = 0; h < SwlPadCfg.HUD.length; h++) { var r:Array = SwlPadCfg.HUD[h]; if (r[5] != undefined && _root[r[5]] != undefined) _root[r[5]]._visible = Boolean(DistributedValue.GetDValue(r[4][0])); }
        host.root._visible = false; SwlPadBar.say("mode: the game's own controls, " + n + " of its settings put back"); DistributedValue.SetDValue("SwlPadSmall", true); DistributedValue.SetDValue("SwlPadBar", false); // the last line may be the last thing this clip does
    }
}
