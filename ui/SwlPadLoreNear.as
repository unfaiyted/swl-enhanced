// What is closest to done on a page, and what was found last: for the overview. Looked for a little in every frame, once the page has been counted and only while the overview is open.
import com.GameInterface.LoreBase;
class SwlPadLoreNear {
    static var MOST:Number = 90; static var BUDGET:Number = 3; static var AGAIN:Number = 60000; static var SHOWN:Number = 3; // tags and milliseconds for one frame; counters go up while you play, so look again after a minute; how many are kept
    static var best:Array = []; static var page:Number = -1; static var stamp:Number = -1; static var at:Number = 0; static var work:Array; static var found:Array;
    static function frame(p:Number):Boolean { // true when there is something new to show
        var D:Object = SwlPadLoreData; var r:Object = D.root(p); if (r == undefined || !r.counted) return false; var t:Number = getTimer();
        if (page != p || stamp != D.version) { page = p; stamp = D.version; work = [r]; found = []; } else if (work == undefined) { if (t - at < AGAIN) return false; work = [r]; found = []; }
        for (var i:Number = 0; i < MOST && work.length && getTimer() - t < BUDGET; i++) { var n:Object = work.pop(); if (D.entry(n)) { i += look(n); continue; } if (n.have >= n.need) continue; var k:Array = D.kids(n); for (var j:Number = k.length - 1; j >= 0; j--) if (k[j].have < k[j].need && D.shows(k[j])) work.push(k[j]); }
        if (work.length) return false; work = undefined; at = getTimer(); var was:String = key(best[p]); best[p] = found; return key(found) != was;
    }
    static function key(a:Array):String { var s:String = ""; for (var i:Number = 0; i < a.length; i++) s += a[i].n.id + ":" + a[i].have + ","; return s; }
    static function look(n:Object):Number { // how many tags that took
        var D:Object = SwlPadLoreData; var c:Object = n.page == D.LORE ? n : undefined; if (c == undefined) { if (!n.locked) return 0; c = D.progress(n); } if (c == undefined || !(c.have > 0) || c.have >= c.need) return 1; var e:Object = {n:n, have:c.have, need:c.need, k:c.have / c.need};
        var i:Number = 0; while (i < found.length && !(e.k > found[i].k)) i++; found.splice(i, 0, e); if (found.length > SHOWN) found.pop(); return n.page == D.LORE ? 0 : (n.kids == undefined ? 1 : Math.min(10, n.kids.length));
    }
    static function last(p:Number):Array { // found since the UI started, then what has not been read yet; a piece of lore once, whatever number of its parts it was
        var o:Array = []; var A:Array = SwlPadLoreData.recent.concat(SwlPadLoreData.news); for (var i:Number = 0; i < A.length && o.length < SHOWN; i++) { var n:Object = A[i]; if (n.page != p) continue; if (!SwlPadLoreData.entry(n)) n = n.up; var had:Boolean = false; for (var j:Number = 0; j < o.length; j++) if (o[j] == n) had = true; if (!had) o.push(n); } return o;
    }
}
