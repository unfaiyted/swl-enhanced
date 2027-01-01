// The lines of our chat window (SwlPadLog): for each tab of the game's chat, and what kind of line each is.
// A fight writes up to a hundred lines a second. What somebody says, and what else is no blow, is taken in at once; the blows, and all that was there before us, a few each frame.
// Of a full tab the oldest blow goes first, as in src/history.h, so a fight never pushes out what somebody has said.
class SwlPadLogLines {
    static var KEEP:Number = 120; static var FIGHT:Number = 40; // lines of a tab; of these the latest blows, which do not go before older words
    // Part of the game's channel name, our short mark, colour, 1 if people speak there. The first match counts. The colours are the game's own hues, lightened until they read well on our dark background (checked in test/ui/scenes/chatlog.mjs).
    static var KINDS:Array = [["tell", "Whisper", 0xFF9BE8, 1], ["whisper", "Whisper", 0xFF9BE8, 1], ["private", "Whisper", 0xFF9BE8, 1],
        ["incoming", "", 0xEDAC9B, 0], ["outgoing", "", 0xD9BE93, 0], ["combat", "", 0xD0B3A6, 0], ["damage", "", 0xEDAC9B, 0], ["kills", "", 0xD0B3A6, 0], ["pvp", "", 0xD0B3A6, 0], ["loot", "", 0xD9C58A, 0], ["levelup", "", 0xE6B87A, 0], ["improvement", "", 0xE6B87A, 0], ["efficiency", "", 0xE6B87A, 0], ["quest", "", 0xBFD0A0, 0], ["announcement", "Cabal", 0x8FD69A, 0], ["fifo", "", 0xC3CBD6, 0], ["system", "", 0xCFC7A4, 0], ["gamelog", "", 0xC3CBD6, 0],
        ["raid", "Raid", 0xFFB070, 1], ["team", "Group", 0x8FBEFF, 1], ["group", "Group", 0x8FBEFF, 1], ["officer", "Officers", 0xE8BE4A, 1], ["guild", "Cabal", 0x79E079, 1], ["cabal", "Cabal", 0x79E079, 1], ["clan", "Cabal", 0x79E079, 1], ["lfg", "Group finder", 0x7FDDE8, 1], ["trade", "Trade", 0xC6E6A0, 1], ["faction", "Faction", 0xC9B6FF, 1], ["general", "General", 0xB5BFFF, 1], ["global", "Global", 0xB5BFFF, 1], ["region", "Area", 0xB5BFFF, 1], ["playfield", "Area", 0xB5BFFF, 1], ["shout", "Shout", 0xFFC98A, 1], ["vicinity", "Say", 0xFFD98A, 1], ["say", "Say", 0xFFD98A, 1]];
    static var PEOPLE:Array = [0xE8C99A, 0x8FE0A0, 0x9CCBFF, 0xFFA3B1, 0xCDB6FF, 0x7FE3DC, 0xFFBC8C, 0xD6E685]; // everybody speaks under a colour of their own, the same one every time; the channel has its colour on the sign in front
    static function hue(who:String):Number { var n:Number = 0; for (var i:Number = 0; i < who.length; i++) n = (n * 31 + who.charCodeAt(i)) % 9973; return PEOPLE[n % PEOPLE.length]; }
    static var QUIET:Number = 0xC3CBD6; static var FIGHTS:Array = ["incoming", "outgoing", "combat", "damage", "kills"]; static var blows_:Object = {}; static var kinds_:Object = {}; // what is known of a channel: the game has a few dozen
    var log:SwlPadLog; var tabs:Array; var kept:Array; var blows:Array; var wait:Array; var next:Number; var owing:Object; var tell:Object; /* the newest whisper of somebody else, {who, n} */ // kept: the lines of each tab; blows: how many of them are blows; wait, from next on: not yet taken in; owing: how many of these each tab has
    function SwlPadLogLines(l:SwlPadLog) { log = l; tabs = []; kept = []; clear(); }
    function clear():Void { tell = undefined; kept = []; blows = []; wait = []; next = 0; owing = {}; rest = undefined; for (var i:Number = 0; i < tabs.length; i++) { kept.push([]); blows.push(0); } }
    function anew():Void { for (var i:Number = 0; i < kept.length; i++) for (var j:Number = 0; j < kept[i].length; j++) kept[i][j].s = kept[i][j].h = undefined; } // another size: they are measured again
    static var ONCE:Number = 40; var rest:XMLNode; var after:Number; var news:Boolean; // ONCE: lines of a file looked at in one step, as chatall.xml has up to 600. rest: where to go on, undefined when all is done; after: only what is newer; news: it is not the first file of all
    function take(c:XMLNode, last:Number):Number { // the lines after this number; gives back the newest one
        if (c == null) return last; var e:XMLNode = c.parentNode.lastChild; var n:Number = parseInt(e.attributes.n, 10); if (!(n > last)) return last; news = last > 0; after = last;
        if (news && n - last < ONCE) { while (e.previousSibling != null && parseInt(e.previousSibling.attributes.n, 10) > last) e = e.previousSibling; c = e; } rest = c; more(); return n; // a few new ones: found from the end
    }
    function more():Void { // the next lines of the file
        var c:XMLNode = rest; var quick:Number = 0; for (var k:Number = 0; k < ONCE && c != null; k++, c = c.nextSibling) { var a:Object = c.attributes; var i:Number = parseInt(a.n, 10); if (!(i > after)) continue; after = i; if (a.w == "") a.w = "Chat"; var f:Boolean = blow(a.c); if (news && !f && bare(a.c) == "lootitems") log.host.gains.word(a.t, a.w);
            if (news && !f && (quick++ < 8 || kind(a.c)[3] == 1)) add(a.w, a.c, a.f, a.t, a.h, a.k, i); else { wait.push(a); owing[a.w] = (owing[a.w] == undefined ? 0 : owing[a.w]) + 1; } } rest = c == null ? undefined : c;
    }
    function catchUp():Void { // each frame. A blow that would scroll out at once, as a whole page of newer ones waits, is left out
        var n:Number = 4 + Math.floor((wait.length - next) / 20); for (var skip:Number = 60; n > 0 && skip > 0 && next < wait.length; next++) { var a:Object = wait[next]; if (--owing[a.w] >= KEEP && blow(a.c)) { skip--; continue; } add(a.w, a.c, a.f, a.t, a.h, a.k, parseInt(a.n, 10)); n--; } if (next >= wait.length) { wait = []; next = 0; }
    }
    function add(place:String, channel:String, who:String, text:String, clock:String, k:String, n:Number):Void { // in the order of their numbers
        var i:Number; var at:Number = -1; for (i = 0; i < tabs.length; i++) if (tabs[i] == place) at = i; if (at < 0) { at = tabs.length; tabs.push(place); kept.push([]); blows.push(0); }
        var f:Boolean = blow(channel); var l:Object = {w:place, c:channel, f:who, t:text, at:clock == undefined ? "" : clock, k:k, n:n, blow:f}; var a:Array = kept[at]; i = a.length; while (i > 0 && a[i - 1].n > n) i--; if (i == a.length) a.push(l); else a.splice(i, 0, l); if (f) blows[at]++; else if (kind(channel)[1] == "Whisper" && !(n < tell.n) && who != SwlPadTarget.named(log.host.me)) tell = {who:who == "" ? undefined : who, n:n};
        if (a.length > KEEP) { i = 0; if (blows[at] > FIGHT) while (!a[i].blow) i++; if (a[i].blow) blows[at]--; if (i) a.splice(i, 1); else a.shift(); } log.came(at, l);
    }
    static function ready(l:Object):Void { var o:Object = sort(l.c, l.f, l.t); for (var k:String in o) l[k] = o[k]; l.links = SwlPadLinks.read(l.k, l.text); } // who speaks, and its links: found out when it is measured, as most lines of a fight are never seen
    static function blow(c:String):Boolean { var v = blows_["c" + c]; if (v == undefined) { v = false; var s:String = c.toLowerCase(); for (var i:Number = 0; i < FIGHTS.length; i++) if (s.indexOf(FIGHTS[i]) >= 0) v = true; blows_["c" + c] = v; } return v; } // as history::fights
    static function bare(c:String):String { c = c.toLowerCase(); if (c.substr(0, 9) == "chatgroup") c = c.substr(9); return c.charAt(0) == "_" ? c.substr(1) : c; } // the game calls every channel "ChatGroup..."
    static function kind(c:String):Array { var k:Array = kinds_["c" + c]; if (k == undefined) k = kinds_["c" + c] = kindOf(bare(c)); return k; } // the game has a few dozen channels
    static function kindOf(c:String):Array { for (var i:Number = 0; i < KINDS.length; i++) if (c.indexOf(KINDS[i][0]) >= 0) return KINDS[i]; return ["", "", c == "" ? QUIET : 0xFFD98A, 1]; }
    static function sort(channel:String, who:String, text:String):Object { // who speaks, and where: the name and the words apart, whichever way the game wrote them
        var k:Array = kind(channel); if (who == "" || k[3] == 0) return {say:false, who:"", mark:"", pre:"", text:text, col:k[3] == 0 ? k[2] : k[2] == 0xFFD98A ? QUIET : k[2], words:k[3] == 0 ? k[2] : k[2] == 0xFFD98A ? QUIET : k[2]};
        var at:Number = text.indexOf(who); var pre:String = ""; var post:String = ": "; if (at == 0 || (at == 1 && text.charAt(0) == "[")) { var r:String = text.substr(at + who.length); if (r.charAt(0) == "]") r = r.substr(1); if (r.charAt(0) == ":") { r = r.substr(1); while (r.charAt(0) == " ") r = r.substr(1); } else post = ""; text = r; } else if (at > 0) { pre = text.substr(0, at); text = text.substr(at + who.length); post = ""; }
        return {say:true, who:who, mark:k[1], pre:pre, text:post + text, col:k[2], tint:hue(who), words:k[1] == "Whisper" ? 0xFFE3FA : SwlPadLog.SPOKEN};
    }
}
