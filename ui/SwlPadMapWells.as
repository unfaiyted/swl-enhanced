// The anima wells on our map. The game leaves them out of what it tells its Flash side, so the DLL reads them (src/wells.h): asked for when the map opens, in a new place, and now and then, as you may find another.
// Cross on one travels there: the DLL calls what the game's own map calls for a click, and the game asks first, with the price. See docs/map.md.
class SwlPadMapWells {
    static var LDB:Number = 270; static var AGAIN:Number = 30000; static var LATE:Number = 3000; // the category their names are in; how often to ask while the map is open; when an answer counts as lost
    var map:SwlPadMapWin; var list:Array; var place:Number; var can:Boolean; var cost:Number; var n:Number; var at:Number; var waits:Boolean; var loading:Boolean; var told:Boolean;
    function SwlPadMapWells(m:SwlPadMapWin) { map = m; list = []; place = n = 0; at = -AGAIN; can = waits = loading = told = false; cost = -1; }
    function always():Void { // while the map is open
        var now:Number = getTimer(); var pf:Number = map.pf; if (!(pf > 0)) return; if (pf != place) { place = pf; list = []; can = waits = false; cost = -1; at = -AGAIN; }
        if (!waits && now - at > AGAIN) ask(); else if (waits && !loading && map.host.tick % 6 == 0) { if (now - at > LATE) waits = false; else load(); }
    }
    function ask():Void { at = getTimer(); waits = true; SwlPadCfg.seq++; n = SwlPadCfg.seq; _global.com.GameInterface.LogBase.Warning("SwlPad", "wells " + n + " " + place); }
    function opened():Void { if (getTimer() - at > 2000) at = -AGAIN; } // the map comes up: ask at once
    function load():Void { loading = true; var self:SwlPadMapWells = this; var x:XML = new XML(); x.ignoreWhite = true; x.onLoad = function(ok:Boolean) { self.loading = false; if (ok) self.take(x.firstChild); }; x.load("SwlPad/wells.xml"); }
    function take(r:XMLNode):Void {
        var a:Object = r.attributes; if (Number(a.n) != n || Number(a.p) != place) return; waits = false; if (a.ok != "1") return; can = a.can == "1"; cost = Number(a.cost); var o:Array = [];
        for (var c:XMLNode = r.firstChild; c != null; c = c.nextSibling) { var b:Object = c.attributes; var id:Number = Number(b.i); o.push({id:id, x:Number(b.x), z:Number(b.z), red:b.r == "1", name:nameOf(id)}); }
        list = o; map.read(); map.stale = true; map.words(); if (!told) { told = true; SwlPadBar.say("map: " + o.length + " anima wells, costs " + cost); }
    }
    static function nameOf(id:Number):String { var s:String = _global.com.Utils.LDBFormat.LDBGetText(LDB, id); return s == undefined || s == "" ? "" : SwlPadQuestData.plain(s); }
    static function kind(w:Object):Array { return w.red ? RED : KIND; } static var KIND:Array = ["ResurrectionPoint", "resurrectionpoint", "Anima well", 2]; static var RED:Array = ["MurderResurrectionPoint", "resurrectionpoint_red", "Anima well", 2];
    // What it costs, in words. The game's own question has the last word on it
    function price():String { if (cost == 0) return "free"; if (SwlPadQuestData.member()) return "free for you"; return cost > 0 ? SwlPadQuestData.number(cost) + " " + SwlPadIcon.coinName(10) : "the game says what it costs"; }
    function verb(w:Object):String { return can && !w.red ? "Cross: travel" : ""; }
    function about(w:Object):String { return w.red ? "Only for those who have killed other players." : can ? "Travel here: " + price() + "." : "You cannot travel from here at the moment."; }
    function go(w:Object):Boolean { // true: the game has been asked
        if (!can || w.red) { SwlPadSound.play("refuse"); at = -AGAIN; return false; } SwlPadSound.play("confirm"); var id:Number = w.id; if (map.focused) map.release(); SwlPadCfg.seq++; _global.com.GameInterface.LogBase.Warning("SwlPad", "travel " + SwlPadCfg.seq + " " + id); return true;
    }
}
