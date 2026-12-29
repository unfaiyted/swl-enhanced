// What came out of something you used from your bags: a present, a cache, a bag. The game says nothing about it, so everything it may have given is compared before and after: things, money, experience, wardrobe, collections, and effects if there was nothing else.
// The answer goes into our chat window, onto the list of what you got, and into the bag window while that is open. See docs/loot.md.
import com.GameInterface.Inventory;
import com.GameInterface.LoreBase;
import com.Utils.ID32;
class SwlPadOpened {
    static var WAIT:Number = 3500; static var now:Object; static var store:Inventory; // now: what is being opened; store: the wardrobe
    static function start(h:SwlPadBar):Void { now = undefined; var t:Number = _global.Enums.InvType.e_Type_GC_StaticInventory; store = t == undefined ? undefined : new Inventory(new ID32(t, h.me.GetInstance())); } // early, as the client fills it only then
    static function left(n:String):Number { var b:Object = SwlPadBar.inst.bag; var c:Number = 0; for (var i:Number = 0; i < b.GetMaxItems(); i++) { var it:Object = b.GetItemAt(i); if (it != undefined && it.m_Name == n) c += SwlPadCells.size(it); } return c; }
    static function xp():Number { var c:Object = com.GameInterface.Game.Character.GetClientCharacter(); var S:Object = _global.Enums.Stat; var x:Number = c.GetStat(S.e_XP, 2); if (x < 0) x += 4294967296; else { var big:Number = c.GetStat(S.e_XP_Billions); if (big > 0) x += 1000000000 * big; } return x > 0 ? x : 0; }
    static function clothes():Object { var o:Object = {}; if (store == undefined) return o; for (var i:Number = 0; i < store.GetMaxItems(); i++) { var it:Object = store.GetItemAt(i); if (it.m_Name != undefined && it.m_Name != "") o["w" + it.m_Name] = it.m_Name; } return o; }
    static function effects():Object { var o:Object = {}; var c:Object = com.GameInterface.Game.Character.GetClientCharacter(); var a:Object = c.m_BuffList; for (var k:String in a) o[k] = a[k].m_Name; return o; }
    static function fresh(was:Object, is_:Object, most:Number):Array { var some:Boolean = false; var o:Array = []; for (var j:String in was) some = true; for (var k:String in is_) if (was[k] == undefined) o.push(SwlPadQuestData.plain(is_[k])); return o.length > most || (!some && o.length > 1) ? [] : o; } // very many at once: the client has only now read them

    static function begin(it:Object, quick:Boolean):Void { // quick: from the hotbar, where a potion needs no words
        if (it.m_Name == undefined || it.m_Name == "") return; if (now != undefined && now.name == it.m_Name) { now.at = getTimer(); return; } finish(); // one after the other of the same kind: one answer
        now = {name:it.m_Name, it:it, at:getTimer(), had:left(it.m_Name), xp:xp(), worn:clothes(), effects:effects(), quick:quick, got:[]};
    }
    static function gained(e:Object):Void { if (now == undefined) return; for (var i:Number = 0; i < now.got.length; i++) if (now.got[i].key == e.key) { now.got[i].n += e.n; return; } now.got.push({key:e.key, n:e.n, name:e.name}); }
    static function tag(id:Number):Void { if (now == undefined) return; var n:String = SwlPadQuestData.plain(LoreBase.GetTagName(id)); if (n == undefined || n == "" || n == "undefined") n = SwlPadQuestData.plain(LoreBase.GetTagName(LoreBase.GetTagParent(id))); if (n != undefined && n != "" && n != "undefined") SwlPadBar.inst.gains.add({key:"tag" + id, n:1, name:n, colour:SwlPadArt.TEXT}); }
    static function tick():Void { if (now != undefined && getTimer() - now.at > WAIT) finish(); }
    static function finish():Void {
        var o:Object = now; now = undefined; if (o == undefined) return; var used:Number = o.had - left(o.name); if (!(used > 0)) return; // still there: it was only looked at, or refused
        var h:SwlPadBar = SwlPadBar.inst; var a:Array = []; for (var i:Number = 0; i < o.got.length; i++) if (o.got[i].name != o.name) a.push((o.got[i].n > 1 ? SwlPadQuestData.number(o.got[i].n) + " x " : "") + SwlPadQuestData.plain(o.got[i].name));
        var x:Number = xp() - o.xp; if (o.xp > 0 && x > 0) { a.push(SwlPadQuestData.number(x) + " XP"); h.gains.add({key:"xp", n:x, name:"XP", pic:"Icon_XP", colour:SwlPadArt.COIN}); } var w:Array = fresh(o.worn, clothes(), 6); for (var j:Number = 0; j < w.length; j++) { var at:Number = -1; for (var g:Number = 0; g < a.length; g++) if (SwlPadGains.same(a[g]) == SwlPadGains.same(w[j])) at = g; if (at >= 0) a[at] += " (wardrobe)"; else a.push(w[j] + " (wardrobe)"); if (!h.gains.has(w[j])) { var c:Object = SwlPadGains.find(w[j]); h.gains.add({key:"n" + SwlPadGains.same(w[j]), chat:true, n:1, name:w[j], it:c, colour:c == undefined ? SwlPadArt.TEXT : SwlPadBag.rarity(c)}); } }
        if (!a.length && o.quick) return; var some:Boolean = a.length > 0; if (!some) { var e:Array = fresh(o.effects, effects(), 3); for (var k:Number = 0; k < e.length; k++) if (e[k] != undefined && e[k] != "") a.push("the effect " + e[k]); }
        var s:String = (used > 1 ? used + " x " : "") + SwlPadQuestData.plain(o.name) + ": " + (a.length ? a.join(", ") : "no items, money or experience came of it"); SwlPadBar.say("opened: " + a.length + " results" + (some ? "" : ", no gain")); h.log.note(s); if (h.shown == 2) h.screens[2].remark(a.length ? "You got: " + a.join(", ") : "Nothing you can see came out of it."); // short, as there are two lines
        if (!some) h.gains.add({key:"o" + o.name, n:1, name:a.length ? a[0] : "Nothing from " + SwlPadQuestData.plain(o.name), it:o.it, colour:SwlPadArt.TEXT});
    }
}
