// The parts the agents' window is made of: portraits, a row for a mission, a row for an agent, and the card on the right that explains the chosen one.
class SwlPadAgentsView {
    static var HIGH:Number = 412; var mc:MovieClip; var host:SwlPadBar; var w:Number; var loader:MovieClipLoader; var face:Object; var title:TextField; var sub:SwlPadHint; var big:TextField; var hints:Array; var texts:Array; var things:Array; var shownBig:String;

    function SwlPadAgentsView(p:MovieClip, b:SwlPadBar, x:Number, y:Number, wide:Number) {
        host = b; w = wide; loader = new MovieClipLoader(); loader.addListener({onLoadInit:function(t:MovieClip) { t._width = t._height = 100; }}); // portraits come in any size
        mc = SwlPadArt.clip(p, "card"); mc._x = x; mc._y = y; face = portrait(mc, "face", 0, 0, 88); title = SwlPadArt.text(mc, "title", 0, 0, w, 17, "left", true, SwlPadArt.TEXT); title.multiline = title.wordWrap = true; title._height = 50; sub = new SwlPadHint(mc, "sub", 2, 0, w, 14, "left", false, SwlPadArt.SOFT); big = SwlPadArt.text(mc, "big", 0, 0, 100, 24, "right", true, SwlPadArt.TEXT);
        hints = []; texts = []; things = []; var i:Number; for (i = 0; i < 9; i++) hints.push(new SwlPadHint(mc, "h" + i, 2, 0, w - 4, 14, "left", false, SwlPadArt.SOFT)); for (i = 0; i < 2; i++) { var t:TextField = SwlPadArt.text(mc, "a" + i, 0, 0, w, 14, "left", false, SwlPadArt.SOFT); t.multiline = t.wordWrap = true; texts.push({t:t, said:"", high:0}); }
        for (i = 0; i < 8; i++) things.push(thing(mc, "i" + i, 28, w / 2 - 38));
    }
    static function paint(c:Number, s:String):String { var h:String = c.toString(16).toUpperCase(); while (h.length < 6) h = "0" + h; return "{#" + h + "}" + s + "{#}"; }
    static function head(s:String):String { return paint(SwlPadArt.FAINT, s); }

    // ---- pieces ----
    function portrait(p:MovieClip, n:String, x:Number, y:Number, size:Number):Object {
        var m:MovieClip = SwlPadArt.clip(p, n); m._x = x; m._y = y; SwlPadArt.box(m, 0, 0, size, size, 4, SwlPadArt.CELL, 85); var t:TextField = SwlPadArt.text(m, "t", 0, size * .2, size, size * .42, "center", true, SwlPadArt.FAINT); var art:MovieClip = SwlPadArt.clip(m, "art"); art._xscale = art._yscale = size; var edge:MovieClip = SwlPadArt.clip(m, "edge"); SwlPadArt.ring(edge, 0, 0, size, size, 4, 1, SwlPadArt.LINE, 40); return {mc:m, t:t, art:art, path:""};
    }
    function show(o:Object, id:Number, name:String):Void { // his picture, and his first letter until it is there
        o.mc._visible = id > 0 ? true : false; if (!(id > 0)) return; o.t.text = name.charAt(0); var p:String = SwlPadBar.path(SwlPadAgentsData.portrait(id)); if (p == o.path) return; o.path = p; o.pic.removeMovieClip(); if (p != "") { o.pic = o.art.createEmptyMovieClip("pic", 1); loader.loadClip(p, o.pic); }
    }
    static function thing(p:MovieClip, n:String, size:Number, room:Number):Object { // an item with its name beside it
        var m:MovieClip = SwlPadArt.clip(p, n); var o:Object = {mc:m, slot:new SwlPadSlot(m, "slot", 0, 0, size / SwlPadBar.SIZE * 100, true), size:size, said:""}; o.num = new SwlPadEdge(m, "num", -12, size - 17, size + 14, 13, "right", true, SwlPadArt.TEXT); if (room > 0) o.name = SwlPadArt.text(m, "n", size + 4, size / 2 - 11, room, 13, "left", false, SwlPadArt.TEXT); return o;
    }
    function fill(o:Object, it:Object):Void {
        o.mc._visible = it != undefined; if (it == undefined) return; o.slot.item(host, it); o.num.text = it.m_StackSize > 1 ? String(it.m_StackSize) : ""; o.name.textColor = SwlPadQuests.colour(it); if (o.name != undefined && o.said != it.m_Name) { o.said = it.m_Name; SwlPadDaily.cut(o.name, it.m_Name); }
    }
    static function ground(p:MovieClip, n:String, x:Number, y:Number, w:Number, h:Number):Object { var m:MovieClip = SwlPadArt.clip(p, n); m._x = x; m._y = y; SwlPadArt.plate(m, 0, 0, w, h, 3, 60); var hot:MovieClip = SwlPadArt.clip(m, "hot"); SwlPadArt.chosen(hot, 0, 0, w, h, 100); return {mc:m, hot:hot, w:w, h:h}; }
    function mission(p:MovieClip, n:String, x:Number, y:Number, wide:Number):Object { // 70 high
        var o:Object = ground(p, n, x, y, wide, 70); var m:MovieClip = o.mc; o.stripe = SwlPadArt.clip(m, "stripe"); o.tint = -1; o.face = portrait(m, "face", 10, 6, 58); o.gift = thing(m, "gift", 44, 0); o.gift.mc._x = 17; o.gift.mc._y = 13;
        o.name = SwlPadArt.text(m, "name", 78, 4, wide - 190, 15, "left", true, SwlPadArt.TEXT); o.a = new SwlPadHint(m, "a", 80, 27, wide - 190, 13, "left", false, SwlPadArt.SOFT); o.b = new SwlPadHint(m, "b", 80, 47, wide - 100, 13, "left", false, SwlPadArt.SOFT); o.a.room = o.b.room = 23; o.plain = SwlPadArt.text(m, "plain", 20, 23, wide - 40, 15, "left", false, SwlPadArt.FAINT);
        o.bar = SwlPadArt.clip(m, "bar"); o.bar._x = 80; o.bar._y = 54; SwlPadArt.box(o.bar, 0, 0, wide - 196, 6, 3, SwlPadArt.CELL, 100); o.full = SwlPadArt.clip(o.bar, "full"); SwlPadArt.box(o.full, 0, 0, wide - 196, 6, 3, SwlPadArt.THUMB, 100);
        o.big = SwlPadArt.text(m, "big", wide - 122, 9, 110, 20, "right", true, SwlPadArt.TEXT); o.cap = SwlPadArt.text(m, "cap", wide - 122, 36, 110, 13, "right", false, SwlPadArt.SOFT); return o;
    }
    static function tint(o:Object, c:Number):Void { if (c == o.tint) return; o.tint = c; SwlPadArt.wipe(o.stripe); if (c >= 0) SwlPadArt.box(o.stripe, 0, 6, 3, o.h - 12, 1, c, 100); } // how rare it is, at the left edge
    function agent(p:MovieClip, n:String, x:Number, y:Number, wide:Number):Object { // 43 high
        var o:Object = ground(p, n, x, y, wide, 43); var m:MovieClip = o.mc; o.face = portrait(m, "face", 5, 3, 37); o.name = SwlPadArt.text(m, "name", 50, 1, 184, 15, "left", true, SwlPadArt.TEXT); o.a = new SwlPadHint(m, "a", 52, 21, 184, 13, "left", false, SwlPadArt.SOFT); o.a.room = 22; o.b = new SwlPadHint(m, "b", 236, 11, 168, 14, "left", false, SwlPadArt.SOFT); o.big = SwlPadArt.text(m, "big", wide - 94, 8, 86, 17, "right", true, SwlPadArt.TEXT); o.cap = SwlPadArt.text(m, "cap", wide - 94, 21, 86, 13, "right", false, SwlPadArt.SOFT); return o;
    }

