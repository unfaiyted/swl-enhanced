// What is chosen, the same in every window with items: picture, name, quality, two lines, and the question in their place.
class SwlPadDetail {
    static var H:Number = 92; static var TALL:Number = 104; // the height; the second where there is little width
    var mc:MovieClip; var host:SwlPadBar; var slot:SwlPadSlot; var name:TextField; var grade:TextField; var line:SwlPadHint; var info:SwlPadHint; var ask:SwlPadAsk; var small:Boolean; var w:Number;
    function SwlPadDetail(p:MovieClip, n:String, b:SwlPadBar, x:Number, y:Number, wide:Number) {
        w = wide; mc = SwlPadArt.clip(p, n); mc._x = x; mc._y = y; host = b; small = w < 360; SwlPadArt.group(mc, 0, 0, w, small ? TALL : H); slot = new SwlPadSlot(mc, "slot", 10, small ? 9 : 11, small ? 100 : 130);
        name = SwlPadArt.text(mc, "name", 0, 6, w, 17, "left", true, SwlPadArt.TEXT); grade = SwlPadArt.text(mc, "grade", small ? 60 : w - 184, 33, small ? w - 70 : 170, 13, small ? "left" : "right", false, SwlPadArt.FAINT);
        line = new SwlPadHint(mc, "line", 80, 32, w - 94, 15, "left", false, SwlPadArt.COIN); info = new SwlPadHint(mc, "info", small ? 12 : 80, 57, small ? w - 22 : w - 94, 14, "left", false, SwlPadArt.SOFT); ask = new SwlPadAsk(mc, "ask", small ? 6 : 76, small ? 66 : 56, small ? w - 12 : w - 86);
    }
    static function quality(it:Object):String { var x = it; return it == undefined ? "" : SwlPadShop.rarityName(x) + (it.m_Rank > 1 ? "   Level " + it.m_Rank : ""); }
    static function red(s:String):String { return "{#" + SwlPadArt.BAD.toString(16) + "}" + s + "{#}"; }
    static function white(s:String):String { return "{#" + SwlPadArt.TEXT.toString(16) + "}" + s + "{#}"; }
    static function tone(bad:Boolean, calm:Boolean):Number { return bad ? SwlPadArt.BAD : calm ? SwlPadArt.TEXT : SwlPadArt.GOOD; }
    // said: a message, which takes the place of the third line; bad: it says no; calm: it only tells something, as that you have to wait. Any other says that something was done
    function show(it:Object, title:String, right:String, second:String, third:String, said:String, bad:Boolean, colour:Number, calm:Boolean):Void {
        var x:Number = it == undefined ? 12 : small ? 58 : 78; slot.mc._visible = it != undefined; if (it != undefined) slot.item(host, it); name._x = x; name._width = w - 12 - x; SwlPadArt.short(name, title); name.textColor = colour != undefined ? colour : it == undefined ? SwlPadArt.FAINT : SwlPadSlot.frameOf(it);
        SwlPadArt.label(grade, right); grade._x = small ? x + 2 : grade._x; line.mc._x = x + 2; if (!small) info.mc._x = x + 2; line.text = small ? "" : second; var q:Boolean = ask.open(); info.text = q ? "" : said != "" ? said : third; info.textColor = said == "" ? SwlPadArt.SOFT : tone(bad, calm);
        if (q && ask.now == ask.two) line.text = grade.text = ""; // the long question needs that room
    }
}
