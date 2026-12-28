// A small menu beside the chosen thing: title and a few rows. The screen that opens it passes the buttons on.
class SwlPadPick {
    static var W:Number = 236; static var RH:Number = 26;
    var mc:MovieClip; var ground:MovieClip; var head:TextField; var list:SwlPadList; var help:SwlPadHint; var open:Boolean; var stop_x:Number; var stop_y:Number;
    function SwlPadPick(p:MovieClip, n:String, b:SwlPadBar, right:Number, bottom:Number) { // right and bottom: the menu stays inside these
        mc = SwlPadArt.clip(p, n); mc.modal = this; mc._visible = open = false; stop_x = right; stop_y = bottom; ground = SwlPadArt.clip(mc, "ground"); head = SwlPadArt.text(mc, "head", 12, 6, W - 24, 14, "left", true, SwlPadArt.TEXT); list = new SwlPadList(mc, "list", b, 6, 32, W - 12, 7, RH, 4, 14); help = new SwlPadHint(mc, "help", 12, 0, W - 24, 13, "left", false, SwlPadArt.SOFT); help.text = "Cross: choose     Circle: back";
    }
    function show(x:Number, y:Number, title:String, items:Array):Void {
        if (!items.length) return; open = mc._visible = true; list.items = []; list.sel = list.top = 0; list.set(items); list.fit(head, title); var h:Number = 32 + items.length * RH + 30; SwlPadArt.wipe(ground); SwlPadArt.glass(ground, 0, 0, W, h, 6, 97); help.mc._y = h - 25;
        mc._x = Math.min(x, stop_x - W); mc._y = Math.min(y, stop_y - h);
    }
    function hide():Void { open = mc._visible = false; }
    function press(b:Number):String { // the id of the row that was chosen, otherwise ""
        if (list.move(b)) return ""; if (b == SwlPadMenu.SQUARE) hide(); if (b != SwlPadMenu.CROSS) return ""; hide(); return list.current().id;
    }
}
