// Mode=2, and Mode=1 with our hotbars for keys (docs/styles.md): the game's own controls. This UI puts back what it has changed and hands over to the small one, SwlPadSmall (docs/native.md).
import com.GameInterface.DistributedValue;
class SwlPadMode {
    static var NATIVE:Number = 2; static var left:Boolean = false; // left: we have handed over, and only wait to be unloaded
    static var ASK:String = "Cross again: the hotbar, our windows and the controller go away until you type /padmode in the chat.";
    static function wanted():Boolean { var m:Number = SwlPadCfg.num("Settings.Mode"); return m == NATIVE || m == 1; }
    static function print(s:String):Void { _global.com.GameInterface.UtilsBase.PrintChatText(s); }
    static function choose(host:SwlPadBar, w:String):Void { // /padmode
        w = w.toLowerCase(); if (w == "controller" || w == "pad") { print("The controller is on already. /padmode switches to the game's own controls."); return; } if (w == "hotbar") { if (SwlPadCfg.num("Settings.HotbarTrial") == 0) print("The hotbars for mouse and keyboard are on trial, and only chosen from the settings for mouse and keyboard."); else { go(host, 1); } return; } if (w != "" && w != "game" && w != "native") { print("/padmode  or  /padmode game, /padmode controller"); return; } go(host);
    }
    static function setup():Void { print("The controller is chosen. /padmode switches to the game's own controls; there /padsetup asks how you want to play."); } // /padsetup
    static function go(host:SwlPadBar, to:Number):Void { if (SwlPadCfg.num("Settings.Setup") == 1) SwlPadCfg.change("Settings.Setup", "0"); /* that is an answer to "How do you want to play?" */ SwlPadCfg.change("Settings.Mode", String(to == undefined ? NATIVE : to)); leaves(host); }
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
        left = true; if (host.tick > 60) print("These are the game's own controls. /padmode brings the controller back, /pad shows the settings."); if (host.shown > 0) host.showScreen(0);
        var n:Number = SwlPadKept.back(rows()); host.cast.hid = false; host.frames.game(true); /* what is only hidden on the screen */ host.stop(); SwlPadBar.inst = undefined;
        for (var h:Number = 0; h < SwlPadCfg.HUD.length; h++) { var r:Array = SwlPadCfg.HUD[h]; if (r[5] != undefined && _root[r[5]] != undefined) _root[r[5]]._visible = Boolean(DistributedValue.GetDValue(r[4][0])); }
        host.root._visible = false; SwlPadBar.say("mode: the game's own controls, " + n + " of its settings put back"); DistributedValue.SetDValue("SwlPadSmall", true); DistributedValue.SetDValue("SwlPadBar", false); // the last line may be the last thing this clip does
    }
}
