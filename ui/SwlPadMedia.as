// Pictures, documents, radio and films the game shows in its media window. Only a few buttons are taken, so the sticks stay with the game.
// The game hands over one picture at a time and never says how many a mission has. So the pages are those we can know of: the ones its journal names, and those the player has seen since the UI started while following the same mission. See docs/world.md.
class SwlPadMedia {
    var own:SwlPadWorld; var kind:String; var c:Object; var w:Object; var light:Boolean; var pages:Boolean; // pages: L1 and R1 turn them
    var album:Array; var at:Number; var key:String; var looked:Boolean; // album: [{path, id, text}], at: which of them is shown, looked: the window has its picture, so it has been sorted in
    static var seen:Object = {}; static var MOST:Number = 30; // what was shown, by mission
    static var asked:Object; // {q, last, at}: the mission whose page asked the game for the picture, as the journal's own list leaves out what is completed
    function SwlPadMedia(o:SwlPadWorld) { own = o; kind = "media"; light = true; pages = false; album = []; at = 0; }
    function like(m:Object):Boolean { return m.m_Window.m_EscToClose != undefined; }
    function fits(m:Object):Boolean { return typeof(m.CloseWindowHandler) == "function" && typeof(m.m_Window.GetContent) == "function" && m.m_Window.m_Background != undefined; }
    function begin(m:Object):Void { c = m; w = m.m_Window; album = []; at = 0; looked = pages = false; sort(); pages = album.length > 1 && !fights(); }
    function alive():Boolean { return SwlPadWorld.up(c) && SwlPadWorld.up(c.m_Window); }
    function shown():Void {} function hidden():Void {} function end():Void { album = []; pages = false; }
    function tick(o:Boolean):Void { if (!looked) sort(); var p:Boolean = album.length > 1 && !fights(); if (p == pages) return; pages = p; if (o) SwlPadCfg.askLight(28, p); } // in a fight L1 and R1 are the game's again
    function close():Void { c.CloseWindowHandler(); }
    function box():Object { return w; }
    function film():Object { var v:Object = w.GetContent().m_VideoPlayer; return (typeof(v.PausePlayVideo) == "function") ? v : undefined; }
    function over():Number { var b:Object = w.getBounds(own.host.root); return b.yMax - b.yMin - Stage["visibleRect"].height; } // how much of it does not fit on the screen

    // ---- several pictures of one mission ----
    static function fights():Boolean { return com.GameInterface.Game.Character.GetClientCharacter().IsInCombat() == true; }
    static function number(path:String):Number { var a:Array = path == undefined ? [] : String(path).split(":"); return a.length == 3 && a[0] == "rdb" ? Number(a[2]) : 0; } // "rdb:type:number". The type may be another one for the same picture, as the game tries a second one
    static function find(a:Array, id:Number):Number { for (var i:Number = 0; i < a.length; i++) if (a[i].id == id) return i; return -1; }
    static function journal(q:Object, last:Number):Array { // the pictures of a mission its journal names, up to the step you are at
        var m:Array = SwlPadQuestData.media(q, last); var out:Array = []; for (var i:Number = 0; i < m.length; i++) if (m[i].what == "l" && find(out, m[i].id) < 0) out.push({path:"rdb:" + m[i].type + ":" + m[i].id, id:Number(m[i].id)}); return out;
    }
    function sort():Void { // where the picture belongs: to the mission that names it, otherwise to the one the player follows
        var t:Object = w.GetContent(); var id:Number = number(t.m_ImagePath); if (!(id > 0) || film() != undefined || typeof(t.SetImage) != "function" || typeof(t.SetText) != "function") return; looked = true; var i:Number; var k:Number; var q:Object; var known:Array; var all:Array = com.GameInterface.QuestsBase.GetAllActiveQuests(); var follow:Number = SwlPadQuestData.tracked();
        if (asked != undefined && getTimer() - asked.at < 6000) { known = journal(asked.q, asked.last); if (find(known, id) >= 0) q = asked.q; } asked = undefined;
        for (i = 0; q == undefined && i < all.length; i++) { known = journal(all[i], all[i].m_CurrentTask.m_Tier); if (find(known, id) >= 0) q = all[i]; }
        for (i = 0; q == undefined && i < all.length; i++) if (all[i].m_ID == follow) { q = all[i]; known = journal(q, q.m_CurrentTask.m_Tier); }
        if (q == undefined) return; key = "q" + q.m_ID; if (seen[key] == undefined) seen[key] = []; var mine:Array = seen[key]; var text:String = t.m_TextView.textField.htmlText; k = find(mine, id);
        if (k < 0) { mine.push({path:String(t.m_ImagePath), id:id, text:text}); if (mine.length > MOST) mine.shift(); } else if (text != undefined) mine[k].text = text;
        album = []; for (i = 0; i < known.length; i++) { k = find(mine, known[i].id); album.push(k < 0 ? known[i] : mine[k]); } for (i = 0; i < mine.length; i++) if (find(album, mine[i].id) < 0) album.push(mine[i]); at = find(album, id);
    }
    function turn(by:Number):Void { // another picture in the same window, by the game's own functions. Its number stays the one it was opened with, so closing it tells the game the same as ever
        if (album.length < 2) return; var t:Object = w.GetContent(); if (t.m_TextView != undefined) album[at].text = t.m_TextView.textField.htmlText; at = (at + by + album.length) % album.length; var e:Object = album[at]; if (t.m_TextView != undefined) { t.m_TextView.removeMovieClip(); t.m_TextView = undefined; } if (e.text != undefined) t.SetText(e.text); t.m_HasPreviouslyFailedLoading = false; t.SetImage(e.path);
    }

    function press(b:Number):Void {
        if (b == SwlPadMenu.CROSS) { var f:Object = film(); if (f != undefined) f.PausePlayVideo(); return; } if (b == SwlPadMenu.LEFT || b == SwlPadMenu.L1) { turn(-1); return; } if (b == SwlPadMenu.RIGHT || b == SwlPadMenu.R1) { turn(1); return; } if ((b != SwlPadMenu.UP && b != SwlPadMenu.DOWN) || !(over() > 0)) return;
        var v:Object = Stage["visibleRect"]; var r:Object = w.getBounds(own.host.root); var d:Number = v.height / 5 * (b == SwlPadMenu.UP ? 1 : -1); d = b == SwlPadMenu.UP ? Math.min(d, Math.max(0, v.y + 8 - r.yMin)) : Math.max(d, Math.min(0, v.y + v.height - 60 - r.yMax)); w._y += d;
    }
    function title():String { return album.length > 1 ? "Picture " + (at + 1) + " of " + album.length : ""; }
    function hint():String { return own.host.help([film() != undefined ? (film().m_IsPlaying ? "Cross: pause" : "Cross: play") : "", album.length > 1 ? "Left / Right: other pictures" : "", over() > 0 ? "Up / Down: scroll" : ""]); }
}