    // ---- the card. It is written from the top: ["h", a line with icons], ["a", a text, most lines], ["i", items], each below the one before ----
    function draw(id:Number, name:String, o:Object):Void {
        show(face, id, name); var in_:Number = id > 0 ? 98 : 0; title._x = in_ - 2; title._width = w - in_ + 2 - (o.big == undefined ? 0 : 74); if (title.text != o.title) SwlPadArt.words(title, o.title); title.textColor = o.colour == undefined ? SwlPadArt.TEXT : o.colour; while (title.maxscroll > 1 && title.text.length > 8) SwlPadArt.words(title, title.text.substr(0, title.text.length - 5) + "...");
        big._x = w - 100; big._y = -5; SwlPadArt.label(big, o.big == undefined ? "" : o.big); big.textColor = o.bigColour == undefined ? SwlPadArt.TEXT : o.bigColour; sub.mc._x = in_; sub.mc._y = title.textHeight + 5; sub.w = w - in_; sub.text = o.sub; var y:Number = Math.max(id > 0 ? 96 : 0, sub.mc._y + (o.sub == "" ? 0 : sub.high) + 4); var nh:Number = 0; var na:Number = 0; var ni:Number = 0; var i:Number;
        for (var k:Number = 0; k < o.parts.length; k++) { var p:Array = o.parts[k];
            if (p[0] == "h") { if (p[1] == "" || nh >= hints.length) continue; var h:SwlPadHint = hints[nh++]; h.visible = true; h.mc._y = y; h.text = p[1]; y += h.high + 3; }
            else if (p[0] == "a") { if (p[1] == "" || na >= texts.length) continue; var a:Object = texts[na++]; a.t._visible = true; a.t._y = y; if (a.said != p[1] + SwlPadArt.grown) { a.said = p[1] + SwlPadArt.grown; wrap(a.t, p[1], p[2]); a.high = a.t.textHeight; } y += a.high + 9; }
            else { var n:Number = 0; for (i = 0; i < p[1].length && ni < things.length; i++) { var g:Object = things[ni++]; g.mc._x = 2 + (n % 2) * (w / 2); g.mc._y = y + 2 + Math.floor(n / 2) * 33; fill(g, p[1][i]); n++; } if (n) y += Math.ceil(n / 2) * 33 + 6; }
        }
        for (i = nh; i < hints.length; i++) hints[i].visible = false; for (i = na; i < texts.length; i++) texts[i].t._visible = false; for (i = ni; i < things.length; i++) things[i].mc._visible = false;
        for (i = 0; i < nh; i++) if (hints[i].mc._y + hints[i].high > HIGH) hints[i].visible = false; for (i = 0; i < na; i++) if (texts[i].t._y + texts[i].high > HIGH) texts[i].t._visible = false; for (i = 0; i < ni; i++) if (things[i].mc._y + 28 > HIGH) things[i].mc._visible = false; // never into the lines below the card
    }
    static function wrap(t:TextField, s:String, most:Number):Void { // cut after so many lines, at a word
        t._height = most * 19 + 6; SwlPadArt.words(t, s.split("\r").join("").split("\n").join(" ")); var n:Number = t.text.length; while (t.maxscroll > 1 && n > 12) { n = t.text.lastIndexOf(" ", n - 6); if (n < 12) break; t.text = t.text.substr(0, n) + " ..."; }
    }
    static function time(end:Number):String { var s:Number = SwlPadQuestData.until(end); return s > 0 ? SwlPadQuestData.span(s) : "soon"; }
}
