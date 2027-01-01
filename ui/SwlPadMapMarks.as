// The markers of the game's own map that it does not tell its Flash side about: people with quests, shops, ways to other places, names of places, champions, your own markers. The DLL reads them (src/marks.h) while our map is open and writes a file, whose number is in state.xml too: it is read once when there is a new one, in the step in which we hear of it, and never else.
// What the check boxes on the game's map switch off is not here either. See docs/map.md.
import com.GameInterface.DistributedValue;
class SwlPadMapMarks {
    static var AGAIN:Number = 30000; static var EVERY:Number = 2000; static var SOON:Number = 300; static var CALM:Number = 10000; static var ENOUGH:Number = 3; static var STEP:Number = 12; // how often to ask while the map is open; how often to look for news, and how long after asking; (for a DLL that does not say the number: how often once ENOUGH looks in a row had nothing new, as each makes some hundred objects); how many new ones are looked up or made in one step, so that no frame gets long
    static var BY_NUMBER:Object = {k3:"MerchantNPC", k4:"QuestGiverNPC", k5:"QuestProgressNPC", k8:"Destination", k9:"Custom", k12:"TrackingTarget", k13:"Region", k20:"TravelNPC", k21:"Dungeon", k22:"Hub", k23:"TrainerNPC", k24:"BankerNPC", k25:"BindNPC", k30:"Door", k61:"PlayfieldBoss", k63:"Energy_Cybernetic", k64:"QuestGiverItem", k65:"QuestGiverNPCNew", k66:"QuestGiverItemNew", k67:"PlayfieldBossDefeated"}; // the client's own numbers. The game's list of names lacks 64 to 66
    static var BY_PICTURE:Object = {poi:["", "none", "Place", 0], vendor:["", "vendor", "Shop", 2], vendor_pvp:["", "vendor_pvp", "Shop", 2], bank:["", "bank", "Bank", 2], tradepost:["", "tradepost", "Trading post", 2], hairsalon:["", "hairsalon", "Hairdresser", 2], facial:["", "facial", "Plastic surgeon", 2], missiongiver:["", "missiongiver", "Mission giver", 1], entrance_zone:["", "entrance_zone", "To another place", 2], entrance_dungeon:["", "entrance_dungeon", "Dungeon", 2], entrance_agartha:["", "entrance_agartha", "Agartha", 2]}; // for those that bring their own. poi: the game's picture of it is empty, only its name shows when you point there
    static var kinds:Object;
    var map:SwlPadMapWin; var list:Array; var place:Number; var at:Number; var looked:Number; var seen:String; var loading:Boolean; var dead:Boolean; var told:Boolean; var asks:Boolean; var file:XML; var news:String; var tried:String; var taken:String; var same:Number; var next:XMLNode; var had:Object; var made:Array; var rest:Boolean; // news: the number of the file that is there, from state.xml, 00000 for none; taken: the one we have read, also if it was about another place; tried: the one we last went for, again only after a while if it was not to be had; asks: the DLL reads for us; next, had, made: a file being taken; same: how many files in a row had nothing new; rest: some have no sign yet
    function SwlPadMapMarks(m:SwlPadMapWin) { map = m; list = []; place = 0; at = -AGAIN; looked = 0; loading = dead = told = asks = rest = false; had = {}; same = 0; }
    function always():Boolean { // while the map is open. True: the markers were read in this step, so the map need not do it again
        var now:Number = getTimer(); var pf:Number = map.pf; if (dead || !(pf > 0)) return false; if (pf != place) { place = pf; list = []; seen = taken = undefined; at = -AGAIN; next = undefined; had = {}; same = 0; }
        var did:Boolean = false; if (next != undefined) more(); else if (rest) { map.read(); did = true; }
        if (now - at > AGAIN) { at = now; asks = true; if (same < ENOUGH) looked = now - EVERY + SOON; SwlPadCfg.seq++; _global.com.GameInterface.LogBase.Warning("SwlPad", "marks " + SwlPadCfg.seq + " " + place); } else if (!loading && (news == undefined ? now - looked > (same < ENOUGH ? EVERY : CALM) : news != taken && news != "00000" && next == undefined && (news != tried || now - looked > EVERY))) { looked = now; tried = news; load(); }
        return did;
    }
    function opened():Void { if (getTimer() - at > EVERY) { at = -AGAIN; same = 0; } } // the map comes up: ask at once
    function closed():Void { if (!asks) return; asks = false; at = -AGAIN; SwlPadCfg.seq++; _global.com.GameInterface.LogBase.Warning("SwlPad", "marks " + SwlPadCfg.seq + " 0"); } // the DLL need not go on reading
    function load():Void { loading = true; if (file == undefined) { var self:SwlPadMapMarks = this; var x:XML = new XML(); x.ignoreWhite = true; x.onLoad = function(ok:Boolean) { self.loading = false; if (ok) self.take(x.firstChild); }; file = x; } file.load("SwlPad/marks.xml"); } // one object for all, as in SwlPadLog
    function take(r:XMLNode):Void {
        var a:Object = r.attributes; if (a.v != undefined) taken = a.v; if (a.v == undefined || a.v == seen || Number(a.p) != place) { if (seen != undefined) same++; return; } seen = a.v; same = 0; if (a.ok == "-1") dead = true; made = []; next = r.firstChild; if (next == null) done(); else more();
    }
    function more():Void { // most are as they were, and those cost next to nothing
        var S:Object = _global.Enums.QuestWaypointState; var c:XMLNode = next; for (var n:Number = 0; c != null && n < STEP; c = c.nextSibling) {
            var b:Object = c.attributes; var id:String = "m" + b.k + "_" + b.i; var all:String = [b.x, b.z, b.r, b.s, b.l, b.t, b.b, b.d].join("|"); var e:Object = had[id]; if (e.all === all) { made.push(e); continue; }
            n++; var d:Array = kindOf(b.k, b.b); if (d == undefined) continue; var w:String = e != undefined && e.l == b.l && e.t == b.t ? e.name : words(b.l); if (w == "") w = words(b.t); if (d[1] == "none" && w == "") continue;
            made.push({id:id, all:all, l:b.l, t:b.t, kind:d, x:Number(b.x), z:Number(b.z), name:w, ask:b.d, later:b.s == "1", w:{m_Radius:Number(b.r), m_WaypointState:b.s == "1" ? S.e_WPStateInactive : S.e_WPStateActive}});
        }
        next = c == null ? undefined : c; if (next == undefined) done();
    }
    function done():Void { list = made; next = undefined; had = {}; for (var i:Number = 0; i < list.length; i++) had[list[i].id] = list[i]; rest = true; /* drawn from the next frame on; the line below the map renews itself */ if (!told && list.length) { told = true; SwlPadBar.say("map: " + list.length + " markers more from the game's map"); } }
    static function kindOf(k:String, picture:String):Array { // its own picture first, as the game does it
        if (picture != undefined && picture != "") { var p:Array = BY_PICTURE[picture.split("minimap_").join("").split(".")[0]]; if (p != undefined) return p; }
        if (kinds == undefined) { kinds = {}; var K:Array = SwlPadMapSigns.KINDS; for (var i:Number = 0; i < K.length; i++) kinds[K[i][0]] = K[i]; } return kinds[BY_NUMBER["k" + k]];
    }
    static function words(s:String):String { // names of places come as <localized id=29867 category=51000 />
        if (s == undefined || s == "") return ""; if (s.indexOf("<localized") < 0) return SwlPadQuestData.plain(s); var t:String = _global.com.Utils.LDBFormat.LDBGetText(number(s, "category="), number(s, " id=")); return t == undefined ? "" : SwlPadQuestData.plain(t);
    }
    static function number(s:String, key:String):Number { var i:Number = s.indexOf(key); if (i < 0) return 0; s = s.substr(i + key.length, 14); return parseInt(s.charAt(0) == "\"" ? s.substr(1) : s, 10); }
    static function on_(k:String):Boolean { return DistributedValue.GetDValue(k) == true; } // one the game does not know counts as off, as on its map
    function add(o:Array, was:Object, filter:Number):Void { // to the markers of the map, in SwlPadMapWin.read
        var may:Object = {}; var wide:Number = SwlPadCfg.num("Map.Areas"); var n:Number = 0; rest = false; for (var i:Number = 0; i < list.length; i++) {
            var e:Object = list[i]; if (filter && filter != e.kind[3]) continue; var k:String = e.ask; if (k != undefined && k != "") { if (may[k] == undefined) may[k] = on_(k); if (!may[k]) continue; } if (e.later) { if (may.only == undefined) may.only = DistributedValue.GetDValue("ShowActiveQuestOnly") == true; if (may.only) continue; }
            var m:Object = was[e.id]; if (m.from === e && m.wide == wide) { m.keep = true; o.push(m); continue; } if (m == undefined && n++ >= STEP) { rest = true; continue; } // the others in the next frames
            m = map.mark(was, e.id, e.kind, e.x, e.z, e.name, e.w); m.sign = true; m.from = e; m.wide = wide; if (e.kind[1] == "none") m.name = e.name; o.push(m);
        }
    }
}
