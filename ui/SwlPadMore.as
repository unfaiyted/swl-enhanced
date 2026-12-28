// Buying more slots for the bags or the bank, for the windows that show them: what the game's own "+" does. Size, price and currency always come from the game, right before it is asked and again before it is done.
class SwlPadMore {
    static var WAIT:Number = 5000; // ms for the server to answer
    var ask:SwlPadAsk; var host:SwlPadBar; var due:Object; var told:String; var bad:Boolean; var calm:Boolean; // due: what has been bought and is not there yet; told: what the window should say
    function SwlPadMore(b:SwlPadBar, a:SwlPadAsk) { host = b; ask = a; told = ""; bad = calm = false; }
    static function deal(v:Object):Object { // undefined: there is no more to buy
        var P:Object = SwlPadCfg.lib("ProjectUtils", "CalculateNextExpansionPrice"); var id:Object = v.GetInventoryID(); var price:Number = Number(P.CalculateNextExpansionPrice(id)); if (!(price > 0)) return undefined;
        return {price:price, size:Number(P.GetNextExpansionSize(id)), coin:Number(P.GetNextExpansionToken(id)), most:v.GetMaxItems()};
    }
    static function print(v:Object):String { var d:Object = deal(v); return d == undefined ? "none" : [d.price, d.size, d.coin, d.most].join(":"); }
    function say(s:String, no:Boolean, only:Boolean):Void { told = s; bad = no == true; calm = only == true; }
    function offer(v:Object, where:String):Void { // where: "bag" or "bank"
        if (due != undefined) { say("One moment, the game is still adding slots.", false, true); return; } if (!SwlPadCells.live(v)) { say("The game has not loaded this yet.", false, true); return; }
        var d:Object = deal(v); SwlPadBar.say("slots: the game offers for the " + where + " " + print(v)); if (d == undefined || !(d.size > 0) || !(d.coin > 0)) { say("There are no more " + where + " slots to buy.", false, true); return; }
        var cost:String = SwlPadShop.count(d.price) + " " + SwlPadIcon.coin(d.coin); var has:Number = Number(host.character.GetTokens(d.coin)); if (has < d.price) { say(d.size + " more " + where + " slots cost " + cost + ". You have " + SwlPadShop.count(has) + ".", true); return; }
        var self:SwlPadMore = this; ask.ask("Cross: buy " + d.size + " more " + where + " slots for " + cost, function():String { return SwlPadMore.print(v); }, function():Void { self.buy(v, where, d.most); });
    }
    function buy(v:Object, where:String, most:Number):Void { due = {v:v, where:where, most:most, at:getTimer()}; SwlPadBar.say("slots: buying for the " + where); var P:Object = SwlPadCfg.lib("ProjectUtils", "BuyInventorySlots"); P.BuyInventorySlots(v.GetInventoryID()); }
    function frame():Boolean { // true: there is something new to say
        if (due == undefined) return false; var n:Number = due.v.GetMaxItems() - due.most; if (n > 0) { say(n + " more " + due.where + " slots."); SwlPadSound.play("done"); due = undefined; return true; }
        if (getTimer() - due.at < WAIT) return false; say("The game has not added any slots.", true); due = undefined; return true;
    }
}
