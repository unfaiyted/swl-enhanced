// Splitting a stack: a small window on top of the bags or the bank. The new stack goes to the first free space of the same bag, as in the game's own bags.
// The game's SplitItem puts the pieces wherever it is told to, also onto something else, so the space must really be empty and the stack still the one that was chosen.
import com.GameInterface.Inventory;
class SwlPadSplit {
    static var W:Number = 300; static var H:Number = 186; static var LATE:Number = 3000; // ms
    var mc:MovieClip; var host:SwlPadBar; var open:Boolean; var slot:SwlPadSlot; var bar:MovieClip; var part:TextField; var rest:TextField; var name:TextField; var right:Number; var bottom:Number;
    var inv:Inventory; var pos:Number; var was:String; var size:Number; var amount:Number; var at:Number; var wait:Object; var lost:Boolean; var news:String; var bad:Boolean; // news: what there is to say; the window below takes it with told()
    function SwlPadSplit(p:MovieClip, n:String, b:SwlPadBar, r:Number, d:Number) { // r and d: the window stays inside these
        mc = SwlPadArt.clip(p, n); mc.modal = this; host = b; right = r; bottom = d; open = mc._visible = lost = false; news = ""; SwlPadArt.glass(mc, 0, 0, W, H, 6, 97); SwlPadArt.heading(mc, "head", 8, 8, W - 16, "Split"); slot = new SwlPadSlot(mc, "slot", 14, 42);
        SwlPadArt.text(mc, "a", 72, 38, 100, 13, "left", false, SwlPadArt.FAINT).text = "New stack"; SwlPadArt.text(mc, "b", 184, 38, 100, 13, "left", false, SwlPadArt.FAINT).text = "Stays"; part = SwlPadArt.text(mc, "part", 72, 53, 100, 22, "left", true, SwlPadArt.TEXT); rest = SwlPadArt.text(mc, "rest", 184, 53, 100, 22, "left", false, SwlPadArt.SOFT);
        SwlPadArt.box(mc, 14, 98, W - 28, 6, 3, SwlPadArt.TRACK, 100); bar = SwlPadArt.clip(mc, "bar"); bar._x = 14; bar._y = 98; SwlPadArt.box(bar, 0, 0, W - 28, 6, 0, SwlPadArt.THUMB, 100);
        SwlPadHint.line(mc, "h1", 14, 111, W - 28, 13, "center", false, SwlPadArt.SOFT, "Left / Right: 1     Up / Down: 10"); SwlPadHint.line(mc, "h2", 14, 133, W - 28, 13, "center", false, SwlPadArt.SOFT, "L1 / R1: least, half, most"); SwlPadHint.line(mc, "h3", 14, 159, W - 28, 13, "center", false, SwlPadArt.SOFT, "Cross: split     Circle: back");
    }
    static function why(v:Inventory, p:Number):String { // why this cannot be split
        var it:Object = v.GetItemAt(p); if (it == undefined) return SwlPadAsk.CHANGED; if (!(it.m_StackSize > 1)) return "There is only one of this."; if (it.m_Unique == true) return "The game does not let you split this."; if (it.m_Locked == true) return "This is locked at the moment.";
        return SwlPadCells.free(v) < 0 ? "There is no free space for a second stack." : "";
    }
    function start(v:Inventory, p:Number, x:Number, y:Number):Void {
        var no:String = wait != undefined ? "One moment, the game is still splitting." : why(v, p); if (no != "") { tell(no, true); return; } var it:Object = v.GetItemAt(p); inv = v; pos = p; was = SwlPadCells.sig(it); size = it.m_StackSize; amount = Math.floor(size / 2); at = getTimer(); open = mc._visible = true; slot.item(host, it); mc._x = Math.max(8, Math.min(x, right - W)); mc._y = Math.max(8, Math.min(y, bottom - H)); draw();
    }
    function hide():Void { open = mc._visible = false; }
    function drop():Void { hide(); wait = undefined; news = ""; } // the window below closes. What was sent stays sent
    function busy():Boolean { return wait != undefined; }
    function tell(s:String, no:Boolean):Void { news = s; bad = no; if (no) SwlPadSound.play("refuse"); }
    function told():String { var s:String = news; news = ""; return s; }
    function set(n:Number):Void { amount = Math.max(1, Math.min(size - 1, n)); }
    function press(b:Number):Void {
        var stops:Array = [1, Math.floor(size / 2), size - 1]; var i:Number;
        if (b == SwlPadMenu.SQUARE) hide(); else if (b == SwlPadMenu.LEFT) set(amount - 1); else if (b == SwlPadMenu.RIGHT) set(amount + 1); else if (b == SwlPadMenu.UP) set(amount + 10); else if (b == SwlPadMenu.DOWN) set(amount - 10);
        else if (b == SwlPadMenu.L1) { for (i = 2; i > -1; i--) if (stops[i] < amount) { set(stops[i]); break; } } else if (b == SwlPadMenu.R1) { for (i = 0; i < 3; i++) if (stops[i] > amount) { set(stops[i]); break; } }
        else if (b == SwlPadMenu.CROSS && getTimer() - at > SwlPadSure.DELAY) go(); if (open) draw();
    }
    function same():Boolean { return SwlPadCells.sig(inv.GetItemAt(pos)) == was; }
    function go():Void {
        hide(); if (!same()) { tell("This stack has changed, so nothing was split. Look again.", true); return; } var no:String = why(inv, pos); if (no != "") { tell(no, true); return; } if (!(amount > 0 && amount < size)) return;
        var to:Number = SwlPadCells.free(inv); wait = {to:to, id:inv.GetItemAt(pos).m_ACGItem.m_TemplateID0, amount:amount, at:getTimer()}; if (inv.SplitItem(inv.GetInventoryID(), pos, to, amount) === false) { wait = undefined; tell("The game did not split the stack.", true); } else SwlPadSound.play("done");
    }
    function frame():Void { // open: has the stack changed? Sent: has it happened?
        if (open && !same()) { hide(); lost = true; tell("This stack has changed. Look again.", true); } if (wait == undefined) return; var it:Object = inv.GetItemAt(wait.to); if (it != undefined && it.m_ACGItem.m_TemplateID0 == wait.id && SwlPadCells.size(it) == wait.amount) { tell("Split. " + (wait.amount == 1 ? "The one" : "The new stack of " + wait.amount) + " lies in the first free space.", false); wait = undefined; }
        else if (getTimer() - wait.at > LATE) { wait = undefined; tell("The game did not split the stack.", true); }
    }
    function draw():Void { SwlPadArt.label(part, String(amount)); SwlPadArt.label(rest, String(size - amount)); bar._xscale = 100 * amount / size; }
}
