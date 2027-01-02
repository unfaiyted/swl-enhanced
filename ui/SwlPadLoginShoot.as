// The director's part on the list of characters (docs/showcase.md, docs/login.md): while e of state.xml says so, the names of the characters in the list are replaced by invented ones, and how much Aurum there is is hidden.
// It is the only place that looks at the names there, only while somebody films, and none of it is kept or logged. All is put back when it ends.
// After a press of the player's own the DLL may let one order through (src/stage.h): play, with the character that is chosen, or with the one in that place. It does what a click on the game's own button does, and never with "create character".
class SwlPadLoginShoot {
    static var MARK:Number = 70; // added by the DLL to the place in the list, 0: the one that is chosen
    static var FIRST:Array = ["Alex", "Rosalind", "Orrin", "Tamsin", "Silas", "Isolde", "Barnaby", "Linnea", "Magnus"]; static var NICK:Array = ["Marlow", "Wren", "Beckett", "Maeve", "Caspian", "Odette", "Thaddeus", "Philippa", "Hollow"]; static var LAST:Array = ["Grey", "Ashdown", "Vale", "Hartwood", "Moor", "Lightfoot", "Stone", "Fairbrook", "Ridge"];
    static var live:Boolean = false; static var last:Number = 0; static var good:Boolean = false; static var said:String = ""; static var gone:MovieClip; static var seq:Number = 0;
    static function told(e:Number):Void { var v:Boolean = e == 4; if (v == live) return; live = v; said = ""; last = 0; good = false; if (v) SwlPadNames.begin(); else end(); }
    static function end():Void { SwlPadNames.end(); if (gone._parent != undefined) gone._visible = true; gone = undefined; }
    static function stop():Void { live = false; gone = undefined; } // the list goes away: the names are not put back into it, as it may be seen for one more moment
    static function order(h:SwlPadLogin, b:Number, n:Number):Void { // b: with MARK
        last = n; good = false; var s:Object = h.stage; var L:MovieClip = s.list_; if (!live || L == undefined || s.name != "characters" || !tidy(s)) return; var i:Number = b == MARK ? L.selectedIndex : b - MARK - 1; var d:Object = L.dataProvider[i];
        if (d == undefined || d.m_CreateCharacter == true) return; if (i != L.selectedIndex) { L.selectedIndex = i; s.screen.UpdateSelectedCharacter(i); } good = true; h.act("list");
    }
    static function plain(s:String):String { return s.split("\"").join("").toLowerCase(); }
    static function tidy(s:Object):Boolean { // is none of the real names to be seen? Only the list itself, with no window above it
        if (s.list_ == undefined) return false; var L:MovieClip = s.list_; for (var i:Number = 0; i < L.renderers.length; i++) { var r:MovieClip = L.renderers[i]; var d:Object = L.dataProvider[i + L.scrollPosition]; if (!r._visible || d == undefined || d.m_CreateCharacter == true) continue; var t:String = r.m_CharacterName.text; if (d.m_Name == undefined || t == undefined || t == "" || plain(t) == plain(String(d.m_Name))) return false; } return true;
    }
    static function frame(h:SwlPadLogin):Void { // the last thing in every frame
        if (!live) return; var s:Object = h.stage; var c:MovieClip = s.screen; var L:MovieClip = s.list_; if (L != undefined) {
            for (var i:Number = 0; i < L.dataProvider.length; i++) if (L.dataProvider[i].m_CreateCharacter != true) { var k:Number = i % FIRST.length; SwlPadNames.person(L.dataProvider[i].m_Name, FIRST[k] + " \"" + NICK[k] + "\" " + LAST[k]); }
            SwlPadNames.walk(c); var a:MovieClip = c.m_CharacterList.m_Aurum; if (a != undefined && a._visible) { a._visible = false; gone = a; }
        }
        var l:String = "list " + (s.name == "characters" && tidy(s) ? 1 : 0) + " " + last + " " + (good ? 1 : 0); if (l != said || h.tick % 30 == 0) { said = l; seq++; SwlPadLogin.say("stage " + getTimer() + " " + l); }
    }
}
