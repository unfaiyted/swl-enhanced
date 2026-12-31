// What came into your bags since you last looked there. "seen" has how many places each thing had then, in the bags, among the mission items and worn, so that taking something off is nothing new.
// It is taken when a character has loaded, and whenever the bags close. For this session only: after a restart nothing is new.
class SwlPadFresh {
    static var seen:Object; static var who:Number; static var settled:Boolean; static var MOST:Number = 30; // more than that at once: the bags were only read anew
    static function key(it:Object):String { var a:Object = it.m_ACGItem; return "k" + [it.m_Name, a.m_TemplateID0, a.m_TemplateID1, a.m_TemplateID2, it.m_Rarity].join(":"); } // not its rank or whether it is bound: wearing or improving something does not make it new
    static function take(host:SwlPadBar):Void {
        var o:Object = {}; var V:Array = [host.bag, host.quest, host.gadgets]; for (var v:Number = 0; v < V.length; v++) { var n:Number = V[v].GetMaxItems(); for (var i:Number = 0; i < n; i++) { var it:Object = V[v].GetItemAt(i); if (it != undefined) know(o, it); } } seen = o;
    }
    static function know(o:Object, it:Object):Void { var k:String = key(it); o[k] = (o[k] == undefined ? 0 : o[k]) + 1; o["f" + SwlPadCells.kind(it)] = true; }
    static function loaded(host:SwlPadBar, calm:Boolean):Void { // from the watch for the loot list; calm: the bags are complete, not just loading
        var c:Object = host.character; if (c == undefined) return; var id:Number = c.GetID().GetInstance(); if (id != who) { who = id; settled = false; } if (settled) return; take(host); settled = calm;
    }
    // {p + place: name} of what is new in one of the bags, and n: how many
    static function marks(host:SwlPadBar, bag:Object):Object {
        var o:Object = {n:0}; if (seen == undefined || !settled) return o; var there:Object = {}; var V:Array = [host.bag, host.quest, host.gadgets]; var mine:Object = {}; var keys:Array = [];
        for (var v:Number = 0; v < V.length; v++) { var n:Number = V[v].GetMaxItems(); for (var i:Number = 0; i < n; i++) { var it:Object = V[v].GetItemAt(i); if (it == undefined) continue; var k:String = key(it); there[k] = (there[k] == undefined ? 0 : there[k]) + 1; if (V[v] != bag) continue; if (mine[k] == undefined) { mine[k] = []; keys.push(k); } mine[k].push({p:i, it:it}); } }
        for (var j:Number = 0; j < keys.length; j++) {
            var a:Array = mine[keys[j]]; var was:Number = seen[keys[j]] == undefined ? 0 : seen[keys[j]]; var more:Number = there[keys[j]] - was; if (more <= 0 || (was > 0 && SwlPadCells.size(a[0].it) > 1)) continue; // a stack that was split, or grew
            for (var turn:Number = 0; turn < 2; turn++) for (var c:Number = a.length - 1; c >= 0 && more > 0; c--) if ((seen["f" + SwlPadCells.kind(a[c].it)] == undefined) == (turn == 0)) { o["p" + a[c].p] = a[c].it.m_Name; o.n++; more--; } // first those unlike any there were, then the last ones
        }
        return o.n > MOST ? {n:0} : o;
    }
    static function has(m:Object, p:Number, it:Object):Boolean { return it != undefined && m["p" + p] != undefined && m["p" + p] == it.m_Name; } // by name as well: things may have moved since
    static function looked(it:Object):Void { if (seen != undefined && it != undefined) know(seen, it); }
}
