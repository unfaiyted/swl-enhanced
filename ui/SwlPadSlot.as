// One item or ability in the game's look: a ground in the item's colours, a frame in the colour of its rarity, cut corners for talismans. As large as a hotbar slot (SwlPadBar.SIZE); scale the clip for other sizes.
class SwlPadSlot {
    static var NEW:Number = 0x6FE3FF; static var S:Number = 42; // = SwlPadBar.SIZE
    static var CUTS:Array = [0, 8, 12, 4, 1, 3, 2, 15]; // of talisman 1 to 7, which corners are cut: 1 top left, 2 top right, 4 bottom right, 8 bottom left. The seven fit together on the character sheet
    var mc:MovieClip; var ground:MovieClip; var art:MovieClip; var edge:MovieClip; var pick:MovieClip; var icon:MovieClip; var path:String; var count:SwlPadEdge; var look:String; var halo:MovieClip; // halo: around what is new, made when it is needed
    function SwlPadSlot(p:MovieClip, n:String, x:Number, y:Number, scale:Number, plain:Boolean) { // plain: no cursor and no number, for rows of a list
        mc = SwlPadArt.clip(p, n); mc._x = x; mc._y = y; if (scale != undefined) mc._xscale = mc._yscale = scale; path = look = "";
        ground = SwlPadArt.clip(mc, "ground"); art = SwlPadArt.clip(mc, "art"); edge = SwlPadArt.clip(mc, "edge"); if (plain) return; pick = SwlPadArt.clip(mc, "pick"); SwlPadArt.ring(pick, -2, -2, S + 4, S + 4, 7, 3, SwlPadArt.GOLD, 100); pick._visible = false;
        mc.steady = true; count = new SwlPadEdge(mc, "n", 0, S - 20, S - 3, 13, "right", true, SwlPadArt.TEXT); dress(-1, undefined, 0);
    }
    static function outline(m:MovieClip, cuts:Number):Void { // corners: rounded by 5, or cut by 12
        var c:Number = 12; var r:Number = 5; var a:Boolean = (cuts & 1) != 0; var b:Boolean = (cuts & 2) != 0; var d:Boolean = (cuts & 4) != 0; var e:Boolean = (cuts & 8) != 0;
        m.moveTo(a ? c : r, 0); m.lineTo(S - (b ? c : r), 0); if (b) m.lineTo(S, c); else m.curveTo(S, 0, S, r); m.lineTo(S, S - (d ? c : r)); if (d) m.lineTo(S - c, S); else m.curveTo(S, S, S - r, S);
        m.lineTo(e ? c : r, S); if (e) m.lineTo(0, S - c); else m.curveTo(0, S, 0, S - r); m.lineTo(0, a ? c : r); if (a) m.lineTo(c, 0); else m.curveTo(0, 0, r, 0);
    }
    static function cutsOf(it:Object):Number { var E:Object = _global.Enums.ItemEquipLocation; if (it.m_DefaultPosition != undefined) for (var i:Number = 1; i < 8; i++) if (E["e_Chakra_" + i] == it.m_DefaultPosition) return CUTS[i]; return 0; }
    static function frameOf(it:Object):Number { var c:Number = _global.com.Utils.Colors.GetItemRarityColor(it.m_Rarity); return c == undefined ? 0xFFFFFF : c; }
    static function groundOf(line:Number):Object { return line == undefined ? undefined : _global.com.Utils.Colors.GetColorlineColors(line); } // {highlight, background}, the same for items and abilities
    function bare():Void { if (look == "") return; look = ""; SwlPadArt.wipe(ground); SwlPadArt.wipe(edge); } // only the picture
    // frame: a colour, or below 0 for an empty place. Redrawn only when it changes.
    function dress(frame:Number, line:Number, cuts:Number):Void {
        var k:String = frame + "/" + line + "/" + cuts; if (k == look) return; look = k; SwlPadArt.wipe(ground); SwlPadArt.wipe(edge); var g:Object = groundOf(line);
        if (frame < 0) { ground.lineStyle(); ground.beginFill(SwlPadArt.CELL, 60); } else SwlPadArt.fade(ground, 0, 0, S, S, true, [g.background == undefined ? SwlPadArt.CELL : g.background, g.highlight == undefined ? 0x414141 : g.highlight], [100, 100], [0, 255]); outline(ground, cuts); ground.endFill();
        edge.lineStyle(frame < 0 ? 1 : 2, frame < 0 ? SwlPadArt.LINE : frame, frame < 0 ? 22 : 100); outline(edge, cuts); edge.lineStyle();
    }
    function glow(v:Boolean):Void { // a bright edge and a dot at the corner
        if (!v) { if (halo != undefined) halo._visible = false; return; } if (halo == undefined) { halo = SwlPadArt.clip(mc, "halo"); var r:MovieClip = SwlPadArt.clip(halo, "ring"); SwlPadArt.ring(r, -3, -3, S + 6, S + 6, 8, 6, NEW, 30); SwlPadArt.ring(r, -2, -2, S + 4, S + 4, 7, 3, NEW, 100); r.lineStyle(); r.beginFill(NEW, 10); outline(r, 0); r.endFill();
            var d:MovieClip = SwlPadArt.clip(halo, "tag"); d.beginFill(NEW, 100); SwlPadArt.path(d, -3, -3, 27, 13, 4); d.endFill(); var t:TextField = SwlPadArt.text(d, "t", -3, -5, 27, 10, "center", true, 0x06222E); t.text = "NEW"; halo.swapDepths(pick); /* the cursor stays on top */ } halo._visible = true;
    }
    function item(host:SwlPadBar, it:Object):Void { // an InventoryItem, or undefined for an empty place
        host.setIcon(this, it == undefined ? "" : SwlPadBar.path(it.m_Icon)); count.text = it.m_StackSize > 1 ? String(it.m_StackSize) : ""; if (it == undefined) dress(-1, undefined, 0); else dress(frameOf(it), it.m_ColorLine, cutsOf(it));
    }
}
