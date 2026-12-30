// The "clean" switch of the stage, docs/stage.md: names of people in our UI are replaced by invented ones, the chat and the game's displays with names in them are hidden. All of it is put back afterwards.
// Works on what stands in the text fields at the end of every frame, so no screen has to know about it. Names are never logged.
import com.GameInterface.DistributedValue; import com.GameInterface.Game.Character;
class SwlPadStageNames {
    static var SAMPLE:Array = ["Marlow", "Rosalind", "Tamsin", "Orrin", "Beckett", "Isolde", "Caspian", "Wren", "Thaddeus", "Maeve", "Silas", "Odette", "Barnaby", "Linnea", "Magnus", "Philippa"]; static var TAILS:Array = ["", "wood", "fall", "light", "mere", "hart", "field", "stone", "brook", "ridge", "moor", "vale"]; static var CABAL:String = "The Night Library"; static var NOTE:String = "Welcome! We meet on Fridays for dungeons, and help each other with everything else.";
    static var GAME:Array = ["NametagController", "Fifo", "TeamGUI", "TargetInfo", "FriendlyMenu"]; // the game's displays with names: name tags, short messages, team, target
    static var words:Object = {}; static var phrases:Array = []; static var count:Number = 0; static var put:Array = []; static var gone:Array = []; static var rev:Number = 0; static var ready:Boolean = false;

    static function begin():Void { end(); words = {}; phrases = []; count = 0; ready = false; rev++; }
    static function end():Void {
        for (var i:Number = 0; i < put.length; i++) { var o:Object = put[i]; if (o.t._parent != undefined && o.t.text == o.now) o.t.text = o.was; } put = []; ready = false; rev++;
        for (var j:Number = 0; j < gone.length; j++) if (gone[j]._parent != undefined) gone[j]._visible = true; if (gone.length) SwlPadBar.inst.log.apply(); gone = [];
    }
    static function tidy(h:SwlPadBar):Boolean { return ready && h.log.hidden && !h.log.lifted && DistributedValue.GetDValue(SwlPadLog.OFF, false) == true; } // the game's own chat is drawn by the client itself: only its switch hides it

    // ---- whose names ----
    static function person(n, instead:String):Void { // a name as the game writes it
        if (n == undefined || n == null) return; var s:String = String(n).toLowerCase(); if (s == "" || s == "undefined" || s == "null") return; if (words["w" + s] != undefined) return; if (instead == undefined) { var turn:Number = Math.floor(count / SAMPLE.length); instead = SAMPLE[count % SAMPLE.length] + (turn < TAILS.length ? TAILS[turn] : String(turn)); count++; }
        words["w" + s] = instead; rev++; for (var i:Number = 0; i < s.length; i++) if (!letter(s, i)) { phrases.push([s, instead]); break; } // more than one word
    }
    static function collect(h:SwlPadBar):Void {
        var c:Object = Character.GetClientCharacter(); person(c.GetName(), "Wanderer"); person(c.GetFirstName(), "Alex"); person(c.GetLastName(), "Grey"); person(SwlPadCabalData.name(), CABAL); person(c.GetGuildName(), CABAL);
        var a:Array = SwlPadParty.order(); for (var i:Number = 0; i < a.length; i++) if (!a[i].me) { person(a[i].el.m_Name); person(Character.GetCharacter(a[i].id).GetName()); }
        var F:Object = _global.com.GameInterface.Friends; var L:Array = [F.m_Friends, F.m_GuildFriends, F.m_IgnoredFriends]; for (var j:Number = 0; j < 3; j++) for (var k:String in L[j]) person(L[j][k].m_Name);
        var T:Array = [c.GetOffensiveTarget(), c.GetDefensiveTarget()]; for (var t:Number = 0; t < 2; t++) if (SwlPadTarget.real(T[t]) && T[t].IsPlayer() == true) person(Character.GetCharacter(T[t]).GetName()); ready = true;
    }

    // ---- every frame ----
    static function frame(h:SwlPadBar):Void {
        if (!ready || h.tick % 10 == 0) collect(h); if (SwlPadStagePlay.writes(h)) h.root.chatlog._visible = true; else away(h.root.chatlog); for (var i:Number = 0; i < GAME.length; i++) away(SwlPadMoved.part(GAME[i]));
        var note:TextField = h.screens[25].note; if (h.shown == 25 && note.text != "" && note.text != NOTE) change(note, NOTE); walk(h.root);
    }
    static function away(c:MovieClip):Void { if (c._parent == undefined || !c._visible) return; c._visible = false; for (var i:Number = 0; i < gone.length; i++) if (gone[i] == c) return; gone.push(c); }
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
