// What the auction house window asks the game's Tradepost for: categories, searches, sales, fees and letters. Nothing here runs by itself.
import com.GameInterface.Utils;
class SwlPadTradeData {
    static var LEAST:Number = 20; static var MOST:Number = 999999999; static var DAY:Number = 86400; // the lowest price the game's own window allows
    static var ORDERS:Array = ["Cheapest first", "Cheapest per piece", "Dearest first", "Name", "Time left"]; static var STACKS:Array = [0, 2, 5, 10, 25, 50, 100];
    static function api():Object { return _global.com.GameInterface.Tradepost; }
    static function coin():Number { var t:Number = _global.Enums.Token.e_Gold_Bullion_Token; return t > 0 ? t : 201; } // the only money used here
    static function sum(v:Number):String { return isNaN(v) ? "?" : SwlPadShop.count(v) + " " + SwlPadIcon.coin(coin()); }
    static function long(v:Number):String { return isNaN(v) ? "?" : SwlPadShop.count(v) + " " + SwlPadIcon.named(coin()); }
    static function game(cat:String, id:String, ours:String):String { var s = _global.com.Utils.LDBFormat.LDBGetText(cat, id); return s == undefined || s == "" || s == id ? ours : SwlPadQuestData.plain(String(s)); }
    static function closed():Boolean { return Utils.GetGameTweak("TradePost_SellingEnabled") == 0; } // the servers can switch trading off; the letters stay

    // ---- searching ----
    static function named(id:Number):String { var s = _global.com.Utils.LDBFormat.LDBGetText(10010, id); return s == undefined || s == "" ? "Category " + id : String(s); }
    static function types():Array { var o:Array = []; var a:Object = api().m_TradepostItemTypes; for (var k:String in a) { var i:Number = parseInt(k, 10); if (!isNaN(i)) o.push({id:i, key:k, name:named(i)}); } o.sortOn("name", Array.CASEINSENSITIVE); return o; }
    static function kinds(t:Object):Array { var o:Array = []; var a:Array = api().m_TradepostItemTypes[t.key]; if (a == undefined) a = api().m_TradepostItemTypes[t.id]; for (var i:Number = 0; i < a.length; i++) o.push({id:a[i], name:named(a[i])}); o.sortOn("name", Array.CASEINSENSITIVE); o.unshift({id:undefined, name:"All"}); return o; }
    static function search(f:Object, type:Object, kind:Object):Boolean {
        var T:Object = api(); var c:Object = T.m_SearchCriteria; if (c == undefined || T.MakeSearch == undefined || type == undefined) return false;
        c.m_ItemTypeVec = [type.id]; c.m_ItemClassVec = []; c.m_ItemSubtypeVec = kind.id == undefined ? [] : [kind.id]; c.m_ItemPlacement = -1; c.m_TokenTypeVec = []; var least:Number = STACKS[f.stack]; c.m_MinStackSize = least > 0 ? least : -1; c.m_MaxStackSize = least > 0 ? 9999999 : -1;
        c.m_MinPowerLevel = c.m_MaxPowerLevel = f.rare > 0 ? f.rare : -1; c.m_MinPrice = 0; c.m_MaxPrice = 99999999; c.m_SellerName = ""; c.m_SearchString = f.words; c.m_SellerInstance = 0; c.m_UseExactName = f.exact; T.MakeSearch(); return true;
    }
    static function results(me:String):Array {
        var o:Array = []; var a:Array = api().m_SearchResults; for (var i:Number = 0; i < a.length; i++) {
            var r:Object = a[i]; var it:Object = r.m_Item; if (it == undefined) continue; var p:Array = []; if (r.m_TokenType1 > 0 && r.m_TokenType1_Amount > 0) p.push([r.m_TokenType1, r.m_TokenType1_Amount]); if (r.m_TokenType2 > 0 && r.m_TokenType2_Amount > 0) p.push([r.m_TokenType2, r.m_TokenType2_Amount]);
            var size:Number = it.m_StackSize > 1 ? it.m_StackSize : 1; var total:Number = p.length ? p[0][1] : 0; o.push({id:"r" + r.m_ItemId, item:it, offer:r.m_ItemId, search:r.m_SearchResultId, price:p, total:total, each:total / size, size:size, left:Number(r.m_ExpireDate), seller:r.m_SellerName, mine:r.m_SellerName == me, name:(it.m_Name == undefined ? "..." : it.m_Name) + (size > 1 ? "  x" + size : ""), icon:SwlPadBar.path(it.m_Icon)}); }
        return o;
    }
    static function sort(a:Array, order:Number):Void {
        var by:String = ["total", "each", "total", "name", "left"][order]; var turn:Number = order == 2 ? -1 : 1;
        a.sort(function(x:Object, y:Object):Number { var p = x[by]; var q = y[by]; if (p < q) return -turn; if (p > q) return turn; if (x.total < y.total) return -1; if (x.total > y.total) return 1; return x.id < y.id ? -1 : x.id > y.id ? 1 : 0; });
    }
    static function forget(e:Object):Void { var a:Array = api().m_SearchResults; for (var i:Number = 0; i < a.length; i++) if (a[i].m_ItemId == e.offer && a[i].m_SearchResultId == e.search) { a.splice(i, 1); return; } }
    static function days(sec:Number):String { if (isNaN(sec)) return ""; var d:Number = Math.round(sec / DAY); return d < 1 ? "less than a day left" : d == 1 ? "1 day left" : d + " days left"; }

