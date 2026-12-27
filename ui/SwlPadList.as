// A scrolling list of rows with one selected. Items: {id, name, value, colour, vcolour (of the value), dim, mark, icon (resource path), pic and badge (a mission icon of the game, see SwlPadIcon, and the mark on it), coins (instead of value: a text with icons)}; all but id and name optional.
class SwlPadList {
    var mc:MovieClip; var host:SwlPadBar; var items:Array; var sel:Number; var top:Number; var rows:Number; var rh:Number; var lines:Array; var thumb:MovieClip; var size:Number; var cut:Object;
    function SwlPadList(p:MovieClip, clipName:String, b:SwlPadBar, x:Number, y:Number, w:Number, rowCount:Number, rowHeight:Number, valueWidth:Number, textSize:Number) {
        size = textSize == undefined ? 13 : textSize; cut = {}; var ty:Number = (rowHeight - 21 - (size - 13) * 1.5) / 2;
        mc = SwlPadArt.clip(p, clipName); mc._x = x; mc._y = y; host = b; rows = rowCount; rh = rowHeight; items = []; lines = []; sel = 0; top = 0;
        for (var r:Number = 0; r < rows; r++) {
            var l:MovieClip = SwlPadArt.clip(mc, "row" + r); l._y = r * rh; var hot:MovieClip = SwlPadArt.clip(l, "hot"); SwlPadArt.box(hot, 0, 0, w, rh - 2, 6, 0x27415F, 100); var star:MovieClip = SwlPadArt.clip(l, "star"); SwlPadArt.box(star, 5, (rh - 10) / 2, 8, 8, 4, 0xFFD24A, 100);
            var art:MovieClip = SwlPadArt.clip(l, "art"); art._x = 17; art._y = 1; art._xscale = art._yscale = (rh - 4) / SwlPadBar.SIZE * 100;
            lines.push({mc:l, hot:hot, star:star, art:art, icon:undefined, path:"", pic:"", wide:0, coins:new SwlPadHint(l, "c", w - valueWidth - 8, ty, valueWidth - 2, size, "right", false, 0xFFD98A), full:w - valueWidth - 22, name:SwlPadArt.text(l, "n", 17, ty, w - valueWidth - 22, size, "left", false, 0xE6EDF7), val:SwlPadArt.text(l, "v", w - valueWidth - 8, ty, valueWidth, size, "right", false, 0xFFD98A)});
        }
        thumb = SwlPadArt.clip(mc, "thumb"); SwlPadArt.box(thumb, w + 4, 0, 3, 100, 1, 0x9FC7FF, 60);
    }
    function current():Object { return items[sel]; }
    function set(a:Array):Void { var keep = items[sel].id; items = a; if (keep != undefined && a[sel].id != keep) for (var i:Number = 0; i < a.length; i++) if (a[i].id == keep) { sel = i; break; } if (sel >= a.length) sel = Math.max(0, a.length - 1); draw(); } // the selection stays on the same id
    function move(b:Number):Boolean { // up and down; true if the button was used
        var n:Number = items.length; if (b != SwlPadMenu.UP && b != SwlPadMenu.DOWN) return false; if (n) sel = (sel + (b == SwlPadMenu.UP ? n - 1 : 1)) % n; draw(); return true;
    }
    function fit(t:TextField, s:String):Void { // a name that is too long ends in dots; remembered, as measuring is slow
        t.text = s; var room:Number = t._width - 5; if (!(t.textWidth > room)) return; var k:String = Math.round(room) + s; var c:String = cut[k];
        if (c == undefined) { c = s; while (t.textWidth > room && c.length > 1) { c = c.substr(0, c.length - 1); t.text = c + "..."; } while (c.charAt(c.length - 1) == " ") c = c.substr(0, c.length - 1); cut[k] = c += "..."; } t.text = c;
    }
    function draw():Void {
        var n:Number = items.length; if (sel < top) top = sel; if (sel >= top + rows) top = sel - rows + 1; if (top > Math.max(0, n - rows)) top = Math.max(0, n - rows);
        for (var r:Number = 0; r < rows; r++) { var l:Object = lines[r]; var e:Object = items[top + r]; l.mc._visible = e != undefined; if (e == undefined) continue;
            l.hot._visible = top + r == sel; l.star._visible = e.mark == true; host.setIcon(l, e.icon == undefined ? "" : e.icon); var pic:String = (e.pic == undefined ? "" : e.pic) + "|" + (e.badge == undefined ? "" : e.badge); if (pic != l.pic) { l.pic = pic; l.wide = SwlPadIcon.quest(l.mc, "pic", e.pic, e.badge, 17, 1.5, rh - 5); } l.mc.pic._alpha = e.dim ? 45 : 100;
            var in_:Number = l.wide ? l.wide + 7 : e.icon == undefined || e.icon == "" ? 0 : rh; l.name._x = 17 + in_; l.name._width = l.full - in_;
            fit(l.name, e.name); l.name.textColor = e.dim ? 0x76839A : e.colour == undefined ? 0xE6EDF7 : e.colour; l.coins.text = e.coins == undefined ? "" : e.coins; l.val.text = e.value == undefined || l.coins.text != "" ? "" : e.value; l.val.textColor = l.coins.textColor = e.vcolour == undefined ? 0xFFD98A : e.vcolour; }
        thumb._visible = n > rows; thumb._yscale = rows * rh * rows / n; thumb._y = rows * rh * top / n;
    }
}
