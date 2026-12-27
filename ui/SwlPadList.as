// A scrolling list of rows with one selected. Items: {id, name, value, colour, vcolour (of the value), dim, mark, icon (resource path)}; all but id and name optional.
class SwlPadList {
    var mc:MovieClip; var host:SwlPadBar; var items:Array; var sel:Number; var top:Number; var rows:Number; var rh:Number; var lines:Array; var thumb:MovieClip;
    function SwlPadList(p:MovieClip, clipName:String, b:SwlPadBar, x:Number, y:Number, w:Number, rowCount:Number, rowHeight:Number, valueWidth:Number) {
        mc = SwlPadArt.clip(p, clipName); mc._x = x; mc._y = y; host = b; rows = rowCount; rh = rowHeight; items = []; lines = []; sel = 0; top = 0;
        for (var r:Number = 0; r < rows; r++) {
            var l:MovieClip = SwlPadArt.clip(mc, "row" + r); l._y = r * rh; var hot:MovieClip = SwlPadArt.clip(l, "hot"); SwlPadArt.box(hot, 0, 0, w, rh - 2, 6, 0x27415F, 100); var star:MovieClip = SwlPadArt.clip(l, "star"); SwlPadArt.box(star, 5, (rh - 10) / 2, 8, 8, 4, 0xFFD24A, 100);
            var art:MovieClip = SwlPadArt.clip(l, "art"); art._x = 17; art._y = 1; art._xscale = art._yscale = (rh - 4) / SwlPadBar.SIZE * 100;
            lines.push({mc:l, hot:hot, star:star, art:art, icon:undefined, path:"", full:w - valueWidth - 22, name:SwlPadArt.text(l, "n", 17, (rh - 21) / 2, w - valueWidth - 22, 13, "left", false, 0xE6EDF7), val:SwlPadArt.text(l, "v", w - valueWidth - 8, (rh - 21) / 2, valueWidth, 13, "right", false, 0xFFD98A)});
        }
        thumb = SwlPadArt.clip(mc, "thumb"); SwlPadArt.box(thumb, w + 4, 0, 3, 100, 1, 0x9FC7FF, 60);
    }
    function current():Object { return items[sel]; }
    function set(a:Array):Void { var keep = items[sel].id; items = a; if (keep != undefined && a[sel].id != keep) for (var i:Number = 0; i < a.length; i++) if (a[i].id == keep) { sel = i; break; } if (sel >= a.length) sel = Math.max(0, a.length - 1); draw(); } // the selection stays on the same id
    function move(b:Number):Boolean { // up and down; true if the button was used
        var n:Number = items.length; if (b != SwlPadMenu.UP && b != SwlPadMenu.DOWN) return false; if (n) sel = (sel + (b == SwlPadMenu.UP ? n - 1 : 1)) % n; draw(); return true;
    }
    function draw():Void {
        var n:Number = items.length; if (sel < top) top = sel; if (sel >= top + rows) top = sel - rows + 1; if (top > Math.max(0, n - rows)) top = Math.max(0, n - rows);
        for (var r:Number = 0; r < rows; r++) { var l:Object = lines[r]; var e:Object = items[top + r]; l.mc._visible = e != undefined; if (e == undefined) continue;
            l.hot._visible = top + r == sel; l.star._visible = e.mark == true; host.setIcon(l, e.icon == undefined ? "" : e.icon); var in_:Number = e.icon == undefined || e.icon == "" ? 0 : rh; l.name._x = 17 + in_; l.name._width = l.full - in_;
            l.name.text = e.name; l.name.textColor = e.dim ? 0x76839A : e.colour == undefined ? 0xE6EDF7 : e.colour; l.val.text = e.value == undefined ? "" : e.value; l.val.textColor = e.vcolour == undefined ? 0xFFD98A : e.vcolour; }
        thumb._visible = n > rows; thumb._yscale = rows * rh * rows / n; thumb._y = rows * rh * top / n;
    }
}
