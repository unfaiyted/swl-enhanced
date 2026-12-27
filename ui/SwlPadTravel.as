// Teleport list. The same destinations, locks and cooldowns as the game's own window (Shift+T).
import com.GameInterface.LoreBase;
import com.GameInterface.SpellBase;
class SwlPadTravel {
    static var W:Number = 520; static var H:Number = 470; static var ROWS:Number = 13; static var RH:Number = 27;
    var mc:MovieClip; var host:SwlPadBar; var open:Boolean; var sel:Number; var top:Number; var list:Array; var lines:Array; var help:SwlPadHint; var thumb:MovieClip;
    function SwlPadTravel(m:MovieClip, b:SwlPadBar) {
        mc = m; host = b; open = false; sel = 0; top = 0; list = []; lines = []; mc._visible = false; SwlPadArt.panel(mc, W, H, "Teleport");
        for (var r:Number = 0; r < ROWS; r++) { var l:MovieClip = SwlPadArt.clip(mc, "row" + r); l._x = 20; l._y = 50 + r * RH; var h:MovieClip = SwlPadArt.clip(l, "hot"); SwlPadArt.box(h, 0, 0, W - 40, RH - 2, 6, 0x27415F, 100);
            lines.push({mc:l, hot:h, name:SwlPadArt.text(l, "n", 12, 3, 260, 14, "left", false, 0xE6EDF7), val:SwlPadArt.text(l, "v", 270, 4, W - 322, 12, "right", false, 0x8FA3BD)}); }
        thumb = SwlPadArt.clip(mc, "thumb"); SwlPadArt.box(thumb, W - 14, 0, 4, 100, 2, 0x9FC7FF, 60); help = new SwlPadHint(mc, "help", 14, H - 32, W - 28, 13, "center", false, 0x9FB2CC);
    }
    static function places():Array {
        var out:Array = []; var regions:Array = LoreBase.GetTagChildrenIdArray(LoreBase.GetHeaderNodeId(_global.Enums.LoreNodeType.e_HeaderTeleports), 0); if (regions == undefined) return out;
        for (var i:Number = 0; i < regions.length; i++) { if (_global.com.GameInterface.Utils.GetGameTweak("HideTeleport_" + regions[i]) > 0) continue; // the game hides these too
            var region:String = LoreBase.GetTagName(regions[i]); var c:Array = LoreBase.GetTagChildrenIdArray(regions[i], 0);
            if (c.length) for (var j:Number = 0; j < c.length; j++) add(out, c[j], region); else add(out, regions[i], ""); }
        out.sortOn("order", Array.NUMERIC); return out;
    }
    static function add(out:Array, id:Number, region:String):Void { if (!LoreBase.HasPlayerFaction(id)) return; var n:String = LoreBase.GetTagName(id); var hub:Boolean = (region + n).toLowerCase().indexOf("agartha") >= 0; out.push({id:id, name:n, region:region, order:(hub ? 0 : 1000) + out.length}); }
    static function recall(host:SwlPadBar):Void { // the first Agartha entry that is ready
        var p:Array = places(); for (var i:Number = 0; i < p.length; i++) if (p[i].order < 1000 && host.screens[6].state(p[i].id) == "") { SpellBase.CastTeleportFromTag(p[i].id); return; }
        SwlPadBar.say("Agartha is on cooldown or not unlocked");
    }
    function state(id:Number):String { var ch:Object = host.character; return LoreBase.IsLocked(id) ? "not unlocked" : ch.m_InvisibleBuffList[LoreBase.GetTagTeleportLockout(id)] != undefined ? "on cooldown" : ""; }
    function show(v:Boolean):Void { if (v == open) return; open = v; mc._visible = v; if (v) { SwlPadArt.place(mc, W, H); list = places(); if (sel >= list.length) sel = 0; redraw(); } }
    function press(b:Number):Void {
        var n:Number = list.length; if (!n) return;
        if (b == SwlPadMenu.UP) sel = (sel + n - 1) % n; else if (b == SwlPadMenu.DOWN) sel = (sel + 1) % n; else if (b == SwlPadMenu.LEFT) sel = Math.max(0, sel - ROWS); else if (b == SwlPadMenu.RIGHT) sel = Math.min(n - 1, sel + ROWS);
        else if (b == SwlPadMenu.CROSS && state(list[sel].id) == "") { SpellBase.CastTeleportFromTag(list[sel].id); host.showScreen(0); SwlPadCfg.tap("NONE"); return; }
        redraw();
    }
    function redraw():Void {
        if (!open) return; var n:Number = list.length; if (sel < top) top = sel; if (sel >= top + ROWS) top = sel - ROWS + 1;
        for (var r:Number = 0; r < ROWS; r++) { var l:Object = lines[r]; var e:Object = list[top + r]; l.mc._visible = e != undefined; if (e == undefined) continue; var s:String = state(e.id); l.hot._visible = top + r == sel; l.name.text = e.name; l.val.text = s == "" ? e.region : s; l.name.textColor = s == "" ? 0xE6EDF7 : 0x76839A; }
        thumb._visible = n > ROWS; thumb._yscale = ROWS * RH * ROWS / n; thumb._y = 50 + ROWS * RH * top / n;
        help.text = !n ? "The game lists no destinations     Circle: close" : (state(list[sel].id) == "" ? "Cross: teleport     " : "") + "Circle: close";
    }
    function frame():Void { if (host.tick % 30 == 0) redraw(); }
}
