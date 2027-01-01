// "Top menu" and "Compass" with the controller (HUD.TopMenu, HUD.Compass; docs/hud.md): when the game's menu line is wanted, and what an older file meant by its one setting for both. Nothing is done while both are always there.
import com.GameInterface.DistributedValue;
class SwlPadTop {
    static var PAGES:Object = {n1:1, n2:1, n3:1, n4:1, n6:1, n7:1, n8:1, n13:1, n19:1, n20:1, n22:1, n23:1, n24:1, n25:1, n26:1, n27:1, n29:1, n32:1, n34:1, n35:1, n36:1}; // the main menu and what it opens, as SwlPadHub.ITEMS; without chat (15) and map (18), which are there while you play
    static var HAND:Number = 100; static var PAD:Number = 200; // ms the pointer has to be free: with the mouse, and with the controller
    static var host:SwlPadBar; static var clips:SwlPadTopClips; static var mail:SwlPadMail; static var seen:Object; static var lent:Boolean = false; static var bit:Boolean = false; // seen: the settings that were applied; lent: HUD.Compass is not in the file, bit: nor is the bit in Settings.SmallOwn

    static function start(b:SwlPadBar):Void { stop(); host = b; seen = undefined; clips = new SwlPadTopClips(); mail = new SwlPadMail(b.root.createEmptyMovieClip("mailsign", 15), b.moved, function() { SwlPadNotes.mail(b); }); SwlPadRota.add(b, "top", {tick:function() { SwlPadTop.step(); }}, true, "tick", true); }
    static function stop():Void { clips.hear(false); clips = undefined; mail.stop(); mail = undefined; } // what is hidden stays so: see SwlPadFrames.stop
    static function back():Void { clips.back(); }
    static function step():Void {
        if (SwlPadCfg.nums !== seen) { if (SwlPadCfg.values["Settings.Mode"] == undefined) return; apply(); } if (SwlPadStage.live) return; if (!clips.still()) clips.step(clips.how == SwlPadTopClips.IN_MENUS && wants()); mail.step(clips, host.shown == 10, host.screens[13].open);
    }
    static function apply():Void { // main_menu unloads both, so it is on as soon as the file says anything of ours. An earlier version has switched it off; what the player himself has chosen in the game stays while ours is untouched
        seen = SwlPadCfg.nums; clips.set(SwlPadCfg.num("HUD.TopMenu"), SwlPadCfg.num("HUD.Compass") != 0); if ((SwlPadSizes.raw["HUD.TopMenu"] != undefined || SwlPadCfg.values["HUD.Compass"] != undefined) && !Boolean(DistributedValue.GetDValue("main_menu", true))) SwlPadKept.put("main_menu", true);
    }
    static function wants():Boolean {
        var n:Number = host.shown; if (PAGES["n" + n] == 1) return true; var hand:Boolean = host.hand == true; // another window of ours that has the whole controller: the pointer is free, but nobody moves it. In a talk or a question of the game (10) never
        return clips.pointer(!SwlPadRota.aims && n != 10 && (n == 0 || hand || host.opening == 0), hand ? HAND : PAD);
    }

    // ---- files from before HUD.Compass: TopMenu was 0 or 1 for both. 0 is "Only in menus" now, and the compass stays away; 1 was chosen by the player, so it counts on a small screen too ----
    static function carry(v:Object):Void { // before SwlPadSizes.take
        lent = bit = false; if (v["HUD.TopMenu"] == undefined || v["HUD.Compass"] != undefined) return; lent = true; var on_:Boolean = Number(v["HUD.TopMenu"]) != 0; v["HUD.Compass"] = on_ ? "1" : "0";
        if (Number(v["HUD.TopMenu"]) != SwlPadTopClips.ALWAYS) return; var b:Number = 1 << SwlPadSizes.line("HUD.TopMenu"); var o:Number = Number(v["Settings.SmallOwn"]); if (isNaN(o)) o = 0; if (o & b) return; bit = true; v["Settings.SmallOwn"] = String(o | b);
    }
    static function pair(key:String, v:Object, out:Object):Void { // one of the two is about to be changed: from then on the file has HUD.Compass, which says that it is a new one
        var top:Boolean = key == "HUD.TopMenu"; if ((!top && key != "HUD.Compass") || (!lent && v["HUD.Compass"] != undefined)) return; if (top) { if (v["HUD.Compass"] == undefined) v["HUD.Compass"] = "1"; out["HUD.Compass"] = v["HUD.Compass"]; } if (bit) out["Settings.SmallOwn"] = v["Settings.SmallOwn"]; lent = bit = false;
    }
}
