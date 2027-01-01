// Names of people in our own windows, replaced by invented ones while pictures are taken (docs/stage.md). Who they are is found out by whoever uses this: the stage in the large interface, and the director's part in the small one, which has a copy of this class.
// Works on what stands in the text fields at the end of every frame, so no window has to know about it. All of it is put back afterwards. Names are never logged.
class SwlPadNames {
    static var SAMPLE:Array = ["Marlow", "Rosalind", "Tamsin", "Orrin", "Beckett", "Isolde", "Caspian", "Wren", "Thaddeus", "Maeve", "Silas", "Odette", "Barnaby", "Linnea", "Magnus", "Philippa"]; static var TAILS:Array = ["", "wood", "fall", "light", "mere", "hart", "field", "stone", "brook", "ridge", "moor", "vale"]; static var CABAL:String = "The Night Library";
    static var words:Object = {}; static var phrases:Array = []; static var count:Number = 0; static var put:Array = []; static var rev:Number = 0;

    static function begin():Void { end(); words = {}; phrases = []; count = 0; }
    static function end():Void { for (var i:Number = 0; i < put.length; i++) { var o:Object = put[i]; if (o.t._parent != undefined && o.t.text == o.now) o.t.text = o.was; } put = []; rev++; }

    // ---- whose names ----
    static function person(n, instead:String):Void { // a name as the game writes it
        if (n == undefined || n == null) return; var s:String = String(n).toLowerCase(); if (s == "" || s == "undefined" || s == "null") return; if (words["w" + s] != undefined) return; if (instead == undefined) { var turn:Number = Math.floor(count / SAMPLE.length); instead = SAMPLE[count % SAMPLE.length] + (turn < TAILS.length ? TAILS[turn] : String(turn)); count++; }
        words["w" + s] = instead; rev++; for (var i:Number = 0; i < s.length; i++) if (!letter(s, i)) { phrases.push([s, instead]); break; } // more than one word
    }
    static function me(c:Object):Void { person(c.GetName(), "Wanderer"); person(c.GetFirstName(), "Alex"); person(c.GetLastName(), "Grey"); person(c.GetGuildName(), CABAL); }
    static function friends():Void { var F:Object = _global.com.GameInterface.Friends; var L:Array = [F.m_Friends, F.m_GuildFriends, F.m_IgnoredFriends]; for (var j:Number = 0; j < 3; j++) for (var k:String in L[j]) person(L[j][k].m_Name); }

    // ---- what is on the screen ----
    static function change(t:TextField, s:String):Void { var was:String = t.text; t.text = s; for (var i:Number = 0; i < put.length; i++) if (put[i].t == t) { put[i].was = was; put[i].now = t.text; return; } put.push({t:t, was:was, now:t.text}); }
    static function walk(m:MovieClip):Void {
        for (var k:String in m) { var o = m[k]; if (typeof(o) == "movieclip") { if (o._parent == m && o._visible) walk(o); } else if (o instanceof TextField && o._parent == m) { var s:String = o.text; if (s == "" || (o.swlseen === s && o.swlrev === rev)) continue; var n:String = hidden(s); if (n != s) change(o, n); o.swlseen = o.text; o.swlrev = rev; } }
    }

    // ---- in a text ----
    static function letter(s:String, i:Number):Boolean { var c:Number = s.charCodeAt(i); return (c > 47 && c < 58) || (c > 64 && c < 91) || (c > 96 && c < 123) || c > 191; }
    static function hidden(s:String):String {
        var low:String = s.toLowerCase(); for (var p:Number = 0; p < phrases.length; p++) { var a:String = phrases[p][0]; var at:Number; while ((at = low.indexOf(a)) >= 0) { s = s.substr(0, at) + phrases[p][1] + s.substr(at + a.length); var next:String = s.toLowerCase(); if (next.indexOf(a) >= at && phrases[p][1].toLowerCase().indexOf(a) >= 0) break; low = next; } }
        var cut:Boolean = s.substr(s.length - 3) == "..."; if (cut) { var stem:String = low.substr(0, low.length - 3); if (stem.length > 1) for (var p:Number = 0; p < phrases.length; p++) if (phrases[p][0].substr(0, stem.length) == stem) return phrases[p][1].substr(0, stem.length) + "..."; }
        var out:String = ""; var i:Number = 0; var n:Number = s.length; while (i < n) {
            if (!letter(s, i)) { out += s.charAt(i++); continue; } var e:Number = i; while (e < n && letter(s, e)) e++; var w:String = s.substring(i, e); var l:String = w.toLowerCase(); var by:String = words["w" + l];
            if (by == undefined && cut && e == n - 3 && l.length > 1) for (var k:String in words) if (k.substr(1, l.length) == l && k.length > l.length + 1) { by = words[k].substr(0, l.length); break; } // a name cut short to fit
            out += by == undefined ? w : by; i = e;
        }
        return out;
    }
}