    // ---- selling ----
    static function fee(price:Number, member:Boolean):Number { return Math.max(1, Math.floor(price * Utils.GetGameTweak(member ? "TradePost_PatronSalesFee" : "TradePost_SalesFee"))); }
    static function gain(price:Number, member:Boolean):Number { return Math.min(price, Math.round(price * (1 - Utils.GetGameTweak(member ? "TradePost_PatronSalesCommission" : "TradePost_SalesCommission")))); }
    static function priced(v:Number):Object { var P:Function = _global.com.GameInterface.ItemPrice; if (P == undefined) return undefined; var p:Object = new P(); var none:Number = _global.Enums.Token.e_InvalidToken; p.m_TokenType1 = coin(); p.m_TokenType1_Amount = v; p.m_TokenType2 = none == undefined ? 0 : none; p.m_TokenType2_Amount = 0; return p; }
    static function used(v:Object):Number { var c:Number = 0; var n:Number = v.GetMaxItems(); for (var i:Number = 0; i < n; i++) if (v.GetItemAt(i) != undefined) c++; return c; }

    // ---- letters ----
    static function key(id:Number):String { var F:Object = _global.com.Utils.Format; return F.Printf == undefined ? String(id) : F.Printf("%.20llu", id); } // the game's own way: the numbers are longer than Flash can hold
    static function things(m:Object):Array { var o:Array = []; for (var k:String in m.m_Items) if (m.m_Items[k] != undefined && typeof(m.m_Items[k]) != "function") o.push(m.m_Items[k]); return o; }
    static function holds(m:Object):Number { var c:Number = things(m).length; return c > 0 ? c : m.m_HasItems ? 1 : 0; } // the pictures may come later than the letter
    static function full(m:Object):Boolean { return m.m_HasItems == true || m.m_Money > 0; }
    static function date(sec:Number):String { var d:Date = new Date(sec * 1000); var two:Function = function(v:Number):String { return v < 10 ? "0" + v : String(v); }; return isNaN(sec) ? "" : d.getFullYear() + "-" + two(d.getMonth() + 1) + "-" + two(d.getDate()) + " " + two(d.getHours()) + ":" + two(d.getMinutes()); }
    static function inside(m:Object):String { var o:Array = []; var c:Number = holds(m); if (c) o.push(c == 1 ? "1 item" : c + " items"); if (m.m_Money > 0) o.push(SwlPadShop.count(m.m_Money) + " " + SwlPadIcon.named(m.m_MoneyType > 0 ? m.m_MoneyType : coin())); return o.join(" and "); }
}
