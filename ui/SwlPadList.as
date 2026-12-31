// A scrolling list of rows with one selected. Items: {id, name, value, colour, vcolour (of the value), dim, mark, icon (resource path), edge and line (colour of a frame around the icon, and the colour line of its ground, see SwlPadSlot), pic and badge (a mission icon of the game, see SwlPadIcon, and the mark on it), coins (instead of value: a text with icons)}; all but id and name optional.
// The row under the cursor is always in white (soft if dim): there the ground is light, and grey, red or purple could not be read on it.
class SwlPadList {
    var mc:MovieClip; var host:SwlPadBar; var items:Array; var sel:Number; var top:Number; var rows:Number; var rh:Number; var lines:Array; var bar:MovieClip; var size:Number; var cold:Boolean; var rolled:String; var w_:Number; var vw_:Number; // rolled: the wheel has moved the rows away from the cursor, which stays; cold: the cursor is somewhere else, so no row is marked
    function SwlPadList(p:MovieClip, clipName:String, b:SwlPadBar, x:Number, y:Number, w:Number, rowCount:Number, rowHeight:Number, valueWidth:Number, textSize:Number, later:Boolean) {
        size = textSize == undefined ? 13 : textSize; w_ = w; vw_ = valueWidth; mc = SwlPadArt.clip(p, clipName); mc.list = this; mc._x = x; mc._y = y; host = b; rows = rowCount; rh = rowHeight; items = []; lines = []; sel = 0; top = 0; cold = false;
        bar = SwlPadArt.scroller(mc, "bar", w + 4, 0, rows * rh - 2); if (later != true) while (!whole()) more();
    }
    function whole():Boolean { return lines.length >= rows; }
    function more():Void { // the next row. later: the window asks for one after the other, so that opening it is no hitch
        var r:Number = lines.length; var w:Number = w_; var valueWidth:Number = vw_; var ty:Number = (rh - 21 - (size - 13) * 1.5) / 2;
        var l:MovieClip = SwlPadArt.clip(mc, "row" + r); l._visible = false; l._y = r * rh; var hot:MovieClip = SwlPadArt.clip(l, "hot"); SwlPadArt.chosen(hot, 0, 0, w, rh - 2, 100); var star:MovieClip = SwlPadArt.clip(l, "star"); SwlPadArt.box(star, 5, (rh - 10) / 2, 8, 8, 4, SwlPadArt.GOLD, 100);
        var slot:SwlPadSlot = new SwlPadSlot(l, "slot", 17, 1, (rh - 4) / SwlPadBar.SIZE * 100, true);
        lines.push({mc:l, hot:hot, star:star, art:slot.art, slot:slot, icon:undefined, path:"", pic:"", wide:0, coins:new SwlPadHint(l, "c", w - valueWidth - 8, ty, valueWidth - 2, size, "right", false, SwlPadArt.COIN), full:w - valueWidth - 22, vx:w - valueWidth - 8, vw:valueWidth, more:0, name:SwlPadArt.text(l, "n", 17, ty, w - valueWidth - 22, size, "left", false, SwlPadArt.TEXT), val:SwlPadArt.text(l, "v", w - valueWidth - 8, ty, valueWidth, size, "right", false, SwlPadArt.COIN)});
    }
    function current():Object { return items[sel]; }
    function set(a:Array):Void { var keep = items[sel].id; items = a; if (keep != undefined && a[sel].id != keep) for (var i:Number = 0; i < a.length; i++) if (a[i].id == keep) { sel = i; break; } if (sel >= a.length) sel = Math.max(0, a.length - 1); draw(); } // the selection stays on the same id
    function move(b:Number):Boolean { // up and down; true if the button was used
        var n:Number = items.length; if (b != SwlPadMenu.UP && b != SwlPadMenu.DOWN) return false; if (n) sel = (sel + (b == SwlPadMenu.UP ? n - 1 : 1)) % n; draw(); return true;
    }
    function at():String { return SwlPadBar.presses_ + "|" + sel + "|" + items[sel].id + "|" + items.length; }
    function roll(d:Number):Void { var t:Number = Math.max(0, Math.min(items.length - rows, top + d)); if (t == top) return; top = t; rolled = at(); draw(); } // by the wheel; the next press of a button brings the cursor back into view
    static function weak(c:Number):Boolean { c = SwlPadArt.tone(c); return c == SwlPadArt.OFF || c == SwlPadArt.FAINT || c == SwlPadArt.BAD; }
    function fit(t:TextField, s:String):Void { SwlPadArt.short(t, s); }
    function draw():Void {
        var n:Number = items.length; var made:Number = lines.length; if (rolled != at()) { rolled = undefined; if (sel < top) top = sel; if (sel >= top + rows) top = sel - rows + 1; } if (top > Math.max(0, n - rows)) top = Math.max(0, n - rows);
        for (var r:Number = 0; r < made; r++) { var l:Object = lines[r]; var e:Object = items[top + r]; l.mc._visible = e != undefined; if (e == undefined) continue;
            var on_:Boolean = top + r == sel && !cold; l.hot._visible = on_; l.star._visible = e.mark == true; host.setIcon(l, e.icon == undefined ? "" : e.icon); var pic:String = (e.pic == undefined ? "" : e.pic) + "|" + (e.badge == undefined ? "" : e.badge); if (pic != l.pic) { l.pic = pic; l.wide = SwlPadIcon.quest(l.mc, "pic", e.pic, e.badge, 17, 1.5, rh - 5); } l.mc.pic._alpha = e.dim ? 45 : 100;
            if (e.edge == undefined || e.icon == undefined || e.icon == "") l.slot.bare(); else l.slot.dress(e.edge, e.line, 0);
            var in_:Number = l.wide ? l.wide + 7 : e.icon == undefined || e.icon == "" ? 0 : rh; l.coins.text = e.coins == undefined ? "" : e.coins; l.val.text = e.value == undefined || l.coins.text != "" ? "" : e.value;
            var more:Number = SwlPadArt.grown > 1 && l.val.text != "" ? Math.max(0, l.val.textWidth + 5 - l.vw) : 0; if (more != l.more) { l.more = more; l.val._x = l.vx - more; l.val._width = l.vw + more; } // larger letters: the value takes what it needs from the name
            l.name._x = 17 + in_; l.name._width = l.full - in_ - more;
            fit(l.name, e.name); l.name.textColor = on_ ? (e.dim ? SwlPadArt.SOFT : SwlPadArt.TEXT) : e.dim ? SwlPadArt.OFF : e.colour == undefined ? SwlPadArt.TEXT : SwlPadArt.tone(e.colour); var v:Number = e.vcolour == undefined ? SwlPadArt.COIN : e.vcolour; if (on_ && weak(v)) v = e.dim ? SwlPadArt.SOFT : SwlPadArt.TEXT; l.val.textColor = l.coins.textColor = v; }
        SwlPadArt.slide(bar, top, rows, n);
    }
}
